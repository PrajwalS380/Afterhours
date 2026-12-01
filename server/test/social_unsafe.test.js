// B-36: "I feel unsafe": end, block and urgent report in one step, plus help info from remote config.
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
const DATE = "11111111-2222-3333-4444-555555555555";
nk.storageWrite([
  { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
  { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
  { collection: "dates", key: DATE, userId: SYS, value: { id: DATE, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } },
  { collection: "social", key: "dates", userId: A, value: { ids: [DATE] } },
  { collection: "social", key: "dates", userId: B, value: { ids: [DATE] } },
]);
const reports = () => Object.keys(store).filter((k) => k.indexOf("reports/") === 0).map((k) => clone(store[k].value));

test("help info: Indian helplines by default", () => {
  const h = call("help_info", A).help;
  assert.deepStrictEqual(h.map((x) => x.number), ["112", "181", "1930"]);
  assert.strictEqual(h[2].web, "https://cybercrime.gov.in");
});

test("without a person it only returns help info", () => {
  const r = call("i_feel_unsafe", A, {});
  assert.deepStrictEqual([r.ok, r.ended, r.blocked, r.reported], [true, false, false, false]);
  assert.strictEqual(r.help.length, 3);
});

test("one tap: the date ends, they're blocked, an urgent report is filed, help is shown", () => {
  const r = call("i_feel_unsafe", A, { with: B, context: "date", note: "pressuring me" });
  assert.deepStrictEqual([r.ended, r.blocked, r.reported], [true, true, true]);
  assert.strictEqual(store["dates/" + SYS + "/" + DATE], undefined, "the date is gone");
  assert.strictEqual(sandbox.isBlocked(nk, A, B), true);
  assert.strictEqual(sandbox.socAreConnected(nk, A, B), false);
  const rep = reports();
  assert.strictEqual(rep.length, 1);
  assert.deepStrictEqual([rep[0].category, rep[0].priority, rep[0].target], ["unsafe", "urgent", B]);
  assert.ok(rep[0].note.indexOf("from date") >= 0);
});

test("a second tap doesn't file a second report; the other person is never told", () => {
  call("i_feel_unsafe", A, { with: B, context: "chat" });
  assert.strictEqual(reports().length, 1);
  assert.ok(!call("notifications_list", B).items.some((n) => /report|block/.test(n.type)));
});

test("it always works, even with a restriction or before the account gate", () => {
  nk.storageWrite([{ collection: "social", key: "bans", userId: C, value: { items: [{ id: "b", feature: "all", until: 0 }] } }]);
  nk.storageWrite([{ collection: "account", key: "gate", userId: C, value: { adult: false } }]);
  assert.strictEqual(call("i_feel_unsafe", C, { with: B, context: "card" }).reported, true);
});

test("helplines come from remote config, checked", () => {
  nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values: {
    help_lines: [{ name: "Test line", number: "1800-000", web: "javascript:alert(1)" }, { name: "x", number: "1" }] } } }]);
  assert.deepStrictEqual(call("help_info", A).help, [{ name: "Test line", number: "1800000" }], "bad links and numbers are dropped");
});

console.log("SOCIAL UNSAFE TESTS done (" + passed + ")");
