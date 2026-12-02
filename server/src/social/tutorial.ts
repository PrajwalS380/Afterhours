// Tutorial progress, rewards and Meera's state (DR-008). Decisions D-64, D-67, D-159.
//
//   tutorial_checkpoint {id, data?: {time_s, deaths, revive_s, noticed_number}, replay?, device_id?}
//     → {checkpoint, done: [ids], rewards: [{type, id?, coins?}] | "none", meera: {flags}, seed, case_id, container,
//        finished}
//   tutorial_state → the same without changing anything (AC7: the client resumes at `checkpoint`), plus
//                    clues: [{clueId, kind, spawnTag, text}] of the first-night case (no answer, no rules)
//
// Checkpoints, in order: lane_done, garage_done, meera_met, clue_found, clue_held, decoded, boarded, dawn.
// • Idempotent (AC1): a checkpoint already reached returns the saved state and grants nothing.
// • Order (AC2): a later checkpoint implies the earlier ones (offline play syncs in order; a forward jump is fine);
//   anything before the furthest one reached is "already done".
// • Rewards once per account (AC3), written to the ledger with reason "tutorial": garage_done → the starter pistol
//   skin (cosmetic), decoded → 50 coins, dawn → 50 coins + the private Memory Book entry "The night it started" (AC4).
// • Anti-farm (AC9): if another account on the same device (keyed hash, DR-005) already got the tutorial rewards in
//   the last 24 h, this account gets no items or coins (the Memory Book entry still comes).
// • Meera (AC5): flags from what happened (revived her within 10 s, noticed the number, a clean garage), for her
//   later lines. Only this player ever sees them.
// • The tutorial truth (AC6) is a real case: mysCaseWrite("mehra_ledger", seed), mode first_night, built and checked
//   by SYS-M1/M2. The seed comes from the install seed (DR-002) and also gives the container number (DR-009 AC3):
//   container = "3-" + (10 + seed % 90).
// • Replay ("Night zero", AC8): `replay: true` changes nothing and returns rewards "none".
// Storage: tutorial/state (owner = the player, server-only); tutorial_devices/<hash> (system).

const TUTORIAL = "tutorial";
const TUTORIAL_DEVICES = "tutorial_devices";
const TUTORIAL_STEPS = ["lane_done", "garage_done", "meera_met", "clue_found", "clue_held", "decoded", "boarded", "dawn"];
const TUTORIAL_REWARDS: { [step: string]: { type: string; id?: string; coins?: number }[] } = {
  garage_done: [{ type: "item", id: "weapon_skin_starter_pistol" }],
  decoded: [{ type: "coins", coins: 50 }],
  dawn: [{ type: "coins", coins: 50 }, { type: "memory", id: "the_night_it_started" }],
};
const TUTORIAL_DEVICE_MS = 24 * 60 * 60 * 1000;

function socTutorialSeed(nk: nkruntime.Nakama, me: string): number {
  const intro = nk.storageRead([{ collection: INTRO, key: INTRO_KEY, userId: me }]);
  const hex = intro.length > 0 ? String((intro[0].value as any).seed || "") : "";
  return /^[0-9a-f]{8}/.test(hex) ? parseInt(hex.substring(0, 8), 16) >>> 0 : mysHash(nk.uuidv4());
}

function socContainerNumber(seed: number): string {
  return "3-" + String(10 + ((seed >>> 0) % 90));
}

// The state, created on first use: seed and the first-night case (SYS-M1/M2/M6).
function socTutorialEnsure(nk: nkruntime.Nakama, me: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: TUTORIAL, key: "state", userId: me }]);
  if (got.length > 0 && (got[0].value as any).case_id) {
    return socPlain(got[0].value);
  }
  const seed = socTutorialSeed(nk, me);
  const made = mysCaseWrite(nk, null, "tut_" + me, "tutorial", 0, seed, "mehra_ledger", "first_night");
  const c = mysCaseLoad(nk, made.caseId) as any;
  mysGroupJoin(nk, c, "solo_" + me.replace(/-/g, "").substring(0, 20), [me], "", socNow());
  let out: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: TUTORIAL, userId: me, key: "state", edit: function (v) {
    if (!v.case_id) {
      v.seed = c.seed;
      v.case_id = made.caseId;
      v.done = v.done || [];
      v.granted = v.granted || [];
      v.meera = v.meera || {};
    }
    out = v;
  } }]);
  return out;
}

function socTutorialView(s: { [key: string]: any }, rewards: any): { [key: string]: any } {
  const done: string[] = s.done || [];
  return { checkpoint: done.length > 0 ? done[done.length - 1] : "", done: done, rewards: rewards,
    meera: { flags: Object.keys(s.meera || {}).filter(function (k) { return s.meera[k] === true; }) },
    seed: Number(s.seed), case_id: String(s.case_id), container: socContainerNumber(Number(s.seed)),
    finished: done.indexOf("dawn") >= 0 };
}

function rpcTutorialState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const s = socTutorialEnsure(nk, me);
  const out = socTutorialView(s, []);
  // The first-night clue texts for DR-009 (never the answer or rules), so the app needs no builder.
  const c = mysCaseLoad(nk, String(s.case_id));
  out.clues = c ? mysOfflineCase(nk, c, socLang()).clues : [];
  return JSON.stringify(out);
}

