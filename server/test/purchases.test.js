// Purchase history (ECO-011, D-1183).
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
const ledger = {};
nk.walletLedgerList = (uid) => ({ items: (ledger[uid] || []).slice().reverse(), cursor: "" });
const add = (uid, sec, change, reason, source, extra) => {
  (ledger[uid] = ledger[uid] || []).push({ createTime: sec, changeset: { after_coins: change }, metadata: Object.assign({ reason: reason, source: source }, extra || {}) });
};
add(me.userId, 100, 50, "daily", "d1");
add(me.userId, 200, -300, "buy", "outfit_rain_jacket_pink");
add(me.userId, 300, -120, "buy", "outfit_night_market_tee");
add(me.userId, 400, 300, "refund", "outfit_rain_jacket_pink");
add(me.userId, 500, 99, "coin_pack", "pack_small", { amount: 8900, currency: "INR" });
add(other.userId, 250, -150, "buy", "hair_undercut_teal");

test("every purchase, newest first; daily coins and match coins are not purchases", () => {
  const p = call(me, "purchases_list").purchases;
  assert.deepStrictEqual(p.map((r) => r.kind), ["coins", "refund", "item", "item"]);
  assert.strictEqual(p[2].item, "Night Market Tee");
  assert.strictEqual(p[2].coins, -120);
});
test("a refunded item is marked (AC4); a coin pack shows the real-money amount (AC2)", () => {
  const p = call(me, "purchases_list").purchases;
  const jacket = p.find((r) => r.kind === "item" && r.item_id === "outfit_rain_jacket_pink");
  assert.strictEqual(jacket.refunded, true);
  assert.strictEqual(p.find((r) => r.item_id === "outfit_night_market_tee").refunded, false);
  assert.strictEqual(p[0].amount, 8900);
  assert.strictEqual(p[0].currency, "INR");
});
test("only your own", () => {
  const p = call(other, "purchases_list").purchases;
  assert.strictEqual(p.length, 1);
  assert.strictEqual(p[0].item_id, "hair_undercut_teal");
});
console.log(`purchases: ${passed} tests passed`);
