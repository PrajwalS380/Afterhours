// B-34: voice-call signalling: connections at Reveal Level 2, consent, 30 s ring, DND, blocks, hang up, ICE.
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
  storageList: () => ({ objects: [] }),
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
const u = (i) => "cdcdcdcd-9999-9999-9999-" + String(i).padStart(12, "0");
const [ADMIN, A, B, C] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
nk.uuidv4 = () => require("crypto").randomUUID();
nk.storageWrite([
  { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
  { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
]);
[A, B, C].forEach((id, i) => call("username_set", id, { name: "caller" + i }));
const OFFER = "v=0 o=- 1 2 IN IP4 0.0.0.0 s=- (an SDP offer)";
const ANSWER = "v=0 o=- 3 4 IN IP4 0.0.0.0 s=- (an SDP answer)";
const start = (from, to) => call("call_start", from, { to, offer: OFFER });
const get = (uid, id, since) => call("call_get", uid, { call_id: id, since });

test("calls need a connection at Reveal Level 2", () => {
  assert.throws(() => start(A, B), /Reveal Level 2/);
  call("reveal_set", A, { with: B, level: 2 });
  assert.throws(() => start(A, B), /Reveal Level 2/, "both must agree to level 2");
  call("reveal_set", B, { with: A, level: 2 });
  assert.throws(() => start(A, C), /Reveal Level 2/, "not a connection");
});

test("ring, answer, exchange network details, hang up", () => {
  const r = start(A, B);
  assert.ok(r.call_id && r.ring_s === 30);
  assert.ok(r.ice_servers[0].urls[0].indexOf("stun:") === 0, "free STUN only");
  assert.strictEqual(call("notifications_list", B).items[0].type, "call_incoming");
  const forB = get(B, r.call_id);
  assert.strictEqual(forB.state, "ringing");
  assert.strictEqual(forB.offer, OFFER);
  assert.strictEqual(get(A, r.call_id).offer, undefined, "the caller doesn't need its own offer back");
  assert.throws(() => call("call_answer", A, { call_id: r.call_id, answer: ANSWER }), /not found/, "only the person called answers");
  call("call_answer", B, { call_id: r.call_id, answer: ANSWER });
  assert.deepStrictEqual([get(A, r.call_id).state, get(A, r.call_id).answer], ["active", ANSWER]);
  call("call_ice", A, { call_id: r.call_id, candidate: "candidate:1 1 udp 2122 10.0.0.1 5000 typ host" });
  call("call_ice", A, { call_id: r.call_id, candidate: "candidate:2 1 udp 1686 1.2.3.4 5001 typ srflx" });
  const ice = get(B, r.call_id, 0);
  assert.deepStrictEqual([ice.ice.length, ice.next], [2, 2]);
  assert.strictEqual(get(B, r.call_id, 2).ice.length, 0, "only new ones");
  assert.throws(() => start(A, B), /already in a call/);
  call("call_hangup", B, { call_id: r.call_id });
  assert.deepStrictEqual([get(A, r.call_id).state, get(A, r.call_id).ended_reason], ["ended", "ended"]);
  assert.throws(() => call("call_ice", A, { call_id: r.call_id, candidate: "x" }), /has ended/);
});

test("ringing stops after 30 s; declining looks the same as no answer", () => {
  let r = start(A, B);
  later(31 * 1000);
  assert.deepStrictEqual([get(A, r.call_id).state, get(A, r.call_id).ended_reason], ["ended", "no_answer"]);
  assert.throws(() => call("call_answer", B, { call_id: r.call_id, answer: ANSWER }), /has ended/);
  r = start(A, B);
  call("call_decline", B, { call_id: r.call_id });
  assert.strictEqual(get(A, r.call_id).ended_reason, "no_answer");
});

test("do-not-disturb, calls switched off, bans: the same polite refusal", () => {
  call("dnd_set", B, { dnd: true });
  assert.throws(() => start(A, B), /can't take a call right now/);
  call("dnd_set", B, { dnd: false, calls_off_add: A });
  assert.throws(() => start(A, B), /can't take a call right now/);
  call("dnd_set", B, { calls_off_remove: A });
  nk.storageWrite([{ collection: "social", key: "bans", userId: A, value: { items: [{ id: "b", feature: "calls", until: 0 }] } }]);
  assert.throws(() => start(A, B), /account restriction/);
  nk.storageWrite([{ collection: "social", key: "bans", userId: A, value: { items: [] } }]);
});

test("blocking ends a live call at once", () => {
  later(60 * 1000);
  const r = start(A, B);
  call("call_answer", B, { call_id: r.call_id, answer: ANSWER });
  call("block_player", B, { target: A });
  assert.strictEqual(get(A, r.call_id).state, "ended");
  assert.throws(() => start(A, B), /Reveal Level 2/, "and no new calls");
});

test("bad input is refused; only the two people can see a call", () => {
  call("unblock_player", B, { target: A });
  assert.throws(() => call("call_start", A, { to: B, offer: "x" }), /./);
  assert.throws(() => call("call_get", C, { call_id: "00000000-0000-0000-0000-000000000000" }), /Call not found/);
});

console.log("SOCIAL CALLS TESTS done (" + passed + ")");
