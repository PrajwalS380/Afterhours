// The wreck of the month on the server (S-37, chapter 69): paid once, nothing twice, never more than ten, no peeking.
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

const SYS = "00000000-0000-0000-0000-000000000000";
let store, wallets, ledger, ver = 0, busy = 0, dice = 1;
const key = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
const copy = (x) => JSON.parse(JSON.stringify(x));
const check = (objs) => {
  if (busy > 0) { busy--; throw new Error("version check failed"); }
  for (const o of objs) {
    const old = store[key(o)];
    if (o.version === "*" ? old : o.version && (!old || old.version !== o.version)) throw new Error("version check failed");
  }
};
const put = (objs) => { for (const o of objs) store[key(o)] = { version: String(++ver), value: copy(o.value) }; };
const nk = {
  storageRead: (keys) => keys.filter((k) => store[key(k)]).map((k) => ({ collection: k.collection, key: k.key, userId: k.userId, version: store[key(k)].version, value: copy(store[key(k)].value) })),
  storageWrite: (objs) => { check(objs); put(objs); return []; },
  storageList: () => ({ objects: [] }),
  accountGetId: (id) => ({ user: { userId: id, username: "u", metadata: {} }, wallet: copy(wallets[id] || {}) }),
  usersGetId: (list) => list.map((id) => ({ userId: id, username: "u", metadata: {} })),
  uuidv4: () => { dice = (dice * 48271) % 2147483647; return ("0000000" + dice.toString(16)).slice(-8) + "-0000-4000-8000-000000000000"; },
  walletUpdate: (id, ch, meta) => { pay(id, ch); ledger.push([id, ch, meta]); return { updated: copy(wallets[id]) }; },
  // as in Nakama 3.42: five of them, all or nothing
  multiUpdate: (accounts, writes, deletes, purses, book) => {
    assert.ok(accounts === null && deletes === null && Array.isArray(purses) && book === true);
    check(writes);
    for (const p of purses) pay(p.userId, p.changeset, p.metadata);
    put(writes);
    for (const p of purses) ledger.push([p.userId, p.changeset, p.metadata]);
    return {};
  },
};
const pay = (id, ch) => {
  const w = wallets[id] || (wallets[id] = {});
  for (const k of Object.keys(ch)) { if ((w[k] || 0) + ch[k] < 0) throw new Error("negative"); }
  for (const k of Object.keys(ch)) w[k] = (w[k] || 0) + ch[k];
};
sandbox.accountReady = (_nk, id) => id !== "young";
const DEC = Date.UTC(2026, 11, 26, 12);
let now = DEC;
sandbox.socNow = () => now;
const me = { env: {}, node: "t", userId: "aaaaaaaa-0000-0000-0000-000000000001" };
const call = (id, body, ctx) => JSON.parse(rpc[id](ctx || me, logger, nk, JSON.stringify(body || {})));
const start = (mode, mohar) => {
  store = {}; wallets = { [me.userId]: { mohar: mohar, after_coins: 9000 } }; ledger = []; now = DEC; busy = 0;
  if (mode) store["liveops/" + SYS + "/config"] = { version: "1", value: { version: 1, values: { kv_wreck: { mode: mode } }, flags: {}, history: [] } };
};
let passed = 0;
const test = (name, fn) => { fn(); passed++; console.log("ok   ", name); };

const game = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "..", "game", "kv", "purse", "wrecks.json"), "utf8"));

test("the same ships as in the game", () => {
  assert.deepStrictEqual(copy(vm.runInContext("KV_WRECKS", sandbox)), game.wrecks);
  assert.strictEqual(vm.runInContext("KV_WRECK_PRICE", sandbox), game.price);
  assert.strictEqual(vm.runInContext("KV_WRECK_FIRST", sandbox), game.first[0] * 12 + game.first[1] - 1);
});

test("off until somebody says so", () => {
  for (const mode of [null, "off", "yes please"]) {
    start(mode, 2000);
    assert.deepStrictEqual(call("kv_wreck_get"), { mode: "off" });
    assert.throws(() => call("kv_wreck_all", { order: "order-0001" }), /No ship/);
    assert.strictEqual(wallets[me.userId].mohar, 2000);
  }
});

test("ten hatches, ten things, 1,490 and not one more", () => {
  start("drawn", 1600);
  const first = call("kv_wreck_get");
  assert.strictEqual(first.id, "rainkeeper");
  assert.strictEqual(first.days_left, 6);
  assert.strictEqual(first.order, undefined);
  assert.ok(!JSON.stringify(first).includes("holds"), "nobody is told what lies behind a closed hatch");
  assert.deepStrictEqual(first.open, {});
  const got = [];
  for (let i = 0; i < 10; i++) got.push(call("kv_wreck_open", { order: "order-000" + i, hatch: i }).got[0]);
  assert.deepStrictEqual(got.slice().sort(), first.things.slice().sort());
  assert.strictEqual(wallets[me.userId].mohar, 110);
  assert.strictEqual(wallets[me.userId].after_coins, 9000, "other coins are not touched");
  assert.throws(() => call("kv_wreck_open", { order: "order-more", hatch: 2 }), /open already/);
  assert.strictEqual(ledger.length, 10);
});

test("an order that comes twice is paid once", () => {
  start("drawn", 1000);
  const a = call("kv_wreck_open", { order: "order-same", hatch: 4 });
  const b = call("kv_wreck_open", { order: "order-same", hatch: 7 });
  assert.deepStrictEqual(b.got, a.got);
  assert.strictEqual(b.again, true);
  assert.strictEqual(wallets[me.userId].mohar, 851);
});

