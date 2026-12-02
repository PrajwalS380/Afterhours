// Account protection: Play Integrity check and sessions (ACC-008, server side). Decision D-166.
//
//   integrity_nonce                       → {nonce, expires}     one-time, 5 minutes, bound to the player
//   integrity_verify {token, nonce}       → {checked, ok, labels: [...]}
//     The app asks Google Play for an integrity token with our nonce and sends it here. The server decodes it with
//     Google's Play Integrity API (server-to-server) and judges the verdict (socIntegrityJudge). A failure is FLAGGED
//     for moderators (a low-priority report, at most one a day per player) and never bans anyone (AC1; edge case
//     "rooted phone of an honest player"). Only the verdict labels are kept, no device data (AC4).
//     Until the owner sets the Google credentials (env PLAY_INTEGRITY_PACKAGE / _SA_EMAIL / _SA_KEY, needs the Play
//     Console, gate near Stage 2), the answer is {checked: false}: nothing is flagged and nothing costs anything.
//   session_seen {install_id, label}      → {ok}       the app calls it at sign-in: one row per app install
//   sessions_list                         → {sessions: [{label, last_seen, current}]}   (AC2)
//   sign_out_everywhere                   → {ok}       ends every session and refresh token (Nakama sessionDisable)
//     and clears the list (AC3; edge case "lost phone": do it from another device).
// install_id is a random id the app makes at install (never a hardware id); label is what the player would
// recognise ("Android phone", "Pixel 7"), at most 32 characters (AC4).

declare namespace nkruntime {
  interface Nakama {
    httpRequest(url: string, method: string, headers?: { [key: string]: string }, body?: string, timeout?: number): { code: number; body: string; headers?: any };
    jwtGenerate(algorithm: string, signingKey: string, claims: { [key: string]: any }): string;
    sessionDisable(userId: string): void;
  }
}

const INTEGRITY_NONCE_MS = 5 * 60 * 1000;
const INTEGRITY_FRESH_MS = 10 * 60 * 1000;
const SESSIONS_MAX = 10;

// Judges a decoded Play Integrity payload (tokenPayloadExternal). Returns the failing labels ([] = fine).
function socIntegrityJudge(p: any, packageName: string, nonce: string, now: number): string[] {
  const out: string[] = [];
  const req = (p && p.requestDetails) || {};
  if (String(req.requestPackageName || "") !== packageName) { out.push("wrong_package"); }
  if (String(req.nonce || "") !== nonce) { out.push("wrong_nonce"); }
  if (!(now - Number(req.timestampMillis || 0) < INTEGRITY_FRESH_MS)) { out.push("stale"); }
  const app = (p && p.appIntegrity) || {};
  if (app.appRecognitionVerdict !== "PLAY_RECOGNIZED") { out.push("app_not_recognized"); }
  const dev = ((p && p.deviceIntegrity) || {}).deviceRecognitionVerdict || [];
  if (!socIsArray(dev) || dev.indexOf("MEETS_DEVICE_INTEGRITY") < 0) { out.push("device_integrity"); }
  const lic = ((p && p.accountDetails) || {}).appLicensingVerdict;
  if (lic !== undefined && lic !== "LICENSED") { out.push("unlicensed"); }
  return out;
}

function rpcIntegrityNonce(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "integrity", 20, 60 * 60 * 1000, "Busy right now. Try again.");
  const nonce = nk.base64UrlEncode(nk.uuidv4() + nk.uuidv4(), false);
  const expires = socNow() + INTEGRITY_NONCE_MS;
  socWrite(nk, me, "integrity_nonce", { nonce: nonce, expires: expires });
  return JSON.stringify({ nonce: nonce, expires: expires });
}

