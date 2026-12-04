// Match results → XP, levels, hidden MMR and match history (Agent B task B-8: PRG-001, PRG-006, PRG-008, MM-002).
// Decisions: D-113 (XP table and level curve), D-114 (hidden MMR), D-115 (match report checks, history).
//
// The game server sends ONE report per match: match_result (match_roster is the same RPC, kept as an alias).
// Payload (humans only; bots are never sent and never stored):
//   {
//     "match_id": "lc-8f3a…", "mode": "last_call", "duration_s": 960, "teams": 6,
//     "players": [{ "user_id": "<uuid>", "team": 0, "placement": 2, "extracted": true, "eliminations": 3,
//                   "downs": 4, "revives": 1, "cash": 4200, "alive_s": 930, "near_partner_s": 412 }, …],
//     "events": [{ "type": "revive" | "rescue" | "vault" | "trade_kill" | "ping_followed", "by": "<uuid>", "for": "<uuid>" }]
//   }
//   placement = the team's place (1 = best, by extracted Cash); cash = Cash this player carried OUT (0 if not extracted).
//   A report with impossible numbers is refused as a whole and logged (no ids): nothing is stored.
//   Without placements (an older game server) only "recently played" and Chemistry are stored.
//
// Players:
//   progress_get                    → {xp, level, rank, level_xp, next_level_xp, matches}      (never the MMR)
//   match_history {user_id?, before?} → {matches: [{match_id, mode, at, placement, teams, extracted, eliminations,
//                                         downs, revives, cash, xp, teammates: [{user_id, username}]}], more}
//                                        other players' history follows their privacy setting match_history.
// Server helper for matchmaking (B-9): socMmrOf(nk, userId) → {mmr, matches}.
//
// Storage: social/<user>/progress {xp, mmr, mmrMatches, matches, history: [... last 50]}   (server-only)

const HISTORY_KEEP = 50;                       // PRG-008
const HISTORY_PAGE = 20;
const MAX_LEVEL = 100;
const MMR_START = 1000;
const MMR_BOT_TEAM = 900;                      // D-114: a bot duo counts as a slightly weaker team
const MMR_K_NEW = 40;                          // first 10 matches move faster
const MMR_K = 20;
const MMR_NEW_MATCHES = 10;
const XP_MATCH_CAP = 1000;

// D-113: XP per match. Helping your partner and getting out are worth as much as fighting.
const XP_TABLE: { [what: string]: number } = {
  played: 50,
  extracted: 150,
  placement_step: 20,        // × (teams − placement + 1): 1st of 6 = 120, 6th = 20
  per_100_cash: 1,           // only Cash carried out; max 300
  elimination: 25,           // max 10 counted
  down: 10,                  // max 10 counted
  revive: 40,                // max 5 counted
  rescue: 60,                // payphone rescue (from events)
  vault: 30,                 // opened a vault together (from events)
  per_10s_alive: 1,          // max 96 (16 minutes)
};
// Rank titles (economy.md): [first level, title]
const RANK_TITLES: any[][] = [[1, "Rookie"], [6, "Pro"], [11, "Elite"], [21, "Master"], [36, "Legend"], [51, "Apex"], [76, "Afterhours"]];

// D-115: numbers a real LAST CALL match can't produce (12 players, 16 minutes, watchdog 25 minutes).
const SANE: { [field: string]: number } = {
  eliminations: 11, downs: 30, revives: 30, cash: 100000, alive_s: 1500, duration_s: 1500, teams: 50, afk_s: 1500,
};

interface SocResult {
  user_id: string; team: number; placement: number; extracted: boolean; eliminations: number; downs: number;
  revives: number; cash: number; alive_s: number;
  left?: boolean; afk_s?: number;   // B-18: optional, from the game server (see leaver.ts)
}

// XP needed to go from `level` to the next one (D-113): 400, 550, 700, … (+150 each level). Tunable (D-127).
const XP_LEVEL_FIRST = 400;
const XP_LEVEL_STEP = 150;
function socLevelCost(level: number, curve?: { first: number; step: number }): number {
  const c = curve || { first: XP_LEVEL_FIRST, step: XP_LEVEL_STEP };
  return c.first + c.step * (level - 1);
}

// Level and progress inside it, from total XP. `curve` comes from remote config (socXpCurve); default otherwise.
function socLevelFromXp(xp: number, curve?: { first: number; step: number }): { level: number; levelXp: number; next: number } {
  let level = 1;
  let left = xp;
  while (level < MAX_LEVEL && left >= socLevelCost(level, curve)) {
    left -= socLevelCost(level, curve);
    level++;
  }
  return { level: level, levelXp: left, next: level < MAX_LEVEL ? socLevelCost(level, curve) : 0 };
}

