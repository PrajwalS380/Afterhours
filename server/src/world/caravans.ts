// Caravans between islands (DR-030, ₹0 code per D-203). Decision D-198. Carry-over itself is in crossing.ts.
//
// Goods have an ORIGIN island (AC6, for the economy monitor): bought at a depot on their own island, worth more on the
// other one. A caravan moves goods between the islands' depots along a route.
//   goods_buy {world_id, good, qty}          at your island's depot (World money, sink "shop")
//   caravan_load {world_id, vehicle, route, goods: {id: qty}}  → {caravan_id, arrives_at}   capacity by vehicle (AC3)
//   caravan_map {world_id}                    → caravans on the road with route, owner crew / name, progress (AC3)
//   caravan_escort {world_id, caravan_id}     join as an escort (never with someone you blocked or who blocked you)
//   caravan_ambush {world_id, caravan_id, crew, ref}   SERVERS ONLY: the attackers win: the server drops a share of the
//                                             cargo (30 % of each good, rounded down, data) to the attacking crew; logged (AC5)
//   caravan_unload {world_id, caravan_id}     after arrival: the pass tax (rate set within the Mayor's bounds, DR-032;
//                                             default 5 %, 0–15 %) is paid: half to the island treasury, half to the crew
//                                             holding the pass fort (DR-029), else all to the treasury (AC4); the goods go
//                                             into your store on the destination island
//   goods_sell {world_id, good, qty}          sell from your store on this island: the other island's goods sell for
//                                             1.5×; World money from a played trade (source "trade", capped daily, D-200)
// Edge case: a caravan whose owner logs off keeps going; with no escorts the NPC drivers are 20 % slower.

const GOODS: { [id: string]: { origin: string; price: number; weight: number } } = {
  spice: { origin: "kalapur", price: 40, weight: 1 }, salt: { origin: "kalapur", price: 20, weight: 2 }, dried_fish: { origin: "kalapur", price: 30, weight: 2 },
  dates: { origin: "al_sahra", price: 35, weight: 1 }, glass: { origin: "al_sahra", price: 60, weight: 3 }, fuel: { origin: "al_sahra", price: 25, weight: 2 },
};
const CARAVAN_VEHICLES: { [id: string]: { capacity: number; speed: number } } = { cart: { capacity: 30, speed: 0.7 }, truck: { capacity: 90, speed: 1 } };
const CARAVAN_ROUTES: { [id: string]: { minutes: number; fort: string; visible: boolean } } = {
  high_pass: { minutes: 90, fort: "north_fort", visible: true }, coast_road: { minutes: 150, fort: "well_fort", visible: true },
};
const CARAVAN_DROP = 0.3;

function caravanKey(worldId: string): string {
  return worldId + "_caravans";
}

function caravanAll(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: caravanKey(worldId), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.items = v.items || {};
  return v;
}

function caravanEdit(nk: nkruntime.Nakama, worldId: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caravanKey(worldId), edit: function (v) { v.items = v.items || {}; edit(v); } }]);
}

function caravanIsland(ch: { [key: string]: any }): string {
  return String(ch.island || "kalapur");
}

function caravanTreasury(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_treasury", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

function rpcGoodsBuy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const good = String(req.good || "");
  const qty = Math.floor(Number(req.qty) || 0);
  const ch = wldChar(nk, me, worldId);
  const g = GOODS[good];
  if (!ch || !g || !(qty > 0 && qty <= 200)) {
    throw socError("Bad request.", 3);
  }
  if (g.origin !== caravanIsland(ch)) {
    throw socError("That's sold on the other island.", 7);   // goods come from their own island's depot
  }
  wldSpend(nk, me, worldId, g.price * qty, "shop", "goods:" + good);
  socCharEdit(nk, me, worldId, function (v) {
    v.goods = v.goods || {};
    const isl = caravanIsland(v);
    v.goods[isl] = v.goods[isl] || {};
    v.goods[isl][good] = Number(v.goods[isl][good] || 0) + qty;
  });
  return JSON.stringify({ ok: true });
}

