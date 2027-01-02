// Buying coins with Google Play (ECO-003), refunds (ECO-004), no price list on the server (ECO-009). D-1186.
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
sandbox.accountReady = () => true;
const SYS = "00000000-0000-0000-0000-000000000000";
const wallets = {};
nk.accountGetId = (id) => ({ user: { userId: id, username: "u", metadata: {} }, wallet: { after_coins: wallets[id] || 0 } });
const ledger = [];
nk.walletUpdate = (uid, ch, meta) => {
  const next = (wallets[uid] || 0) + ch.after_coins;
  if (next < 0) throw new Error("negative");
  wallets[uid] = next;
  ledger.push({ uid: uid, change: ch.after_coins, meta: meta });
  return { updated: { after_coins: next }, previous: {} };
};
// storageWrite with version "*" must fail when the object exists (Nakama's "only if new").
const plainWrite = nk.storageWrite;
nk.storageWrite = (objs) => {
  for (const o of objs) {
    const k = o.collection + "/" + (o.userId || "") + "/" + o.key;
    if (o.version === "*" && store[k]) throw new Error("version check failed");
    if (o.version && o.version !== "*" && store[k] && store[k].version !== o.version) throw new Error("version check failed");
  }
  return plainWrite(objs);
};
// as in Nakama 3.42: accounts, writes, deletes, wallets, ledger; all of it or nothing
let broken = 0;
nk.multiUpdate = (accounts, writes, deletes, purses, book) => {
  assert.ok(accounts === null && deletes === null && book === true);
  if (broken > 0) { broken--; throw new Error("the line to the database broke"); }
  for (const p of purses) if ((wallets[p.userId] || 0) + p.changeset.after_coins < 0) throw new Error("negative");
  nk.storageWrite(writes);
  for (const p of purses) nk.walletUpdate(p.userId, p.changeset, p.metadata);
  return {};
};
const google = {};   // receipt → validated purchase
nk.purchaseValidateGoogle = (uid, receipt) => {
  const g = google[receipt];
  if (!g) throw new Error("google says no");
  if (!g.userId) g.userId = uid;   // Nakama keeps the first account that sent it
  return { validatedPurchases: [Object.assign({}, g)] };
};
const setPacks = (packs) => { store["liveops/" + SYS + "/config"] = { version: "1", value: { version: 1, values: { coin_packs: packs }, flags: {}, history: [] } }; };

test("switched off until packs are listed", () => {
  assert.strictEqual(call(me, "coin_packs_get").enabled, false);
  google.r1 = { productId: "coins_100", transactionId: "GPA.1", providerResponse: JSON.stringify({ purchaseState: 0 }) };
  assert.throws(() => call(me, "coin_pack_verify", { receipt: "r1" }), /isn't switched on/);
  setPacks([{ product_id: "coins_100", coins: 100 }, { product_id: "bad id!", coins: 5 }, { product_id: "coins_big", coins: 999999 }]);
  const p = call(me, "coin_packs_get");
  assert.strictEqual(p.enabled, true);
  assert.deepStrictEqual(JSON.parse(JSON.stringify(p.packs)), [{ product_id: "coins_100", coins: 100 }], "bad entries dropped; no prices kept");
});
test("a checked receipt credits the pack's coins once (AC2, AC3)", () => {
  broken = 5;
  assert.throws(() => call(me, "coin_pack_verify", { receipt: "r1" }), /money is safe/);
  assert.strictEqual(store["coin_receipts/" + SYS + "/GPA.1"], undefined, "a receipt is never used up without its coins (D-5008)");
  const r = call(me, "coin_pack_verify", { receipt: "r1", price_micros: 89000000, currency: "INR" });
  assert.strictEqual(r.added, 100);
  assert.strictEqual(wallets[me.userId], 100);
  assert.strictEqual(ledger[0].meta.reason, "coin_pack");
  assert.strictEqual(ledger[0].meta.amount, 8900, "₹89.00 in paise, for purchase history only");
  assert.strictEqual(call(me, "coin_pack_verify", { receipt: "r1" }).added, 0, "the same receipt again: nothing");
  assert.throws(() => call(other, "coin_pack_verify", { receipt: "r1" }), /another account/);
  assert.strictEqual(wallets[me.userId], 100);
  assert.throws(() => call(me, "coin_pack_verify", { receipt: "forged" }), /couldn't confirm/);
});
test("pending purchases credit later; cancelled ones never", () => {
  google.r2 = { productId: "coins_100", transactionId: "GPA.2", providerResponse: JSON.stringify({ purchaseState: 2 }) };
  assert.strictEqual(call(me, "coin_pack_verify", { receipt: "r2" }).pending, true);
  assert.strictEqual(wallets[me.userId], 100);
  google.r2.providerResponse = JSON.stringify({ purchaseState: 0 });
  assert.strictEqual(call(me, "coin_pack_verify", { receipt: "r2" }).added, 100);
  google.r3 = { productId: "coins_100", transactionId: "GPA.3", providerResponse: JSON.stringify({ purchaseState: 1 }) };
  assert.throws(() => call(me, "coin_pack_verify", { receipt: "r3" }), /cancelled/);
});
test("a Google refund takes the coins back; spent coins become a debt paid from the next pack (ECO-004)", () => {
  wallets[me.userId] = 30;   // spent 170 of 200
  sandbox.billingOnGoogleNotice({}, logger, nk, { transactionId: "GPA.1", refundTime: 1 }, "");
  assert.strictEqual(wallets[me.userId], 0);
  const last = ledger[ledger.length - 1];
  assert.strictEqual(last.meta.reason, "coin_reversal");
  assert.strictEqual(last.change, -30);
  assert.strictEqual(store["social/" + me.userId + "/coin_debt"].value.owed, 70);
  sandbox.billingOnGoogleNotice({}, logger, nk, { transactionId: "GPA.1", refundTime: 1 }, "");
  assert.strictEqual(store["social/" + me.userId + "/coin_debt"].value.owed, 70, "one refund, one reversal");
  google.r4 = { productId: "coins_100", transactionId: "GPA.4", providerResponse: JSON.stringify({ purchaseState: 0 }) };
  const r = call(me, "coin_pack_verify", { receipt: "r4" });
  assert.strictEqual(r.repaid, 70);
  assert.strictEqual(r.added, 30);
  assert.strictEqual(store["social/" + me.userId + "/coin_debt"].value.owed, 0);
});
test("a refund for a deleted account is settled at once and doesn't come again", () => {
  google.r5 = { productId: "coins_100", transactionId: "GPA.5", providerResponse: JSON.stringify({ purchaseState: 0 }) };
  call(other, "coin_pack_verify", { receipt: "r5" });
  const before = ledger.length;
  const users = nk.usersGetId, account = nk.accountGetId;
  nk.usersGetId = () => { throw new Error("the database is away"); };
  assert.throws(() => sandbox.billingOnGoogleNotice({}, logger, nk, { transactionId: "GPA.5", refundTime: 1 }, ""), /away/, "only a real no counts: this one comes again");
  nk.usersGetId = () => [];
  nk.accountGetId = () => { throw new Error("account not found"); };
  sandbox.billingOnGoogleNotice({}, logger, nk, { transactionId: "GPA.5", refundTime: 1 }, "");
  nk.usersGetId = users;
  nk.accountGetId = account;
  assert.strictEqual(store["coin_receipts/" + SYS + "/GPA.5"].value.refunded, true);
  assert.strictEqual(ledger.length, before, "nothing booked");
  assert.ok(!store["social/" + other.userId + "/coin_debt"], "and no debt left behind for nobody");
});
console.log(`billing: ${passed} tests passed`);
