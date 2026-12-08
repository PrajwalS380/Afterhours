// Wallet and cosmetic store, TEST MODE: soft coins only, no real money (Agent B task B-15: ECO-001, ECO-002, ECO-005,
// ECO-006, ECO-007). Decision D-124.
//
//   wallet_get            → {balance, ledger: [{at, change, reason}]}     your own only
//   coins_claim_daily     → {ok, added, balance}                          once a day
//   store_list            → {items, featured, owned, balance}
//   store_buy {item_id}   → {ok, balance, owned}
// Coins from matches are added by match_result (B-8), once per match, with a daily cap.
//
// Money rules (D-10, ECO-006/007): cosmetics only; no item can change gameplay, matchmaking, visibility, connections
// or reveal levels; no random rewards; NO gifting, trading or transfer endpoints exist; coins are never redeemable.
// Buying coins with real money (ECO-003) needs Google Play Console (owner buys it later): not here.
//
// The wallet is Nakama's own: only server code can change it, it refuses a negative balance, and Nakama keeps a
// ledger row (with our reason and source) for every change (ECO-001).

const COIN = "after_coins";
const DAILY_CLAIM = 10;
const MATCH_COINS_PER_DAY = 150;           // D-124: default cap on coins from matches per day (remote config match_coins.day, D-1131)
const COIN_TYPES = ["outfit", "hair", "accessory", "weapon_skin", "emote", "frame", "pass"];   // "pass" = ledger reason too (PRG-005)
const CATALOG_FIELDS = ["id", "type", "name", "price"];    // ECO-006: the ONLY fields an item may have (no stats)

// Fictional, cosmetic-only items (D-16). Prices are placeholders until playtest data (gate G4).
const CATALOG: { [key: string]: any }[] = [
  { id: "outfit_rain_jacket_pink", type: "outfit", name: "Rain Jacket — Neon Pink", price: 300 },
  { id: "outfit_harbour_hoodie", type: "outfit", name: "Harbour Hoodie", price: 250 },
  { id: "outfit_night_market_tee", type: "outfit", name: "Night Market Tee", price: 120 },
  { id: "hair_undercut_teal", type: "hair", name: "Undercut — Teal Dye", price: 150 },
  { id: "hair_braid_silver", type: "hair", name: "Silver Braid", price: 150 },
  { id: "acc_round_glasses", type: "accessory", name: "Round Glasses", price: 80 },
  { id: "acc_sodium_cap", type: "accessory", name: "Sodium-Light Cap", price: 90 },
  { id: "skin_vesper_chrome", type: "weapon_skin", name: "Vesper 9 — Chrome", price: 200 },
  { id: "skin_kestrel_rainwash", type: "weapon_skin", name: "Kestrel AR — Rainwash", price: 220 },
  { id: "emote_slow_clap", type: "emote", name: "Slow Clap", price: 60 },
  { id: "emote_umbrella_twirl", type: "emote", name: "Umbrella Twirl", price: 90 },
  { id: "frame_neon_border", type: "frame", name: "Neon Border", price: 100 },
];

// ECO-006 guard: an item is sellable only if it has exactly the cosmetic fields and a cosmetic type.
function socItemIsCosmetic(item: { [key: string]: any }): boolean {
  for (const field in item) {
    if (CATALOG_FIELDS.indexOf(field) < 0) {
      return false;
    }
  }
  return COIN_TYPES.indexOf(String(item.type)) >= 0 && Number(item.price) > 0 && Math.floor(Number(item.price)) === Number(item.price);
}

// Prices can be tuned in remote config (D-127, test mode). The cosmetic-only guard still runs on the result.
function socRetiredItems(nk: nkruntime.Nakama): string[] {
  const got = nk.storageRead([{ collection: LIVEOPS, key: "retired_items", userId: SYSTEM_USER }]);
  return got.length > 0 ? (socPlain(got[0].value).items || []).map(function (x: any) { return String(x.id); }) : [];
}

