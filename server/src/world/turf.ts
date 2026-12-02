// Crew turf in Kalapur (SYS-W7, ₹0 code per D-203). Decision D-177. D-94 / D-200: holding pays nothing; money only
// comes from turf jobs that members actively play.
//
// Control points (data, remote config `world_turf.points`): 2–4 per district. State is the World part "points",
// changed ONLY by World events applied by SYS-W1 (AC1):
//   turf_take {point, district, name, crew}   from a match report's `world.points: [{point, crew}]` (a turf match or a
//                                             heist bonus); limits checked when applied: 3 points per crew, 1 per
//                                             district, no retake for 2 nights after losing that point
//   turf_lost {point, reason}                 upkeep unpaid or the crew disbanded (the hourly tick)
//   turf_upkeep {point, day}                  upkeep paid from the crew bank (DR-018) for that real day
//   tick                                      a point held for 3 real days becomes the crew's (`held`)
// Order: results apply in the order the matches ENDED (`at`): a report for a match that ended before the point's last
// change is ignored; two different crews' results in the same second leave the point with its owner before both.
//
//   turf_map {world_id}            → {points: [{id, district, name, crew, colour, held}], my_perks}   everyone (AC4)
//   turf_job_report {world_id, user_id, point, job, ref}   SERVERS ONLY: a member played a turf job at a point their
//                                  crew holds → World money (source turf_job, capped per real day by SYS-W10, AC3)

const TURF_POINTS_DEFAULT: { id: string; district: string; name: string; perk: string }[] = [
  { id: "pier4_depot", district: "docks", name: "Pier 4 Depot", perk: "safe_parking" },
  { id: "crane_relay", district: "docks", name: "Crane Relay", perk: "radio_relay" },
  { id: "customs_shed", district: "docks", name: "Customs Shed", perk: "stash" },
  { id: "tea_union", district: "market", name: "Tea-Stall Union Office", perk: "rumours" },
  { id: "spice_roof", district: "market", name: "Spice Rooftop", perk: "radio_relay" },
  { id: "clock_relay", district: "old_port", name: "Clock Tower Relay", perk: "radio_relay" },
  { id: "salt_godown", district: "old_port", name: "Salt Godown", perk: "stash" },
  { id: "lamp_lane", district: "old_port", name: "Lamp Lane Garage", perk: "safe_parking" },
  { id: "ferry_office", district: "harbour", name: "Ferry Office", perk: "fast_ferry" },
  { id: "net_loft", district: "harbour", name: "Net Loft", perk: "stash" },
];
const TURF_JOBS: { [job: string]: number } = { delivery: 300, guard_shift: 250 };
const TURF_COLOURS = ["#e6194b", "#3cb44b", "#ffe119", "#4363d8", "#f58231", "#911eb4", "#46f0f0", "#f032e6"];
const TURF_HOLD_MS = 3 * SOC_DAY_MS;

function turfRules(nk: nkruntime.Nakama): { points: { id: string; district: string; name: string; perk: string }[]; maxPerCrew: number;
  cooldownNights: number; upkeep: number } {
  const t = socTuneObj(socTuning(nk).world_turf);
  const list = socIsArray(t.points) ? t.points.filter(function (p: any) {
    return p && /^[a-z0-9_]{1,40}$/.test(String(p.id)) && /^[a-z0-9_]{1,40}$/.test(String(p.district));
  }).map(function (p: any) { return { id: String(p.id), district: String(p.district), name: String(p.name || p.id), perk: String(p.perk || "") }; })
    : TURF_POINTS_DEFAULT;
  return { points: list, maxPerCrew: socTuneNum(t.max_per_crew, 3, 1, 10), cooldownNights: socTuneNum(t.cooldown_nights, 2, 0, 14),
    upkeep: socTuneNum(t.upkeep, 300, 0, 100000) };
}

function turfSnap(p: any): any {
  return p ? JSON.parse(JSON.stringify(p)) : null;
}

