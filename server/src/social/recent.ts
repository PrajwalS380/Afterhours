// Recently played (Agent B task B-3: CON-007). Decision D-106.
//
// match_result (alias match_roster): called by GAME SERVERS ONLY when a match ends (runtime HTTP key, no player
// session), ONE report per match. Players are identified ONLY by the signed ticket find_match gave them (T-35, B-3b):
//   {
//     "match_id": "lc-<seed>-<token prefix>",  // letters, digits, - and _, max 64; the same id twice counts once
//     "token": "<match token>",               // ticket signatures are checked against it
//     "mode": "last_call", "teams": 6, "duration_s": 905,
//     "players": [ {"ticket": "<uuid>.<sig>", "team": 0, "placement": 2, "extracted": true, "eliminations": 3,
//                   "downs": 4, "revives": 1, "cash": 4200, "alive_s": 900, "near_partner_s": 412}, … ],
//     "events":  [ {"type": "revive", "by": "<ticket>", "for": "<ticket>"}, … ]     // optional (Chemistry, B-4)
//     "case_id": "<uuid>"                      // Clue Hunt only (SYS-M6); players may carry "group_id", and events
//                                              // {"type": "clue_secured", "clue_id", "group_id", "by": "<ticket>"}
//   }
//   Humans only (bots have no ticket). Event types: revive, rescue (payphone), vault (opened together), trade_kill
//   (avenged), ping_followed. A bare "user_id" is ignored, invalid tickets are dropped, and a report without a single
//   valid ticket is refused. Placement and the other result fields are used by XP and MMR (B-8).
//
// recently_played (players) → {players: [{user_id, username, avatar_id, role, match_id, mode, at, connected, can_request}]}
//   role: "teammate" | "opponent". Newest first. Blocked players are hidden.
//
// Storage: social/<user>/recent = {items: [{user, role, match, mode, at}], matches: [{id, at}]}
//   one item per other player (their latest match with you), from your last 20 matches, max 50 players,
//   nothing older than 7 days.

const RECENT_MAX_PEOPLE = 50;
const RECENT_MAX_MATCHES = 20;                // CON-007: last 20 matches
const ROSTER_MAX_PLAYERS = 100;               // room for bigger modes later (Blackout)
const ROSTER_MODES = ["last_call", "clue_hunt", "job", "night_shift", "contract", "last_run", "heist", "police", "fight_club"];   // fight_club: DR-019 (Lead)   // heist: DR-055 (Lead)   // contract: DR-051 (Lead)   // night_shift: FUT-001 rounds (Lead)   // clue_hunt: SYS-M4, with case_id (SYS-M6); job: no placements, so no MMR (D-1052)

function rpcMatchRoster(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const matchId = String(req.match_id || "");
  if (!/^[A-Za-z0-9_\-]{1,64}$/.test(matchId)) {
    throw socError("Bad match id.", 3);
  }
  const mode = String(req.mode || "last_call");
  if (ROSTER_MODES.indexOf(mode) < 0) {
    throw socError("Unknown mode.", 3);
  }
  socResolveTickets(ctx, nk, req);   // B-3b (T-35): players and events are identified by signed tickets only
  const players = socRosterPlayers(req.players);
  const now = socNow();
  let parsed: { teams: number; results: SocResult[] } | null = null;
  try {
    parsed = socParseResults(req, players);   // B-8: check everything BEFORE storing anything
  } catch (e) {
    logger.warn("match_result refused: %s", String((e as any).message || e));
    throw e;
  }
  const room = roomMatch(nk, String(req.token || ""));   // MM-007: private room → no MMR, limited XP (rooms.ts)
  const ranked = !room && mmRankedMatch(nk, String(req.token || ""));   // MM-011: from the ranked queue
  if (parsed && socApplyResults(nk, parsed, req.events, matchId, mode, now, room, ranked)) {   // XP, MMR, match history (B-8)
    socMetric(nk, now, function (v) { v.matches = Number(v.matches || 0) + 1; });   // reports per 1,000 matches (B-11)
  }
  nsOnResult(nk, String(req.token || ""));   // FUT-001: a Night Shift round is over (Lead's night_shift.ts)
  contractOnResult(nk, req);
  policeOnResult(nk, req);    // DR-058: patrol XP and violations from a police call's signed report (police.ts)
  fightOnResult(nk, req);     // DR-019: a fight night's purse, fighter XP, Heat and ratings, from this signed report (fight_club.ts)
  heistOnResult(nk, req);     // DR-055: a heist's crew pay and the target's cooldown, from this signed report (heists.ts)
  lastRunOnResult(nk, req);   // DR-051: the Last Run's courier, from this signed report (lastrun.ts)   // DR-051: an online night contract is over; pays from this signed report (contracts.ts)
  try {
    mysFromMatch(nk, logger, req, matchId, now);   // SYS-M6: groups and secured clues of this match's case
  } catch (e) {
    logger.warn("match_result: case part failed");   // the rest of the report still counts
  }
  try {
    wldFromMatch(nk, logger, req, now);   // SYS-W1: the report's world block → events → World state
  } catch (e) {
    logger.warn("match_result: world part failed");   // events already logged are replayed on the next read
  }
  if (players.length < 2) {
    return JSON.stringify({ ok: true, stored: 0 });   // nobody to remember
  }
  socAfterpartyOpen(nk, matchId, players.map(function (p) { return p.user_id; }), now);   // B-19: opt-in room
  const edits: SocEdit[] = [];
  for (let i = 0; i < players.length; i++) {
    const me = players[i];
    edits.push({ userId: me.user_id, key: "recent", edit: function (v) {
      socAddMatch(v, me, players, matchId, mode, now);
    } });
  }
  socUpdate(nk, edits);
  const pairs = socChemistryFromMatch(nk, players, req.events, matchId, now);   // B-4
  socMemoryWins(nk, req.players, matchId);   // TRU-004: wins together
  logger.info("match_roster: match stored for %s players, %s teammate pairs", String(players.length), String(pairs));
  return JSON.stringify({ ok: true, stored: players.length });
}

