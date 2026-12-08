// The World's event calendar (DR-068, ₹0 code per D-203; event gameplay is DR-067 / DR-069). Decision D-1000.
//
// Each World has a yearly calendar worked out from its seed (AC1): the Night of Ten Thousand Lamps (once a year,
// late Oct – mid Nov), the Grand Run season (two weeks in Feb–Mar), a Blackout night each month, a Purge night each
// quarter, and about one seeded disaster a month (floods in the monsoon, fires otherwise). Events never overlap, except
// designed combos (a Blackout during the Grand Run). Announced events show from days ahead; disasters are surprises with
// a 5-minute warning.
//   calendar_get {world_id, days?}    → {events: [{id, kind, name, start, end, districts?}]}   what players may know now
//   calendar_pause {world_id, on, reason}  (admins) the sensitivity switch: no new disaster or Purge starts (AC4)
// The hourly World tick (and a read) starts and ends events; their outcomes go through districts.ts (AC5).

interface CalEvent { id: string; kind: string; start: number; end: number; announce: number; districts: string[] }

const CAL_IST = 330 * 60000;
const CAL_NIGHT_HOURS = 4;
const CAL_DISTRICTS = ["docks", "market", "old_port", "harbour", "rail", "temple"];
const CAL_NAMES: { [kind: string]: string } = { lamps: "The Night of Ten Thousand Lamps", grand_run: "The Grand Run", blackout: "The Blackout",
  purge: "The Purge", flood: "Flood", fire: "Fire" };
const CAL_COMBOS: string[][] = [["grand_run", "blackout"]];

// 8 PM IST on a day (year, 0-based day of the year).
function calNight(year: number, day: number): number {
  return Date.UTC(year, 0, 1) + day * SOC_DAY_MS + 20 * 3600000 - CAL_IST;
}

function calOverlaps(a: CalEvent, b: CalEvent): boolean {
  if (a.start >= b.end || b.start >= a.end) { return false; }
  return !CAL_COMBOS.some(function (c) { return (c[0] === a.kind && c[1] === b.kind) || (c[0] === b.kind && c[1] === a.kind); });
}

// The calendar of one year (pure, deterministic per seed, AC1).
function calYear(seed: string, year: number): CalEvent[] {
  const rng = mysRng(mysHash(seed + "|calendar|" + year));
  const out: CalEvent[] = [];
  const place = function (kind: string, day: number, hours: number, announceDays: number, districts: string[], shiftOk: boolean): void {
    for (let tryDay = day; tryDay < day + 20; tryDay++) {
      const start = calNight(year, tryDay);
      const ev: CalEvent = { id: kind + "_" + year + "_" + tryDay, kind: kind, start: start, end: start + hours * 3600000,
        announce: announceDays > 0 ? start - announceDays * SOC_DAY_MS : start - 5 * 60000, districts: districts };
      if (!out.some(function (o) { return calOverlaps(o, ev); })) { out.push(ev); return; }
      if (!shiftOk) { return; }
    }
  };
  place("lamps", 292 + mysPick(rng, 26), CAL_NIGHT_HOURS, 14, [], true);            // ~Oct 20 – Nov 14
  place("grand_run", 35 + mysPick(rng, 40), 14 * 24, 21, [], true);                // two weeks in Feb–Mar
  for (let m = 0; m < 12; m++) { place("blackout", m * 30 + 10 + mysPick(rng, 10), CAL_NIGHT_HOURS, 3, [], true); }
  for (let q = 0; q < 4; q++) { place("purge", q * 91 + 40 + mysPick(rng, 30), CAL_NIGHT_HOURS, 7, [], true); }
  for (let m = 0; m < 12; m++) {
    const monsoon = m >= 5 && m <= 8;
    const kind = monsoon || mysPick(rng, 3) === 0 ? "flood" : "fire";
    const d = mysShuffle(rng, CAL_DISTRICTS).slice(0, 1 + mysPick(rng, 2));
    place(kind, m * 30 + mysPick(rng, 28), 2, 0, d, true);                          // surprises: 5 minutes' warning
  }
  return out.sort(function (a, b) { return a.start - b.start; });
}

function calEventsAround(seed: string, now: number): CalEvent[] {
  const y = new Date(now + CAL_IST).getUTCFullYear();
  return calYear(seed, y - 1).concat(calYear(seed, y)).concat(calYear(seed, y + 1));
}

function calState(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_calendar", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

function rpcCalendarGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  calAdvance(nk, worldId, now);
  const days = Math.max(1, Math.min(60, Math.floor(Number(req.days) || 30)));
  const st = calState(nk, worldId);
  return JSON.stringify({ paused: st.paused === true, events: calEventsAround(String(w.seed), now).filter(function (e) {
    // Only what players may know: announced events from their announce time, surprises from 5 minutes before.
    return e.end > now && e.start < now + days * SOC_DAY_MS && now >= e.announce && (st.skipped || []).indexOf(e.id) < 0;
  }).map(function (e) {
    return { id: e.id, kind: e.kind, name: CAL_NAMES[e.kind], start: e.start, end: e.end, districts: e.districts };
  }) });
}

// Starts and ends events whose time has come (idempotent: a started / ended list per World).
function calAdvance(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const w = wldRecord(nk, worldId);
  if (!w) {
    return;
  }
  const evs = calEventsAround(String(w.seed), now).filter(function (e) { return e.start <= now && now - e.start < 40 * SOC_DAY_MS; });
  let starts: CalEvent[] = [];
  let ends: CalEvent[] = [];
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_calendar", edit: function (v) {
    v.started = socIsArray(v.started) ? v.started : [];
    v.ended = socIsArray(v.ended) ? v.ended : [];
    v.skipped = socIsArray(v.skipped) ? v.skipped : [];
    starts = []; ends = [];
    evs.forEach(function (e) {
      if (v.started.indexOf(e.id) < 0 && v.skipped.indexOf(e.id) < 0 && now < e.end) {
        if (v.paused === true && ["flood", "fire", "purge"].indexOf(e.kind) >= 0) { v.skipped.push(e.id); return; }   // AC4
        v.started.push(e.id); starts.push(e);
      }
      if (v.started.indexOf(e.id) >= 0 && v.ended.indexOf(e.id) < 0 && now >= e.end) { v.ended.push(e.id); ends.push(e); }
    });
    v.started = v.started.slice(-200); v.ended = v.ended.slice(-200); v.skipped = v.skipped.slice(-200);
  } }]);
  starts.forEach(function (e) { distOnEventStart(nk, worldId, e); });
  ends.forEach(function (e) { distOnEventEnd(nk, worldId, e); });
}

function rpcCalendarPause(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const reason = String(req.reason || "").trim().substring(0, 200);
  if (!wldRecord(nk, worldId) || reason === "") {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_calendar", edit: function (v) { v.paused = req.on === true; } }]);
  socAudit(nk, admin, "calendar_pause", { world: worldId, on: req.on === true, reason: reason });
  return JSON.stringify({ ok: true, paused: req.on === true });
}
