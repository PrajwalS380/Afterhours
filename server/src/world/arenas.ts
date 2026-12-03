// Cross-World arena events (DR-044, ₹0 code per D-203). Decision D-1010.
//
//   arena_create {event_id, format, starts, ends, roster_deadline, slots_per_world, open_slots}   (admins)
//   arena_events {}                   → the events and their state
//   arena_open_result {event_id, crew_id, world_id, place, ref}   SERVERS ONLY: an open-qualifier placing
//   arena_qualify {event_id}          SERVERS / admins: slots per World from the World ladders (DR-086), then the
//                                     open qualifiers up to the cap (AC1). A crew qualifies for one World only
//   arena_register {event_id}         crew leader of a qualified crew: the roster (3–6, up to 2 substitutes) must be
//                                     adults with no bans and a character in the crew's qualifying World
//   arena_roster_change {event_id, user, action, sub?}   crew leader, until the roster deadline (AC2)
//   arena_pairings {event_id}         SERVERS ONLY: pairs crews by League rating across Worlds and picks the regional
//                                     server with the best ping for both rosters; flags players over the ping cap (AC5)
//   arena_result {event_id, match_id, winner_crew}   SERVERS ONLY
//   arena_standings {event_id}        → wins per crew; crews with a player banned since the event began don't count (AC4)
//   arena_finish {event_id}           SERVERS / admins after the end: titles and badges only (AC3)
// Nothing here writes World money, items, turf or characters.

const ARENA = "arena";
const ARENA_FORMATS = ["siege", "race", "mystery_race", "survival"];
const ARENA_ROSTER = { min: 3, max: 6, maxSubs: 2 };
const ARENA_PING_CAP = 120;

function arenaRead(nk: nkruntime.Nakama, id: string): { [key: string]: any } | null {
  if (!/^[a-z0-9_]{3,40}$/.test(id)) { return null; }
  const got = nk.storageRead([{ collection: ARENA, key: id, userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : null;
  if (!v || v.id !== id) { return null; }
  v.open = v.open || {}; v.refs = v.refs || {}; v.crews = v.crews || {}; v.results = v.results || {};
  return v;
}

function arenaEdit(nk: nkruntime.Nakama, id: string, edit: (v: { [key: string]: any }) => void): void {
  if (!arenaRead(nk, id)) { throw socError("Bad request.", 3); }
  socUpdate(nk, [{ collection: ARENA, userId: SYSTEM_USER, key: id, edit: function (v) {
    v.open = v.open || {}; v.refs = v.refs || {}; v.crews = v.crews || {}; v.results = v.results || {};
    edit(v);
  } }]);
}

function arenaServerOrAdmin(ctx: nkruntime.Context, nk: nkruntime.Nakama): void {
  if (ctx.userId) { socRequireAdmin(ctx, nk); }
}

function rpcArenaCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.event_id || "");
  const e = { id: id, format: String(req.format || ""), starts: Math.floor(Number(req.starts) || 0), ends: Math.floor(Number(req.ends) || 0),
    deadline: Math.floor(Number(req.roster_deadline) || 0), perWorld: Math.max(1, Math.min(4, Math.floor(Number(req.slots_per_world) || 2))),
    openSlots: Math.max(0, Math.min(32, Math.floor(Number(req.open_slots) || 0))) };
  if (!/^[a-z0-9_]{3,40}$/.test(id) || ARENA_FORMATS.indexOf(e.format) < 0 || !(e.deadline <= e.starts && e.starts < e.ends)) {
    throw socError("Bad request.", 3);
  }
  try {
    nk.storageWrite([{ collection: ARENA, key: id, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
      value: Object.assign(e, { open: {}, refs: {}, slots: null, crews: {}, results: {}, finished: false }) }]);
  } catch (err) {
    throw socError("That event already exists.", 6);
  }
  socUpdate(nk, [{ collection: ARENA, userId: SYSTEM_USER, key: "_index", edit: function (v) { v.ids = (v.ids || []).concat([id]).slice(-100); } }]);
  return JSON.stringify({ ok: true });
}

function rpcArenaEvents(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const got = nk.storageRead([{ collection: ARENA, key: "_index", userId: SYSTEM_USER }]);
  const ids: string[] = got.length > 0 ? socPlain(got[0].value).ids || [] : [];
  return JSON.stringify({ events: ids.map(function (id) { return arenaRead(nk, id); }).filter(function (e) { return e !== null; }).map(function (e: any) {
    return { event_id: e.id, format: e.format, starts: e.starts, ends: e.ends, roster_deadline: e.deadline, slots_per_world: e.perWorld,
      open_slots: e.openSlots, qualified: e.slots ? e.slots.length : 0, finished: e.finished };
  }) });
}

function rpcArenaOpenResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { throw socError("Servers only.", 7); }
  const req = parseJson(payload);
  const crewId = String(req.crew_id || "");
  const worldId = String(req.world_id || "");
  const place = Math.floor(Number(req.place) || 0);
  const ref = String(req.ref || "").substring(0, 80);
  let ok = false;
  arenaEdit(nk, String(req.event_id || ""), function (v) {
    ok = v.id !== undefined && !v.slots && place >= 1 && ref !== "" && !v.refs[ref] && !!socCrew(nk, crewId) && !!wldRecord(nk, worldId);
    if (!ok) { return; }
    v.refs[ref] = 1;
    const cur = v.open[crewId];
    if (!cur || place < cur.place) { v.open[crewId] = { place: place, world: worldId }; }
  });
  if (!ok) { throw socError("Bad request.", 3); }
  return JSON.stringify({ ok: true });
}

