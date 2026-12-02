// ACC-008 (server side): Play Integrity verdicts checked on the server with a mocked Google API (flag, never ban;
// labels only), nonce rules, not-configured mode, the session list and sign out everywhere.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = { __now: Date.UTC(2026, 11, 1, 10, 0, 0) };
vm.createContext(sandbox);
vm.runInContext("Date.now = function () { return __now; };", sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {}, registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, reports sent by these tests get each player's ticket signed for the match token.
const TICKET_SECRET = "test-game-server-secret";
const SERVER_CTX = { env: { GAME_SERVER_TOKEN: TICKET_SECRET }, node: "t" };
const ticketFor = (uid, token) => uid + "." + require("crypto").createHmac("sha256", TICKET_SECRET)
  .update("ticket|" + uid + "|" + token).digest("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const withTickets = (body) => {
  const token = body.token || "tok-" + body.match_id;
  const t = (id) => ticketFor(String(id), token);
  const players = Array.isArray(body.players) ? body.players.map((p) => {
    if (!p || typeof p !== "object" || p.user_id === undefined) return p;
    const copy = { ...p, ticket: t(p.user_id) };
    delete copy.user_id;
    return copy;
  }) : body.players;
  const events = Array.isArray(body.events) ? body.events.map((e) => ({ ...e, by: t(e.by), for: t(e.for) })) : body.events;
  return { ...body, token, players, events };
};
for (const name of ["match_roster", "match_result"]) {
  const real = rpc[name];
  if (real) rpc[name] = (ctx, lg, nkk, payload) => (ctx.userId ? real(ctx, lg, nkk, payload)
    : real(SERVER_CTX, lg, nkk, JSON.stringify(withTickets(JSON.parse(payload)))));
}
const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
const wallets = {};
const ledger = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version, value: goValue(store[k(x)].value),
  })),
  storageWrite: (objs) => {
    for (const o of objs) {
      const cur = store[k(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => { store[k(o)] = { ...clone(o), version: "v" + (++ver) }; });
  },
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  walletUpdate: (userId, changeset, metadata) => {
    const next = { ...(wallets[userId] || {}) };
    for (const c in changeset) {
      next[c] = (next[c] || 0) + changeset[c];
      if (next[c] < 0) throw new Error("wallet update rejected, negative value");
    }
    wallets[userId] = next;
    (ledger[userId] = ledger[userId] || []).unshift({ changeset: clone(changeset), metadata: clone(metadata) });
    return {};
  },
  accountGetId: (userId) => ({ wallet: JSON.stringify(wallets[userId] || {}) }),
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms).
const _realRead = nk.storageRead;
nk.storageRead = (keys) => {
  const found = _realRead(keys);
  const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
  for (const x of keys) {
    if (x.collection === "account" && x.key === "gate" && !found.some((f) => f.collection === "account" && f.userId === x.userId)) {
      const consent = {};
      for (const d in versions) consent[d] = { version: versions[d], at: 1 };
      found.push({ collection: "account", key: "gate", userId: x.userId, version: "ready", value: { adult: true, consent } });
    }
  }
  return found;
};
const logger = { info: (...a) => logs.push(a.join(" ")), warn: (...a) => logs.push(a.join(" ")), error: (...a) => logs.push(a.join(" ")) };
const u = (i) => "cdcdcdcd-6666-6666-6666-" + String(i).padStart(12, "0");
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const fails = (name, uid, body, re) => assert.throws(() => call(name, uid, body), re);
// Groups of 2+ agree on the board first (SYS-M5); these tests drive the accusation itself (SYS-M6) directly.
const acc = (uid, body) => plain(sandbox.mysAccuse(nk, logger, uid, sandbox.mysLoadForMember(nk, uid, body.case_id),
  sandbox.mysCheckAnswer(sandbox.mysTemplateById(sandbox.mysCaseLoad(nk, body.case_id).templateId), body.answer)));
const accFails = (uid, body, re) => assert.throws(() => acc(uid, body), re);
const server = (name, body) => JSON.parse(rpc[name]({ env: {}, node: "t" }, logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const SYS = "00000000-0000-0000-0000-000000000000";
const plain = (x) => JSON.parse(JSON.stringify(x));
let mid = 0;
const P = (id, team, extra) => Object.assign({ user_id: id, team, placement: team + 1, extracted: true, alive_s: 600 }, extra || {});
const huntMatch = (caseId, players, events) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6,
  duration_s: 960, players, events: events || [], case_id: caseId });
const lastCall = (players) => server("match_result", { match_id: "lc" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players });
const caseOf = (id) => plain(sandbox.mysCaseLoad(nk, id));
const tpl = (c) => plain(sandbox.mysTemplateById(c.templateId));
const wrongAnswer = (c, right) => {   // an answer with exactly `right` slots correct
  const t = tpl(c);
  const out = {};
  t.slots.forEach((s, i) => { out[s.id] = i < right ? c.truth[s.id] : s.candidates.find((x) => x.id !== c.truth[s.id]).id; });
  return out;
};
const coins = (uid) => sandbox.socBalance(nk, uid);
const xp = (uid) => call("progress_get", uid).xp;
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);