// Applies one World event to the "points" part (pure: everything it needs is in the event). Returns undo info.
function turfApplyOne(s: { [key: string]: any }, e: { [key: string]: any }): any {
  const d = e.data || {};
  s.points = s.points || {};
  if (e.type === "tick") {
    const before: { [id: string]: any } = {};
    for (const id in s.points) {
      const p = s.points[id];
      if (p.owner && !p.held && Number(e.at) - Number(p.since) >= TURF_HOLD_MS) {
        before[id] = turfSnap(p);                    // undo only what changed: the state object stays small
        p.held = true;                               // held for 3 real days: the point is the crew's (step 3)
      }
    }
    return Object.keys(before).length > 0 ? { points: before } : null;   // nothing changed: nothing to undo
  }
  if (["turf_take", "turf_lost", "turf_upkeep", "turf_transfer"].indexOf(e.type) < 0) {
    return null;
  }
  const id = String(d.point || "");
  const cur = s.points[id] || { owner: "", district: String(d.district || ""), name: String(d.name || id), lost: {} };
  const undo = { point: id, before: turfSnap(s.points[id] || null) };
  const p = turfSnap(cur);
  p.lost = p.lost || {};
  const sec = Math.floor(Number(e.at) / 1000);
  if (e.type === "turf_take") {
    const crew = String(d.crew || "");
    const limits = d.limits || { max: 3, cooldown: 2 };
    const owned = Object.keys(s.points).filter(function (k) { return k !== id && s.points[k].owner === crew; });
    const sameDistrict = owned.some(function (k) { return s.points[k].district === p.district; });
    if (p.owner === crew || crew === "") {
      // already theirs: a successful defence, nothing changes
    } else if (Number(e.at) < Number(p.changedAt || 0)) {
      // a match that ended before the last change: the later result stands
    } else if (sec === Number(p.takenSec) && p.prev !== undefined) {
      // two crews in the same second: the point stays with its owner before both
      const prev = p.prev;
      p.owner = prev.owner; p.since = prev.since; p.held = prev.held;
      p.tie = true;
    } else if (owned.length >= Number(limits.max) || sameDistrict ||
               (p.lost[crew] !== undefined && Number(e.night) <= Number(p.lost[crew]) + Number(limits.cooldown))) {
      // over the limits (3 per crew, 1 per district) or still cooling down after losing it: ignored (step 5)
    } else {
      p.prev = { owner: p.owner, since: p.since, held: p.held === true };
      if (p.owner) { p.lost[p.owner] = Number(e.night); }
      p.owner = crew; p.since = Number(e.at); p.held = false; p.takenSec = sec; p.changedAt = Number(e.at);
      delete p.tie;
    }
  } else if (e.type === "turf_transfer") {
    // DR-053: a war treaty hands a point over as it is (held stays held), if it still fits the taker's limits.
    const crew = String(d.crew || "");
    const owned = Object.keys(s.points).filter(function (k) { return k !== id && s.points[k].owner === crew; });
    if (p.owner === String(d.from || "") && crew !== "" && owned.length < 3 && !owned.some(function (k) { return s.points[k].district === p.district; })) {
      p.owner = crew; p.changedAt = Number(e.at);
      delete p.prev;
    }
  } else if (e.type === "turf_lost") {
    if (p.owner) { p.lost[p.owner] = Number(e.night); }
    p.owner = ""; p.held = false; p.since = 0; p.changedAt = Number(e.at);
    delete p.prev;
  } else {
    p.paidDay = String(d.day || "");
  }
  if (JSON.stringify(p) === JSON.stringify(cur) && s.points[id]) {
    return null;                                   // ignored (limits, cooldown, order): nothing to undo
  }
  s.points[id] = p;
  return undo;
}

// Undo for SYS-W1 rollbacks.
function turfUndo(s: { [key: string]: any }, u: any): boolean {
  if (u && u.point !== undefined) {
    if (u.before) { s.points[u.point] = u.before; } else { delete s.points[u.point]; }
    return true;
  }
  if (u && u.points) {
    for (const id in u.points) { s.points[id] = u.points[id]; }
    return true;
  }
  return false;
}

// A match report's `world.points` → turf_take events (called by wldFromMatch).
function turfEventsFromMatch(nk: nkruntime.Nakama, b: { [key: string]: any }, at: number, by: string): any[] {
  const rules = turfRules(nk);
  const out: any[] = [];
  (socIsArray(b.points) ? b.points : []).slice(0, 10).forEach(function (t: any) {
    const p = rules.points.filter(function (x) { return t && x.id === String(t.point); })[0];
    if (p && /^[A-Za-z0-9_-]{1,64}$/.test(String(t.crew))) {
      out.push({ type: "turf_take", at: at, by: by, visibility: "public", actors: [String(t.crew)],
        data: { point: p.id, district: p.district, name: p.name, crew: String(t.crew), limits: { max: rules.maxPerCrew, cooldown: rules.cooldownNights } } });
    }
  });
  return out;
}

