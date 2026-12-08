// World economy v1 (SYS-W10, ₹0 code per D-203). Decision D-173.
//
// Two currencies, never mixed (AC1): cosmetic coins (social/economy.ts, may be bought one day) and World money (earned
// in a World only, never bought, converted or cashed out). Nothing in this file touches coins, the wallet or real money.
//   world_shop {world_id}                       → {version, phase, items: [{id, category, price}]}
//   world_buy {world_id, item_id, qty?}         → {ok, money, item}      prices × the night phase (clamped ±25 %)
//   world_prices_set {world_id, version} (admins) → {ok}   logs which price-table version is live (AC3)
// Sources (AC2): match, job, turf_job, heist, business — each capped per character per REAL day (remote config
// `world_economy: {caps: {source: n}, frozen: [source]}`); a frozen source pays nothing (edge case: an exploit).
// Sinks: shop, upkeep, fine, bail, repair, toll (wldSpend). Every change is a ledger row with its source (AC5,
// SYS-W5). No trading between players (ECO-007); crew banks come with DR-018. No interest on savings (D-94).
// The economy monitor (DR-072) reads daily totals: world_econ/<system>/<worldId>_<day> {in: {source}, out: {sink}}.

const WORLD_ECON = "world_econ";
const ECON_SOURCES = ["match", "job", "turf_job", "heist", "business", "trade", "contract", "cache", "fight_purse"];   // trade: DR-030 caravans; contract, cache: DR-051; fight_purse: DR-019
const ECON_SINKS = ["shop", "upkeep", "fine", "bail", "repair", "toll", "property", "rumour"];   // property: DR-071; rumour: DR-074
const ECON_CAPS: { [source: string]: number } = { match: 4000, job: 3000, turf_job: 2000, heist: 8000, business: 2500, trade: 6000,
  contract: 3000, cache: 4000, fight_purse: 2000 };

function wldEconRules(nk: nkruntime.Nakama): { caps: { [s: string]: number }; frozen: string[] } {
  const o = socTuneObj(socTuning(nk).world_economy);
  const c = socTuneObj(o.caps);
  const caps: { [s: string]: number } = {};
  ECON_SOURCES.forEach(function (s) { caps[s] = socTuneNum(c[s], ECON_CAPS[s], 0, 100000); });
  const frozen = (socIsArray(o.frozen) ? o.frozen : []).map(function (x: any) { return String(x); });
  return { caps: caps, frozen: frozen };
}

// Inside a character edit: how much of `amount` from `source` may still be earned today (and record it).
function wldEarnInEdit(v: { [key: string]: any }, rules: { caps: { [s: string]: number }; frozen: string[] }, source: string, amount: number, now: number): number {
  if (amount <= 0 || ECON_SOURCES.indexOf(source) < 0 || rules.frozen.indexOf(source) >= 0) {
    return 0;
  }
  const day = socDay(now);
  const e = v.earned && v.earned.day === day ? v.earned : { day: day, by: {} };
  const room = Math.max(0, rules.caps[source] - Number(e.by[source] || 0));
  const got = Math.min(room, Math.floor(amount));
  e.by[source] = Number(e.by[source] || 0) + got;
  v.earned = e;
  v.money = Number(v.money || 0) + got;
  return got;
}

function wldEconDaily(nk: nkruntime.Nakama, worldId: string, dir: string, kind: string, amount: number, now: number): void {
  if (amount <= 0) {
    return;
  }
  try {
    socUpdate(nk, [{ collection: WORLD_ECON, userId: SYSTEM_USER, key: worldId + "_" + socDay(now), edit: function (v) {
      v[dir] = v[dir] || {};
      v[dir][kind] = Number(v[dir][kind] || 0) + amount;
    } }]);
  } catch (e) {
    // the monitor's numbers are best effort; the ledger is the truth
  }
}

function wldLedgerAdd(nk: nkruntime.Nakama, user: string, worldId: string, rows: any[]): void {
  if (rows.length === 0) {
    return;
  }
  socUpdate(nk, [{ collection: WORLD_LEDGER, userId: user, key: worldId, edit: function (l) {
    l.entries = (socIsArray(l.entries) ? l.entries : []).concat(rows).slice(-CHAR_LEDGER_KEEP);
  } }]);
}