function rpcCaravanLoad(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const vehicle = CARAVAN_VEHICLES[String(req.vehicle || "")];
  const route = CARAVAN_ROUTES[String(req.route || "")];
  const goods = req.goods && typeof req.goods === "object" ? req.goods : {};
  const ch = wldChar(nk, me, worldId);
  const w = wldRecord(nk, worldId);
  if (!ch || !w || !vehicle || !route || w.phase !== "after_drift") {
    throw socError("Bad request.", 3);
  }
  const from = caravanIsland(ch);
  const to = from === "kalapur" ? "al_sahra" : "kalapur";
  const cargo: { [id: string]: number } = {};
  let weight = 0;
  Object.keys(goods).forEach(function (id) {
    const q = Math.floor(Number(goods[id]) || 0);
    if (GOODS[id] && q > 0) { cargo[id] = q; weight += q * GOODS[id].weight; }
  });
  if (Object.keys(cargo).length === 0) {
    throw socError("Bad request.", 3);
  }
  if (weight > vehicle.capacity) {
    throw socError("That's more than this vehicle can carry.", 8);   // AC3: capacity
  }
  let ok = false;
  socCharEdit(nk, me, worldId, function (v) {
    const store = ((v.goods || {})[from]) || {};
    ok = Object.keys(cargo).every(function (id) { return Number(store[id] || 0) >= cargo[id]; });
    if (ok) { Object.keys(cargo).forEach(function (id) { store[id] = Number(store[id]) - cargo[id]; }); v.goods[from] = store; }
  });
  if (!ok) {
    throw socError("You don't have those goods here.", 7);
  }
  const id = nk.uuidv4();
  const now = socNow();
  const crew = socMyCrew(nk, me);
  const travel = Math.round(route.minutes / vehicle.speed * 60000);
  caravanEdit(nk, worldId, function (v) {
    v.items[id] = { id: id, owner: me, crew: crew ? crew.id : "", from: from, to: to, route: String(req.route), vehicle: String(req.vehicle), cargo: cargo,
      weight: weight, departed: now, travel: travel, escorts: [], status: "road" };
  });
  wldAppend(nk, worldId, [{ type: "caravan_departed", at: now, by: "caravan", visibility: "public", actors: crew ? [crew.id] : [], data: { route: String(req.route), from: from, crew: crew ? crew.id : "" } }]);
  return JSON.stringify({ ok: true, caravan_id: id, arrives_at: now + travel });
}

// Arrival time: NPC drivers are 20 % slower when nobody escorts (edge case: the owner logs off; the caravan goes on).
function caravanArrives(c: { [key: string]: any }): number {
  return Number(c.departed) + Number(c.travel) * ((c.escorts || []).length > 0 ? 1 : 1.2);
}

function rpcCaravanMap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const now = socNow();
  const names: { [id: string]: string } = {};
  const all = caravanAll(nk, worldId).items;
  return JSON.stringify({ caravans: Object.keys(all).map(function (k) { return all[k]; }).filter(function (c: any) {
    return c.status === "road" && CARAVAN_ROUTES[c.route].visible;
  }).map(function (c: any) {
    const arr = caravanArrives(c);
    return { caravan_id: c.id, route: c.route, from: c.from, to: c.to, vehicle: c.vehicle, crew: c.crew ? wldCrewName(nk, c.crew, names) : "",
      progress: Math.min(1, Math.round(((now - Number(c.departed)) / Math.max(1, arr - Number(c.departed))) * 100) / 100), escorts: (c.escorts || []).length };
  }) });
}

function rpcCaravanEscort(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = caravanAll(nk, worldId).items[String(req.caravan_id || "")];
  if (!c || c.status !== "road" || !wldChar(nk, me, worldId)) {
    throw socError("Bad request.", 3);
  }
  if ([c.owner].concat(c.escorts).some(function (u: string) { return isBlocked(nk, me, u); })) {
    throw socError("This caravan isn't available.", 7);
  }
  caravanEdit(nk, worldId, function (v) {
    const x = v.items[c.id];
    if (x && x.escorts.indexOf(me) < 0 && x.escorts.length < 6 && x.owner !== me) { x.escorts.push(me); }
  });
  return JSON.stringify({ ok: true });
}

function rpcCaravanAmbush(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crew = socCrew(nk, String(req.crew || ""));
  const ref = String(req.ref || "");
  if (!crew || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  let drop: { [id: string]: number } = {};
  let owner = "";
  caravanEdit(nk, worldId, function (v) {
    drop = {};
    const c = v.items[String(req.caravan_id || "")];
    v.refs = socIsArray(v.refs) ? v.refs : [];
    if (!c || c.status !== "road" || v.refs.indexOf(ref) >= 0 || c.crew === crew.id) { return; }
    v.refs = v.refs.concat([ref]).slice(-300);
    owner = c.owner;
    // AC5: the server works out the drop: the same share of every good, rounded down. No chance involved.
    Object.keys(c.cargo).forEach(function (id) {
      const d = Math.floor(Number(c.cargo[id]) * CARAVAN_DROP);
      if (d > 0) { drop[id] = d; c.cargo[id] = Number(c.cargo[id]) - d; }
    });
    c.ambushed = Number(c.ambushed || 0) + 1;
  });
  if (Object.keys(drop).length > 0) {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_crew_goods_" + crew.id, edit: function (v) {
      v.goods = v.goods || {};
      Object.keys(drop).forEach(function (id) { v.goods[id] = Number(v.goods[id] || 0) + drop[id]; });
    } }]);
    wldAppend(nk, worldId, [{ type: "caravan_ambushed", at: socNow(), by: "caravan", visibility: "public", actors: [crew.id], data: { crew: crew.id, drop: drop, owner: owner } }]);
  }
  return JSON.stringify({ ok: true, drop: drop });
}

