// Running a business through action (DR-070 part 1, Lead, D-1124). DR-071 owns property, staff and laundering; this
// adds what the owner and staff DO there, and the property's fortifications.
//   business_life {world_id, property_id}     owner / staff → {kind, loops: [{id, pay, min_s, max_s, left_today}],
//                                             fortify: {upgrade: true}, upgrades: [{id, price, effect}], defence}
//   business_loop_start {world_id, property_id, loop} owner / staff → {loop_id}   one loop at a time per person
//   business_loop_finish {world_id, loop_id, done}    → {paid}   counts only between the loop's min and max time on the
//                                             server's clock; pays the OWNER as business income (source "business",
//                                             the daily cap and the economy dials apply, DR-072) (AC2: income only from
//                                             actions; an idle business earns nothing)
//   business_fortify {world_id, property_id, upgrade} owner → {fortify}   World money (sink "property")
//   business_defence {world_id, property_id, from_h, to_h} owner → {defence}   the hours raids may be fought (part 3:
//                                             outside them a raid is a search with no fight, the edge case)
// Edge case (farming): each loop counts at most BIZ_LOOP_DAY times per business per real day.
// Two loops per kind (AC3). No casino or betting loops exist (AC6). Fictional names only (AC7).

const BIZ_LOOPS: { [kind: string]: { [loop: string]: { min: number; max: number; pay: number } } } = {
  garage: { repair: { min: 60, max: 240, pay: 600 }, tune: { min: 90, max: 300, pay: 800 } },
  tea_stall: { supply: { min: 60, max: 300, pay: 450 }, delivery: { min: 45, max: 240, pay: 550 } },
  cafe: { supply: { min: 60, max: 300, pay: 500 }, delivery: { min: 45, max: 240, pay: 600 } },
  shop: { tailor: { min: 60, max: 240, pay: 550 }, restock: { min: 60, max: 300, pay: 450 } },
  courier: { delivery: { min: 45, max: 240, pay: 650 }, escort: { min: 90, max: 360, pay: 800 } },
  workshop: { repair: { min: 60, max: 240, pay: 600 }, supply: { min: 60, max: 300, pay: 450 } },
  warehouse: { stocktake: { min: 60, max: 240, pay: 500 }, guard: { min: 120, max: 360, pay: 700 } },
};
const BIZ_LOOP_DAY = 3;
const BIZ_LOOP_GRACE_MS = 2000;                  // network grace on the minimum
const BIZ_UPGRADES: { [id: string]: { price: number; effect: string } } = {
  shutters: { price: 3000, effect: "Steel shutters: attackers need longer to break in." },
  cameras: { price: 2500, effect: "Cameras: you see raiders coming; defenders get a warning." },
  hidden_room: { price: 5000, effect: "A hidden room: evidence moved there is safe from a search." },
  escape_exit: { price: 4000, effect: "An escape exit at the back: a way out when a raid goes badly." },
  safe: { price: 3500, effect: "A safe: dirty money inside can't be seized in a robbery." },
};

function bizLifeCtx(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { me: string; worldId: string; req: any } {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId) || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  return { me: me, worldId: worldId, req: req };
}

function bizLoopsLeft(s: { [key: string]: any }, kind: string, day: string): { [loop: string]: number } {
  const used = (s.loopDays && s.loopDays.day === day) ? (s.loopDays.by || {}) : {};
  const out: { [loop: string]: number } = {};
  Object.keys(BIZ_LOOPS[kind] || {}).forEach(function (l) { out[l] = Math.max(0, BIZ_LOOP_DAY - Number(used[l] || 0)); });
  return out;
}

function rpcBusinessLife(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const id = String(s.req.property_id || "");
  const b = bizMine(nk, s.me, s.worldId, id, false);
  const p = bizProperty(id);
  const kind = p ? p.kind : "";
  const left = bizLoopsLeft(b, kind, socDay(socNow()));
  return JSON.stringify({
    kind: kind, name: p ? p.name : "", owner: b.owner === s.me, closed: b.closed === true,
    loops: Object.keys(BIZ_LOOPS[kind] || {}).map(function (l) {
      const d = BIZ_LOOPS[kind][l];
      return { id: l, pay: d.pay, min_s: d.min, max_s: d.max, left_today: left[l] };
    }),
    fortify: b.fortify || {},
    upgrades: Object.keys(BIZ_UPGRADES).map(function (u) { return { id: u, price: BIZ_UPGRADES[u].price, effect: BIZ_UPGRADES[u].effect }; }),
    defence: b.defence || null,
    repair_due: Number(b.repairDue || 0),
  });
}

function rpcBusinessLoopStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const id = String(s.req.property_id || "");
  const loop = String(s.req.loop || "");
  const b = bizMine(nk, s.me, s.worldId, id, false);
  const p = bizProperty(id);
  if (!p || !BIZ_LOOPS[p.kind] || !BIZ_LOOPS[p.kind][loop]) {
    throw socError("Bad request.", 3);
  }
  if (b.closed === true) {
    throw socError("The business is closed.", 9);
  }
  if (Number(b.repairDue || 0) > 0) {
    throw socError("Fix the raid damage first (Business page).", 9);   // D-1126
  }
  const now = socNow();
  if (bizLoopsLeft(b, p.kind, socDay(now))[loop] <= 0) {
    throw socError("That's done for today. Come back tomorrow.", 8);   // edge case: farming
  }
  const loopId = nk.uuidv4();
  bizEdit(nk, s.worldId, id, function (v) {
    v.loopsActive = v.loopsActive && typeof v.loopsActive === "object" ? v.loopsActive : {};
    Object.keys(v.loopsActive).forEach(function (k) { if (v.loopsActive[k].user === s.me) { delete v.loopsActive[k]; } });   // one at a time
    v.loopsActive[loopId] = { user: s.me, loop: loop, at: now };
  });
  socUpdate(nk, [{ userId: s.me, key: "biz_loop", edit: function (v) { v.id = loopId; v.world = s.worldId; v.property = id; } }]);
  return JSON.stringify({ loop_id: loopId });
}

function rpcBusinessLoopFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const loopId = String(s.req.loop_id || "");
  const mine = socRead(nk, s.me, "biz_loop");
  if (String(mine.id || "") !== loopId || String(mine.world || "") !== s.worldId) {
    throw socError("That job isn't yours.", 9);
  }
  const id = String(mine.property);
  const p = bizProperty(id);
  const now = socNow();
  let problem: any = null;
  let pay = 0;
  let owner = "";
  bizEdit(nk, s.worldId, id, function (v) {
    problem = null;
    pay = 0;
    const act = (v.loopsActive || {})[loopId];
    if (!act || act.user !== s.me || !p) {
      problem = socError("That job isn't yours.", 9);
      return;
    }
    delete v.loopsActive[loopId];
    if (s.req.done !== true) { return; }                 // given up: nothing paid, nothing counted
    const d = BIZ_LOOPS[p.kind][String(act.loop)];
    const took = now - Number(act.at);
    if (took < d.min * 1000 - BIZ_LOOP_GRACE_MS) {
      v.loopsActive[loopId] = act;                     // not yet: the phone can try again in a moment
      problem = socError("Not finished yet.", 9);
      return;
    }
    if (took > d.max * 1000) {
      problem = socError("Too slow: the customer left.", 9);
      return;
    }
    const day = socDay(now);
    v.loopDays = v.loopDays && v.loopDays.day === day ? v.loopDays : { day: day, by: {} };
    if (Number(v.loopDays.by[act.loop] || 0) >= BIZ_LOOP_DAY) { return; }
    v.loopDays.by[act.loop] = Number(v.loopDays.by[act.loop] || 0) + 1;
    pay = v.closed === true ? 0 : d.pay;
    owner = String(v.owner);
  });
  if (problem) { throw problem; }
  socUpdate(nk, [{ userId: s.me, key: "biz_loop", edit: function (v) { v.id = ""; } }]);
  const paid = pay > 0 ? wldEarn(nk, owner, s.worldId, pay, "business", "loop:" + loopId) : 0;
  return JSON.stringify({ paid: paid, to_owner: owner !== s.me });
}

function rpcBusinessFortify(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const id = String(s.req.property_id || "");
  const up = String(s.req.upgrade || "");
  const b = bizMine(nk, s.me, s.worldId, id, true);
  if (!BIZ_UPGRADES[up]) {
    throw socError("Bad request.", 3);
  }
  if ((b.fortify || {})[up]) {
    throw socError("Already built.", 9);
  }
  wldSpend(nk, s.me, s.worldId, BIZ_UPGRADES[up].price, "property", "fortify:" + id + ":" + up);
  let out: any = {};
  bizEdit(nk, s.worldId, id, function (v) {
    v.fortify = v.fortify && typeof v.fortify === "object" ? v.fortify : {};
    v.fortify[up] = true;
    v.value = Number(v.value || 0) + Math.floor(BIZ_UPGRADES[up].price / 2);   // half the cost adds to its sale value
    out = v.fortify;
  });
  return JSON.stringify({ fortify: out });
}

function rpcBusinessDefence(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = bizLifeCtx(ctx, nk, payload);
  const id = String(s.req.property_id || "");
  bizMine(nk, s.me, s.worldId, id, true);
  const from = Math.floor(Number(s.req.from_h));
  const to = Math.floor(Number(s.req.to_h));
  if (!(from >= 0 && from < 24 && to >= 0 && to < 24) || from === to) {
    throw socError("Pick two different hours.", 3);
  }
  const span = (to - from + 24) % 24;
  if (span < 2 || span > 8) {
    throw socError("Defence hours are 2 to 8 hours a day.", 3);
  }
  let out: any = null;
  bizEdit(nk, s.worldId, id, function (v) { v.defence = { from_h: from, to_h: to }; out = v.defence; });
  return JSON.stringify({ defence: out });
}