function socCatalog(nk?: nkruntime.Nakama): { [key: string]: any }[] {
  const tuning = nk ? socTuning(nk) : {};
  const retired = nk ? socRetiredItems(nk) : [];
  return CATALOG.filter(socItemIsCosmetic).filter(function (it) { return retired.indexOf(String(it.id)) < 0; }).map(function (it) {
    return { id: it.id, type: it.type, name: it.name, price: socPrice(tuning, String(it.id), Number(it.price)) };
  }).filter(socItemIsCosmetic);
}

function socBalance(nk: nkruntime.Nakama, userId: string): number {
  let w: any = nk.accountGetId(userId).wallet;
  if (typeof w === "string") {
    w = JSON.parse(w || "{}");
  }
  return Number((w || {})[COIN] || 0);
}

// Adds (or removes, if negative) coins with a reason. Nakama refuses a negative balance: returns false then.
function socCoins(nk: nkruntime.Nakama, userId: string, change: number, reason: string, source: string): boolean {
  try {
    const changes: { [currency: string]: number } = {};
    changes[COIN] = change;
    nk.walletUpdate(userId, changes, { reason: reason, source: source }, true);
    return true;
  } catch (e) {
    return false;
  }
}

// ECO-002: coins for a finished match (called by match_result for players seeing this match for the first time).
// D-124: 10 for playing, +15 for extracting, +10 / +5 for 1st / 2nd place (tunable, D-127); at most 150 a day
// from matches (tunable as match_coins.day, 0–1000, D-1131).
function socMatchCoins(nk: nkruntime.Nakama, r: SocResult, matchId: string, now: number): void {
  const t = socMatchCoinTable(socTuning(nk));
  const coins = t.play + (r.extracted ? t.extract : 0) + (r.placement === 1 ? t.first : r.placement === 2 ? t.second : 0);
  const day = socDay(now);
  let allowed = 0;
  socUpdate(nk, [{ userId: r.user_id, key: "earned", edit: function (v) {
    const used = v.day === day ? Number(v.matches || 0) : 0;
    allowed = Math.max(0, Math.min(coins, t.day - used));
    v.day = day;
    v.matches = used + allowed;
  } }]);
  if (allowed > 0) {
    socCoins(nk, r.user_id, allowed, "match", matchId);
  }
}

function rpcWalletGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const listed = nk.walletLedgerList(me, 20);
  const ledger = (listed.items || []).map(function (it) {
    return { at: Number(it.createTime) * 1000, change: Number((it.changeset || {})[COIN] || 0),
      reason: String((it.metadata || {}).reason || "") };
  });
  return JSON.stringify({ balance: socBalance(nk, me), ledger: ledger });
}

function rpcCoinsClaimDaily(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const day = socDay(socNow());
  let fresh = false;
  socUpdate(nk, [{ userId: me, key: "earned", edit: function (v) {
    fresh = v.claimed !== day;
    v.claimed = day;
  } }]);
  if (!fresh) {
    throw socError("Already claimed today. Come back tomorrow.", 8);
  }
  socCoins(nk, me, DAILY_CLAIM, "daily", day);
  return JSON.stringify({ ok: true, added: DAILY_CLAIM, balance: socBalance(nk, me) });
}

// Featured items: server-driven (remote config value store_featured, B-10), else a daily rotation of 3.
function socFeatured(nk: nkruntime.Nakama): string[] {
  const items = socCatalog(nk);
  const fromConfig = (socConfig(nk).values || {}).store_featured;
  if (socIsArray(fromConfig)) {
    return fromConfig.map(function (x: any) { return String(x); }).filter(function (id: string) {
      return items.some(function (it) { return it.id === id; });
    });
  }
  const start = socHash(socDay(socNow()), items.length);
  return [0, 1, 2].map(function (i) { return items[(start + i * 4) % items.length].id; });
}

