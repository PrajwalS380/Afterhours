// The League of Worlds: World ladders, League ratings, qualifier slots, city and college leagues (DR-086, ₹0 code per
// D-203). Decision D-1004. League matches themselves (ruleset, referees) are the Lead's DR-085/DR-087.
//
//   league_season {}                  → the current season (3 months), its qualifier cutoff and your crew's entry
//   league_register {division: open | college}   crew leader: enter the season; the roster (3–8) is copied and locked
//                                     after the first 14 days; college needs every player 18+ and student-verified
//   league_roster_change {user, action: add | remove}   crew leader: at most 2 changes, only in the first 14 days
//   league_world_result {world_id, crew_id, kind, ref}  SERVERS ONLY: a verified World result (war_win, siege_win,
//                                     heist, case_file) → the World ladder. Read-only for World data (AC1)
//   league_ladder {world_id}          → the World ladder this season
//   league_match_result {match_id, crew_a, crew_b, winner: a | b | draw}   SERVERS ONLY: Elo ratings (AC2)
//   league_rating {crew_id}           → rating, games, division, city
//   league_ping {user_id, city, ping_ms}   SERVERS ONLY: a regional server's ping for a player (region = ping history)
//   league_city {city, division?}     → the city league table (crews whose players mostly play from that city)
//   league_qualifier_result {crew_id, place, ref}   SERVERS ONLY: an open-qualifier placing
//   league_slots_close {}             SERVERS / admins: at the cutoff, 2 slots per World + the open qualifiers (AC3)
//   league_slots {}                   → the season's slots
//   league_student_verify {user_id, on}   (admins) a manual student check, until the owner picks a method (AC4, AC5)
// League data lives in its own collection; nothing here writes World characters, banks, turf, ranks or money (AC1).

const LEAGUE = "league";
const LEAGUE_EPOCH = Date.UTC(2027, 0, 1);
const LEAGUE_SEASON_MS = 91 * SOC_DAY_MS;           // ~3 months
const LEAGUE_ROSTER_OPEN_MS = 14 * SOC_DAY_MS;
const LEAGUE_ROSTER_CHANGES = 2;
const LEAGUE_ROSTER_MIN = 3;
const LEAGUE_ROSTER_MAX = 8;
const LEAGUE_CUTOFF_MS = 60 * SOC_DAY_MS;            // qualifier slots close on day 60
const LEAGUE_WORLD_SLOTS = 2;
const LEAGUE_OPEN_SLOTS = 8;
const LEAGUE_ELO = { start: 1500, k: 32 };
const LEAGUE_POINTS: { [kind: string]: number } = { war_win: 30, siege_win: 25, heist: 10, case_file: 15 };
const LEAGUE_CITIES = ["delhi", "mumbai", "bengaluru", "chennai", "kolkata", "hyderabad"];   // regional servers, India first
const LEAGUE_GOOD_PING = 60;

function leagueSeasonOf(now: number): { n: number; start: number; end: number; cutoff: number } {
  const n = Math.max(0, Math.floor((now - LEAGUE_EPOCH) / LEAGUE_SEASON_MS));
  const start = LEAGUE_EPOCH + n * LEAGUE_SEASON_MS;
  return { n: n, start: start, end: start + LEAGUE_SEASON_MS, cutoff: start + LEAGUE_CUTOFF_MS };
}

function leagueKey(n: number): string {
  return "season_" + n;
}

function leagueRead(nk: nkruntime.Nakama, key: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: LEAGUE, key: key, userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.crews = v.crews || {}; v.refs = v.refs || {}; v.slots = v.slots || null;
  return v;
}

function leagueEdit(nk: nkruntime.Nakama, key: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: LEAGUE, userId: SYSTEM_USER, key: key, edit: function (v) {
    v.crews = v.crews || {}; v.refs = v.refs || {}; v.slots = v.slots || null;
    edit(v);
  } }]);
}

function leagueServerOnly(ctx: nkruntime.Context): void {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
}

// AC2: Elo, deterministic. Returns the new ratings [a, b].
function leagueElo(ra: number, rb: number, scoreA: number): number[] {
  const ea = 1 / (1 + Math.pow(10, (rb - ra) / 400));
  const da = Math.round(LEAGUE_ELO.k * (scoreA - ea));
  return [ra + da, rb - da];
}