// AC1: fixed slots per World from its ladder, then the open qualifiers up to the cap; a crew holds one slot, in one World.
function rpcArenaQualify(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  arenaServerOrAdmin(ctx, nk);
  const id = String(parseJson(payload).event_id || "");
  const e = arenaRead(nk, id);
  if (!e) { throw socError("Bad request.", 3); }
  if (e.slots) { return JSON.stringify({ ok: true, already: true, slots: e.slots.length }); }
  const n = leagueSeasonOf(socNow()).n;
  const worlds: string[] = (leagueRead(nk, leagueKey(n)).worlds || []).slice().sort();
  const taken: { [crew: string]: boolean } = {};
  const slots: any[] = [];
  worlds.forEach(function (w) {
    leagueLadder(nk, n, w).filter(function (r) { return !taken[r.crew_id]; }).slice(0, e.perWorld).forEach(function (r) {
      taken[r.crew_id] = true; slots.push({ crew: r.crew_id, world: w, kind: "world" });
    });
  });
  Object.keys(e.open).filter(function (c) { return !taken[c]; })
    .sort(function (a, b) { return e.open[a].place - e.open[b].place || (a < b ? -1 : 1); }).slice(0, e.openSlots)
    .forEach(function (c) { taken[c] = true; slots.push({ crew: c, world: e.open[c].world, kind: "open" }); });
  arenaEdit(nk, id, function (v) { if (!v.slots) { v.slots = slots; } });
  return JSON.stringify({ ok: true, slots: slots.length });
}

function arenaPlayerOk(nk: nkruntime.Nakama, u: string, worldId: string): boolean {
  return accountReady(nk, u) && !hasBan(nk, u, "matchmaking") && !hasBan(nk, u, "all") && wldChar(nk, u, worldId) !== null;
}

function rpcArenaRegister(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const id = String(parseJson(payload).event_id || "");
  const crew = leagueLeaderCrew(nk, me);
  const e = arenaRead(nk, id);
  const slot = e && e.slots ? e.slots.filter(function (s: any) { return s.crew === crew.id; })[0] : null;
  if (!e || !slot) {
    throw socError("Your crew hasn't qualified for this event.", 7);
  }
  if (socNow() >= e.deadline) {
    throw socError("The roster deadline has passed.", 9);
  }
  const roster = (crew.members || []).map(function (m: any) { return String(m.id); }).filter(function (u: string) { return arenaPlayerOk(nk, u, slot.world); })
    .slice(0, ARENA_ROSTER.max - ARENA_ROSTER.maxSubs);
  if (roster.length < ARENA_ROSTER.min) {
    throw socError("You need at least 3 eligible players in this World.", 9);
  }
  arenaEdit(nk, id, function (v) {
    if (!v.crews[crew.id]) { v.crews[crew.id] = { world: slot.world, roster: roster, subs: [], at: socNow() }; }
  });
  return JSON.stringify({ ok: true, world_id: slot.world, roster: roster.length });
}

