// KV-31 (D-1748): the way into a shared night: the fullest island with room, back to the one you left, never one too many.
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
const u = (i) => "abababab-7777-7777-7777-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const ENV = { GAME_SERVER_TOKEN: "s3cret", MATCH_HUMANS: "2" };
const as = (uid) => ({ env: ENV, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, state) => JSON.parse(rpc.server_heartbeat({ env: ENV, node: "t" }, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state || "idle", players: 0, cert: CERT })));

const beat = (id, state, players) => JSON.parse(rpc.server_heartbeat({ env: ENV, node: "t" }, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state, players: players, cert: CERT })));
const srv = { env: ENV, node: "t" };

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

const find = (who) => call("kv_night_find", who);
const port = (id, p, players) => rpc.server_heartbeat(srv, logger, nk, JSON.stringify({ id, host: "dev.example", port: p, state: "night", players, cert: CERT }));

test("no island: say so; an island: a signed ticket, and matches never take it", () => {
  hb("gs-1");
  assert.throws(() => find(A), /full right now/, "a match server is no island");
  port("kv-1", 7779, 0);
  const a = find(A);
  assert.deepStrictEqual([a.mode, a.host, a.port, a.cert], ["night", "dev.example", 7779, CERT]);
  assert.strictEqual(sandbox.matchTicketUser(as(A), nk, a.ticket, a.token), A, "really theirs");
  assert.strictEqual(JSON.parse(port("kv-1", 7779, 1)).token, a.token, "the island learns its token");
  assert.strictEqual(find(B).token, a.token, "people meet people");
  call("find_match", C); call("find_match", D);
  assert.strictEqual(nk.storageRead([{ collection: "game_servers", key: "kv-1", userId: SYS }])[0].value.state, "night", "no match took it");
  call("mm_cancel", C); call("mm_cancel", D);
});

test("twenty on an island, the next one goes to another, and who comes back finds their own", () => {
  later(8000);
  port("kv-1", 7779, 18); port("kv-2", 7780, 3);        // A and B are on their way: 18 + 2
  assert.strictEqual(find(E).port, 7780, "20 with those on the way");
  later(8000);
  port("kv-1", 7779, 12); port("kv-2", 7780, 4);
  later(8000);
  port("kv-1", 7779, 12); port("kv-2", 7780, 4);
  assert.strictEqual(find(E).port, 7780, "back to their own island, though the other is fuller");
  assert.strictEqual(find(C).port, 7779, "somebody new: the fuller one");
  later(8000);
  port("kv-1", 7779, 13); port("kv-2", 7780, 20);
  assert.strictEqual(find(E).port, 7779, "their island is full: another, not a closed door");
});

test("a survival night is another kind of place, and holds fifty", () => {
  later(120000);
  port("kv-1", 7779, 1);
  assert.throws(() => call("kv_night_find", A, { mode: "survive" }), /full right now/, "walking together is none");
  const sv = (players) => rpc.server_heartbeat(srv, logger, nk, JSON.stringify({ id: "kv-9", host: "dev.example", port: 7780, state: "survive", players, cert: CERT }));
  sv(48);
  const a = call("kv_night_find", A, { mode: "survive" });
  assert.deepStrictEqual([a.mode, a.port], ["survive", 7780]);
  assert.strictEqual(find(B).port, 7779, "and the other way round");
  call("kv_night_find", C, { mode: "survive" });
  assert.throws(() => call("kv_night_find", D, { mode: "survive" }), /full right now/, "48 and two on their way");
});

test("a server that died is no island", () => {
  later(120000);
  assert.throws(() => find(A), /full right now/);
});

test("LB-7: an update waits for the night that's played, and lets nobody new in", () => {
  const drain = (on) => JSON.parse(rpc.server_drain(srv, logger, nk, JSON.stringify({ on })));
  const night = (players) => JSON.parse(rpc.server_heartbeat(srv, logger, nk, JSON.stringify({ id: "kv-sv-9", host: "dev.example", port: 7780, state: "survive", players, cert: CERT })));
  later(60000);
  night(0);
  const go = (who) => call("kv_night_find", who, { mode: "survive" });
  assert.strictEqual(go(A).port, 7780);
  assert.strictEqual(night(1).closing, false);
  assert.strictEqual(drain(true).busy, 1, "somebody plays: wait");
  assert.strictEqual(night(1).closing, true, "the night hears of it");
  assert.throws(() => go(B), /being updated/);
  assert.strictEqual(go(A).port, 7780, "who lost the line finds back");
  night(0);
  assert.strictEqual(drain(true).busy, 0, "now it may restart");
  drain(false);
  assert.strictEqual(go(B).port, 7780);
  assert.strictEqual(night(0).closing, false);
});

console.log(`kv night find: ${passed} tests passed`);