// The humans in a roster: valid ids only, each once. Anything else is dropped (bots have no user id).
// B-3b (T-35): the game server identifies players only by the ticket find_match gave them, signed for this match's
// token. Each ticket is turned back into a user id with matchTicketUser (main.ts); a bare user_id is NEVER trusted,
// a player with an invalid ticket is dropped, and a report without one valid player is refused. Events name players
// by ticket too ("by"/"for"); an event whose tickets don't resolve is dropped.
function socResolveTickets(ctx: nkruntime.Context, nk: nkruntime.Nakama, req: { [key: string]: any }): void {
  const token = String(req.token || "");
  const raw: any[] = socIsArray(req.players) ? req.players : [];
  if (raw.length > ROSTER_MAX_PLAYERS) {
    throw socError("Too many players.", 3);
  }
  const byTicket: { [ticket: string]: string } = {};
  const players: any[] = [];
  for (let i = 0; i < raw.length; i++) {
    const p = raw[i] && typeof raw[i] === "object" ? raw[i] : {};
    const ticket = String(p.ticket || "").substring(0, 200);
    const user = token !== "" && ticket !== "" ? matchTicketUser(ctx, nk, ticket, token) : "";
    if (user === "") {
      continue;
    }
    byTicket[ticket] = user;
    const copy: { [key: string]: any } = {};
    for (const field in p) {
      if (field !== "ticket" && field !== "user_id") { copy[field] = p[field]; }
    }
    copy.user_id = user;
    players.push(copy);
  }
  if (players.length === 0) {
    throw socError("No valid players in this report.", 3);
  }
  req.players = players;
  req.events = (socIsArray(req.events) ? req.events : []).slice(0, 500).filter(function (e: any) {
    if (e && (e.type === "clue_secured" || e.type === "heist_evidence" || e.type === "police_violation" || e.type === "heist_hack")) {
      return byTicket[String(e.by)] !== undefined;   // SYS-M6: {type, clue_id, group_id, by}; DR-055 AC8: {type, kind, at, room, by}
    }
    return e && byTicket[String(e.by)] !== undefined && byTicket[String(e.for)] !== undefined;
  }).map(function (e: any) {
    if (e.type === "clue_secured") {
      return { type: "clue_secured", by: byTicket[String(e.by)], clue_id: String(e.clue_id || "").substring(0, 20),
        group_id: String(e.group_id || "").substring(0, 64) };
    }
    if (e.type === "heist_evidence") {
      return { type: "heist_evidence", by: byTicket[String(e.by)], kind: String(e.kind || "").substring(0, 20),
        at: Math.max(0, Math.min(7200, Math.floor(Number(e.at) || 0))), room: Math.max(-1, Math.min(24, Math.floor(Number(e.room) || 0))) };
    }
    if (e.type === "heist_hack") {   // DR-057 (D-1102): a door panel hacked in a heist, by ticket
      return { type: "heist_hack", by: byTicket[String(e.by)], panel: String(e.panel || "").substring(0, 12),
        security: Math.max(0, Math.min(3, Math.floor(Number(e.security) || 0))), seconds: Math.max(0, Math.min(7200, Math.floor(Number(e.seconds) || 0))) };
    }
    if (e.type === "police_violation") {
      return { type: "police_violation", by: byTicket[String(e.by)] };   // DR-058 AC5: the officer, by ticket
    }
    return { type: String(e.type), by: byTicket[String(e.by)], for: byTicket[String(e.for)] };
  });
}

