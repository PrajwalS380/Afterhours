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

// Claims an order id for one user; false if it was claimed before (by anyone).
function billingClaim(nk: nkruntime.Nakama, orderId: string, rec: { [key: string]: any }): boolean {
  try {
    nk.storageWrite([{ collection: BILLING_RECEIPTS, key: orderId, userId: SYSTEM_USER, value: rec, version: "*",
      permissionRead: 0, permissionWrite: 0 }]);
    return true;
  } catch (e) {
    return false;
  }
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
  const owes = coin === COIN ? "owed" : "owed_" + coin;
  const orderId = String(vp.transactionId || "");
  if (orderId === "" || !billingClaim(nk, orderId, { user: me, product: productId, coins: pack.coins, coin: coin, at: socNow(), refunded: false })) {
    const bal = Number(((nk.accountGetId(me).wallet || {}) as any)[coin] || 0);
    return JSON.stringify({ ok: true, added: 0, balance: bal, already: true });   // AC3: never twice
  }
  const micros = Math.max(0, Math.floor(Number(req.price_micros || 0)));
  const currency = /^[A-Z]{3}$/.test(String(req.currency || "")) ? String(req.currency) : "INR";
  // Coins owed after an earlier refund are paid off first (ECO-004).
  const debt = Number(socRead(nk, me, "coin_debt")[owes] || 0);
  const repay = Math.min(debt, pack.coins);
  if (repay > 0) {
    socUpdate(nk, [{ userId: me, key: "coin_debt", edit: function (v) { v[owes] = Math.max(0, Number(v[owes] || 0) - repay); } }]);
  }
  const res = nk.walletUpdate(me, { [coin]: pack.coins - repay },
    { reason: "coin_pack", source: productId, amount: Math.round(micros / 10000), currency: currency, repaid: repay }, true);
  logger.info("coin_pack_verify: one coin pack credited");
  return JSON.stringify({ ok: true, added: pack.coins - repay, repaid: repay, balance: Number((res.updated || {})[coin] || 0) });
}

// Google tells us a purchase was refunded or charged back: take the coins back (ECO-004 AC1, AC2).
function billingOnGoogleNotice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, purchase: any, providerPayload: string): void {
  if (!purchase || Number(purchase.refundTime || 0) <= 0) {
    return;
  }
  const orderId = String(purchase.transactionId || "");
  const found = nk.storageRead([{ collection: BILLING_RECEIPTS, key: orderId, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    return;   // never credited (pending, or bought before coins existed)
  }
  const rec = socPlain(found[0].value);
  if (rec.refunded) {
    return;
  }
  try {
    nk.storageWrite([{ collection: BILLING_RECEIPTS, key: orderId, userId: SYSTEM_USER, value: Object.assign({}, rec, { refunded: true, refunded_at: socNow() }),
      version: found[0].version, permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    return;   // another notice for the same order is handling it
  }
  billingReverse(nk, logger, String(rec.user), String(rec.product), Number(rec.coins || 0), String(rec.coin || COIN));
}

// Takes `coins` back from a user's wallet; whatever was already spent becomes a debt.
function billingReverse(nk: nkruntime.Nakama, logger: nkruntime.Logger, user: string, product: string, coins: number, coin: string): { taken: number; owed: number } {
  const owes = coin === COIN ? "owed" : "owed_" + coin;
  const bal = Number(((nk.accountGetId(user).wallet || {}) as any)[coin] || 0);
  const take = Math.max(0, Math.min(bal, coins));
  const owed = coins - take;
  nk.walletUpdate(user, { [coin]: -take }, { reason: "coin_reversal", source: product, owed: owed }, true);
  if (owed > 0) {
    socUpdate(nk, [{ userId: user, key: "coin_debt", edit: function (v) { v[owes] = Number(v[owes] || 0) + owed; } }]);
  }
  logger.info("coin reversal: " + take + " coins taken back, " + owed + " owed");   // AC4, no ids
  return { taken: take, owed: owed };
}
