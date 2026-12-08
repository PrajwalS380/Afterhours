// DR-051 Last Run (D-1086): caches at 3:00 for everyone, tonight-only keys, 2 per crew, the key contract, courier pay.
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).map((key) => ({ value: clone(store[key].value), version: store[key].version })) }),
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
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const MIN = 60 * 1000, HOUR = 60 * MIN, DAY = 24 * HOUR;
// Start on a day boundary: 20:00 IST = 14:30 UTC.
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
const W = () => plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
const state = () => call("night_state", A, { world_id: "kalapur" });



const srv = (name, body) => call(name, "", body);   // the game server (no user)
call("character_create", A, { world_id: "kalapur" });
const board = () => call("night_contracts", A, { world_id: "kalapur" });
const money = () => plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: A }])[0].value).money || 0;
const gear = () => plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: A }])[0].value).gear || [];
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, state) => JSON.parse(rpc.server_heartbeat(SERVER_CTX, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state || "idle", players: 0, cert: CERT })));
const report = (token, who, ok) => server("match_result", { match_id: "ct-" + token.substring(0, 8), token, mode: "contract",
  duration_s: 120, players: [{ user_id: who, team: 0, alive_s: 120 }], contract: { kind: "delivery", ok, seconds: 120 } });
const night = () => state().night;
const setChar = (uid, extra) => nk.storageWrite([{ collection: "world_chars", key: "kalapur", userId: uid,
  value: { ...plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: uid }])[0].value), ...extra } }]);
const lr = (uid) => call("night_lastrun", uid || A, { world_id: "kalapur" });
const lrReport = (token, who, stopped) => server("match_result", { match_id: "lr-" + token.substring(0, 8), token, mode: "last_run",
  duration_s: 200, players: [{ user_id: who, team: 0, alive_s: 200 }], last_run: { courier_stopped: stopped } });

test("before 3:00 there are no caches and no Last Run to play", () => {
  later(30 * MIN);
  const s = lr();
  assert.strictEqual(s.active, false);
  assert.deepStrictEqual(s.caches, []);
  assert.ok(s.siren_at > s.from_at && s.from_at > s.now);
  fails("night_lastrun_play", A, { world_id: "kalapur" }, /starts at 3:00/);
  assert.ok(!board().contracts.some((c) => c.key), "no key contract yet");
});

let token = "";
test("AC5: at 3:00 the caches appear for everyone at once; a late arrival gets a key contract", () => {
  const s0 = lr();
  later(s0.from_at - s0.now + 1000);
  const a = lr(), b = lr(B);
  assert.strictEqual(a.active, true);
  assert.ok(a.caches.length >= 6 && a.caches.length <= 10, "6–10 caches");
  assert.deepStrictEqual(a.caches, b.caches, "the same for everyone");
  assert.ok(a.caches.every((c) => !c.taken));
  assert.deepStrictEqual([a.key.have, a.crew.opened, a.crew.max], [false, 0, 2]);
  const k = board().contracts.find((c) => c.key);
  assert.ok(k && k.pay === 0 && k.minutes === 5, "a quick key contract");
  const s = call("night_contract_start", A, { world_id: "kalapur", contract_id: k.id });
  assert.strictEqual(srv("night_contract_result", { world_id: "kalapur", user: A, token: s.token, ok: true }).key, true);
  assert.strictEqual(lr().key.have, true, "tonight's key");
  assert.ok(!board().contracts.some((c) => c.key), "no second key contract");
});

test("play books a game server in last_run mode; the server learns the caches and the key", () => {
  assert.strictEqual(call("night_lastrun_play", A, { world_id: "kalapur" }).queued, true);
  hb("gs-1");
  const m = call("night_lastrun_play", A, { world_id: "kalapur" }).match;
  assert.strictEqual(m.mode, "last_run");
  token = m.token;
  assert.strictEqual(call("night_lastrun_play", A, { world_id: "kalapur" }).match.token, token, "same server again");
  assert.strictEqual(hb("gs-1").mode, "last_run");
  fails("night_lastrun_server", A, { token }, /Servers only/);
  const sv = srv("night_lastrun_server", { token });
  assert.strictEqual(sv.key, true);
  assert.strictEqual(sv.caches.length, lr().caches.length);
  assert.ok(sv.caches.every((c) => c.pay >= 900 && c.pay <= 2100), "600–1400 × 1.5 in the Last Run");
  assert.ok(sv.siren_in_ms > 0 && sv.siren_in_ms < 5 * MIN);
});

test("AC6: a cache needs tonight's key; first come; at most 2 per crew; pay goes to the player", () => {
  const caches = srv("night_lastrun_server", { token }).caches;
  const m0 = money();
  const r = srv("night_cache_claim", { token, cache_id: caches[0].id });
  assert.strictEqual(r.paid, caches[0].pay);
  assert.strictEqual(money(), m0 + r.paid);
  assert.ok(!gear().includes("cache_key"), "the key is used up");
  assert.throws(() => srv("night_cache_claim", { token, cache_id: caches[1].id }), /tonight's cache key/);
  setChar(A, { gear: ["cache_key"], key_night: night() - 1 });
  assert.throws(() => srv("night_cache_claim", { token, cache_id: caches[1].id }), /tonight's cache key/, "last night's key doesn't open");
  setChar(A, { gear: ["cache_key"], key_night: night() });
  assert.throws(() => srv("night_cache_claim", { token, cache_id: caches[0].id }), /got there first/);
  assert.ok(srv("night_cache_claim", { token, cache_id: caches[1].id }).ok);
  setChar(A, { gear: ["cache_key"], key_night: night() });
  assert.throws(() => srv("night_cache_claim", { token, cache_id: caches[2].id }), /2 caches tonight/);
  const s = lr();
  assert.deepStrictEqual([s.crew.opened, s.caches.filter((c) => c.taken).length], [2, 2], "the map shows 2/2 taken");
  assert.strictEqual(srv("night_lastrun_server", { token }).caches.length, caches.length - 2, "taken caches aren't placed");
});

test("AC7: stopping the courier pays once per night, only for the booked player", () => {
  const m0 = money();
  lrReport(token, A, true);
  assert.strictEqual(money(), m0 + 1200);
  assert.strictEqual(lr().courier.stopped, true);
  assert.throws(() => srv("night_lastrun_server", { token }), /No such run/, "the booking ends with the report");
  hb("gs-1", "ended"); later(31000); hb("gs-1");
  const m = call("night_lastrun_play", A, { world_id: "kalapur" }).match;
  assert.ok(m.token !== token);
  lrReport(m.token, A, true);
  assert.strictEqual(money(), m0 + 1200, "once per night");
});

test("after the siren the Last Run is over", () => {
  const s = lr();
  later(s.siren_at - s.now + 1000);
  assert.strictEqual(lr().active, false);
  fails("night_lastrun_play", A, { world_id: "kalapur" }, /siren/);
});

console.log(passed + " passed");