function rpcStoreList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  return JSON.stringify({ items: socCatalog(nk), featured: socFeatured(nk), owned: socRead(nk, me, "cosmetics").owned || [],
    balance: socBalance(nk, me), test_mode: true });
}

function rpcStoreBuy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const id = String(parseJson(payload).item_id || "");
  const item = socCatalog(nk).filter(function (it) { return it.id === id; })[0];
  if (!item) {
    throw socError("That item isn't in the store.", 5);
  }
  const owned: string[] = socRead(nk, me, "cosmetics").owned || [];
  if (owned.indexOf(id) >= 0) {
    throw socError("You already own this.", 7);
  }
  if (!socCoins(nk, me, -Number(item.price), "buy", id)) {
    throw socError("Not enough coins.", 8);
  }
  try {
    socUpdate(nk, [{ userId: me, key: "cosmetics", edit: function (v) {
      const list: string[] = socIsArray(v.owned) ? v.owned : [];
      if (list.indexOf(id) < 0) {
        list.push(id);
      }
      v.owned = list;
    } }]);
  } catch (e) {
    socCoins(nk, me, Number(item.price), "refund", id);   // never take coins without giving the item
    throw socError("Couldn't finish the purchase. Your coins were returned.", 3);
  }
  return JSON.stringify({ ok: true, balance: socBalance(nk, me), owned: socRead(nk, me, "cosmetics").owned || [] });
}

// ---------------------------------------------------------------- SP-005: single-player reward caps (D-155)
// Bot and offline modes (Case Files, the first-night ledger, later Bot Practice) have a DAILY XP cap and a WEEKLY
// coin cap, so playing against bots can't farm the multiplayer economy (D-94: rewards only from played actions).
// Enforced here on the server; tunable in remote config `sp_caps: {xp_day, coins_week}` (clamped); days and weeks
// are UTC, weeks start on Monday. Offline play earns nothing until it is synced (answers are checked online).
//
//   reward_caps → {xp_day: {used, cap, resets_at}, coins_week: {used, cap, resets_at},     (SP-005 AC4)
//                  match_coins_day: {used, cap, resets_at}}   coins from online matches today (ECO-002 AC3, D-1131)
//
// The counters live in the player's progress object, edited in the same versioned write that pays the XP:
//   progress.sp = {day, xp, week, coins}

const SP_XP_DAY = 600;
const SP_COINS_WEEK = 300;
const SP_MODES = ["case_file", "first_night", "bot_practice"];

function socSpCaps(nk: nkruntime.Nakama): { xpDay: number; coinsWeek: number } {
  const o = socTuneObj(socTuning(nk).sp_caps);
  return { xpDay: socTuneNum(o.xp_day, SP_XP_DAY, 0, 5000), coinsWeek: socTuneNum(o.coins_week, SP_COINS_WEEK, 0, 2000) };
}

function socSpWeek(day: number): number {
  return Math.floor((day + 3) / 7);              // day 0 (1 Jan 1970) was a Thursday: weeks start on Monday
}

// Inside a progress edit: how much of {xp, coins} a single-player reward may still give, counted against the caps.
function socSpGrant(v: { [key: string]: any }, caps: { xpDay: number; coinsWeek: number }, xp: number, coins: number, now: number): { xp: number; coins: number; capped: boolean } {
  const day = Math.floor(now / SOC_DAY_MS);
  const week = socSpWeek(day);
  const sp = v.sp && typeof v.sp === "object" ? v.sp : {};
  const usedXp = sp.day === day ? Number(sp.xp || 0) : 0;
  const usedCoins = sp.week === week ? Number(sp.coins || 0) : 0;
  const gx = Math.max(0, Math.min(xp, caps.xpDay - usedXp));
  const gc = Math.max(0, Math.min(coins, caps.coinsWeek - usedCoins));
  v.sp = { day: day, xp: usedXp + gx, week: week, coins: usedCoins + gc };
  return { xp: gx, coins: gc, capped: gx < xp || gc < coins };
}