// Region from match ping history: the city whose server most often gave this player a good ping (edge case: spoofing).
function leagueCityOf(nk: nkruntime.Nakama, user: string): string {
  const pings: any[] = socRead(nk, user, "league_pings").items || [];
  const count: { [city: string]: number } = {};
  pings.forEach(function (p: any) { if (p.ms <= LEAGUE_GOOD_PING) { count[p.city] = (count[p.city] || 0) + 1; } });
  let best = "";
  LEAGUE_CITIES.forEach(function (c) { if ((count[c] || 0) > (count[best] || 0)) { best = c; } });
  return best;
}

function leagueCrewCity(nk: nkruntime.Nakama, roster: string[]): string {
  const count: { [city: string]: number } = {};
  roster.forEach(function (u) { const c = leagueCityOf(nk, u); if (c) { count[c] = (count[c] || 0) + 1; } });
  let best = "";
  LEAGUE_CITIES.forEach(function (c) { if ((count[c] || 0) > (count[best] || 0)) { best = c; } });
  return (count[best] || 0) * 2 > roster.length ? best : "";   // a majority, or no city league
}

// AC4: every college player is a confirmed adult and student-verified.
function leagueCollegeOk(nk: nkruntime.Nakama, roster: string[]): boolean {
  return roster.every(function (u) { return accountReady(nk, u) && socRead(nk, u, "league_student").verified === true; });
}

function leagueLeaderCrew(nk: nkruntime.Nakama, me: string): { [key: string]: any } {
  const crew = socMyCrew(nk, me);
  if (!crew || crew.leader !== me) {
    throw socError("Only the crew leader can do that.", 7);
  }
  return crew;
}

function rpcLeagueSeason(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const s = leagueSeasonOf(socNow());
  const crew = socMyCrew(nk, me);
  const e = crew ? leagueRead(nk, leagueKey(s.n)).crews[crew.id] : null;
  return JSON.stringify({ season: s.n + 1, starts: s.start, ends: s.end, qualifier_cutoff: s.cutoff, roster_locks: s.start + LEAGUE_ROSTER_OPEN_MS,
    entry: e ? { division: e.division, rating: e.rating, games: e.games, roster: e.roster.length, changes_left: LEAGUE_ROSTER_CHANGES - e.changes, city: e.city } : null });
}

function rpcLeagueRegister(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const division = String(parseJson(payload).division || "open");
  const crew = leagueLeaderCrew(nk, me);
  const roster = (crew.members || []).map(function (m: any) { return String(m.id); }).slice(0, LEAGUE_ROSTER_MAX);
  if (["open", "college"].indexOf(division) < 0 || roster.length < LEAGUE_ROSTER_MIN) {
    throw socError("A League crew needs 3 to 8 players.", 3);
  }
  if (!roster.every(function (u: string) { return accountReady(nk, u); }) || (division === "college" && !leagueCollegeOk(nk, roster))) {
    throw socError("Every player must be verified for this league.", 7);   // AC4: no minors anywhere
  }
  const now = socNow();
  const s = leagueSeasonOf(now);
  if (now >= s.cutoff) {
    throw socError("Entries for this season are closed.", 9);
  }
  const city = leagueCrewCity(nk, roster);
  let dup = false;
  leagueEdit(nk, leagueKey(s.n), function (v) {
    dup = v.crews[crew.id] !== undefined;
    if (!dup) {
      v.crews[crew.id] = { id: crew.id, name: crew.name, division: division, roster: roster, changes: 0, rating: LEAGUE_ELO.start, games: 0, city: city, at: now };
    }
  });
  if (dup) {
    throw socError("Your crew is already in this season.", 6);
  }
  return JSON.stringify({ ok: true, division: division, city: city });
}

function rpcLeagueRosterChange(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const crew = leagueLeaderCrew(nk, me);
  const user = socUserIdFrom(req, "user");
  const action = String(req.action || "");
  const now = socNow();
  const s = leagueSeasonOf(now);
  let problem = "";
  const college = (leagueRead(nk, leagueKey(s.n)).crews[crew.id] || {}).division === "college";
  if (action === "add" && (!socCrewHas(crew, user) || !accountReady(nk, user) || (college && !leagueCollegeOk(nk, [user])))) {
    throw socError("Every player must be verified for this league.", 7);
  }
  leagueEdit(nk, leagueKey(s.n), function (v) {
    const e = v.crews[crew.id];
    problem = !e ? "none" : now >= s.start + LEAGUE_ROSTER_OPEN_MS || e.changes >= LEAGUE_ROSTER_CHANGES ? "locked" : "";
    if (problem !== "") { return; }
    const has = e.roster.indexOf(user) >= 0;
    if (action === "add" && !has && e.roster.length < LEAGUE_ROSTER_MAX) { e.roster.push(user); }
    else if (action === "remove" && has && e.roster.length > LEAGUE_ROSTER_MIN) { e.roster = e.roster.filter(function (u: string) { return u !== user; }); }
    else { problem = "bad"; return; }
    e.changes++;
  });
  if (problem === "locked") {
    throw socError("The League roster is locked.", 9);
  }
  if (problem !== "") {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ ok: true });
}

function rpcLeagueWorldResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  leagueServerOnly(ctx);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const crewId = String(req.crew_id || "");
  const kind = String(req.kind || "");
  const ref = String(req.ref || "").substring(0, 80);
  if (!wldRecord(nk, worldId) || !socCrew(nk, crewId) || LEAGUE_POINTS[kind] === undefined || ref === "") {
    throw socError("Bad request.", 3);
  }
  const s = leagueSeasonOf(socNow());
  let added = false;
  leagueEdit(nk, "ladder_" + s.n + "_" + worldId, function (v) {
    added = v.refs[ref] === undefined;
    if (!added) { return; }
    v.refs[ref] = 1;
    const c = v.crews[crewId] || { points: 0, results: 0 };
    c.points += LEAGUE_POINTS[kind]; c.results++;
    v.crews[crewId] = c;
  });
  if (added) {
    leagueEdit(nk, leagueKey(s.n), function (v) {
      v.worlds = (socIsArray(v.worlds) ? v.worlds : []).filter(function (w: string) { return w !== worldId; }).concat([worldId]);
    });
  }
  return JSON.stringify({ ok: true, added: added });
}

function leagueLadder(nk: nkruntime.Nakama, n: number, worldId: string): any[] {
  const v = leagueRead(nk, "ladder_" + n + "_" + worldId);
  return Object.keys(v.crews).sort(function (a, b) { return v.crews[b].points - v.crews[a].points || (a < b ? -1 : 1); })
    .map(function (id) { const c = socCrew(nk, id); return { crew_id: id, name: c ? c.name : "", points: v.crews[id].points }; });
}

function rpcLeagueLadder(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const worldId = String(parseJson(payload).world_id || "");
  return JSON.stringify({ ladder: leagueLadder(nk, leagueSeasonOf(socNow()).n, worldId).slice(0, 50) });
}

function rpcLeagueMatchResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  leagueServerOnly(ctx);
  const req = parseJson(payload);
  const matchId = String(req.match_id || "").substring(0, 80);
  const a = String(req.crew_a || "");
  const b = String(req.crew_b || "");
  const winner = String(req.winner || "");
  if (matchId === "" || a === b || ["a", "b", "draw"].indexOf(winner) < 0) {
    throw socError("Bad request.", 3);
  }
  const s = leagueSeasonOf(socNow());
  let out: number[] = [];
  let problem = "";
  leagueEdit(nk, leagueKey(s.n), function (v) {
    out = [];
    const ea = v.crews[a];
    const eb = v.crews[b];
    problem = !ea || !eb ? "bad" : v.refs[matchId] !== undefined ? "dup" : "";
    if (problem !== "") { return; }
    out = leagueElo(ea.rating, eb.rating, winner === "a" ? 1 : winner === "b" ? 0 : 0.5);
    ea.rating = out[0]; eb.rating = out[1]; ea.games++; eb.games++;
    v.refs[matchId] = { a: a, b: b, winner: winner };
  });
  if (problem === "bad") {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ ok: true, duplicate: problem === "dup", ratings: out });
}

function rpcLeagueRating(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const e = leagueRead(nk, leagueKey(leagueSeasonOf(socNow()).n)).crews[String(parseJson(payload).crew_id || "")];
  if (!e) {
    throw socError("That crew isn't in the League this season.", 5);
  }
  return JSON.stringify({ rating: e.rating, games: e.games, division: e.division, city: e.city });
}

