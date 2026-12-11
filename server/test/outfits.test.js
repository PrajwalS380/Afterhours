// AVA-008 (D-1158): saved outfits — 3 free slots on the account, clothes-only codes, safe names, owner-only storage.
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
const wallets = {};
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
  accountGetId: (id) => ({ wallet: JSON.stringify(wallets[id] || {}) }),
  walletUpdate: (id, changes) => { const w = wallets[id] = wallets[id] || {}; for (const c in changes) { if ((w[c] || 0) + changes[c] < 0) throw new Error("neg"); w[c] = (w[c] || 0) + changes[c]; } },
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
const A = "efefefef-9999-9999-9999-000000000001";
const ENV = {};
const as = (uid) => ({ env: ENV, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const put = (uid, key, value, collection) => nk.storageWrite([{ collection: collection || "social", key, userId: uid, value, permissionRead: 1, permissionWrite: 0 }]);
const get = (uid, key) => (nk.storageRead([{ collection: "social", key, userId: uid }])[0] || { value: {} }).value;
const DAY = 86400000;

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

const B = "efefefef-9999-9999-9999-000000000002";

test("three free slots, empty at first", () => {
  const r = call("outfits_get", A);
  assert.strictEqual(r.slots, 3);
  assert.deepStrictEqual(r.outfits, []);
});

test("save, read back on another phone, and empty a slot", () => {
  const s = call("outfits_set", A, { slot: 1, name: "  Date   night ", code: "o1-3010020100" });
  assert.ok(s.ok);
  assert.deepStrictEqual(s.outfits, [{ slot: 1, name: "Date night", code: "o1-3010020100" }]);
  call("outfits_set", A, { slot: 0, name: "", code: "o1-0000000000" });
  const r = call("outfits_get", A);   // AC4: whatever phone signs in reads the account
  assert.deepStrictEqual(r.outfits.map((o) => o.name), ["Outfit 1", "Date night"]);
  const stored = nk.storageRead([{ collection: "outfits", key: "slots", userId: A }])[0];
  assert.strictEqual(stored.value["1"].code, "o1-3010020100");
  call("outfits_set", A, { slot: 1, code: "" });
  assert.deepStrictEqual(call("outfits_get", A).outfits.map((o) => o.slot), [0]);
  assert.deepStrictEqual(call("outfits_get", B).outfits, [], "someone else's outfits are theirs");
});

test("refuses bad slots and codes", () => {
  for (const bad of [{ slot: 3, code: "o1-0000" }, { slot: -1, code: "o1-0000" }, { slot: 0, code: "<script>" },
      { slot: 0, code: "v2-abcdef" }]) {
    assert.throws(() => call("outfits_set", A, bad));
  }
  assert.throws(() => rpc.outfits_get({ env: ENV, node: "t", userId: "" }, logger, nk, "{}"), /sign in/);
});

test("names are short and safe", () => {
  const r = call("outfits_set", A, { slot: 2, name: "call me 98765 43210 anytime please now", code: "o1-1111111111" });
  const name = r.outfits.find((o) => o.slot === 2).name;
  assert.ok(name.length <= 24);
  assert.ok(!/98765/.test(name), "contact details hidden: " + name);
});

console.log(passed + " passed");