function socRankTitle(level: number): string {
  let title = "Rookie";
  for (let i = 0; i < RANK_TITLES.length; i++) {
    if (level >= Number(RANK_TITLES[i][0])) {
      title = String(RANK_TITLES[i][1]);
    }
  }
  return title;
}

function socWholeNumber(v: any, field: string): number {
  const x = v === undefined || v === null ? 0 : Number(v);
  if (!(x >= 0) || Math.floor(x) !== x || (SANE[field] !== undefined && x > SANE[field])) {
    throw socError("Impossible value: " + field, 3);
  }
  return x;
}

// Reads and checks the result fields of a report. Returns null if the report has no placements (roster only).
// Throws on impossible numbers (the whole report is refused).
function socParseResults(req: { [key: string]: any }, players: SocRosterPlayer[]): { teams: number; results: SocResult[] } | null {
  const raw: any[] = socIsArray(req.players) ? req.players : [];
  const withPlacement = raw.filter(function (p: any) { return p && p.placement !== undefined; });
  if (withPlacement.length === 0) {
    return null;
  }
  const teams = socWholeNumber(req.teams === undefined ? 6 : req.teams, "teams");
  if (teams < 2) {
    throw socError("Impossible value: teams", 3);
  }
  socWholeNumber(req.duration_s, "duration_s");
  const byId: { [id: string]: any } = {};
  for (let i = 0; i < raw.length; i++) {
    if (raw[i] && raw[i].user_id !== undefined) {
      byId[String(raw[i].user_id)] = raw[i];
    }
  }
  const placeOfTeam: { [team: string]: number } = {};
  const results: SocResult[] = [];
  for (let i = 0; i < players.length; i++) {
    const p = byId[players[i].user_id];
    const placement = socWholeNumber(p.placement, "placement");
    if (placement < 1 || placement > teams) {
      throw socError("Impossible value: placement", 3);
    }
    const t = String(players[i].team);
    if (placeOfTeam[t] !== undefined && placeOfTeam[t] !== placement) {
      throw socError("Impossible value: placement", 3);   // teammates share one place
    }
    placeOfTeam[t] = placement;
    const extracted = p.extracted === true;
    const cash = socWholeNumber(p.cash, "cash");
    if (!extracted && cash > 0) {
      throw socError("Impossible value: cash", 3);          // Cash only counts when carried out
    }
    const aliveS = socWholeNumber(p.alive_s, "alive_s");
    const left = p.left === true;
    const afkS = p.afk_s === undefined || p.afk_s === null ? 0 : socWholeNumber(p.afk_s, "afk_s");
    if (afkS > aliveS || (left && extracted)) {
      throw socError("Impossible value: " + (left && extracted ? "left" : "afk_s"), 3);   // B-18
    }
    results.push({ user_id: players[i].user_id, team: players[i].team, placement: placement, extracted: extracted,
      eliminations: socWholeNumber(p.eliminations, "eliminations"), downs: socWholeNumber(p.downs, "downs"),
      revives: socWholeNumber(p.revives, "revives"), cash: cash, alive_s: aliveS, left: left, afk_s: afkS });
  }
  // Two teams can't share a place.
  const used: { [place: string]: string } = {};
  for (const t in placeOfTeam) {
    const key = String(placeOfTeam[t]);
    if (used[key] !== undefined && used[key] !== t) {
      throw socError("Impossible value: placement", 3);
    }
    used[key] = t;
  }
  return { teams: teams, results: results };
}

// XP for one player in one match, with each part (D-113).
function socMatchXp(r: SocResult, teams: number, events: any[], table?: { [what: string]: number }): { [part: string]: number } {
  let rescues = 0;
  let vaults = 0;
  for (let i = 0; i < events.length; i++) {
    if (events[i].by === r.user_id && events[i].type === "rescue") { rescues++; }
    if (events[i].by === r.user_id && events[i].type === "vault") { vaults++; }
  }
  const x = table || XP_TABLE;
  const parts: { [part: string]: number } = {
    played: x.played,
    extracted: r.extracted ? x.extracted : 0,
    placement: (teams - r.placement + 1) * x.placement_step,
    cash: Math.min(Math.floor(r.cash / 100) * x.per_100_cash, 300),
    eliminations: Math.min(r.eliminations, 10) * x.elimination,
    downs: Math.min(r.downs, 10) * x.down,
    revives: Math.min(r.revives, 5) * x.revive,
    rescues: Math.min(rescues, 1) * x.rescue,
    vaults: Math.min(vaults, 3) * x.vault,
    survival: Math.min(Math.floor(r.alive_s / 10) * x.per_10s_alive, 96),
  };
  let total = 0;
  for (const k in parts) {
    total += parts[k];
  }
  parts.total = Math.min(total, XP_MATCH_CAP);
  return parts;
}

