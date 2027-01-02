// Buying coins with Google Play Billing (ECO-003), refunds and chargebacks (ECO-004), regional prices (ECO-009).
// D-1186. Lead-owned; adds coins to Agent B's wallet (economy.ts, ECO-001) through Nakama's ledger.
//
// SWITCHED OFF until the owner does three things (nothing here costs money by itself):
//   1. Buys Play Console near Stage 2 and creates the coin products (prices from Play's country templates, G4).
//   2. Gives Nakama the Play service account (config iap.google.client_email / private_key) so receipts can be checked.
//   3. Lists the packs in remote config: coin_packs = [{"product_id": "coins_100", "coins": 100}, ...].
//      With "coin": "mohar" a pack gives Mohar instead (KAALVANSH, chapter 69): bought coins that nobody gets for free.
// With no packs listed, coin_packs_get says enabled:false and the app shows no "Get coins" section.
//
//   coin_packs_get                          → {enabled, packs: [{product_id, coins}]}
//   coin_pack_verify {receipt, price_micros?, currency?}
//                                           → {ok, added, balance} | {pending: true} | error
//       receipt = the Play purchase JSON the phone got (with its signature), checked by Google through Nakama.
//       price_micros / currency = what Play showed on this phone; kept with the ledger row for purchase history
//       only (ECO-011). The server never stores a price list (ECO-009 AC2): coins come from coin_packs alone.
//   Google refund notifications (RTDN) → the coins come back out with a "coin_reversal" ledger row. If some were
//   already spent, the rest is kept as a debt (social/<user>/coin_debt) that new coins pay off first (Agent B: B-45
//   blocks spending while it is above zero, ECO-004 AC3). Every reversal is logged without personal data (AC4).
//
// AC3 (one receipt, one credit): each Play order id is claimed once in coin_receipts/<system>/<order id>, with a
// write that only succeeds if nobody claimed it before, so a replayed or shared receipt never credits twice.

const BILLING_RECEIPTS = "coin_receipts";
const BILLING_PRODUCT_RE = /^[a-z0-9_.]{3,64}$/;
const BILLING_MAX_PACKS = 6;
const BILLING_MAX_COINS = 20000;

function billingPacks(nk: nkruntime.Nakama): { product_id: string; coins: number; coin?: string }[] {
  const cfg = (socConfig(nk).values || {}).coin_packs;
  const out: { product_id: string; coins: number; coin?: string }[] = [];
  if (socIsArray(cfg)) {
    for (const p of cfg as any[]) {
      const id = String((p && p.product_id) || "");
      const coins = Math.floor(Number(p && p.coins));
      if (BILLING_PRODUCT_RE.test(id) && coins >= 1 && coins <= BILLING_MAX_COINS && out.length < BILLING_MAX_PACKS
          && !out.some(function (o) { return o.product_id === id; })) {
        out.push(p.coin === KV_MOHAR ? { product_id: id, coins: coins, coin: KV_MOHAR } : { product_id: id, coins: coins });
      }
    }
  }
  return out;
}

function rpcCoinPacksGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const packs = billingPacks(nk);
  return JSON.stringify({ enabled: packs.length > 0, packs: packs });
}

// A receipt, the coins and the debt they pay first are written in ONE step (D-5008): a crash in between used to keep the
// receipt and lose the coins. → {added, repaid}, or null when this order was credited before (by anyone).
function billingCredit(nk: nkruntime.Nakama, user: string, orderId: string, product: string, coins: number, coin: string, about: { [key: string]: any }): { added: number; repaid: number } | null {
  const owes = coin === COIN ? "owed" : "owed_" + coin;
  for (let attempt = 0; attempt < 5; attempt++) {
    const receipt = { collection: BILLING_RECEIPTS, key: orderId, userId: SYSTEM_USER };
    const debt = { collection: SOC, key: "coin_debt", userId: user };
    const found = nk.storageRead([receipt, debt]);
    if (found.some(function (o) { return o.collection === BILLING_RECEIPTS; })) { return null; }
    const old = found.filter(function (o) { return o.collection === SOC; })[0];
    const v = old ? socPlain(old.value) : {};
    const repay = Math.min(Number(v[owes] || 0), coins);      // coins owed after an earlier refund are paid off first (ECO-004)
    const writes: nkruntime.StorageWriteRequest[] = [{ collection: receipt.collection, key: receipt.key, userId: receipt.userId,
      value: { user: user, product: product, coins: coins, coin: coin, at: socNow(), refunded: false }, version: "*", permissionRead: 0, permissionWrite: 0 }];
    if (repay > 0) {
      v[owes] = Number(v[owes]) - repay;
      writes.push({ collection: debt.collection, key: debt.key, userId: user, value: v, version: old.version, permissionRead: 0, permissionWrite: 0 });
    }
    try {
      (nk as any).multiUpdate(null, writes, null, [{ userId: user, changeset: { [coin]: coins - repay }, metadata: Object.assign({ reason: "coin_pack", source: product, repaid: repay }, about) }], true);
      return { added: coins - repay, repaid: repay };
    } catch (e) {
      // the same receipt, or the debt, was touched at this moment: look again
    }
  }
  throw socError("Busy right now. Your money is safe; try again in a minute.", 14);
}