function rpcRewardCaps(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const caps = socSpCaps(nk);
  const now = socNow();
  const day = Math.floor(now / SOC_DAY_MS);
  const week = socSpWeek(day);
  const sp = socRead(nk, me, "progress").sp || {};
  const earned = socRead(nk, me, "earned");
  return JSON.stringify({
    xp_day: { used: sp.day === day ? Number(sp.xp || 0) : 0, cap: caps.xpDay, resets_at: (day + 1) * SOC_DAY_MS },
    coins_week: { used: sp.week === week ? Number(sp.coins || 0) : 0, cap: caps.coinsWeek, resets_at: ((week + 1) * 7 - 3) * SOC_DAY_MS },
    match_coins_day: { used: earned.day === socDay(now) ? Number(earned.matches || 0) : 0, cap: socMatchCoinTable(socTuning(nk)).day,
      resets_at: (day + 1) * SOC_DAY_MS },
  });
}

// ---------------------------------------------------------------- retire an item and refund its owners (ECO-005)
// store_item_retire {item_id, cursor?} (admins) → {retired, price, cursor, done, checked, refunded}
// The item leaves the store (nobody can buy or wear it any more; a look that used it is drawn with the default,
// DR-006), and every owner gets back the item's price in coins (ledger reason "refund"), once. Call again with the
// returned cursor until done. Logged in the audit.
function rpcStoreItemRetire(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.item_id || "");
  const now = socNow();
  let price = 0;
  const live = socCatalog(nk).filter(function (it) { return it.id === id; })[0];
  socUpdate(nk, [{ collection: LIVEOPS, userId: SYSTEM_USER, key: "retired_items", edit: function (v) {
    const items: any[] = socIsArray(v.items) ? v.items : [];
    const old = items.filter(function (x: any) { return x.id === id; })[0];
    if (old) {
      price = Number(old.price);
      return;
    }
    if (!live) {
      return;
    }
    price = Number(live.price);
    items.push({ id: id, price: price, at: now });
    v.items = items;
  } }]);
  if (price <= 0) {
    throw socError("Unknown item.", 3);
  }
  if (!req.cursor) {
    socAudit(nk, admin, "store_item_retire", { item: id, price: price });
  }
  let cursor: string | undefined = req.cursor ? String(req.cursor) : undefined;
  let checked = 0;
  let refunded = 0;
  for (let page = 0; page < 10; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(undefined as any, SOC, 100, cursor);
    const objects = listed.objects || [];
    for (let i = 0; i < objects.length; i++) {
      const o = objects[i];
      if (o.key !== "cosmetics") {
        continue;
      }
      checked++;
      let owed = false;
      socUpdate(nk, [{ userId: o.userId, key: "cosmetics", edit: function (v) {
        owed = false;
        const owned: string[] = socIsArray(v.owned) ? v.owned : [];
        const done: string[] = socIsArray(v.refunded) ? v.refunded : [];
        if (owned.indexOf(id) < 0 || done.indexOf(id) >= 0) {
          return;
        }
        v.owned = owned.filter(function (x) { return x !== id; });
        v.refunded = done.concat([id]).slice(-100);
        owed = true;
      } }]);
      if (owed) {
        socCoins(nk, o.userId, price, "refund", id);
        socEditIfExists(nk, o.userId, "profile", function (p) { if (p.frame === id) { p.frame = ""; } });
        refunded++;
      }
    }
    cursor = listed.cursor && objects.length > 0 ? String(listed.cursor) : undefined;
    if (!cursor) {
      break;
    }
  }
  logger.info("store item retired, owners refunded=" + refunded);   // no ids
  return JSON.stringify({ retired: id, price: price, cursor: cursor || "", done: !cursor, checked: checked, refunded: refunded });
}