test("two phones at the same moment", () => {
  start("drawn", 1000);
  busy = 2;
  assert.strictEqual(call("kv_wreck_open", { order: "order-busy", hatch: 1 }).got.length, 1);
  assert.strictEqual(wallets[me.userId].mohar, 851, "tried again, paid once");
  busy = 9;
  assert.throws(() => call("kv_wreck_open", { order: "order-busy2", hatch: 2 }), /Busy/);
  assert.strictEqual(wallets[me.userId].mohar, 851);
});

test("all at once, without what you have", () => {
  start("drawn", 1490);
  const one = call("kv_wreck_open", { order: "order-one0", hatch: 0 }).got[0];
  const r = call("kv_wreck_all", { order: "order-all0" });
  assert.strictEqual(r.got.length, 9);
  assert.ok(r.got.indexOf(one) < 0);
  assert.strictEqual(r.mohar, 0);
  assert.strictEqual(r.spent, 1490);
});

test("too little, too much, nonsense, too young, owing", () => {
  start("drawn", 148);
  assert.throws(() => call("kv_wreck_open", { order: "order-poor", hatch: 0 }), /Not enough/);
  for (const h of [-1, 10, 1.5, "x", null, undefined, {}]) {
    assert.throws(() => call("kv_wreck_open", { order: "order-odd0", hatch: h }), /no such hatch/);
  }
  assert.throws(() => call("kv_wreck_open", { order: "x", hatch: 0 }), /couldn't be read/);
  assert.throws(() => call("kv_wreck_open", { order: "order-young", hatch: 0 }, { env: {}, node: "t", userId: "young" }));
  start("drawn", 9000);
  store["social/" + me.userId + "/kv_wreck"] = { version: "1", value: { spent: { month: 0, much: 1900 } } };
  assert.throws(() => call("kv_wreck_open", { order: "order-much", hatch: 0 }), /limit/);
  start("drawn", 9000);
  store["social/" + me.userId + "/coin_debt"] = { version: "1", value: { owed_mohar: 5 } };
  assert.throws(() => call("kv_wreck_open", { order: "order-owes", hatch: 0 }), /refunded/);
});

test("in order there is no chance", () => {
  start("ordered", 1490);
  const r = call("kv_wreck_get");
  assert.deepStrictEqual(r.order, r.things);
  assert.strictEqual(r.order[9], "kestrel/cloudburst");
  assert.throws(() => call("kv_wreck_open", { order: "order-skip", hatch: 5 }), /order/);
  for (let i = 0; i < 10; i++) assert.deepStrictEqual(call("kv_wreck_open", { order: "order-nr" + i + "0", hatch: i }).got, [r.order[i]]);
});

test("another month, another ship, a new limit; what is yours stays", () => {
  start("drawn", 3000);
  call("kv_wreck_all", { order: "order-dec0" });
  now = Date.UTC(2027, 0, 1);
  const jan = call("kv_wreck_get");
  assert.strictEqual(jan.id, "tin_circus");
  assert.strictEqual(jan.days_left, 31);
  assert.strictEqual(jan.spent, 0);
  assert.strictEqual(jan.owned.length, 10);
  assert.strictEqual(call("kv_wreck_all", { order: "order-jan0" }).owned.length, 20);
  for (let i = 1; i < game.wrecks.length; i++) {
    now = Date.UTC(2026, 11 + i, 3);
    assert.strictEqual(call("kv_wreck_get").id, game.wrecks[i].id, "each ship has her month");
  }
  now = Date.UTC(2026, 11 + game.wrecks.length, 3);
  const back = call("kv_wreck_get");
  assert.strictEqual(back.id, "rainkeeper");
  assert.strictEqual(Object.keys(back.open).length, 10, "she comes back, and is empty for you");
});

test("every hatch is the same try", () => {
  const at = new Array(10).fill(0);
  for (let i = 0; i < 3000; i++) {
    start("drawn", 0);
    call("kv_wreck_get");
    at[store["social/" + me.userId + "/kv_wreck"].value.holds.rainkeeper.indexOf("kestrel/cloudburst")]++;
  }
  assert.ok(at.every((n) => n > 230 && n < 370), at.join(" "));
});

test("a pack of Mohar, and its refund", () => {
  start("drawn", 0);
  store["liveops/" + SYS + "/config"].value.values.coin_packs = [{ product_id: "mohar_249", coins: 260, coin: "mohar" }, { product_id: "coins_100", coins: 100, coin: "gold!" }];
  assert.deepStrictEqual(call("coin_packs_get").packs, [{ product_id: "mohar_249", coins: 260, coin: "mohar" }, { product_id: "coins_100", coins: 100 }]);
  nk.purchaseValidateGoogle = (uid) => ({ validatedPurchases: [{ userId: uid, productId: "mohar_249", transactionId: "GPA.7", providerResponse: "{\"purchaseState\":0}" }] });
  assert.strictEqual(call("coin_pack_verify", { receipt: "r" }).balance, 260);
  assert.strictEqual(call("coin_pack_verify", { receipt: "r" }).added, 0);
  assert.strictEqual(wallets[me.userId].after_coins, 9000);
  call("kv_wreck_open", { order: "order-paid", hatch: 0 });
  vm.runInContext("billingOnGoogleNotice", sandbox)(me, logger, nk, { transactionId: "GPA.7", refundTime: 5 }, "");
  assert.strictEqual(wallets[me.userId].mohar, 0);
  assert.throws(() => call("kv_wreck_open", { order: "order-late", hatch: 1 }), /refunded/);
});

console.log(passed + " tests passed");