function rpcCoinPackVerify(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "coin_pack_verify", 30, SOC_DAY_MS, "Too many purchase checks today. Try again tomorrow.");
  const req = parseJson(payload);
  const receipt = String(req.receipt || "");
  if (receipt === "" || receipt.length > 8000) {
    throw socError("That purchase couldn't be read.", 3);
  }
  const packs = billingPacks(nk);
  if (packs.length === 0) {
    throw socError("Buying coins isn't switched on yet.", 9);
  }
  let validated: any[] = [];
  try {
    validated = (nk.purchaseValidateGoogle(me, receipt, true).validatedPurchases || []) as any[];
  } catch (e) {
    logger.warn("coin_pack_verify: Google check failed");
    throw socError("Google couldn't confirm this purchase yet. Your money is safe; try again in a minute.", 14);
  }
  if (validated.length === 0) {
    throw socError("Google couldn't confirm this purchase.", 3);
  }
  const vp = validated[0];
  if (vp.userId && vp.userId !== me) {
    logger.warn("coin_pack_verify: a receipt from another account was refused");
    throw socError("This purchase belongs to another account.", 7);
  }
  let state = 0;
  try {
    state = Number((JSON.parse(String(vp.providerResponse || "{}")) || {}).purchaseState || 0);
  } catch (e) {
    state = 0;
  }
  if (state === 2) {
    return JSON.stringify({ pending: true });   // "Pending purchase: credit on completion" — the phone asks again later
  }
  if (state !== 0 || Number(vp.refundTime || 0) > 0) {
    throw socError("This purchase was cancelled.", 9);
  }
  const productId = String(vp.productId || "");
  const pack = packs.filter(function (p) { return p.product_id === productId; })[0];
  if (!pack) {
    throw socError("That coin pack isn't sold any more.", 9);
  }
  const coin = pack.coin || COIN;
  const orderId = String(vp.transactionId || "");
  const micros = Math.max(0, Math.floor(Number(req.price_micros || 0)));
  const currency = /^[A-Z]{3}$/.test(String(req.currency || "")) ? String(req.currency) : "INR";
  const got = orderId === "" ? null : billingCredit(nk, me, orderId, productId, pack.coins, coin, { amount: Math.round(micros / 10000), currency: currency });
  const balance = Number(((nk.accountGetId(me).wallet || {}) as any)[coin] || 0);
  if (got === null) {
    return JSON.stringify({ ok: true, added: 0, balance: balance, already: true });   // AC3: never twice
  }
  logger.info("coin_pack_verify: one coin pack credited");
  return JSON.stringify({ ok: true, added: got.added, repaid: got.repaid, balance: balance });
}

// Google tells us a purchase was refunded or charged back: take the coins back (ECO-004 AC1, AC2).
function billingOnGoogleNotice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, purchase: any, providerPayload: string): void {
  if (!purchase || Number(purchase.refundTime || 0) <= 0) {
    return;
  }
  const orderId = String(purchase.transactionId || "");
  for (let attempt = 0; attempt < 5; attempt++) {
    const found = nk.storageRead([{ collection: BILLING_RECEIPTS, key: orderId, userId: SYSTEM_USER }]);
    if (found.length === 0) {
      return;   // never credited (pending, or bought before coins existed)
    }
    const rec = socPlain(found[0].value);
    if (rec.refunded || billingReverse(nk, logger, rec, found[0])) {
      return;
    }
  }
  throw socError("Busy right now.", 14);   // Google's notice comes again
}

// Takes the coins of a receipt back and marks it, in one step; whatever was already spent becomes a debt. False: look again.
function billingReverse(nk: nkruntime.Nakama, logger: nkruntime.Logger, rec: { [key: string]: any }, receipt: nkruntime.StorageObject): boolean {
  const user = String(rec.user);
  if (nk.usersGetId([user]).length === 0) {      // they deleted their account: no coins left to take, and a failure here makes Google ask for ever
    try {
      nk.storageWrite([{ collection: BILLING_RECEIPTS, key: receipt.key, userId: SYSTEM_USER,
        value: Object.assign({}, rec, { refunded: true, refunded_at: socNow() }), version: receipt.version, permissionRead: 0, permissionWrite: 0 }]);
    } catch (e) {
      return false;
    }
    logger.info("coin reversal: the account is deleted, nothing to take back");
    return true;
  }
  const coin = String(rec.coin || COIN);
  const coins = Number(rec.coins || 0);
  const owes = coin === COIN ? "owed" : "owed_" + coin;
  const old = nk.storageRead([{ collection: SOC, key: "coin_debt", userId: user }])[0];
  const take = Math.max(0, Math.min(Number(((nk.accountGetId(user).wallet || {}) as any)[coin] || 0), coins));
  const owed = coins - take;
  const writes: nkruntime.StorageWriteRequest[] = [{ collection: BILLING_RECEIPTS, key: receipt.key, userId: SYSTEM_USER,
    value: Object.assign({}, rec, { refunded: true, refunded_at: socNow() }), version: receipt.version, permissionRead: 0, permissionWrite: 0 }];
  if (owed > 0) {
    const v = old ? socPlain(old.value) : {};
    v[owes] = Number(v[owes] || 0) + owed;
    writes.push({ collection: SOC, key: "coin_debt", userId: user, value: v, version: old ? old.version : "*", permissionRead: 0, permissionWrite: 0 });
  }
  try {
    (nk as any).multiUpdate(null, writes, null, [{ userId: user, changeset: { [coin]: -take }, metadata: { reason: "coin_reversal", source: String(rec.product), owed: owed } }], true);
  } catch (e) {
    return false;
  }
  logger.info("coin reversal: " + take + " coins taken back, " + owed + " owed");   // AC4, no ids
  return true;
}
