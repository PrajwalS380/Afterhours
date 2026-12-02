// Age, consent and street-name records with live checks (DR-005). Decisions D-46, D-66, D-100, D-122, D-157.
// The age gate and consent RPCs are the Lead's (account.ts); this file adds Agent B's parts:
//
//   consent_status                     → {ready, need: ["terms" | "privacy" | "guidelines"], versions,
//                                          accepted: {doc: {version, at}}, optional: {analytics, marketing}}   (AC4)
//     Only the papers whose version changed are listed in `need`, so the app shows just those.
//   name_check {name}                  → {status: "available" | "taken" | "blocked" | "warning", message?, suggestions?}
//     taken → 3 free suggestions (AC5); blocked → slurs, hate, staff/brand-like/famous names (AC6);
//     warning → looks like a real first + last name: allowed, but the app suggests a nickname (AC7).
//   name_set {name}                    → {ok, username, next_change_at?, warning?} or, if someone claimed it first,
//                                        {ok: false, status: "taken", suggestions}   (AC8: atomic claim)
//   Uniqueness and safety use a look-alike-normalised form (0→o; 1, l, i → i; 5→s; 3→e; 4→a; 7→t; 8→b), so "m0hit" can't
//   pose as "mohit" (edge case: look-alikes). D-100 limits and the 30-day hold of old names still apply (AC9).
//
// Helpers for the Lead's age gate (account.ts), so an under-18 lock survives a reinstall (AC2, edge case):
//   socDeviceLockSet(nk, deviceId, now)  → stores ONLY a keyed hash of the device id and an expiry (30 days)
//   socDeviceLockUntil(nk, deviceId, now) → the lock's expiry, or 0
// The device id is hashed with the server's own secret and never stored or logged in clear.

const DEVICE_LOCKS = "device_locks";
const DEVICE_LOCK_MS = 30 * 24 * 60 * 60 * 1000;      // D-46: the built 30-day rule
const NAME_CHECKS_PER_MINUTE = 30;

function socDeviceHash(nk: nkruntime.Nakama, deviceId: string): string {
  return nk.base64UrlEncode(nk.hmacSha256Hash("device|" + String(deviceId), mysSalt(nk)), false);
}

function socDeviceLockSet(nk: nkruntime.Nakama, deviceId: string, now: number): number {
  const until = now + DEVICE_LOCK_MS;
  if (String(deviceId || "") === "") {
    return 0;
  }
  const key = socDeviceHash(nk, deviceId);
  const old = nk.storageRead([{ collection: DEVICE_LOCKS, key: key, userId: SYSTEM_USER }]);
  const keep = old.length > 0 ? Math.max(Number((old[0].value as any).until || 0), until) : until;
  nk.storageWrite([{ collection: DEVICE_LOCKS, key: key, userId: SYSTEM_USER, value: { until: keep },
    permissionRead: 0, permissionWrite: 0 }]);
  return keep;
}

function socDeviceLockUntil(nk: nkruntime.Nakama, deviceId: string, now: number): number {
  if (String(deviceId || "") === "") {
    return 0;
  }
  const got = nk.storageRead([{ collection: DEVICE_LOCKS, key: socDeviceHash(nk, deviceId), userId: SYSTEM_USER }]);
  const until = got.length > 0 ? Number((got[0].value as any).until || 0) : 0;
  return until > now ? until : 0;
}

function rpcConsentStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const gate = accountGate(nk, me);
  const c = gate.consent || {};
  const need: string[] = [];
  const accepted: { [doc: string]: any } = {};
  for (const doc in CONSENT_VERSIONS) {
    if (c[doc] && c[doc].version) {
      accepted[doc] = { version: String(c[doc].version), at: Number(c[doc].at || 0) };
    }
    if (!c[doc] || c[doc].version !== CONSENT_VERSIONS[doc]) {
      need.push(doc);
    }
  }
  return JSON.stringify({ ready: accountReady(nk, me), need: need, versions: CONSENT_VERSIONS, accepted: accepted,
    optional: { analytics: c.analytics === true, marketing: c.marketing === true } });
}