function rpcTutorialCheckpoint(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "tutorial_checkpoint", 60, 60 * 1000, "Busy right now. Try again.");
  const req = parseJson(payload);
  const id = String(req.id || "");
  const at = TUTORIAL_STEPS.indexOf(id);
  if (at < 0) {
    throw socError("Bad request.", 3);
  }
  const base = socTutorialEnsure(nk, me);
  if (req.replay === true) {
    return JSON.stringify(socTutorialView(base, "none"));          // AC8: Night zero replays never pay
  }
  const data = req.data && typeof req.data === "object" ? req.data : {};
  const now = socNow();
  const deviceKey = String(req.device_id || "") !== "" ? socDeviceHash(nk, String(req.device_id)) : "";
  let fresh: string[] = [];
  let state: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: TUTORIAL, userId: me, key: "state", edit: function (v) {
    fresh = [];
    const done: string[] = v.done || [];
    const furthest = done.length > 0 ? TUTORIAL_STEPS.indexOf(done[done.length - 1]) : -1;
    for (let i = furthest + 1; i <= at; i++) {
      done.push(TUTORIAL_STEPS[i]);              // a later checkpoint implies the earlier ones (AC2)
      fresh.push(TUTORIAL_STEPS[i]);
    }
    v.done = done;
    if (fresh.length > 0) {
      const meera = v.meera || {};
      if (data.noticed_number === true) { meera.noticed_number = true; }
      if (Number(data.revive_s) > 0 && Number(data.revive_s) <= 10) { meera.revived_fast = true; }
      if (id === "garage_done" && Number(data.deaths) === 0) { meera.clean_garage = true; }
      v.meera = meera;
      v.times = v.times || {};
      v.times[id] = Math.max(0, Math.min(Number(data.time_s) || 0, 3600));
      v.updatedAt = now;
    }
    state = v;
  } }]);
  // Rewards for the checkpoints reached just now, each once per account (AC1, AC3).
  const granted: any[] = [];
  let deviceLimited = false;
  if (fresh.length > 0 && deviceKey !== "" && fresh.some(function (f) { return TUTORIAL_REWARDS[f] !== undefined; })) {
    const dev = nk.storageRead([{ collection: TUTORIAL_DEVICES, key: deviceKey, userId: SYSTEM_USER }]);
    const d = dev.length > 0 ? socPlain(dev[0].value) : {};
    deviceLimited = d.user !== undefined && d.user !== me && now - Number(d.at || 0) < TUTORIAL_DEVICE_MS;
    if (!deviceLimited && d.user !== me) {
      nk.storageWrite([{ collection: TUTORIAL_DEVICES, key: deviceKey, userId: SYSTEM_USER, value: { user: me, at: now },
        permissionRead: 0, permissionWrite: 0 }]);
    }
  }
  for (let i = 0; i < fresh.length; i++) {
    const list = TUTORIAL_REWARDS[fresh[i]] || [];
    for (let j = 0; j < list.length; j++) {
      const r = list[j];
      let first = false;
      socUpdate(nk, [{ collection: TUTORIAL, userId: me, key: "state", edit: function (v) {
        const key = fresh[i] + ":" + r.type;
        first = (v.granted || []).indexOf(key) < 0;
        if (first) {
          v.granted = (v.granted || []).concat([key]);
        }
      } }]);
      if (!first) {
        continue;
      }
      if (r.type === "memory") {
        socAchAdd(nk, me, { tutorial_done: 1 });   // PRG-004: single-player
        socUpdate(nk, [{ userId: me, key: "mystery_book", edit: function (v) {
          const items: any[] = socIsArray(v.items) ? v.items : [];
          if (!items.some(function (it: any) { return it.type === "first_night"; })) {
            items.unshift({ type: "first_night", title: "The night it started", at: now, case_id: state.case_id, shared: false });
          }
          v.items = items.slice(-MYS_BOOK_KEEP);
        } }]);
        granted.push({ type: "memory", id: r.id });
      } else if (deviceLimited) {
        continue;                                // AC9: one set of tutorial rewards per device per 24 h
      } else if (r.type === "item") {
        socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
          const owned: string[] = socIsArray(v.owned) ? v.owned : [];
          if (owned.indexOf(String(r.id)) < 0) { owned.push(String(r.id)); }
          v.owned = owned;
        } }]);
        granted.push({ type: "item", id: r.id });
      } else if (r.type === "coins") {
        socCoins(nk, me, Number(r.coins), "tutorial", fresh[i]);
        granted.push({ type: "coins", coins: r.coins });
      }
    }
  }
  fresh.forEach(function (f) { socFunnelStep(nk, me, f); });   // LIVE-002 funnel
  if (fresh.length > 0) {
    logger.info("tutorial checkpoint=" + id + " t=" + Number((state.times || {})[id] || 0) + (deviceLimited ? " device_limited" : ""));
  }
  const out = socTutorialView(state, granted);
  if (deviceLimited) {
    out.device_limited = true;
  }
  return JSON.stringify(out);
}
