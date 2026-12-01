// B-24: do-not-disturb and quiet hours: notifications stored but silent, date invites refused, per-contact call off.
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
const H = 60 * 60 * 1000;
const dnd = (uid, body) => call("dnd_set", uid, body);
const notes = (uid) => call("notifications_list", uid).items;
[A, B, C].forEach((id, i) => call("username_set", id, { name: "dnd" + i }));
// A and B are connected, with Chemistry and beta Trust numbers, so A may invite B to a date.
nk.storageWrite([
  { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
  { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
  { collection: "social", key: "chemistry", userId: A, value: { pairs: { [B]: { pts: 500, at: sandbox.__now, matches: 5, extractions: 3, since: 1 } } } },
  { collection: "social", key: "chemistry", userId: B, value: { pairs: { [A]: { pts: 500, at: sandbox.__now, matches: 5, extractions: 3, since: 1 } } } },
  { collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values: { trust_levels: { 1: { days: 0, matches: 0, vouchers: 0 }, 2: { days: 0, matches: 0, vouchers: 0 } } } } },
]);
const invite = () => call("date_invite", A, { to: B, spot: "rooftop" });

test("off by default; settings are checked", () => {
  assert.deepStrictEqual(call("dnd_get", B), { dnd: false, until: 0, quiet: null, tz_offset_min: 330, calls_off: [], active: false });
  assert.throws(() => dnd(B, { quiet: { start: "25:00", end: "08:00" } }), /time like 22:00/);
  assert.throws(() => dnd(B, { quiet: { start: "08:00", end: "08:00" } }), /differ/);
  assert.throws(() => dnd(B, { until: sandbox.__now - 1 }), /next 30 days/);
  assert.throws(() => dnd(B, { tz_offset_min: 2000 }), /time zone/);
});

test("while do-not-disturb is on, notifications are kept but silent, and date invites are refused politely", () => {
  dnd(B, { dnd: true });
  assert.strictEqual(call("dnd_get", B).active, true);
  sandbox.socNotify(nk, B, "report_outcome", "", { outcome: "action_taken" });
  const n = notes(B);
  assert.strictEqual(n[0].silent, true);
  assert.throws(() => invite(), /not taking invites right now/);
  dnd(B, { dnd: false });
  sandbox.socNotify(nk, B, "report_outcome", "", { outcome: "no_action" });
  assert.strictEqual(notes(B)[0].silent, false);
  assert.strictEqual(invite().ok, true, "invites work again");
});

test("do-not-disturb for a while ends on its own", () => {
  dnd(B, { dnd: true, until: sandbox.__now + 2 * H });
  assert.strictEqual(sandbox.socDndActive(nk, B), true);
  later(2 * H);
  assert.strictEqual(sandbox.socDndActive(nk, B), false);
  assert.strictEqual(call("dnd_get", B).dnd, true, "the switch stays; the time ran out");
  dnd(B, { dnd: false, until: 0 });
});

test("quiet hours in the player's own time zone, across midnight", () => {
  // __now is 10:00 UTC = 15:30 in India.
  sandbox.__now = Date.UTC(2026, 11, 3, 10, 0, 0);
  dnd(B, { quiet: { start: "22:00", end: "08:00" } });
  assert.strictEqual(call("dnd_get", B).active, false, "15:30 IST");
  sandbox.__now = Date.UTC(2026, 11, 3, 17, 0, 0);   // 22:30 IST
  assert.strictEqual(sandbox.socDndActive(nk, B), true);
  sandbox.__now = Date.UTC(2026, 11, 4, 1, 0, 0);    // 06:30 IST
  assert.strictEqual(sandbox.socDndActive(nk, B), true);
  sandbox.__now = Date.UTC(2026, 11, 4, 3, 0, 0);    // 08:30 IST
  assert.strictEqual(sandbox.socDndActive(nk, B), false);
  dnd(B, { tz_offset_min: 0 });                       // 03:00 in London
  assert.strictEqual(sandbox.socDndActive(nk, B), true);
  assert.deepStrictEqual(call("dnd_get", B).quiet, { start: "22:00", end: "08:00" });
  dnd(B, { quiet: null, tz_offset_min: 330 });
});

test("calls: off during do-not-disturb, per-contact off, never across a block", () => {
  assert.strictEqual(sandbox.socCallAllowed(nk, A, B), true);
  dnd(B, { calls_off_add: A });
  assert.strictEqual(sandbox.socCallAllowed(nk, A, B), false);
  assert.strictEqual(sandbox.socCallAllowed(nk, C, B), true);
  dnd(B, { calls_off_remove: A });
  assert.strictEqual(sandbox.socCallAllowed(nk, A, B), true);
  dnd(B, { dnd: true });
  assert.strictEqual(sandbox.socCallAllowed(nk, A, B), false);
  dnd(B, { dnd: false });
  call("block_player", B, { target: C });
  assert.strictEqual(sandbox.socCallAllowed(nk, C, B), false);
  assert.throws(() => dnd(B, { calls_off_add: "not-an-id" }), /Unknown player/);
});

test("nobody else can read your settings", () => {
  assert.strictEqual(call("dnd_get", A).calls_off.length, 0, "A's own, not B's");
  assert.ok(Object.keys(store).filter((k) => k.indexOf("/dnd") > 0).every((k) => store[k].permissionRead === 0));
});

console.log("SOCIAL DND TESTS done (" + passed + ")");
