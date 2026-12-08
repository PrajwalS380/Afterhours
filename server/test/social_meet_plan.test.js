// B-35: Date Night room: presence, a shared card, server-checked turns, this-or-that revealed together, auto-end.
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
// DATE-011: planning to meet in real life — checklist first, never a location, their mark private until both.
nk.storageWrite([
  { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
  { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
  { collection: "social", key: "verification", userId: B, value: { selfie: true } },
]);
const ALL = ["verified", "video_call", "public_place", "trusted_contact"];

test("a mark needs every checklist tick, every time", () => {
  const s = call("meet_plan_status", A, { with: B });
  assert.deepStrictEqual([s.me, s.both, s.verified.me, s.verified.them], [false, false, false, true], "not verified → the phone warns");
  assert.deepStrictEqual(s.checks, ALL);
  assert.throws(() => call("meet_plan_set", A, { with: B }), /safety checklist first/, "skipped: refused (and shown again)");
  assert.throws(() => call("meet_plan_set", A, { with: B, checks: ALL.slice(1) }), /safety checklist first/);
  assert.strictEqual(call("meet_plan_set", A, { with: B, checks: ALL }).me, true);
});

test("their mark stays private until both; then one Memory Book line", () => {
  assert.strictEqual(call("meet_plan_status", B, { with: A }).both, false);
  assert.strictEqual(call("meet_plan_status", B, { with: A }).me, false, "B can't see that A marked");
  const r = call("meet_plan_set", B, { with: A, checks: ALL, location: "12.97,77.59", place: "Cafe" });
  assert.strictEqual(r.both, true);
  const stored = JSON.stringify(nk.storageRead([{ collection: "meet_plans", key: sandbox.socPairKey(A, B), userId: SYS }]));
  assert.ok(stored.indexOf("12.97") < 0 && stored.indexOf("Cafe") < 0, "never stores a place or location (AC3)");
  const book = call("memory_book", A, { with: B }).entries.filter((e) => e.type === "planning_to_meet");
  assert.strictEqual(book.length, 1);
  call("meet_plan_set", A, { with: B, checks: ALL });
  assert.strictEqual(call("memory_book", A, { with: B }).entries.filter((e) => e.type === "planning_to_meet").length, 1, "once");
});

test("take it back any time; strangers, blocks and removals see nothing", () => {
  assert.deepStrictEqual([call("meet_plan_clear", A, { with: B }).both], [false]);
  assert.throws(() => call("meet_plan_status", C, { with: A }), /Not found/);
  call("meet_plan_set", A, { with: B, checks: ALL });
  call("connection_remove", B, { target: A });
  assert.strictEqual(nk.storageRead([{ collection: "meet_plans", key: sandbox.socPairKey(A, B), userId: SYS }]).length, 0, "goes with the connection");
  assert.throws(() => call("meet_plan_status", A, { with: B }), /Not found/);
});

console.log("SOCIAL MEET PLAN TESTS done (" + passed + ")");