function socRosterPlayers(raw: any): SocRosterPlayer[] {
  if (!socIsArray(raw)) {
    throw socError("No players.", 3);
  }
  if (raw.length > ROSTER_MAX_PLAYERS) {
    throw socError("Too many players.", 3);
  }
  const out: SocRosterPlayer[] = [];
  const seen: string[] = [];
  for (let i = 0; i < raw.length; i++) {
    const p = raw[i] || {};
    const id = String(p.user_id || "");
    if (!SOC_UUID.test(id) || seen.indexOf(id) >= 0 || p.is_bot === true) {
      continue;
    }
    seen.push(id);
    out.push({ user_id: id, team: Number(p.team), extracted: p.extracted === true,
      near_s: Math.max(0, Math.min(Number(p.near_partner_s) || 0, 24 * 60 * 60)) });
  }
  return out;
}

// Adds one match to a player's recent list, then trims it (CON-007 / D-106).
function socAddMatch(v: { [key: string]: any }, me: { user_id: string; team: number }, players: { user_id: string; team: number }[],
                     matchId: string, mode: string, now: number): void {
  const matches: any[] = socIsArray(v.matches) ? v.matches : [];
  let items: any[] = socIsArray(v.items) ? v.items : [];
  for (let i = 0; i < matches.length; i++) {
    if (matches[i].id === matchId) {
      return;   // already stored (the game server retried)
    }
  }
  matches.push({ id: matchId, at: now });
  // Opponents first, teammates last: when a big match (more than 50 people) is trimmed, your teammates stay.
  const ordered = players.filter(function (p) { return p.team !== me.team; })
    .concat(players.filter(function (p) { return p.team === me.team; }));
  for (let i = 0; i < ordered.length; i++) {
    const other = ordered[i];
    if (other.user_id === me.user_id) {
      continue;
    }
    items = items.filter(function (it: any) { return it.user !== other.user_id; });   // keep only the latest match together
    items.push({ user: other.user_id, role: other.team === me.team ? "teammate" : "opponent", match: matchId, mode: mode, at: now });
  }
  socTrimRecent(v, matches, items, now);
}

function socTrimRecent(v: { [key: string]: any }, matches: any[], items: any[], now: number): void {
  const fresh = function (x: any) { return now - Number(x.at) < SOC_RECENT_MS; };
  let keepMatches = matches.filter(fresh);
  while (keepMatches.length > RECENT_MAX_MATCHES) {
    keepMatches.shift();
  }
  const ids = keepMatches.map(function (m: any) { return String(m.id); });
  let keep = items.filter(function (it: any) { return fresh(it) && ids.indexOf(String(it.match)) >= 0; });
  while (keep.length > RECENT_MAX_PEOPLE) {
    keep.shift();   // oldest first
  }
  v.matches = keepMatches;
  v.items = keep;
}

function rpcRecentlyPlayed(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const now = socNow();
  const v = socRead(nk, me, "recent");
  socTrimRecent(v, socIsArray(v.matches) ? v.matches : [], socIsArray(v.items) ? v.items : [], now);
  const items = (v.items as any[]).filter(function (it: any) { return !isBlocked(nk, me, it.user); });
  items.reverse();   // newest first
  const profiles = socProfiles(nk, items.map(function (it: any) { return String(it.user); }));
  const players = items.map(function (it: any) {
    const person = socPerson(it.user, profiles[it.user]);
    person.role = it.role;
    person.match_id = it.match;
    person.mode = it.mode;
    person.at = it.at;
    person.connected = socAreConnected(nk, me, it.user);
    person.can_request = socRequestProblem(nk, me, it.user, now) === "";
    return person;
  });
  return JSON.stringify({ players: players });
}