// Earn World money from a source (capped per real day). For jobs, heists, businesses… (later stories).
function wldEarn(nk: nkruntime.Nakama, user: string, worldId: string, amount: number, source: string, ref: string): number {
  const rules = wldEconRules(nk);
  const now = socNow();
  let got = 0;
  let balance = 0;
  const scaled = Math.floor(amount * econSourceMult(nk, worldId, source));   // DR-072 dials: multipliers, frozen sources
  socCharEdit(nk, user, worldId, function (v) {
    got = wldEarnInEdit(v, rules, source, scaled, now);
    balance = Number(v.money || 0);
  });
  if (got > 0) {
    wldLedgerAdd(nk, user, worldId, [{ at: now, change: got, balance: balance, source: source + ":" + ref, reason: source }]);
    wldEconDaily(nk, worldId, "in", source, got, now);
  }
  return got;
}

// Spend World money on a sink. Throws "Not enough money." if the balance is short (never below zero).
function wldSpend(nk: nkruntime.Nakama, user: string, worldId: string, amount: number, sink: string, ref: string): number {
  if (ECON_SINKS.indexOf(sink) < 0 || !(amount > 0)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let balance = 0;
  socCharEdit(nk, user, worldId, function (v) {
    if (Number(v.money || 0) < amount) {
      throw socError("Not enough money.", 9);
    }
    v.money = Number(v.money) - Math.floor(amount);
    balance = v.money;
  });
  wldLedgerAdd(nk, user, worldId, [{ at: now, change: -Math.floor(amount), balance: balance, source: sink + ":" + ref, reason: sink }]);
  wldEconDaily(nk, worldId, "out", sink, Math.floor(amount), now);
  return balance;
}

// A price now: the table price × the night phase's price factor, clamped to ±25 % (AC: shops, DR-050).
function wldPriceNow(nk: nkruntime.Nakama, w: { [key: string]: any }, itemId: string): number {
  const it = wldPriceTable().items[itemId];
  if (!it) {
    return -1;
  }
  const now = socNow();
  const n = nightAt(w, now);
  const factor = Math.max(0.75, Math.min(1.25, Number(nightPhase(n.cfg, nightCityTime(n, now).minutes).price || 1)));
  const worldId = String(w.worldId || "");
  const b = econPriceBounds(nk, worldId);            // DR-072: market events (bounded), floor and ceiling
  return Math.round(it.price * Math.max(b.floor, Math.min(b.ceil, factor * econEventFactor(nk, worldId, itemId, now))));
}

function rpcWorldShop(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const t = wldPriceTable();
  const now = socNow();
  const n = nightAt(w, now);
  return JSON.stringify({ version: t.version, phase: nightPhase(n.cfg, nightCityTime(n, now).minutes).id,
    items: Object.keys(t.items).map(function (id) { return { id: id, category: t.items[id].category, price: wldPriceNow(nk, w, id) }; }) });
}

function rpcWorldBuy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const id = String(req.item_id || "");
  const it = wldPriceTable().items[id];
  const qty = Math.max(1, Math.min(Math.floor(Number(req.qty) || 1), it && it.stack ? 20 : 1));
  if (!it) {
    throw socError("Not found.", 5);
  }
  socRateLimit(nk, me, "world_buy", 60, 60 * 1000, "Too many changes. Wait a moment.");
  const price = wldPriceNow(nk, w, id) * qty;
  const balance = wldSpend(nk, me, worldId, price, "shop", id + "x" + qty);
  socCharEdit(nk, me, worldId, function (v) {
    if (it.stack) {
      v.stock = v.stock || {};
      v.stock[id] = Number(v.stock[id] || 0) + qty;
    } else {
      v.gear = (v.gear || []).concat([id]).slice(-CHAR_GEAR_MAX);
    }
  });
  return JSON.stringify({ ok: true, money: balance, item: id, qty: qty, paid: price });
}

function rpcWorldPricesSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const version = wldPriceTable().version;
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    v.settings = v.settings || {};
    v.settings.prices_version = version;
  } }]);
  socAudit(nk, admin, "world_prices_set", { world: worldId, version: version });   // AC3: changes logged
  return JSON.stringify({ ok: true, version: version });
}