// D-114: each team is compared with "the field" (the average rating of every other team; bot duos count as 900).
// Score = how many teams you beat, from 0 (last) to 1 (first). New rating = old + K × (score − expected score).
function socMmrChanges(results: SocResult[], teams: number, mmrOf: { [id: string]: { mmr: number; matches: number } }): { [id: string]: number } {
  const teamMmr: { [team: string]: number } = {};
  const teamCount: { [team: string]: number } = {};
  const teamPlace: { [team: string]: number } = {};
  for (let i = 0; i < results.length; i++) {
    const t = String(results[i].team);
    teamMmr[t] = (teamMmr[t] || 0) + mmrOf[results[i].user_id].mmr;
    teamCount[t] = (teamCount[t] || 0) + 1;
    teamPlace[t] = results[i].placement;
  }
  const humanTeams: string[] = [];
  for (const t in teamMmr) {
    teamMmr[t] = teamMmr[t] / teamCount[t];
    humanTeams.push(t);
  }
  const botTeams = Math.max(teams - humanTeams.length, 0);
  const out: { [id: string]: number } = {};
  for (let i = 0; i < results.length; i++) {
    const t = String(results[i].team);
    let sum = botTeams * MMR_BOT_TEAM;
    for (let j = 0; j < humanTeams.length; j++) {
      if (humanTeams[j] !== t) {
        sum += teamMmr[humanTeams[j]];
      }
    }
    const field = sum / Math.max(teams - 1, 1);
    const expected = 1 / (1 + Math.pow(10, (field - teamMmr[t]) / 400));
    const actual = (teams - teamPlace[t]) / (teams - 1);
    const me = mmrOf[results[i].user_id];
    const k = me.matches < MMR_NEW_MATCHES ? MMR_K_NEW : MMR_K;
    out[results[i].user_id] = Math.round(k * (actual - expected) * 10) / 10;
  }
  return out;
}

function socMmrOf(nk: nkruntime.Nakama, userId: string): { mmr: number; matches: number } {
  const p = socRead(nk, userId, "progress");
  return { mmr: p.mmr === undefined ? MMR_START : Number(p.mmr), matches: Number(p.mmrMatches || 0) };
}

