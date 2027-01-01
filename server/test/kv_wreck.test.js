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
let store, wallets, ledger, ver = 0, busy = 0, dice = 1, meanwhile = null;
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
  uuidv4: () => { dice = (dice * 48271) % 2147483647; return ("0000000" + ((dice * 2) >>> 0).toString(16)).slice(-8) + "-0000-4000-8000-000000000000"; },
  walletUpdate: (id, ch, meta) => { pay(id, ch); ledger.push([id, ch, meta]); return { updated: copy(wallets[id]) }; },
  // as in Nakama 3.42: five of them, all or nothing
  multiUpdate: (accounts, writes, deletes, purses, book) => {
    assert.ok(accounts === null && deletes === null && Array.isArray(purses) && book === true);
    if (meanwhile) { const m = meanwhile; meanwhile = null; m(); }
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
const P = "phone0001";
const bag = () => store["social/" + me.userId + "/kv_purse"].value;
const start = (mode, mohar) => {
  store = {}; wallets = { [me.userId]: { mohar: mohar, after_coins: 9000 } }; ledger = []; now = DEC; busy = 0; nr = 0;
  if (mode) store["liveops/" + SYS + "/config"] = { version: "1", value: { version: 1, values: { kv_wreck: { mode: mode } }, flags: {}, history: [] } };
  call("kv_purse_take", { phone: P });
};
let nr = 0;
const ship = (ctx) => call("kv_purse_get", { phone: P }, ctx).wreck;
const order = (ship_, hatch, n, phone) => {
  const k = n || ++nr;
  const r = call("kv_purse_tell", { phone: phone || P, orders: [{ nr: k, do: "wreck", ship: ship_, hatch: hatch }] });
  return Object.assign({ mohar: r.mohar, owned: r.owned, wreck: r.wreck }, r.answers[k]);
};
let passed = 0;
const test = (name, fn) => { fn(); passed++; console.log("ok   ", name); };

const game = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "..", "game", "kv", "purse", "wrecks.json"), "utf8"));
const all_of = (i) => game.wrecks[i].with.concat([game.wrecks[i].top]);

test("the same ships as in the game", () => {
  assert.deepStrictEqual(copy(vm.runInContext("KV_WRECKS", sandbox)), game.wrecks);
  assert.strictEqual(vm.runInContext("KV_WRECK_PRICE", sandbox), game.price);
  assert.strictEqual(vm.runInContext("KV_WRECK_LIMIT", sandbox), 1490);
  assert.strictEqual(vm.runInContext("KV_WRECK_FIRST", sandbox), game.first[0] * 12 + game.first[1] - 1);
});

test("off until somebody says so; a test server has her without that", () => {
  for (const mode of [null, "off", "yes please"]) {
    start(mode, 2000);
    assert.deepStrictEqual(ship(), { mode: "off" });
    assert.strictEqual(order("rainkeeper", -1).why, "off");
    assert.strictEqual(wallets[me.userId].mohar, 2000);
  }
  start(null, 0);
  assert.strictEqual(ship({ env: { AH_ALLOW_DEVICE_AUTH: "true" }, node: "t", userId: me.userId }).mode, "drawn");
  start("off", 0);
  assert.strictEqual(ship({ env: { AH_ALLOW_DEVICE_AUTH: "true" }, node: "t", userId: me.userId }).mode, "off", "what the owner says stands above it");
});

test("ten hatches, ten things, 1,490 and not one more", () => {
  start("drawn", 1600);
  const first = ship();
  assert.deepStrictEqual([first.id, first.days_left, first.price, first.holds], ["rainkeeper", 6, 149, new Array(10).fill("")]);
  const raw = rpc.kv_purse_get(me, logger, nk, JSON.stringify({ phone: P }));
  assert.ok(all_of(0).every((x) => !raw.includes(x)), "nobody is told what lies behind a shut hatch");
  const got = [];
  for (let i = 0; i < 10; i++) {
    const r = order("rainkeeper", i);
    got.push(r.got[0]);
    assert.strictEqual(r.wreck.holds[i], r.got[0]);
  }
  assert.deepStrictEqual(got.slice().sort(), all_of(0).sort());
  assert.strictEqual(wallets[me.userId].mohar, 110);
  assert.strictEqual(wallets[me.userId].after_coins, 9000, "other coins are not touched");
  assert.strictEqual(order("rainkeeper", 2).why, "open");
  assert.strictEqual(order("rainkeeper", -1).why, "open");
  assert.deepStrictEqual([ledger.length, ledger.reduce((n, l) => n + l[1].mohar, 0)], [10, -1490]);
});

test("an order that comes twice is paid once", () => {
  start("drawn", 1000);
  const a = order("rainkeeper", 4, 1);
  const b = order("rainkeeper", 7, 1);
  assert.deepStrictEqual(b.got, a.got);
  assert.strictEqual(wallets[me.userId].mohar, 851);
});

test("two phones at the same moment", () => {
  start("drawn", 1000);
  busy = 2;
  assert.strictEqual(order("rainkeeper", 1, 1).got.length, 1);
  assert.strictEqual(wallets[me.userId].mohar, 851, "tried again, paid once");
  busy = 9;
  assert.throws(() => order("rainkeeper", 2, 2), /Busy/);
  assert.strictEqual(wallets[me.userId].mohar, 851);
  busy = 0;
  let other;
  meanwhile = () => { other = order("rainkeeper", 5, 1, "phone0002"); };
  const mine = order("rainkeeper", 5, 2);
  assert.deepStrictEqual([other.ok, mine.why, wallets[me.userId].mohar], [true, "open", 702], "both touch the same hatch: one pays");
});

