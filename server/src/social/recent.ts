// Recently played (Agent B task B-3: CON-007). Decision D-106.
//
// match_roster: called by GAME SERVERS ONLY when a match ends (runtime HTTP key, no player session),
// like server_heartbeat in main.ts. Payload (JSON), humans only — bots are never sent and never stored:
//   {
//     "match_id": "lc-8f3a…",                // unique per match: letters, digits, - and _, max 64
//     "mode": "last_call",
//     "players": [ {"user_id": "<uuid>", "team": 0, "extracted": true, "near_partner_s": 412}, … ],
//     "events":  [ {"type": "revive", "by": "<uuid>", "for": "<uuid>"}, … ]     // optional (Chemistry, B-4)
//   }
//   event types: revive, rescue (payphone), vault (opened together), trade_kill (avenged), ping_followed.
//   Sending the same match twice is harmless (each player's list remembers the match ids it already has).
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
const ROSTER_MODES = ["last_call"];

function rpcMatchRoster(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw Error("Servers only.");
  }
  const req = parseJson(payload);
  const matchId = String(req.match_id || "");
  if (!/^[A-Za-z0-9_\-]{1,64}$/.test(matchId)) {
    throw Error("Bad match id.");
  }
  const mode = String(req.mode || "last_call");
  if (ROSTER_MODES.indexOf(mode) < 0) {
    throw Error("Unknown mode.");
  }
  const players = socRosterPlayers(req.players);
  const now = socNow();
  if (players.length < 2) {
    return JSON.stringify({ ok: true, stored: 0 });   // nobody to remember
  }
  const edits: SocEdit[] = [];
  for (let i = 0; i < players.length; i++) {
    const me = players[i];
    edits.push({ userId: me.user_id, key: "recent", edit: function (v) {
      socAddMatch(v, me, players, matchId, mode, now);
    } });
  }
  socUpdate(nk, edits);
  const pairs = socChemistryFromMatch(nk, players, req.events, matchId, now);   // B-4
  logger.info("match_roster: match stored for %s players, %s teammate pairs", String(players.length), String(pairs));
  return JSON.stringify({ ok: true, stored: players.length });
}

// The humans in a roster: valid ids only, each once. Anything else is dropped (bots have no user id).
function socRosterPlayers(raw: any): SocRosterPlayer[] {
  if (!socIsArray(raw)) {
    throw Error("No players.");
  }
  if (raw.length > ROSTER_MAX_PLAYERS) {
    throw Error("Too many players.");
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
  for (let i = 0; i < players.length; i++) {
    const other = players[i];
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
  const me = requireUser(ctx);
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
