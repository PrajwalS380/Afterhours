// Purchase history (ECO-011, D-1183). Lead-owned; reads Agent B's coin ledger (economy.ts, ECO-001).
//   purchases_list {cursor?} → {purchases: [{at, kind, item_id, item, coins, refunded}], cursor}
// kind: "item" (bought with coins), "refund" (coins given back, e.g. a retired item, ECO-005), "pass" (Night Pass),
// "reversal" (coins taken back after Google refunded a coin pack, D-1186),
// "coins" (a coin pack bought with real money: amount and currency from the purchase record — none exist until
// ECO-003 goes live). A bought item that was later refunded is marked refunded (AC4). Your own purchases only.

const PURCHASE_REASONS = ["buy", "refund", "pass", "coin_pack", "coin_reversal"];
const PURCHASES_PAGE = 50;

function purchaseItemName(id: string): string {
  for (const it of CATALOG) {
    if (it.id === id) { return String(it.name); }
  }
  return id;
}

function rpcPurchasesList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const cursor = String(parseJson(payload).cursor || "");
  const listed = nk.walletLedgerList(me, 100, cursor || undefined);
  const rows: { [key: string]: any }[] = [];
  for (const it of listed.items || []) {
    const meta = (it.metadata || {}) as { [key: string]: any };
    const reason = String(meta.reason || "");
    if (PURCHASE_REASONS.indexOf(reason) < 0) {
      continue;
    }
    const source = String(meta.source || "");
    const coins = Number((it.changeset || {})[COIN] || 0);
    const row: { [key: string]: any } = { at: Number(it.createTime) * 1000, coins: coins, item_id: "", item: "", refunded: false,
      kind: reason === "buy" ? "item" : reason === "coin_pack" ? "coins" : reason === "coin_reversal" ? "reversal" : reason };
    if (reason === "coin_reversal") {
      row.item_id = source;                           // a coin pack Google refunded (ECO-004, D-1186)
    }
    if (reason === "buy" || reason === "refund") {
      row.item_id = source;
      row.item = purchaseItemName(source);
    }
    if (reason === "coin_pack") {
      row.item_id = source;
      row.amount = Number(meta.amount || 0);          // real money, in the smallest unit (paise), from the receipt
      row.currency = String(meta.currency || "INR");
    }
    rows.push(row);
  }
  // AC4: an item bought and later refunded is marked (the newest refund of each item marks the buy before it);
  // a coin pack Google refunded is marked the same way (D-1186).
  for (let i = 0; i < rows.length; i++) {
    if (rows[i].kind !== "refund" && rows[i].kind !== "reversal") { continue; }
    const bought = rows[i].kind === "refund" ? "item" : "coins";
    for (let j = 0; j < rows.length; j++) {
      if (rows[j].kind === bought && rows[j].item_id === rows[i].item_id && rows[j].at <= rows[i].at && !rows[j].refunded) {
        rows[j].refunded = true;
        break;
      }
    }
  }
  rows.sort(function (a, b) { return b.at - a.at; });
  return JSON.stringify({ purchases: rows.slice(0, PURCHASES_PAGE), cursor: listed.cursor || "" });
}
