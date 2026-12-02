// First-launch bootstrap (DR-002): guest session, device profile, language, intro progress. Decisions D-64, D-65,
// D-46, D-156. Works BEFORE the age gate and consent, so it uses only non-personal data needed to run the intro.
//
//   intro_bootstrap {device: {gpu_tier, ram_gb, android, screen_w, screen_h, phone_lang}, local_seed?}
//     → {seed, tier, realism: {texture, shadow_m, rain}, lang, short_intro, resume_at, progress}
//     • seed: random 64-bit (16 hex), made once per account. An offline first launch may send the `local_seed` it
//       used; it's kept if the account has no seed yet (AC1, "syncs later").
//     • tier: from the device-class table (editable data, remote config `device_tiers`); unknown devices get the
//       safe middle tier; old Android gets the lowest (AC4). The client's automatic fallback still applies (D-65).
//     • lang: the Settings choice if the player made one; else phone language hi → Hindi, en-IN or any other Indian
//       locale (xx-IN) → Hinglish, other English → English, anything else → Hinglish (India first) (AC5).
//     • short_intro: true once the intro was finished on an earlier launch; resume_at: "title" when an earlier intro
//       was started but never finished (a crash) (AC7).
//   intro_progress_set {beat, answered, noticed_number, skipped_at, client_ts} → {ok, kept}
//     Last write wins by the client's timestamp, clamped to [now − 7 days, now]; an older write is ignored (AC6).
//     The intro counts as finished when beat is "title" or skipped_at is set.
//
// Storage: intro/progress (owner = the user, server-only):
//   {seed, device: {only the allowed fields}, lang, progress: {beat, answered, noticed_number, skipped_at, ts},
//    launches, finished, firstAt, updatedAt}
// The device profile keeps ONLY the listed fields (AC2). Nothing here is shown to other players (AC10); a guest
// (no age check / consent yet) can't use social features because they all need the account gate (B-0, D-46).
// Guest data that never upgrades is deleted after 30 days by maintenance_run's "guests" step (AC9). Upgrading
// keeps the same user id, so seed, progress and language stay (AC8).

const INTRO = "intro";
const INTRO_KEY = "progress";
const GPU_TIERS = ["low", "mid", "high", "flagship"];
const QUALITY_TIERS = ["low", "medium", "high", "ultra"];
const INTRO_CLAMP_MS = 7 * 24 * 60 * 60 * 1000;   // (common.ts loads later, so not SOC_DAY_MS)

// D-65 / DR-002 Realism bar: the device class picks the quality tier AND the realism settings. Editable data.
const DEVICE_TIER_TABLE: { [gpu: string]: string } = { low: "low", mid: "medium", high: "high", flagship: "ultra" };
const REALISM_BY_TIER: { [tier: string]: { texture: number; shadow_m: number; rain: number } } = {
  low: { texture: 512, shadow_m: 20, rain: 0.25 },
  medium: { texture: 1024, shadow_m: 40, rain: 0.5 },
  high: { texture: 2048, shadow_m: 80, rain: 0.8 },
  ultra: { texture: 4096, shadow_m: 150, rain: 1 },
};

// Only these fields, each checked; anything else the client sends is dropped (AC2).
function socDeviceProfile(raw: any): { [key: string]: any } {
  const d = raw && typeof raw === "object" ? raw : {};
  const int = function (v: any, lo: number, hi: number): number {
    const n = Math.floor(Number(v));
    return isFinite(n) && n >= lo && n <= hi ? n : 0;
  };
  const lang = String(d.phone_lang || "");
  return {
    gpu_tier: GPU_TIERS.indexOf(String(d.gpu_tier)) >= 0 ? String(d.gpu_tier) : "",
    ram_gb: int(d.ram_gb, 1, 64),
    android: int(d.android, 4, 40),
    screen_w: int(d.screen_w, 240, 10000),
    screen_h: int(d.screen_h, 240, 10000),
    phone_lang: /^[a-z]{2,3}(-[A-Za-z]{2,4})?$/.test(lang) ? lang : "",
  };
}