function rpcCaravanUnload(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const now = socNow();
  const c0 = caravanAll(nk, worldId).items[String(req.caravan_id || "")];
  if (!c0 || c0.owner !== me || c0.status !== "road") {
    throw socError("Bad request.", 3);
  }
  if (now < caravanArrives(c0)) {
    throw socError("The caravan is still on the road.", 7);
  }
  let c: any = null;
  caravanEdit(nk, worldId, function (v) {
    c = null;
    const x = v.items[c0.id];
    if (x && x.status === "road") { x.status = "arrived"; x.arrivedAt = now; c = JSON.parse(JSON.stringify(x)); }
  });
  if (!c) {
    throw socError("Bad request.", 3);
  }
  // AC4: the pass tax, a share of the cargo's value at the destination: half to the treasury, half to the fort holder.
  const tr = caravanTreasury(nk, worldId);
  const rate = Math.max(0, Math.min(15, Number(tr.tax_rate === undefined ? 5 : tr.tax_rate))) / 100;
  const value = Object.keys(c.cargo).reduce(function (s, id) { return s + Number(c.cargo[id]) * goodsPrice(id, c.to); }, 0);
  const tax = Math.round(value * rate);
  let paidMoney = false;
  socCharEdit(nk, me, worldId, function (v) {
    paidMoney = Number(v.money || 0) >= tax;
    if (paidMoney) { v.money = Number(v.money) - tax; }
    v.goods = v.goods || {};
    v.goods[c.to] = v.goods[c.to] || {};
    Object.keys(c.cargo).forEach(function (id) {
      // can't pay the tax in money → the pass keeps the same share of the goods
      const q = paidMoney ? Number(c.cargo[id]) : Math.floor(Number(c.cargo[id]) * (1 - rate));
      v.goods[c.to][id] = Number(v.goods[c.to][id] || 0) + q;
    });
  });
  if (paidMoney && tax > 0) {
    wldLedgerAdd(nk, me, worldId, [{ at: now, change: -tax, balance: Number((wldChar(nk, me, worldId) || {}).money || 0), source: "pass_tax:" + c.id, reason: "toll" }]);
    wldEconDaily(nk, worldId, "out", "toll", tax, now);
    const fort = (claimRead(nk, worldId).points || {})[CARAVAN_ROUTES[c.route].fort];
    const fortCrew = fort && fort.crew ? String(fort.crew) : "";
    const toFort = fortCrew ? Math.floor(tax / 2) : 0;
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_treasury", edit: function (v) {
      v.balance = Number(v.balance || 0) + (tax - toFort);
      v.log = (socIsArray(v.log) ? v.log : []).concat([{ at: now, caravan: c.id, tax: tax, fort: toFort }]).slice(-200);
    } }]);
    if (toFort > 0) {
      bankEdit(nk, worldId, fortCrew, function (b) { b.clean = Number(b.clean) + toFort; bankEntry(b, "toll", "server", "", toFort, 0, "pass fort"); });
    }
  }
  return JSON.stringify({ ok: true, tax: tax, paid_in: paidMoney ? "money" : "goods" });
}

// The price of a good on an island: 1.5× away from its origin (AC6: origin tags drive it).
function goodsPrice(id: string, island: string): number {
  const g = GOODS[id];
  return g ? Math.round(g.price * (g.origin === island ? 1 : 1.5)) : 0;
}

function rpcGoodsSell(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const good = String(req.good || "");
  const qty = Math.floor(Number(req.qty) || 0);
  const ch = wldChar(nk, me, worldId);
  if (!ch || !GOODS[good] || qty <= 0) {
    throw socError("Bad request.", 3);
  }
  const island = caravanIsland(ch);
  let ok = false;
  socCharEdit(nk, me, worldId, function (v) {
    const store = ((v.goods || {})[island]) || {};
    ok = Number(store[good] || 0) >= qty;
    if (ok) { store[good] = Number(store[good]) - qty; v.goods[island] = store; }
  });
  if (!ok) {
    throw socError("You don't have those goods here.", 7);
  }
  const paid = wldEarn(nk, me, worldId, goodsPrice(good, island) * qty, "trade", "sell:" + good + ":" + socNow());
  return JSON.stringify({ ok: true, paid: paid, origin: GOODS[good].origin });
}

function rpcTreasurySet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);          // the Mayor sets it within bounds once DR-032 elections exist
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const rate = Math.floor(Number(req.tax_rate));
  if (!wldRecord(nk, worldId) || !(rate >= 0 && rate <= 15)) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_treasury", edit: function (v) { v.tax_rate = rate; } }]);
  socAudit(nk, admin, "treasury_set", { world: worldId, tax_rate: rate });
  return JSON.stringify({ ok: true });
}