// ---------------------------------------------------------------- street names (AC5–AC9)

// Look-alikes folded, lower case: the form used for uniqueness and the extra safety checks.
function socNameKey(name: string): string {
  // 1, l and i all pass for each other, so they share one class.
  const map: { [ch: string]: string } = { "0": "o", "1": "i", "l": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b" };
  return String(name).toLowerCase().split("").map(function (ch) { return map[ch] || ch; }).join("");
}

// AC6: brand-like names and famous people (impersonation). Small on purpose; moderators grow it.
const NAME_BRANDS = ["google", "youtube", "instagram", "whatsapp", "facebook", "netflix", "paytm", "phonepe", "amazon",
  "flipkart", "jio", "airtel", "krafton", "garena", "pubg", "bgmi", "freefire", "tencent", "playstore", "android"];
const NAME_FAMOUS = ["modi", "narendramodi", "rahulgandhi", "srk", "shahrukh", "shahrukhkhan", "salmankhan", "amitabh",
  "bigb", "viratkohli", "kohli", "dhoni", "msdhoni", "sachin", "tendulkar", "rohitsharma", "deepika", "aliabhatt",
  "katrina", "priyankachopra", "ambani", "tata", "ratantata", "elonmusk", "mrbeast", "carryminati", "bhuvanbam"];

// AC7: a few common Indian surnames; first + surname looks like a real full name (a warning, never a block).
const NAME_SURNAMES = ["sharma", "verma", "singh", "kumar", "patel", "gupta", "khan", "reddy", "iyer", "nair", "das",
  "shah", "mehta", "joshi", "yadav", "jain", "agarwal", "chopra", "kapoor", "malhotra", "mishra", "pandey", "tiwari",
  "rao", "naidu", "pillai", "menon", "banerjee", "chatterjee", "mukherjee", "ghosh", "bose", "sen", "roy", "sinha",
  "chauhan", "thakur", "rathore", "shaikh", "ansari", "qureshi", "fernandes", "dsouza", "pereira", "gill", "sandhu"];

function socNameBlocked(name: string): boolean {
  const k = String(name).toLowerCase().replace(/0/g, "o").replace(/1/g, "i").replace(/3/g, "e").replace(/4/g, "a")
    .replace(/5/g, "s").replace(/7/g, "t").replace(/8/g, "b").replace(/[^a-z]/g, "");
  for (let i = 0; i < NAME_BRANDS.length; i++) {
    if (k.indexOf(NAME_BRANDS[i]) >= 0) {
      return true;
    }
  }
  const kl = k.replace(/i/g, "l");                   // "e1on" could be "elon" too
  for (let i = 0; i < NAME_BRANDS.length; i++) {
    if (kl.indexOf(NAME_BRANDS[i]) >= 0) {
      return true;
    }
  }
  return NAME_FAMOUS.indexOf(k) >= 0 || NAME_FAMOUS.indexOf(kl) >= 0 || !socNameIsClean(k) || !socNameIsClean(kl);
}

function socLooksLikeFullName(name: string): boolean {
  const parts = String(name).split(/[_.]/).filter(function (p) { return p !== ""; });
  const k = String(name).toLowerCase().replace(/[^a-z]/g, "");
  for (let i = 0; i < NAME_SURNAMES.length; i++) {
    const s = NAME_SURNAMES[i];
    // "rahul.sharma", "Rahul_Sharma", "RahulSharma", "rahulsharma": a first name of 3+ letters, then the surname.
    if (k.length >= s.length + 3 && k.substring(k.length - s.length) === s && /^[a-z]+$/.test(k)) {
      if (parts.length === 2 || /[a-z][A-Z]/.test(name) || /^[a-z]+$/.test(String(name).toLowerCase())) {
        return true;
      }
    }
  }
  return parts.length === 2 && /^[A-Z][a-z]{2,}$/.test(parts[0]) && /^[A-Z][a-z]{2,}$/.test(parts[1]);
}

// Who holds a name (by its look-alike key, and by its plain lower-case key for names claimed before DR-005).
function socNameHolder(nk: nkruntime.Nakama, name: string): nkruntime.StorageObject | null {
  return socNameOwner(nk, socNameKey(name)) || socNameOwner(nk, name.toLowerCase());
}

// Three free names close to the wanted one (deterministic for the day, so retries see the same ones).
function socNameSuggestions(nk: nkruntime.Nakama, me: string, name: string, now: number): string[] {
  const base = name.substring(0, 12).replace(/[._]+$/, "");
  const day = Math.floor(now / SOC_DAY_MS);
  const rng = mysRng(mysHash(base.toLowerCase() + "|" + day));
  const tails = ["_x", ".nite", "_kpr", ".07", "_dock"];
  const out: string[] = [];
  for (let i = 0; i < 40 && out.length < 3; i++) {
    const n = i < 30 ? 10 + mysPick(rng, 990) : 0;
    const candidate = (i < 30 ? base + String(n) : base + tails[i % tails.length]).substring(0, NAME_MAX);
    if (out.indexOf(candidate) >= 0 || socUsernameProblem(candidate).reason !== "" || socNameBlocked(candidate)) {
      continue;
    }
    if (socNameFreeFor(socNameHolder(nk, candidate), me, now)) {
      out.push(candidate);
    }
  }
  return out;
}

function socNameStatus(nk: nkruntime.Nakama, me: string, name: string, now: number): { [key: string]: any } {
  const problem = socUsernameProblem(name);
  if (problem.reason === "length" || problem.reason === "characters") {
    return { status: "blocked", reason: problem.reason, message: problem.message };
  }
  if (problem.reason !== "" || socNameBlocked(name)) {
    return { status: "blocked", reason: "not_allowed", message: "That name isn't allowed. Pick another one." };
  }
  if (!socNameFreeFor(socNameHolder(nk, name), me, now)) {
    return { status: "taken", message: "Someone already has that name.", suggestions: socNameSuggestions(nk, me, name, now) };
  }
  if (socLooksLikeFullName(name)) {
    return { status: "warning", message: "This looks like a real full name. A street name keeps you private." };
  }
  return { status: "available" };
}

function rpcNameCheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "name_check_minute", NAME_CHECKS_PER_MINUTE, 60 * 1000, "Too many checks. Wait a little and try again.");
  const name = String(parseJson(payload).name || "").trim();
  const r = socNameStatus(nk, me, name, socNow());
  if (r.status === "blocked" && r.reason === "not_allowed") {
    logger.info("name_check blocked");            // telemetry: blocked names (no text, no ids)
  }
  return JSON.stringify(r);
}

function rpcNameSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const name = String(parseJson(payload).name || "").trim();
  const now = socNow();
  const r = socNameStatus(nk, me, name, now);
  if (r.status === "blocked") {
    throw socError(r.message, 3);
  }
  if (r.status === "taken") {
    return JSON.stringify({ ok: false, status: "taken", suggestions: r.suggestions });
  }
  let out: { [key: string]: any };
  try {
    out = JSON.parse(rpcUsernameSet(ctx, logger, nk, payload));
  } catch (e) {
    if (String((e as any).message || e).indexOf("Someone already has that name.") >= 0 || String(e).indexOf("Someone already") >= 0) {
      logger.info("name_set collision");          // telemetry: name collisions
      return JSON.stringify({ ok: false, status: "taken", suggestions: socNameSuggestions(nk, me, name, now) });
    }
    throw e;
  }
  if (r.status === "warning") {
    out.warning = r.message;
  }
  return JSON.stringify(out);
}