function rpcArenaRosterChange(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.event_id || "");
  const crew = leagueLeaderCrew(nk, me);
  const user = socUserIdFrom(req, "user");
  const action = String(req.action || "");
  const sub = req.sub === true;
  const e = arenaRead(nk, id);
  const entry = e ? e.crews[crew.id] : null;
  if (!e || !entry) { throw socError("Bad request.", 3); }
  if (socNow() >= e.deadline) { throw socError("The roster deadline has passed.", 9); }   // AC2
  if (action === "add" && (!socCrewHas(crew, user) || !arenaPlayerOk(nk, user, entry.world))) {
    throw socError("That player can't play in this event.", 7);
  }
  let problem = "";
  arenaEdit(nk, id, function (v) {
    const c = v.crews[crew.id];
    const roster = c.roster.filter(function (u: string) { return u !== user; });
    const subs = c.subs.filter(function (u: string) { return u !== user; });
    problem = "";
    if (action === "add") {
      if (sub && subs.length < ARENA_ROSTER.maxSubs) { subs.push(user); }
      else if (!sub && roster.length < ARENA_ROSTER.max - ARENA_ROSTER.maxSubs) { roster.push(user); }
      else { problem = "full"; }
    } else if (action !== "remove") {
      problem = "bad";
    }
    if (problem === "" && roster.length < ARENA_ROSTER.min) { problem = "min"; }
    if (problem === "") { c.roster = roster; c.subs = subs; }   // nothing changes on a refusal
  });
  if (problem === "full") { throw socError("Up to 4 players and 2 substitutes.", 9); }
  if (problem === "min") { throw socError("You need at least 3 eligible players in this World.", 9); }
  if (problem !== "") { throw socError("Bad request.", 3); }
  return JSON.stringify({ ok: true });
}

// AC5: the regional server where both rosters' worst average ping is lowest (from the League ping history).
function arenaRegion(nk: nkruntime.Nakama, players: string[]): { city: string; worst: number; over: string[] } {
  const avg: { [u: string]: { [city: string]: number } } = {};
  players.forEach(function (u) {
    const sums: { [c: string]: number[] } = {};
    (socRead(nk, u, "league_pings").items || []).forEach(function (p: any) { (sums[p.city] = sums[p.city] || []).push(Number(p.ms)); });
    avg[u] = {};
    Object.keys(sums).forEach(function (c) { avg[u][c] = sums[c].reduce(function (a, b) { return a + b; }, 0) / sums[c].length; });
  });
  let best = { city: LEAGUE_CITIES[0], worst: Infinity };
  LEAGUE_CITIES.forEach(function (c) {
    const worst = Math.max.apply(null, players.map(function (u) { return avg[u][c] === undefined ? 999 : avg[u][c]; }).concat([0]));
    if (worst < best.worst) { best = { city: c, worst: worst }; }
  });
  return { city: best.city, worst: Math.round(best.worst), over: players.filter(function (u) { return (avg[u][best.city] === undefined ? 999 : avg[u][best.city]) > ARENA_PING_CAP; }) };
}

