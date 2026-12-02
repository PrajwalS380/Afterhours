// Businesses: property, staff, shifts, upkeep, laundering and audits (DR-071, ₹0 code per D-203). Decision D-189.
//
//   property_list {world_id}                       → {properties: [{id, district, name, kind, price, owner, open}]}
//   property_buy {world_id, property_id}           caps: 2 per player, 6 per crew (AC1); two buyers at once: one wins,
//                                                  the other is refunded
//   property_sell {world_id, property_id}          back to the market at 70 % of its value (no player-to-player trade, AC7)
//   business_get {world_id, property_id}           owner / staff: staff, laundering today, the next audit threshold
//   staff_hire {world_id, property_id, worker, role, pay} → an offer; pay ≥ the minimum for the role (economy dials)
//   staff_accept {world_id, property_id}  /  staff_quit {world_id, property_id}  (any time)  /  staff_fire (owner)
//   shift_start {world_id, property_id}            a worker starts a shift: the owner's pay is ESCROWED now (AC2)
//   shift_report {world_id, shift_id, done, ref}   SERVERS ONLY: completed → the worker is paid from escrow;
//                                                  not completed → the escrow returns to the owner
//   staff_rate {world_id, property_id, user, stars}   owner ↔ worker, after a completed shift
//   business_income_report {world_id, property_id, kind, amount, ref}   SERVERS ONLY: income only from completed
//                                                  jobs, deliveries and contracts (source "business", capped, AC5)
//   launder {world_id, property_id, amount}        dirty → clean in one write (AC4): per business per real day at most
//                                                  20 % of the owner's dirty money; audits at volume thresholds shown in
//                                                  business_get (no random roll, D-93 / D-200)
// The World tick (daily part): upkeep 5 % of value per week from the owner, 3 days' grace, then closure with a notice
// (AC3); owners inactive 30 days get a notice, and 7 days later the property returns to the market; banned owners'
// businesses close and running shifts are paid out from escrow. No casino kinds exist (AC6). Fictional names.

const BIZ_PROPERTIES: { id: string; district: string; name: string; kind: string; price: number }[] = [
  { id: "docks_tea_stall", district: "docks", name: "Pier Chai Corner", kind: "tea_stall", price: 8000 },
  { id: "docks_garage", district: "docks", name: "Crane Lane Garage", kind: "garage", price: 15000 },
  { id: "market_cloth", district: "market", name: "Indigo Cloth House", kind: "shop", price: 12000 },
  { id: "market_courier", district: "market", name: "Night Runner Couriers", kind: "courier", price: 10000 },
  { id: "oldport_cafe", district: "old_port", name: "Clocktower Cafe", kind: "cafe", price: 11000 },
  { id: "oldport_print", district: "old_port", name: "Salt Press Printing", kind: "workshop", price: 14000 },
  { id: "harbour_nets", district: "harbour", name: "Tidemark Net Works", kind: "workshop", price: 9000 },
  { id: "harbour_cold", district: "harbour", name: "Monsoon Cold Storage", kind: "warehouse", price: 18000 },
];
const BIZ_KINDS = ["tea_stall", "garage", "shop", "courier", "cafe", "workshop", "warehouse"];   // no casinos, ever (D-93)
const BIZ_ROLES: { [role: string]: number } = { cashier: 200, mechanic: 250, guard: 220, courier: 180, cook: 200 };
const BIZ_AUDIT_STEPS = [10000, 25000, 50000, 100000];
const BIZ_SHIFT_MS = 2 * 3600000;

function bizKey(worldId: string): string {
  return worldId + "_props";
}

function bizState(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: bizKey(worldId), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.props = v.props || {};
  return v;
}

function bizMinPay(nk: nkruntime.Nakama, worldId: string, role: string): number {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_dials", userId: SYSTEM_USER }]);
  const dials = got.length > 0 ? socPlain(got[0].value) : {};
  return socTuneNum(socTuneObj(dials.min_pay)[role], BIZ_ROLES[role], 0, 100000);   // set by the economy monitor (DR-072)
}