// The truth must never appear before a group's case is solved or closed (AC1, SYS-M1 AC5).
const SECRET = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "templateVersion", "answer", "missed"];
const keysOf = (x, out = []) => { if (x && typeof x === "object") for (const [k, v] of Object.entries(x)) { out.push(k); keysOf(v, out); } return out; };
const noSecrets = (label, payload) => keysOf(plain(payload)).forEach((k) => assert.ok(!SECRET.includes(k), label + " leaks " + k));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ENV = { PLAY_INTEGRITY_PACKAGE: "com.afterhours.game", PLAY_INTEGRITY_SA_EMAIL: "svc@example.iam", PLAY_INTEGRITY_SA_KEY: "-----BEGIN PRIVATE KEY-----x" };
const callEnv = (name, uid, body) => JSON.parse(rpc[name]({ env: ENV, node: "t", userId: uid }, logger, nk, JSON.stringify(body || {})));
let verdict = null;
const http = [];
nk.jwtGenerate = (alg, key, claims) => { assert.strictEqual(alg, "RS256"); return "signed-jwt"; };
nk.httpRequest = (url, method, headers, body) => {
  http.push({ url, method, headers, body });
  if (url.includes("oauth2")) return { code: 200, body: JSON.stringify({ access_token: "tok" }) };
  if (verdict === "down") return { code: 503, body: "" };
  return { code: 200, body: JSON.stringify({ tokenPayloadExternal: verdict }) };
};
const disabled = [];
nk.sessionDisable = (uid) => disabled.push(uid);
const good = (nonce) => ({
  requestDetails: { requestPackageName: ENV.PLAY_INTEGRITY_PACKAGE, nonce, timestampMillis: sandbox.__now - 1000 },
  appIntegrity: { appRecognitionVerdict: "PLAY_RECOGNIZED" },
  deviceIntegrity: { deviceRecognitionVerdict: ["MEETS_DEVICE_INTEGRITY"] },
  accountDetails: { appLicensingVerdict: "LICENSED" },
});
const reportsAbout = (uid) => Object.values(store).filter((o) => o.collection === "reports" && o.value.target === uid);

test("not configured yet: nothing is judged or flagged (₹0 until the Play Console exists)", () => {
  const { nonce } = call("integrity_nonce", A);
  assert.deepStrictEqual(call("integrity_verify", A, { token: "t", nonce }), { checked: false, ok: true, labels: [] });
  assert.strictEqual(http.length, 0);
});

test("nonces are one-time, per player and expire", () => {
  const { nonce } = call("integrity_nonce", A);
  fails("integrity_verify", B, { token: "t", nonce }, /Bad request/, "another player's nonce");
  assert.strictEqual(call("integrity_verify", A, { token: "t", nonce }).checked, false, "A's own nonce still works once");
  fails("integrity_verify", A, { token: "t", nonce }, /Bad request/, "one use only");
  const n2 = call("integrity_nonce", A).nonce;
  later(6 * 60 * 1000);
  fails("integrity_verify", A, { token: "t", nonce: n2 }, /Bad request/, "expired");
});