// Applies a checked report to every human's progress (called from match_result). Safe to repeat.
function socApplyResults(nk: nkruntime.Nakama, parsed: { teams: number; results: SocResult[] }, rawEvents: any,
                         matchId: string, mode: string, now: number, room?: boolean, ranked?: boolean): boolean {
  // room (MM-007, D-1068): a private room's match changes no MMR or rank and gives limited XP (roomXp), and no
  // coins, challenges, event progress or achievements, so rooms with friends can't be used to farm. No leaver
  // strike either: leaving a friends' room isn't leaving strangers.
  const events = socIsArray(rawEvents) ? rawEvents.slice(0, 500) : [];
  const tuning = socTuning(nk);
  const xpTable = socXpTable(tuning);   // D-127: tunable through remote config
  const season = socSeason(tuning, now);   // B-25: the running season, if any
  const mmrOf: { [id: string]: { mmr: number; matches: number } } = {};
  for (let i = 0; i < parsed.results.length; i++) {
    mmrOf[parsed.results[i].user_id] = socMmrOf(nk, parsed.results[i].user_id);
  }
  const deltas = socMmrChanges(parsed.results, parsed.teams, mmrOf);
  const edits: SocEdit[] = [];
  let fresh = false;
  const freshIds: { [id: string]: boolean } = {};
  for (let i = 0; i < parsed.results.length; i++) {
    const r = parsed.results[i];
    const xp = socMatchXp(r, parsed.teams, events, xpTable);
    const mates = parsed.results.filter(function (o) { return o.team === r.team && o.user_id !== r.user_id; })
      .map(function (o) { return o.user_id; });
    edits.push({ userId: r.user_id, key: "progress", edit: function (v) {
      const history: any[] = socIsArray(v.history) ? v.history : [];
      for (let j = 0; j < history.length; j++) {
        if (history[j].match_id === matchId) {
          return;   // already counted (the game server retried)
        }
      }
      fresh = true;
      freshIds[r.user_id] = true;
      const gained = room ? roomXp(v, xp.total, now) : xp.total;
      const seasonId = room ? "" : socSeasonOnMatch(v, season, xp.total);   // B-25: soft MMR reset at a new season
      v.xp = Number(v.xp || 0) + gained;
      if (!room) {
        v.mmr = (v.mmr === undefined ? MMR_START : Number(v.mmr)) + deltas[r.user_id];
        v.mmrMatches = Number(v.mmrMatches || 0) + 1;
      }
      v.matches = Number(v.matches || 0) + 1;
      const entry: { [key: string]: any } = { match_id: matchId, mode: mode, at: now, placement: r.placement, teams: parsed.teams,
        extracted: r.extracted, eliminations: r.eliminations, downs: r.downs, revives: r.revives, cash: r.cash,
        xp: gained, teammates: mates };
      if (room) {
        entry.room = true;                       // MM-007: shown as a private room match
      }
      if (ranked) {
        entry.ranked = true;                     // MM-011: a ranked queue match
      }
      if (seasonId !== "") {
        entry.season = seasonId;                 // B-25: season id stamped on the match
      }
      history.push(entry);
      v.history = history.slice(-HISTORY_KEEP);
    } });
  }
  socUpdate(nk, edits);
  for (let i = 0; i < parsed.results.length; i++) {
    if (freshIds[parsed.results[i].user_id] && room) {
      continue;   // MM-007: none of the rewards below for room matches
    }
    if (freshIds[parsed.results[i].user_id]) {
      socMatchCoins(nk, parsed.results[i], matchId, now);   // B-15: free coins, once per match, daily cap
      socLeaverMatch(nk, parsed.results[i], matchId, now, ranked === true);   // B-18 (+ MM-011 AC4 stricter in ranked)
      socChallengesFromMatch(nk, parsed.results[i], events, now);   // B-22: daily / weekly challenges
      socEventsFromMatch(nk, parsed.results[i], events, now);       // B-25: event challenges
      if (ranked || !mmRankedRules(nk).rankedOnly) {
        socRankFromMatch(nk, parsed.results[i], parsed.teams);      // B-31: visible rank points (MM-011: ranked only, if set)
      }
      socAchFromMatch(nk, parsed.results[i], events);               // PRG-004: achievements from verified stats
      const played = Number(socRead(nk, parsed.results[i].user_id, "progress").matches || 0);
      if (played === 1) { socFunnelStep(nk, parsed.results[i].user_id, "first_match"); }   // LIVE-002 funnel
      if (played === 5) { socFunnelStep(nk, parsed.results[i].user_id, "fifth_match"); }
    }
  }
  return fresh;   // false when every player already had this match (a retried report)
}

function rpcProgressGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const p = socRead(nk, me, "progress");
  const xp = Number(p.xp || 0);
  const lv = socLevelFromXp(xp, socXpCurve(socTuning(nk)));
  // The hidden MMR is never returned (PRG-006).
  return JSON.stringify({ xp: xp, level: lv.level, rank: socRankTitle(lv.level), level_xp: lv.levelXp,
    next_level_xp: lv.next, matches: Number(p.matches || 0),
    season: p.season ? { id: String(p.season), matches: Number(p.season_matches || 0), xp: Number(p.season_xp || 0) } : null });
}

function rpcMatchHistory(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const target = socUserIdFrom(req, "user_id") || me;
  if (target !== me) {
    socRequireReady(nk, me);   // B-0: other people's history needs the account gate
  }
  if (target !== me && !socCanSee(nk, me, target, socPrivacy(nk, target).match_history)) {
    return JSON.stringify({ matches: [], more: false, hidden: true });
  }
  const history: any[] = socRead(nk, target, "progress").history || [];
  const before = Number(req.before || 0);
  const older = before > 0 ? history.filter(function (h: any) { return Number(h.at) < before; }) : history;
  const page = older.slice(-HISTORY_PAGE).reverse();
  const mateIds: string[] = [];
  for (let i = 0; i < page.length; i++) {
    const ids: string[] = page[i].teammates || [];
    for (let j = 0; j < ids.length; j++) {
      if (mateIds.indexOf(ids[j]) < 0) {
        mateIds.push(ids[j]);
      }
    }
  }
  const profiles = socProfiles(nk, mateIds);
  const matches = page.map(function (h: any) {
    const out: { [key: string]: any } = {};
    for (const key in h) {
      out[key] = h[key];
    }
    // Partner shown by username only (PRG-008: reveal rules come later); blocked or deleted partners are left out.
    out.teammates = (h.teammates || []).filter(function (id: string) {
      return profiles[id] !== undefined && !isBlocked(nk, me, id);
    }).map(function (id: string) { return { user_id: id, username: String(profiles[id].username || "") }; });
    return out;
  });
  return JSON.stringify({ matches: matches, more: older.length > page.length });
}