test("all at once, without what you have, also out of a chest", () => {
  start("drawn", 1490);
  const lies = bag().holds.rainkeeper;
  bag().owned["khatmal/monsoon"] = 1;
  assert.strictEqual(ship().holds[lies.indexOf("khatmal/monsoon")], "khatmal/monsoon", "its hatch stands open and costs nothing");
  const free = lies.findIndex((x) => x !== "khatmal/monsoon");
  const one = order("rainkeeper", free).got[0];
  const r = order("rainkeeper", -1);
  assert.strictEqual(r.got.length, 8);
  assert.ok(r.got.indexOf(one) < 0 && r.got.indexOf("khatmal/monsoon") < 0);
  assert.deepStrictEqual([r.mohar, bag().spent[0]], [149, 1341]);
});

test("too little, too much, nonsense, too young, owing", () => {
  start("drawn", 148);
  assert.strictEqual(order("rainkeeper", 0).why, "short");
  for (const h of [-2, 10, 1.5, "x", null, undefined, {}]) assert.strictEqual(order("rainkeeper", h).why, "unknown");
  for (const s of ["tin_circus", "", "__proto__", null]) assert.strictEqual(order(s, 0).why, "gone");
  start("drawn", 9000);
  sandbox.accountReady = () => false;
  assert.strictEqual(order("rainkeeper", 0).why, "age");
  sandbox.accountReady = () => true;
  bag().spent = { 0: 1400 };
  assert.strictEqual(order("rainkeeper", 0).why, "limit");
  bag().spent = {};
  store["social/" + me.userId + "/coin_debt"] = { version: "1", value: { owed_mohar: 5 } };
  assert.strictEqual(order("rainkeeper", 0).why, "owed");
  assert.strictEqual(wallets[me.userId].mohar, 9000);
});

test("in order there is no chance", () => {
  start("ordered", 1490);
  const r = ship();
  assert.deepStrictEqual(r.holds, all_of(0));
  assert.strictEqual(r.holds[9], "kestrel/cloudburst");
  assert.strictEqual(order("rainkeeper", 5).why, "order");
  for (let i = 0; i < 10; i++) assert.deepStrictEqual(order("rainkeeper", i).got, [r.holds[i]]);
});

test("another month, another ship, a new limit; what is yours stays", () => {
  start("drawn", 3000);
  order("rainkeeper", -1);
  now = Date.UTC(2027, 0, 1);
  const jan = ship();
  assert.deepStrictEqual([jan.id, jan.days_left], ["tin_circus", 31]);
  assert.strictEqual(order("tin_circus", -1).owned.length, 20);
  for (let i = 1; i < game.wrecks.length; i++) {
    now = Date.UTC(2026, 11 + i, 3);
    assert.strictEqual(ship().id, game.wrecks[i].id, "each ship has her month");
  }
  now = Date.UTC(2026, 11 + game.wrecks.length, 3);
  const back = ship();
  assert.strictEqual(back.id, "rainkeeper");
  assert.ok(back.holds.every((x) => x !== ""), "she comes back, and is empty for you");
});

test("the month ends while the page is open: an hour to finish, and it counts for the old month", () => {
  start("drawn", 3000);
  order("rainkeeper", 0);
  now = Date.UTC(2027, 0, 1, 0, 30);
  assert.strictEqual(order("rainkeeper", 1).ok, true);
  assert.deepStrictEqual(copy(bag().spent), { 0: 298 });
  assert.strictEqual(order("tin_circus", 1).ok, true);
  assert.deepStrictEqual(copy(bag().spent), { 0: 298, 1: 149 });
  now = Date.UTC(2027, 0, 1, 1, 1);
  assert.strictEqual(order("rainkeeper", 2).why, "gone");
});

test("what a tester's phone had settled stays so", () => {
  start("drawn", 0);
  store = { ["liveops/" + SYS + "/config"]: store["liveops/" + SYS + "/config"] };
  const lies = all_of(0).reverse();
  const ctx = { env: { AH_ALLOW_DEVICE_AUTH: "true" }, node: "t", userId: me.userId };
  call("kv_purse_take", { phone: P, purse: { id: "a".repeat(32), mohar: 99999, wrecks: { rainkeeper: lies.join(","), tin_circus: "x,y", __proto__: "z" }, stones: ["tester", "tester_mohar"] } }, ctx);
  assert.deepStrictEqual(copy(bag().holds), { rainkeeper: lies });
  assert.strictEqual(wallets[me.userId].mohar, 3000, "no more than a test build gives");
});

test("every hatch is the same try", () => {
  const at = new Array(10).fill(0);
  for (let i = 0; i < 3000; i++) {
    start("drawn", 0);
    at[bag().holds.rainkeeper.indexOf("kestrel/cloudburst")]++;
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
  assert.strictEqual(order("rainkeeper", 0).ok, true);
  vm.runInContext("billingOnGoogleNotice", sandbox)(me, logger, nk, { transactionId: "GPA.7", refundTime: 5 }, "");
  assert.strictEqual(wallets[me.userId].mohar, 0);
  assert.strictEqual(order("rainkeeper", 1).why, "owed");
});

console.log(passed + " tests passed");