function socTierFor(nk: nkruntime.Nakama, d: { [key: string]: any }): string {
  const table = socTuneObj(socTuning(nk).device_tiers);
  if (d.android > 0 && d.android < 9) {
    return "low";                                 // old Android: the lowest tier, the intro still runs
  }
  if (d.gpu_tier === "") {
    return "medium";                              // unknown device: the safe middle tier (AC4)
  }
  const fromConfig = String(table[d.gpu_tier] || "");
  let tier = QUALITY_TIERS.indexOf(fromConfig) >= 0 ? fromConfig : DEVICE_TIER_TABLE[d.gpu_tier];
  if (d.ram_gb > 0 && d.ram_gb < 4 && QUALITY_TIERS.indexOf(tier) > 1) {
    tier = "medium";                              // little RAM caps the tier
  }
  return tier;
}

function socIntroLang(phoneLang: string): string {
  const l = String(phoneLang || "");
  if (/^hi(-|$)/.test(l)) {
    return "hi";
  }
  if (/^en(-|$)/.test(l) && !/-IN$/i.test(l)) {
    return "en";
  }
  return "hinglish";                             // en-IN, any xx-IN, or unknown: Hinglish (India first)
}

function socNewSeed(nk: nkruntime.Nakama): string {
  return nk.uuidv4().replace(/-/g, "").substring(0, 16);
}

function rpcIntroBootstrap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const device = socDeviceProfile(req.device);
  const local = /^[0-9a-f]{16}$/.test(String(req.local_seed || "")) ? String(req.local_seed) : "";
  const now = socNow();
  const chosen = String(socRead(nk, me, "settings").lang || "");
  let out: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: INTRO, userId: me, key: INTRO_KEY, edit: function (v) {
    const first = !v.seed || Number(v.launches || 0) === 0;
    if (first) {
      v.seed = local !== "" ? local : socNewSeed(nk);
      v.firstAt = now;
      v.launches = 0;
    }
    const earlier = Number(v.launches || 0) > 0;
    v.launches = Number(v.launches || 0) + 1;
    v.device = device;
    v.lang = SOC_LANGS.indexOf(chosen) >= 0 ? chosen : socIntroLang(device.phone_lang);
    v.updatedAt = now;
    const tier = socTierFor(nk, device);
    const p = v.progress || {};
    out = {
      seed: v.seed, tier: tier, realism: REALISM_BY_TIER[tier], lang: v.lang,
      short_intro: earlier && v.finished === true,
      resume_at: earlier && v.finished !== true && p.beat ? "title" : "",
      progress: { beat: String(p.beat || ""), answered: p.answered === true, noticed_number: p.noticed_number === true,
        skipped_at: String(p.skipped_at || "") },
      firstLaunch: !earlier,
    };
  } }]);
  if (out.firstLaunch) {
    socFunnelStep(nk, me, "install");             // LIVE-002 funnel
  }
  delete out.firstLaunch;
  logger.info("intro_bootstrap tier=" + out.tier + " lang=" + out.lang + (out.short_intro ? " short" : "") +
    (out.resume_at ? " resume" : ""));   // telemetry: tier / language / resume counts, no ids
  return JSON.stringify(out);
}

function rpcIntroProgressSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "intro_progress", 60, 60 * 1000, "Busy right now. Try again.");
  const req = parseJson(payload);
  const beat = String(req.beat || "");
  const skipped = String(req.skipped_at || "");
  if (!/^[a-z0-9_]{1,30}$/.test(beat) || (skipped !== "" && !/^[a-z0-9_]{1,30}$/.test(skipped))) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const ts = Math.max(now - INTRO_CLAMP_MS, Math.min(Number(req.client_ts) || now, now));   // server clamp
  let kept = false;
  socUpdate(nk, [{ collection: INTRO, userId: me, key: INTRO_KEY, edit: function (v) {
    kept = false;
    const old = v.progress || {};
    if (Number(old.ts || 0) > ts) {
      return;                                    // an older write arriving late: ignored (last write wins)
    }
    kept = true;
    v.progress = { beat: beat, answered: req.answered === true, noticed_number: req.noticed_number === true, skipped_at: skipped, ts: ts };
    if (beat === "title" || skipped !== "") {
      v.finished = true;
      v.funnelDone = true;
    }
    if (!v.seed) {
      v.seed = socNewSeed(nk);
      v.firstAt = now;
      v.launches = 1;
    }
    v.updatedAt = now;
  } }]);
  if (kept && (beat === "title" || skipped !== "")) {
    socFunnelStep(nk, me, "intro_done");          // LIVE-002 funnel (once per player)
  }
  return JSON.stringify({ ok: true, kept: kept });
}
