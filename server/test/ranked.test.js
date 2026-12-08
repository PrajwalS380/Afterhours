// MM-011 (D-1076): ranked queue — level gate, no bots, party gap rule, ranked-only RP, stricter leaver cool-down.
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

const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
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
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms) unless a test stores a different gate.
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
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "cdcdcdcd-8888-8888-8888-" + String(i).padStart(12, "0");
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(u);
const ENV = { GAME_SERVER_TOKEN: "s3cret", MATCH_HUMANS: "2", RANKED_HUMANS: "4", MM_SOLO_WAIT_S: "20" };
const as = (uid) => ({ env: ENV, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, state) => JSON.parse(rpc.server_heartbeat({ env: ENV, node: "t" }, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state || "idle", players: 0, cert: CERT })));
const put = (uid, key, value, collection) => nk.storageWrite([{ collection: collection || "social", key, userId: uid, value, permissionRead: 1, permissionWrite: 0 }]);
const get = (uid, key) => (nk.storageRead([{ collection: "social", key, userId: uid }])[0] || { value: {} }).value;

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("ranked needs level 10 (AC1)", () => {
  assert.throws(() => call("find_match", A, { mode: "ranked" }), /Ranked opens at level 10/);
  for (const p of [A, B, C, D, E, F]) put(p, "progress", { xp: 1000000, matches: 50 });
  const r = call("find_match", A, { mode: "ranked" });
  assert.strictEqual(r.queued, true);
});

test("no bot partner in ranked, however long the wait; the wait is told honestly (AC3)", () => {
  hb("gs-1");
  for (let i = 0; i < 9; i++) { later(10000); hb("gs-1"); call("find_match", A, { mode: "ranked" }); }
  const r = call("find_match", A, { mode: "ranked" });
  assert.ok(r.queued && r.ranked && /no bots/.test(r.message), "still waiting after 90 s: " + JSON.stringify(r));
  const n = call("find_match", C, { mode: "last_call" });   // the normal queue is separate
  assert.ok(n.queued);
  let cr = {};
  for (let i = 0; i < 2; i++) { later(10500); hb("gs-1"); call("find_match", A, { mode: "ranked" }); cr = call("find_match", C, { mode: "last_call" }); }
  assert.ok(cr.host, "normal queue: a bot partner after 20 s " + JSON.stringify(cr) + JSON.stringify(logs.slice(-3)));
});

test("two solos make a duo on a ranked server: no bots, 4 humans, reply mode last_call", () => {
  hb("gs-2");
  call("find_match", A, { mode: "ranked" });
  const b = call("find_match", B, { mode: "ranked" });
  const a = call("find_match", A, { mode: "ranked" });
  assert.ok(a.host && b.host && a.token === b.token && a.duo !== "" && a.duo === b.duo, "A and B together");
  assert.deepStrictEqual([a.mode, a.ranked], ["last_call", true]);
  const told = hb("gs-2");
  assert.deepStrictEqual([told.bots, told.humans, told.mode], [false, 4, "last_call"], "no bot teams, waits for 4 players");
  assert.ok(sandbox.mmRankedMatch(nk, a.token));
  assert.ok(!sandbox.mmRankedMatch(nk, "abcdefgh1234"));
});

test("a party's ranks must be close (max gap rule)", () => {
  put(SYS, "pr1", { id: "pr1", leader: D, members: [D, E], ready: { [D]: true, [E]: true }, at: sandbox.__now }, "parties");
  put(D, "party", { id: "pr1" });
  put(E, "party", { id: "pr1" });
  const season = sandbox.socSeasonId(nk);
  put(D, "rank", { season, rp: 2000, matches: 30 });
  put(E, "rank", { season, rp: 300, matches: 5 });
  assert.throws(() => call("find_match", D, { mode: "ranked" }), /too far apart/);
  put(E, "rank", { season, rp: 1500, matches: 20 });
  const d = call("find_match", D, { mode: "ranked" });
  assert.ok(d.host && d.ranked, "close enough: the party joins the gathering ranked match");
  put(E, "progress", { xp: 0 });
  assert.throws(() => call("find_match", D, { mode: "ranked" }), /partner needs level 10/);
  put(E, "progress", { xp: 1000000 });
  call("mm_cancel", D);
});

function report(token, matchId, left) {
  const tickets = {};
  for (const who of [A, B]) tickets[who] = sandbox.matchTicket(as(who), nk, who, token);
  return JSON.parse(rpc.match_result({ env: ENV, node: "t" }, logger, nk, JSON.stringify({
    match_id: matchId, token, mode: "last_call", teams: 2, duration_s: 900,
    players: [{ ticket: tickets[A], team: 0, placement: 2, alive_s: 300, left: left },
      { ticket: tickets[B], team: 1, placement: 1, extracted: true, eliminations: 2, cash: 3000, alive_s: 900 }] })));
}

test("leaving a ranked match: a cool-down even for a first strike, 3x the normal ladder (AC4)", () => {
  const token = hb("gs-2").token;
  assert.ok(report(token, "rk-m1", true).ok);
  const block = sandbox.socMatchmakingBlock(nk, A);
  assert.ok(block.blocked && block.reason === "leaver", "first ranked strike already blocks");
  assert.ok(block.until - sandbox.__now >= 10 * 60 * 1000 - 1000, "at least 10 minutes " + JSON.stringify(block));
  assert.strictEqual(get(A, "progress").history.slice(-1)[0].ranked, true, "marked as ranked in the history");
  assert.ok(get(B, "rank").rp > 0, "ranked matches give rank points");
  // a normal match's first strike is only a warning (unchanged)
  put(C, "leaver", { strikes: [{ at: sandbox.__now, match_id: "x", kind: "left" }] });
  assert.strictEqual(sandbox.socMatchmakingBlock(nk, C).blocked, false);
});

test("rank.ranked_only: normal matches stop changing rank points (AC2 seasons unchanged)", () => {
  const rpBefore = get(B, "rank").rp;
  put(SYS, "config", { values: { rank: { ranked_only: true } } }, "liveops");
  sandbox.socConfigCacheClear && sandbox.socConfigCacheClear();
  hb("gs-3");
  const normalToken = "normaltoken12345";
  assert.ok(report(normalToken, "nm-1", false).ok);
  assert.strictEqual(get(B, "rank").rp, rpBefore, "a normal match: no RP with ranked_only");
  assert.strictEqual(sandbox.socRankDelta({}, { placement: 1, extracted: true, eliminations: 0 }, 2), 40);
});

console.log("RANKED TESTS done (" + passed + ")");