function bizProperty(id: string): { id: string; district: string; name: string; kind: string; price: number } | null {
  return BIZ_PROPERTIES.filter(function (p) { return p.id === id && BIZ_KINDS.indexOf(p.kind) >= 0; })[0] || null;
}

function rpcPropertyList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const st = bizState(nk, worldId).props;
  return JSON.stringify({ properties: BIZ_PROPERTIES.map(function (p) {
    const s = st[p.id] || {};
    return { id: p.id, district: p.district, name: p.name, kind: p.kind, price: p.price,
      owner: s.owner ? String(socRead(nk, s.owner, "profile").username || "") : "", open: !!s.owner && s.closed !== true };
  }) });
}

function rpcPropertyBuy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRequireNoBan(nk, me, "world");
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const p = bizProperty(String(req.property_id || ""));
  if (!p || !wldRecord(nk, worldId) || !wldChar(nk, me, worldId)) {
    throw socError("Bad request.", 3);
  }
  const st = bizState(nk, worldId).props;
  const crew = socMyCrew(nk, me);
  const mates = crew ? (crew.members || []).map(function (m: any) { return String(m.id); }) : [me];
  const mine = Object.keys(st).filter(function (k) { return st[k].owner === me; }).length;
  const crewOwned = Object.keys(st).filter(function (k) { return mates.indexOf(st[k].owner) >= 0; }).length;
  if (mine >= 2 || crewOwned >= 6) {
    throw socError("You already own as many businesses as allowed.", 8);   // AC1
  }
  if (st[p.id] && st[p.id].owner) {
    throw socError("Someone already owns this.", 7);
  }
  wldSpend(nk, me, worldId, p.price, "property", "buy:" + p.id);
  let won = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: bizKey(worldId), edit: function (v) {
    v.props = v.props || {};
    won = !(v.props[p.id] && v.props[p.id].owner);
    if (won) { v.props[p.id] = { owner: me, boughtAt: socNow(), value: p.price, staff: {}, offers: {}, shifts: {}, laundered: {}, volume: 0, audits: 0 }; }
  } }]);
  if (!won) {
    wldPayTo(nk, me, worldId, p.price, "refund:" + p.id, "property refund");   // edge case: the other buyer was first
    throw socError("Someone already owns this.", 7);
  }
  return JSON.stringify({ ok: true });
}

function bizMine(nk: nkruntime.Nakama, me: string, worldId: string, id: string, owner: boolean): { [key: string]: any } {
  const s = bizState(nk, worldId).props[id];
  if (!s || !s.owner || (owner && s.owner !== me) || (!owner && s.owner !== me && !(s.staff || {})[me])) {
    throw socError("That isn't your business.", 7);
  }
  return s;
}

function bizEdit(nk: nkruntime.Nakama, worldId: string, id: string, edit: (s: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: bizKey(worldId), edit: function (v) {
    v.props = v.props || {};
    if (v.props[id]) { edit(v.props[id]); }
  } }]);
}

function rpcPropertySell(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  const s = bizMine(nk, me, worldId, id, true);
  const back = Math.floor(Number(s.value) * 0.7);
  bizRelease(nk, worldId, id, "sold");
  wldPayTo(nk, me, worldId, back, "sell:" + id, "property sold to the market");
  return JSON.stringify({ ok: true, got: back });
}

// Back to the market: running shifts are paid out from escrow (workers never lose pay), then the record goes.
function bizRelease(nk: nkruntime.Nakama, worldId: string, id: string, reason: string): void {
  let shifts: any[] = [];
  let owner = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: bizKey(worldId), edit: function (v) {
    const s = (v.props || {})[id];
    shifts = [];
    if (!s) { return; }
    owner = s.owner;
    shifts = Object.keys(s.shifts || {}).map(function (k) { return s.shifts[k]; }).filter(function (x: any) { return x.state === "running"; });
    delete v.props[id];
  } }]);
  shifts.forEach(function (x) { wldPayTo(nk, x.worker, worldId, Number(x.pay), "shift:" + x.id, "shift paid at closure"); });
  if (owner) {
    wldAppend(nk, worldId, [{ type: "business_closed", at: socNow(), by: "business", visibility: "private", actors: [owner], data: { property: id, reason: reason } }]);
  }
}

function rpcBusinessGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const s = bizMine(nk, me, worldId, String(req.property_id || ""), false);
  const day = socDay(socNow());
  const next = BIZ_AUDIT_STEPS.filter(function (x) { return x > Number(s.volume || 0); })[0];
  const out: { [key: string]: any } = { staff: Object.keys(s.staff || {}).map(function (u) { return { name: String(socRead(nk, u, "profile").username || ""), role: s.staff[u].role, pay: s.staff[u].pay }; }),
    closed: s.closed === true, upkeep_due: Math.round(Number(s.value) * 0.05) };
  if (s.owner === me) {
    out.laundered_today = Number((s.laundered || {})[day] || 0);
    out.launder_volume = Number(s.volume || 0);
    out.next_audit_at = next === undefined ? null : next;   // shown before it happens (D-200: no surprise rolls)
  }
  return JSON.stringify(out);
}

function rpcStaffHire(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  bizMine(nk, me, worldId, id, true);
  const worker = targetFrom(JSON.stringify({ target: req.worker }), me);
  const role = String(req.role || "");
  const pay = Math.floor(Number(req.pay) || 0);
  if (BIZ_ROLES[role] === undefined || !wldChar(nk, worker, worldId)) {
    throw socError("Bad request.", 3);
  }
  if (isBlocked(nk, me, worker)) {
    throw socError("This player isn't available.", 7);
  }
  if (pay < bizMinPay(nk, worldId, role)) {
    throw socError("That's below the minimum pay for this role.", 3);
  }
  bizEdit(nk, worldId, id, function (s) { s.offers = s.offers || {}; s.offers[worker] = { role: role, pay: pay, at: socNow() }; });
  return JSON.stringify({ ok: true });
}

function rpcStaffAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  let ok = false;
  bizEdit(nk, worldId, id, function (s) {
    const o = (s.offers || {})[me];
    ok = !!o && !isBlocked(nk, me, s.owner);
    if (ok) { s.staff = s.staff || {}; s.staff[me] = { role: o.role, pay: o.pay, since: socNow(), ratings: [] }; delete s.offers[me]; }
  });
  if (!ok) {
    throw socError("That offer isn't open.", 5);
  }
  return JSON.stringify({ ok: true });
}

function rpcStaffQuit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  bizEdit(nk, String(req.world_id || ""), String(req.property_id || ""), function (s) { if (s.staff) { delete s.staff[me]; } });
  return JSON.stringify({ ok: true });                // any time, no penalty
}

function rpcStaffFire(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  bizMine(nk, me, worldId, id, true);
  const worker = socUserIdFrom(req, "worker");
  bizEdit(nk, worldId, id, function (s) { if (s.staff) { delete s.staff[worker]; } });
  return JSON.stringify({ ok: true });
}

function rpcShiftStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  const s = bizMine(nk, me, worldId, id, false);
  const job = (s.staff || {})[me];
  if (!job || s.closed === true) {
    throw socError("That isn't your business.", 7);
  }
  if (Object.keys(s.shifts || {}).some(function (k) { return s.shifts[k].worker === me && s.shifts[k].state === "running"; })) {
    throw socError("You're already on a shift.", 7);
  }
  // AC2: the owner's money for this shift is taken into escrow now, so the work can't go unpaid.
  let held = false;
  socCharEdit(nk, s.owner, worldId, function (v) {
    held = Number(v.money || 0) >= Number(job.pay);
    if (held) { v.money = Number(v.money) - Number(job.pay); }
  });
  if (!held) {
    throw socError("The owner can't pay this shift right now.", 8);
  }
  const sid = nk.uuidv4();
  wldLedgerAdd(nk, s.owner, worldId, [{ at: socNow(), change: -Number(job.pay), balance: Number((wldChar(nk, s.owner, worldId) || {}).money || 0), source: "shift_escrow:" + sid, reason: "shift pay held" }]);
  bizEdit(nk, worldId, id, function (b) {
    b.shifts = b.shifts || {};
    b.shifts[sid] = { id: sid, worker: me, pay: job.pay, at: socNow(), state: "running" };
  });
  return JSON.stringify({ ok: true, shift_id: sid, pay: job.pay });
}

function rpcShiftReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const sid = String(req.shift_id || "");
  let shift: any = null;
  let owner = "";
  const st = bizState(nk, worldId).props;
  const pid = Object.keys(st).filter(function (k) { return (st[k].shifts || {})[sid]; })[0];
  if (!pid) {
    throw socError("Bad request.", 3);
  }
  bizEdit(nk, worldId, pid, function (s) {
    shift = null;
    const x = s.shifts[sid];
    if (!x || x.state !== "running") { return; }
    x.state = req.done === true ? "paid" : "returned";
    x.endedAt = socNow();
    shift = JSON.parse(JSON.stringify(x));
    owner = s.owner;
  });
  if (!shift) {
    return JSON.stringify({ ok: true, paid: 0 });
  }
  if (shift.state === "paid") {
    wldPayTo(nk, shift.worker, worldId, Number(shift.pay), "shift:" + sid, "shift pay");
  } else {
    wldPayTo(nk, owner, worldId, Number(shift.pay), "shift_return:" + sid, "shift pay returned");
  }
  return JSON.stringify({ ok: true, paid: shift.state === "paid" ? shift.pay : 0 });
}

function rpcStaffRate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  const other = socUserIdFrom(req, "user");
  const stars = Math.floor(Number(req.stars) || 0);
  const s = bizMine(nk, me, worldId, id, false);
  const pair = me === s.owner ? other : s.owner;
  const worker = me === s.owner ? other : me;
  const worked = Object.keys(s.shifts || {}).some(function (k) { return s.shifts[k].worker === worker && s.shifts[k].state === "paid"; });
  if (stars < 1 || stars > 5 || pair !== other || !worked) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ userId: other, key: "work_rating", edit: function (v) {
    v.by = v.by || {};
    v.by[me] = stars;                                  // one rating per person, updated
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcBusinessIncomeReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  const ref = String(req.ref || "");
  const s = bizState(nk, worldId).props[id];
  if (!s || !s.owner || ["job", "delivery", "contract"].indexOf(String(req.kind || "")) < 0 || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref)) {
    throw socError("Bad request.", 3);
  }
  if (s.closed === true) {
    return JSON.stringify({ ok: true, paid: 0 });
  }
  let fresh = false;
  bizEdit(nk, worldId, id, function (b) {
    b.refs = socIsArray(b.refs) ? b.refs : [];
    fresh = b.refs.indexOf(ref) < 0;
    if (fresh) { b.refs = b.refs.concat([ref]).slice(-300); }
  });
  const paid = fresh ? wldEarn(nk, s.owner, worldId, Math.max(0, Math.min(5000, Math.floor(Number(req.amount) || 0))), "business", ref) : 0;
  return JSON.stringify({ ok: true, paid: paid });
}

function rpcLaunder(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.property_id || "");
  const amount = Math.floor(Number(req.amount) || 0);
  const s = bizMine(nk, me, worldId, id, true);
  if (amount <= 0 || s.closed === true) {
    throw socError("Bad request.", 3);
  }
  const day = socDay(socNow());
  const already = Number((s.laundered || {})[day] || 0);
  // AC4: 20 % of the owner's dirty money per business per real day, converted in ONE character write.
  let done = 0;
  let balance = 0;
  socCharEdit(nk, me, worldId, function (v) {
    done = 0;
    const dirty = Number(v.dirty || 0);
    const limit = Math.floor((dirty + already) * 0.2) - already;
    done = Math.max(0, Math.min(amount, limit, dirty));
    v.dirty = dirty - done;
    v.money = Number(v.money || 0) + done;
    balance = v.money;
  });
  if (done <= 0) {
    throw socError("That's over today's laundering limit for this business.", 8);
  }
  wldLedgerAdd(nk, me, worldId, [{ at: socNow(), change: done, balance: balance, source: "launder:" + id, reason: "laundered" }]);
  let audits: number[] = [];
  bizEdit(nk, worldId, id, function (b) {
    b.laundered = b.laundered || {};
    b.laundered[day] = Number(b.laundered[day] || 0) + done;
    for (const k in b.laundered) { if (k < socDay(socNow() - 14 * SOC_DAY_MS)) { delete b.laundered[k]; } }
    const before = Number(b.volume || 0);
    b.volume = before + done;
    audits = BIZ_AUDIT_STEPS.filter(function (x) { return before < x && b.volume >= x; });   // thresholds, never chance
    b.audits = Number(b.audits || 0) + audits.length;
  });
  audits.forEach(function (x) {
    // The audit is logged; the police see it and can build a case (DR-059); the owner's Heat rises.
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_audits", edit: function (v) {
      v.items = (socIsArray(v.items) ? v.items : []).concat([{ property: id, owner: me, threshold: x, at: socNow() }]).slice(-500);
    } }]);
    wldAppend(nk, worldId, [{ type: "business_audit", at: socNow(), by: "business", visibility: "staff", actors: [me], data: { property: id, threshold: x } }]);
    rpcHeatEvent({ env: {}, node: "" } as any, logger, nk, JSON.stringify({ world_id: worldId, user_id: me, crime: "laundering", ref: "audit:" + id + ":" + x }));
  });
  return JSON.stringify({ ok: true, laundered: done, audits: audits.length });
}