test("AC1: a good verdict passes; the decode goes through Google with a service-account token", () => {
  const { nonce } = callEnv("integrity_nonce", A);
  verdict = good(nonce);
  assert.deepStrictEqual(callEnv("integrity_verify", A, { token: "play-token", nonce }), { checked: true, ok: true, labels: [] });
  assert.ok(http[0].url.includes("oauth2.googleapis.com") && http[1].url.includes("com.afterhours.game:decodeIntegrityToken"));
  assert.strictEqual(http[1].headers.Authorization, "Bearer tok");
  assert.strictEqual(reportsAbout(A).length, 0);
});

test("AC1: a failing verdict is flagged for moderators (once a day), never banned; only labels are kept (AC4)", () => {
  const { nonce } = callEnv("integrity_nonce", B);
  verdict = good(nonce);
  verdict.deviceIntegrity = { deviceRecognitionVerdict: [] };       // a rooted phone
  verdict.appIntegrity = { appRecognitionVerdict: "UNRECOGNIZED_VERSION" };
  const r = callEnv("integrity_verify", B, { token: "t", nonce });
  assert.deepStrictEqual([r.checked, r.ok, r.labels], [true, false, ["app_not_recognized", "device_integrity"]]);
  const reps = reportsAbout(B);
  assert.deepStrictEqual([reps.length, reps[0].value.category, reps[0].value.priority], [1, "integrity", "low"]);
  assert.deepStrictEqual(Object.keys(sandbox.socRead(nk, B, "integrity")).sort(), ["at", "flaggedAt", "labels"], "no device data");
  const n2 = callEnv("integrity_nonce", B).nonce;
  verdict.requestDetails.nonce = n2;
  callEnv("integrity_verify", B, { token: "t", nonce: n2 });
  assert.strictEqual(reportsAbout(B).length, 1, "at most one flag a day");
  assert.strictEqual(call("profile_get", B).username !== undefined, true, "the player still plays (no ban)");
  assert.ok(!Object.keys(store).some((k) => k.startsWith("social/" + B + "/bans")) || !JSON.stringify(sandbox.socRead(nk, B, "bans")).includes("integrity"));
});

test("a replayed or foreign token (wrong nonce or package, stale) fails; Google down → no verdict, no flag", () => {
  const { nonce } = callEnv("integrity_nonce", C);
  verdict = good("someone-elses-nonce");
  verdict.requestDetails.requestPackageName = "com.fake";
  verdict.requestDetails.timestampMillis = sandbox.__now - 60 * 60 * 1000;
  assert.deepStrictEqual(callEnv("integrity_verify", C, { token: "t", nonce }).labels, ["wrong_package", "wrong_nonce", "stale"]);
  const n2 = callEnv("integrity_nonce", D).nonce;
  verdict = "down";
  assert.deepStrictEqual(callEnv("integrity_verify", D, { token: "t", nonce: n2 }), { checked: false, ok: true, labels: [] });
  assert.strictEqual(reportsAbout(D).length, 0);
});

test("AC2: the session list shows each app install with a label and last seen; no hardware ids", () => {
  call("session_seen", E, { install_id: "inst-phone-1", label: "Pixel 7" });
  later(1000);
  call("session_seen", E, { install_id: "inst-tablet-22", label: "Android <b>tablet</b>" });
  call("session_seen", E, { install_id: "inst-phone-1", label: "Pixel 7" });
  const s = call("sessions_list", E, { install_id: "inst-phone-1" }).sessions;
  assert.deepStrictEqual(s.map((x) => [x.label, x.current]), [["Pixel 7", true], ["Android btabletb", false]]);
  fails("session_seen", E, { install_id: "x" }, /Bad request/);
});

test("AC3: sign out everywhere ends every session and refresh token and clears the list (lost phone)", () => {
  assert.deepStrictEqual(call("sign_out_everywhere", E), { ok: true });
  assert.deepStrictEqual(disabled, [E]);
  assert.deepStrictEqual(call("sessions_list", E).sessions, []);
  assert.ok(logs.some((l) => l === "sign out everywhere used") && logs.some((l) => l.startsWith("integrity flagged")));
});

console.log(`account security: ${passed} tests passed`);
