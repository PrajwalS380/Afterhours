// Saved outfits (AVA-008, D-1181): three free slots kept on the account.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
const noop = () => {};
const logger = { info: noop, warn: noop, error: noop, debug: noop };
sandbox.InitModule({ env: {}, node: "t" }, logger, {}, new Proxy({}, {
  get: (_t, name) => (name === "registerRpc" ? (id, fn) => { rpc[id] = fn; } : noop) }));

const store = {};
let ver = 0;
const key = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
const nk = {
  storageRead: (keys) => keys.filter((k) => store[key(k)]).map((k) => ({ collection: k.collection, key: k.key, userId: k.userId,
    version: store[key(k)].version, value: JSON.parse(JSON.stringify(store[key(k)].value)) })),
  storageWrite: (objs) => { for (const o of objs) store[key(o)] = { version: String(++ver), value: JSON.parse(JSON.stringify(o.value)) }; return []; },
  storageList: () => ({ objects: [] }),
  accountGetId: (id) => ({ user: { userId: id, username: "u", metadata: {} } }),
  usersGetId: (list) => list.map((id) => ({ userId: id, username: "u", metadata: {} })),
};
const me = { env: {}, node: "t", userId: "aaaaaaaa-0000-0000-0000-000000000001" };
const other = { env: {}, node: "t", userId: "aaaaaaaa-0000-0000-0000-000000000002" };
const call = (ctx, id, body) => JSON.parse(rpc[id](ctx, logger, nk, JSON.stringify(body || {})));
let passed = 0;
const test = (name, fn) => { fn(); passed++; console.log("ok   ", name); };

test("three empty slots to start", () => {
  assert.deepStrictEqual(Object.assign({}, call(me, "outfit_slots_get").slots), { combat: "", date: "", crew: "" });
});
test("save a look in a slot; it stays on the account and only for its owner", () => {
  const r = call(me, "outfit_slot_save", { slot: "date", code: "v1-s2-h3-c1-f0-t4-p2-b1" });
  assert.strictEqual(r.slots.date, "v1-s2-h3-c1-f0-t4-p2-b1");
  assert.strictEqual(call(me, "outfit_slots_get").slots.date, "v1-s2-h3-c1-f0-t4-p2-b1");
  assert.strictEqual(call(other, "outfit_slots_get").slots.date, "", "someone else's slots are their own");
});
test("emptying a slot, and refusing unknown slots or bad codes", () => {
  assert.strictEqual(call(me, "outfit_slot_save", { slot: "date", code: "" }).slots.date, "");
  assert.throws(() => call(me, "outfit_slot_save", { slot: "vip", code: "v1" }), /Unknown outfit slot/);
  assert.throws(() => call(me, "outfit_slot_save", { slot: "crew", code: "<script>" }), /Unknown look/);
});
console.log(`outfits: ${passed} tests passed`);