// Daily (from the World tick): upkeep with grace, inactive owners, banned owners.
function wldBusinessTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const st = bizState(nk, worldId).props;
  Object.keys(st).forEach(function (id) {
    const s = st[id];
    if (!s.owner) { return; }
    if (hasBan(nk, s.owner, "world") || hasBan(nk, s.owner, "all")) {
      bizRelease(nk, worldId, id, "owner banned");      // edge case: staff paid out from escrow
      return;
    }
    const ch = wldChar(nk, s.owner, worldId);
    const idle = now - Number(ch ? ch.lastSeen || 0 : 0);
    if (idle >= 30 * SOC_DAY_MS && !s.abandonNotice) {
      bizEdit(nk, worldId, id, function (b) { b.abandonNotice = now; });
      wldAppend(nk, worldId, [{ type: "business_notice", at: now, by: "business", visibility: "private", actors: [s.owner], data: { property: id, reason: "inactive" } }]);
    } else if (s.abandonNotice && idle < 30 * SOC_DAY_MS) {
      bizEdit(nk, worldId, id, function (b) { delete b.abandonNotice; });
    } else if (s.abandonNotice && now - Number(s.abandonNotice) >= 7 * SOC_DAY_MS) {
      bizRelease(nk, worldId, id, "abandoned");
      return;
    }
    // Upkeep: 5 % of value once a week (charged on the weekly anniversary of the purchase).
    const weeks = Math.floor((now - Number(s.boughtAt)) / (7 * SOC_DAY_MS));
    if (weeks > Number(s.upkeepWeeks || 0)) {
      const due = Math.round(Number(s.value) * 0.05);
      let paid = false;
      try { wldSpend(nk, s.owner, worldId, due, "upkeep", "biz:" + id + ":" + weeks); paid = true; } catch (e) { paid = false; }
      if (paid) {
        bizEdit(nk, worldId, id, function (b) { b.upkeepWeeks = weeks; delete b.unpaidSince; b.closed = false; });
      } else if (!s.unpaidSince) {
        bizEdit(nk, worldId, id, function (b) { b.unpaidSince = now; });
        wldAppend(nk, worldId, [{ type: "business_notice", at: now, by: "business", visibility: "private", actors: [s.owner], data: { property: id, reason: "upkeep_due" } }]);
      } else if (now - Number(s.unpaidSince) >= 3 * SOC_DAY_MS) {
        bizRelease(nk, worldId, id, "upkeep unpaid");   // AC3: closure after the grace period, with notices
      }
    }
    // Shifts nobody reported for 2 hours go back to the owner.
    Object.keys(s.shifts || {}).forEach(function (k) {
      const x = s.shifts[k];
      if (x.state === "running" && now - Number(x.at) > BIZ_SHIFT_MS + 3600000) {
        rpcShiftReport({ env: {}, node: "" } as any, { info: function () {}, warn: function () {}, error: function () {} } as any, nk,
          JSON.stringify({ world_id: worldId, shift_id: k, done: false }));
      }
    });
  });
}
