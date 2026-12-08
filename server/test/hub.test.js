// HUB-003 (D-1069): Night Market hub — finding an instance (max 30), blocks for the game server, hub time.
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

test("hub_find turns an idle server into a hub and hands out signed tickets", () => {
  assert.throws(() => call("hub_find", A), /full right now/, "no server: say so");
  hb("gs-1");
  const a = call("hub_find", A);
  assert.deepStrictEqual([a.mode, a.host, a.port], ["hub", "dev.example", 7777]);
  assert.ok(a.ticket.indexOf(A + ".") === 0 && a.token.length >= 16);
  const told = beat("gs-1", "hub", 1);
  assert.deepStrictEqual([told.mode, told.humans], ["hub", 30]);
  assert.strictEqual(call("hub_find", B).token, a.token, "people meet people: the same instance");
  assert.strictEqual(call("find_match", C).queued, true, "a hub never takes a LAST CALL match");
  call("mm_cancel", C);
});

test("at most 30 people in one instance (AC1); then a new instance", () => {
  later(21000);   // the seats handed out earlier are now counted by the server itself
  hb("gs-2");
  beat("gs-1", "hub", 29);
  const first = call("hub_find", C).token;
  assert.strictEqual(first, nk.storageRead([{ collection: "game_servers", key: "gs-1", userId: SYS }])[0].value.token, "29 + 1");
  const next = call("hub_find", D).token;
  assert.notStrictEqual(next, first, "30 reached: another instance");
});

test("hub_blocks tells the game server who must never see each other", () => {
  assert.throws(() => call("hub_blocks", A, { tickets: [] }), /Servers only/);
  call("block_player", B, { target: C });
  const token = call("hub_find", B).token;
  const t = (who) => sandbox.matchTicket(as(who), nk, who, token);
  const fake = C + ".forged";
  const r = JSON.parse(rpc.hub_blocks(srv, logger, nk, JSON.stringify({ token, tickets: [t(A), t(B), t(C), fake] })));
  assert.deepStrictEqual(r.users, [A, B, C, ""], "a forged ticket gets no id");
  assert.deepStrictEqual(r.pairs, [[1, 2]]);
});

test("hub time is counted without ids", () => {
  assert.throws(() => call("hub_report", A, { seconds: 10 }), /Servers only/);
  assert.ok(JSON.parse(rpc.hub_report(srv, logger, nk, JSON.stringify({ seconds: 600 }))).ok);
});

console.log("HUB TESTS done (" + passed + ")");