// The hourly tick's turf work (AC2): disbanded crews lose their points; held points pay upkeep once per real day
// from the crew bank, or go neutral. Appends events; SYS-W1 applies them.
function turfTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const rules = turfRules(nk);
  const pts = wldPart(nk, worldId, "points").points || {};
  const day = socDay(now);
  const events: any[] = [];
  Object.keys(pts).forEach(function (id) {
    const p = pts[id];
    if (!p.owner) { return; }
    const crew = socCrew(nk, String(p.owner));
    if (!crew) {
      events.push({ type: "turf_lost", at: now, by: "tick", visibility: "public", actors: [String(p.owner)], data: { point: id, name: p.name, reason: "disbanded" } });
      return;
    }
    if (!p.held || p.paidDay === day) { return; }
    let paid = false;
    if (rules.upkeep === 0) {
      paid = true;
    } else {
      bankEdit(nk, worldId, crew.id, function (v) {
        const ref = "upkeep:" + id + ":" + day;
        const refs: string[] = socIsArray(v.refs) ? v.refs : [];
        paid = refs.indexOf(ref) >= 0;                // already paid (a tick repeated)
        if (paid || Number(v.clean) < rules.upkeep) { return; }
        v.clean = Number(v.clean) - rules.upkeep;
        v.refs = refs.concat([ref]).slice(-200);
        bankEntry(v, "upkeep", "server", "", -rules.upkeep, 0, String(p.name));
        paid = true;
      });
    }
    events.push(paid ? { type: "turf_upkeep", at: now, by: "tick", visibility: "crew", actors: [crew.id], data: { point: id, day: day } }
      : { type: "turf_lost", at: now, by: "tick", visibility: "public", actors: [crew.id], data: { point: id, name: p.name, reason: "upkeep" } });
  });
  if (events.length > 0) {
    wldAppend(nk, worldId, events);
  }
}

// Does `user`'s crew hold (3 days+) a point with this perk in the World? For gated perks.
function socTurfPerk(nk: nkruntime.Nakama, user: string, worldId: string, perk: string): boolean {
  const c = socMyCrew(nk, user);
  if (!c) { return false; }
  const pts = wldPart(nk, worldId, "points").points || {};
  return turfRules(nk).points.some(function (x) { return x.perk === perk && pts[x.id] && pts[x.id].owner === c.id && pts[x.id].held === true; });
}

function rpcTurfMap(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const pts = wldPart(nk, worldId, "points").points || {};
  const my = socMyCrew(nk, me);
  const names: { [id: string]: string } = {};
  const points = turfRules(nk).points.map(function (x) {
    const st = pts[x.id] || {};
    const owner = String(st.owner || "");
    const c = owner ? socCrew(nk, owner) : null;
    return { id: x.id, district: x.district, name: x.name, crew: c ? c.name : "", colour: c ? TURF_COLOURS[socHash(owner, TURF_COLOURS.length)] : "",
      held: st.held === true, mine: my !== null && owner === my.id };
  });
  const perks = turfRules(nk).points.filter(function (x) { return my && pts[x.id] && pts[x.id].owner === my.id && pts[x.id].held === true; })
    .map(function (x) { return x.perk; });
  return JSON.stringify({ points: points, my_perks: perks });
}

function rpcTurfJobReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const point = String(req.point || "");
  const base = TURF_JOBS[String(req.job || "")];
  const ref = String(req.ref || "");
  const w = wldRecord(nk, worldId);
  if (!w || user === "" || base === undefined || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref) || !wldChar(nk, user, worldId)) {
    throw socError("Bad request.", 3);
  }
  const st = (wldPart(nk, worldId, "points").points || {})[point];
  const c = socMyCrew(nk, user);
  if (!st || !c || st.owner !== c.id || st.held !== true) {
    return JSON.stringify({ ok: true, paid: 0 });     // only at a point the member's crew holds
  }
  let fresh = false;
  socCharEdit(nk, user, worldId, function (v) {
    const refs: string[] = socIsArray(v.turf_refs) ? v.turf_refs : [];
    fresh = refs.indexOf(ref) < 0;
    v.turf_refs = fresh ? refs.concat([ref]).slice(-200) : refs;
  });
  if (!fresh) {
    return JSON.stringify({ ok: true, paid: 0 });
  }
  const now = socNow();
  const n = nightAt(w, now);
  const pay = Math.round(base * Math.max(0, Math.min(3, Number(nightPhase(n.cfg, nightCityTime(n, now).minutes).reward || 1))));
  const paid = wldEarn(nk, user, worldId, pay, "turf_job", ref);   // capped per real day (AC3)
  return JSON.stringify({ ok: true, paid: paid });
}