// Google's decode call (server to server). Throws on any network or auth problem.
function socIntegrityDecode(nk: nkruntime.Nakama, env: { [key: string]: string }, token: string): any {
  const now = Math.floor(socNow() / 1000);
  const assertion = nk.jwtGenerate("RS256", String(env.PLAY_INTEGRITY_SA_KEY), {
    iss: String(env.PLAY_INTEGRITY_SA_EMAIL), scope: "https://www.googleapis.com/auth/playintegrity",
    aud: "https://oauth2.googleapis.com/token", iat: now, exp: now + 600 });
  const auth = nk.httpRequest("https://oauth2.googleapis.com/token", "post", { "Content-Type": "application/x-www-form-urlencoded" },
    "grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=" + assertion, 5000);
  if (auth.code !== 200) {
    throw new Error("integrity auth failed");
  }
  const access = JSON.parse(auth.body).access_token;
  const res = nk.httpRequest("https://playintegrity.googleapis.com/v1/" + encodeURIComponent(String(env.PLAY_INTEGRITY_PACKAGE)) + ":decodeIntegrityToken",
    "post", { "Content-Type": "application/json", Authorization: "Bearer " + access }, JSON.stringify({ integrity_token: token }), 5000);
  if (res.code !== 200) {
    throw new Error("integrity decode failed");
  }
  return JSON.parse(res.body).tokenPayloadExternal;
}

function rpcIntegrityVerify(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "integrity", 20, 60 * 60 * 1000, "Busy right now. Try again.");
  const req = parseJson(payload);
  const token = String(req.token || "");
  const nonce = String(req.nonce || "");
  const now = socNow();
  const issued = socRead(nk, me, "integrity_nonce");
  socWrite(nk, me, "integrity_nonce", {});        // one use only
  if (token === "" || token.length > 20000 || nonce === "" || issued.nonce !== nonce || now > Number(issued.expires || 0)) {
    throw socError("Bad request.", 3);
  }
  const env = (ctx.env || {}) as { [key: string]: string };
  if (!env.PLAY_INTEGRITY_PACKAGE || !env.PLAY_INTEGRITY_SA_EMAIL || !env.PLAY_INTEGRITY_SA_KEY) {
    return JSON.stringify({ checked: false, ok: true, labels: [] });   // not set up yet: nothing judged, nothing flagged
  }
  let labels: string[];
  try {
    labels = socIntegrityJudge(socIntegrityDecode(nk, env, token), String(env.PLAY_INTEGRITY_PACKAGE), nonce, now);
  } catch (e) {
    logger.warn("integrity check could not run");   // Google unreachable: no verdict, no flag
    return JSON.stringify({ checked: false, ok: true, labels: [] });
  }
  let flag = false;
  socUpdate(nk, [{ userId: me, key: "integrity", edit: function (v) {
    v.at = now;
    v.labels = labels;                            // the verdict labels only (AC4)
    flag = labels.length > 0 && now - Number(v.flaggedAt || 0) >= SOC_DAY_MS;
    if (flag) {
      v.flaggedAt = now;
    }
  } }]);
  if (flag) {
    const id = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: id, reporter: "system", target: me, category: "integrity", priority: "low", matchId: "",
      note: "Automatic: Play Integrity " + labels.join(", "), source: "integrity", createdAt: now, status: "open",
    } }]);
    logger.info("integrity flagged labels=" + labels.join(","));   // telemetry, no ids
  }
  return JSON.stringify({ checked: true, ok: labels.length === 0, labels: labels });
}

function rpcSessionSeen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const install = String(req.install_id || "");
  const label = String(req.label || "Phone").replace(/[^A-Za-z0-9 ._()\-]/g, "").substring(0, 32) || "Phone";
  if (!/^[A-Za-z0-9_-]{8,64}$/.test(install)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  socUpdate(nk, [{ userId: me, key: "sessions", edit: function (v) {
    const items: any[] = (socIsArray(v.items) ? v.items : []).filter(function (s: any) { return s.install !== install; });
    items.push({ install: install, label: label, last_seen: now });
    v.items = items.slice(-SESSIONS_MAX);
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcSessionsList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const current = String(parseJson(payload).install_id || "");
  const items: any[] = socRead(nk, me, "sessions").items || [];
  return JSON.stringify({ sessions: items.slice().reverse().map(function (s: any) {
    return { label: s.label, last_seen: s.last_seen, current: s.install === current };
  }) });
}

function rpcSignOutEverywhere(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "sign_out_everywhere", 5, 60 * 60 * 1000, "Busy right now. Try again.");
  nk.sessionDisable(me);                          // every session and refresh token of this account ends (AC3)
  socWrite(nk, me, "sessions", { items: [] });
  logger.info("sign out everywhere used");        // telemetry, no ids
  return JSON.stringify({ ok: true });
}