function rpcArenaPairings(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { throw socError("Servers only.", 7); }
  const e = arenaRead(nk, String(parseJson(payload).event_id || ""));
  if (!e) { throw socError("Bad request.", 3); }
  const lv = leagueRead(nk, leagueKey(leagueSeasonOf(socNow()).n));
  const rating = function (c: string) { return lv.crews[c] ? Number(lv.crews[c].rating) : LEAGUE_ELO.start; };
  const queue = Object.keys(e.crews).sort(function (a, b) { return rating(b) - rating(a) || (a < b ? -1 : 1); });
  const pairs: any[] = [];
  while (queue.length >= 2) {
    const a = queue.shift() as string;
    // The closest rating from another World if there is one (cross-World is the point), else the closest at all.
    let k = 0;
    for (let i = 0; i < Math.min(3, queue.length); i++) {
      if (e.crews[queue[i]].world !== e.crews[a].world) { k = i; break; }
    }
    const b = queue.splice(k, 1)[0];
    const players = e.crews[a].roster.concat(e.crews[b].roster);
    const r = arenaRegion(nk, players);
    pairs.push({ crew_a: a, crew_b: b, ratings: [rating(a), rating(b)], region: r.city, worst_ping: r.worst, ping_ok: r.over.length === 0, over_cap: r.over.length });
  }
  return JSON.stringify({ pairs: pairs, bye: queue.length > 0 ? queue[0] : "" });
}

function rpcArenaResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { throw socError("Servers only.", 7); }
  const req = parseJson(payload);
  const matchId = String(req.match_id || "").substring(0, 80);
  const winner = String(req.winner_crew || "");
  let ok = false;
  arenaEdit(nk, String(req.event_id || ""), function (v) {
    ok = v.id !== undefined && !v.finished && matchId !== "" && !!(v.crews || {})[winner];
    if (ok && !v.results[matchId]) { v.results[matchId] = { winner: winner, at: socNow() }; }
  });
  if (!ok) { throw socError("Bad request.", 3); }
  return JSON.stringify({ ok: true });
}

// AC4: a crew with any roster player banned since the event began has no results.
function arenaStandings(nk: nkruntime.Nakama, e: { [key: string]: any }): any[] {
  const wins: { [c: string]: number } = {};
  Object.keys(e.results).forEach(function (m) { wins[e.results[m].winner] = (wins[e.results[m].winner] || 0) + 1; });
  return Object.keys(e.crews).map(function (c) {
    const players: string[] = e.crews[c].roster.concat(e.crews[c].subs);
    const banned = players.some(function (u) { return hasBan(nk, u, "all") || hasBan(nk, u, "matchmaking"); });
    return { crew_id: c, world_id: e.crews[c].world, wins: banned ? 0 : wins[c] || 0, removed: banned };
  }).sort(function (a, b) { return b.wins - a.wins || (a.crew_id < b.crew_id ? -1 : 1); });
}

function rpcArenaStandings(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const e = arenaRead(nk, String(parseJson(payload).event_id || ""));
  if (!e) { throw socError("Bad request.", 3); }
  return JSON.stringify({ standings: arenaStandings(nk, e).map(function (s: any) {
    const c = socCrew(nk, s.crew_id);
    return Object.assign({ name: c ? c.name : "" }, s);
  }) });
}

// AC3: titles and badges only. The winning crew's roster gets a champion badge; every counted crew a finalist one.
function rpcArenaFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  arenaServerOrAdmin(ctx, nk);
  const id = String(parseJson(payload).event_id || "");
  const e = arenaRead(nk, id);
  if (!e || socNow() < e.ends) { throw socError("This event isn't over yet.", 9); }
  let first = false;
  arenaEdit(nk, id, function (v) { first = !v.finished; v.finished = true; });
  if (!first) { return JSON.stringify({ ok: true, already: true }); }
  const table = arenaStandings(nk, e).filter(function (s: any) { return !s.removed; });
  table.forEach(function (s: any, i: number) {
    const badge = (i === 0 && s.wins > 0 ? "arena_champion_" : "arena_finalist_") + id;
    e.crews[s.crew_id].roster.concat(e.crews[s.crew_id].subs).forEach(function (u: string) {
      socUpdate(nk, [{ userId: u, key: "badges", edit: function (b) {
        b.earned = (socIsArray(b.earned) ? b.earned : []).filter(function (x: string) { return x !== badge; }).concat([badge]);
      } }]);
    });
  });
  return JSON.stringify({ ok: true, crews: table.length });
}