function rpcLeaguePing(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  leagueServerOnly(ctx);
  const req = parseJson(payload);
  const user = socUserIdFrom(req, "user_id");
  const city = String(req.city || "");
  const ms = Math.max(0, Math.min(10000, Math.round(Number(req.ping_ms) || 0)));
  if (user === "" || LEAGUE_CITIES.indexOf(city) < 0) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ userId: user, key: "league_pings", edit: function (v) {
    v.items = (socIsArray(v.items) ? v.items : []).concat([{ city: city, ms: ms, at: socNow() }]).slice(-30);
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcLeagueCity(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const city = String(req.city || "");
  const division = String(req.division || "open");
  if (LEAGUE_CITIES.indexOf(city) < 0) {
    throw socError("Bad request.", 3);
  }
  const v = leagueRead(nk, leagueKey(leagueSeasonOf(socNow()).n));
  return JSON.stringify({ city: city, division: division, table: Object.keys(v.crews).map(function (k) { return v.crews[k]; })
    .filter(function (e: any) { return e.city === city && e.division === division; })
    .sort(function (a: any, b: any) { return b.rating - a.rating || (a.id < b.id ? -1 : 1); })
    .map(function (e: any) { return { crew_id: e.id, name: e.name, rating: e.rating, games: e.games }; }) });
}

function rpcLeagueQualifierResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  leagueServerOnly(ctx);
  const req = parseJson(payload);
  const crewId = String(req.crew_id || "");
  const place = Math.floor(Number(req.place) || 0);
  const ref = String(req.ref || "").substring(0, 80);
  const s = leagueSeasonOf(socNow());
  let ok = false;
  leagueEdit(nk, leagueKey(s.n), function (v) {
    const e = v.crews[crewId];
    ok = !!e && place >= 1 && ref !== "" && v.refs[ref] === undefined && !v.slots;
    if (!ok) { return; }
    v.refs[ref] = 1;
    e.qualifier = e.qualifier ? Math.min(e.qualifier, place) : place;
  });
  if (!ok) {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ ok: true });
}

// AC3: 2 slots per World (its ladder's top registered crews), then the open qualifiers; one slot per crew.
function rpcLeagueSlotsClose(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    socRequireAdmin(ctx, nk);
  }
  const now = socNow();
  const s = leagueSeasonOf(now);
  if (now < s.cutoff) {
    throw socError("Slots close on the qualifier cutoff.", 9);
  }
  const v0 = leagueRead(nk, leagueKey(s.n));
  const worlds: string[] = (v0.worlds || []).slice().sort();
  const taken: { [crew: string]: boolean } = {};
  const slots: any[] = [];
  worlds.forEach(function (w) {
    leagueLadder(nk, s.n, w).filter(function (r) { return v0.crews[r.crew_id] && !taken[r.crew_id]; }).slice(0, LEAGUE_WORLD_SLOTS)
      .forEach(function (r) { taken[r.crew_id] = true; slots.push({ crew_id: r.crew_id, kind: "world", world_id: w }); });
  });
  Object.keys(v0.crews).map(function (k) { return v0.crews[k]; })
    .filter(function (e: any) { return e.qualifier && !taken[e.id]; })
    .sort(function (a: any, b: any) { return a.qualifier - b.qualifier || b.rating - a.rating || (a.id < b.id ? -1 : 1); })
    .slice(0, LEAGUE_OPEN_SLOTS).forEach(function (e: any) { taken[e.id] = true; slots.push({ crew_id: e.id, kind: "open" }); });
  let already = false;
  leagueEdit(nk, leagueKey(s.n), function (v) {
    already = !!v.slots;
    if (!already) { v.slots = { at: now, items: slots }; }
  });
  return JSON.stringify({ ok: true, already: already, slots: already ? leagueRead(nk, leagueKey(s.n)).slots.items.length : slots.length });
}

function rpcLeagueSlots(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const v = leagueRead(nk, leagueKey(leagueSeasonOf(socNow()).n));
  return JSON.stringify({ closed: !!v.slots, slots: v.slots ? v.slots.items.map(function (x: any) {
    const c = socCrew(nk, x.crew_id);
    return Object.assign({ name: c ? c.name : "" }, x);
  }) : [] });
}

function rpcLeagueStudentVerify(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const user = socUserIdFrom(req, "user_id");
  if (user === "" || (req.on === true && !accountReady(nk, user))) {
    throw socError("Bad request.", 3);           // AC4: never a minor
  }
  socUpdate(nk, [{ userId: user, key: "league_student", edit: function (v) { v.verified = req.on === true; v.at = socNow(); v.by = ctx.userId; } }]);
  socAudit(nk, String(ctx.userId), "league_student_verify", { user: user, on: req.on === true });
  return JSON.stringify({ ok: true });
}
