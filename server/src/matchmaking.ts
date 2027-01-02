// Matchmaking queue (MM-001/002/004, T-38). Lead-owned.
//
// find_match puts the caller's group (their ready party, or just them) in one shared queue, pairs duos with
// Agent B's formDuos() (similar MMR, never two players where one blocked the other, parties stay together) and
// gives each duo a game server. The app polls: it calls find_match every ~2 s until the reply has a `host`.
//   find_match {mode?} → {host, port, token, cert, ticket, duo, mode, case_id, group_id}   a server is ready
//   (mode "last_call" (default) or "clue_hunt"; each mode has its own queue and its own servers' matches.
//    Clue Hunt: the match gets one case from Agent B's mysCaseForMatch; group_id = party id, pair_<hash> for a
//    stranger duo (mysPairGroupId) or solo_<user> with a bot partner (SYS-M6 hand-off, L-2).
//    A rematch lobby (CON-003, socRematchFor) sends its duos to the same match when they queue together.)
//             → {queued: true, waited_s, message}            still looking: call again in ~2 s
//   mm_cancel  → {ok}                                         leave the queue
//   mm_stats   → {modes: {<mode>: {playing, searching, wait_s}}}   HUB-002: counts and a typical wait (no names)
//   server_drain {on} → {on, busy}   deploys only (runtime http key, OPS-007 AC3): while on, no new match is handed
//              out, so running matches can finish before game servers restart. busy = servers still in a match or
//              gathering players. Switches itself off after MM_DRAIN_MAX_MS, so a broken deploy never blocks play.
// A solo player nobody fits after MM_SOLO_WAIT_S seconds (default 20) plays with a bot partner.
//
// Ranked (MM-011, D-1076): find_match {mode: "ranked"} → a LAST CALL match marked ranked (reply mode "last_call").
//   • Only from level RANKED_MIN_LEVEL (remote config rank.min_level, default 10).
//   • No bots at all: no bot teams, and a solo player waits for a human partner (no bot partner), however long.
//     The reply says so honestly ("Ranked has no bots, so it can take longer").
//   • A party's two players may be at most rank.max_party_gap RP apart (default 900, about two tiers).
//   • The match needs RANKED_HUMANS players (env, default 4) before it starts.
//   • The token is remembered (matchmaking/<sys>/rk_<token>) so match_result knows the match was ranked: leaving it
//     gives a longer cool-down (leaver.ts), and with rank.ranked_only on, only ranked matches change rank points.
// `duo` is a random key both partners send in their hello, so the game server seats them as teammates.
//
// Storage: matchmaking/<system>/queue {groups: [{id, members, joined, seen}], assigned: {userId: {...}}}.
// One object written with a version check, so two players polling at once can't both take the same partner.
// Fine for Stage 1–2 (hundreds in the queue); move to Nakama's matchmaker or a sharded queue before that hurts.

const MM = "matchmaking";
const MM_QUEUE = "queue";
const MM_GONE_MS = 15000;            // a group that hasn't polled for 15 s has left the queue
const MM_ASSIGN_KEEP_MS = 60000;     // a found match waits 60 s for its player to pick it up
const MM_SOLO_WAIT_DEFAULT_S = 20;   // T-38 (Recommended): then a bot partner
const MM_MODES = ["last_call", "clue_hunt", "job", "ranked"];   // "ranked": LAST CALL's ranked queue (MM-011)
const MM_JOB_CREW = 4;               // job (DR-016, D-1052): the party is the crew; crew bots fill the other seats
const MM_WAITS_KEPT = 20;            // HUB-002: recent waits per mode for the typical-wait estimate
const MM_CLUE_HUNT_TEMPLATES = ["pier4_breakin", "stopped_clock"];   // Case-File templates usable in Clue Hunt (SYS-M4)

function mmQueueKey(mode: string): string {
  return mode === "last_call" ? MM_QUEUE : MM_QUEUE + "_" + mode;
}

function mmMode(payload: string): string {
  let mode = "last_call";
  try {
    const p = payload ? JSON.parse(payload) : {};
    if (p && typeof p.mode === "string") { mode = p.mode; }
  } catch (e) {
    // an empty or broken payload means the default mode
  }
  if (MM_MODES.indexOf(mode) < 0) {
    throw socError("Unknown mode.", 3);
  }
  return mode;
}

interface MmGroup { id: string; members: string[]; joined: number; seen: number; region?: string; world?: string; }

// ---------------------------------------------------------------- regions and ping (MM-001, MM-006, D-1176)
// mm_regions → {regions: [{id, name, ping_url, servers}], default}   the phone pings each one (ping_url, or the
//   backend itself when empty), shows the ping and sends {pings: {<region>: ms}} with find_match.
// A group queues on the best region that has a game server (AC2/AC3); pairs form inside a region first, and only a
// group that has waited MM_REGION_MERGE_S pairs across regions. With one region (today) nothing changes.
// Regions come from remote config `regions` ([{id, name, ping_url}]); game servers say theirs in the heartbeat
// (GAME_REGION / --region, default "in-west").
const MM_DEFAULT_REGION = "in-west";
const MM_REGION_MERGE_S = 12;
const MM_REGION_RE = /^[a-z0-9-]{1,24}$/;

function mmRegionList(nk: nkruntime.Nakama): { id: string; name: string; ping_url: string }[] {
  const cfg = (socConfig(nk).values || {}).regions;
  const out: { id: string; name: string; ping_url: string }[] = [];
  if (socIsArray(cfg)) {
    for (const r of cfg as any[]) {
      const id = String((r && r.id) || "");
      const url = String((r && r.ping_url) || "");
      if (MM_REGION_RE.test(id) && (url === "" || url.indexOf("https://") === 0) && out.length < 8) {
        out.push({ id: id, name: String(r.name || id).substring(0, 30), ping_url: url });
      }
    }
  }
  return out.length > 0 ? out : [{ id: MM_DEFAULT_REGION, name: "Mumbai", ping_url: "" }];
}

function mmRegionOf(s: GameServer): string {
  return s.region && MM_REGION_RE.test(s.region) ? s.region : MM_DEFAULT_REGION;
}

// The phone's pings, cleaned: only known region ids, whole milliseconds 1–5000.
function mmPings(payload: string, known: string[]): { [region: string]: number } {
  const raw = parseJson(payload).pings;
  const out: { [region: string]: number } = {};
  if (raw && typeof raw === "object") {
    for (const id of known) {
      const ms = Math.round(Number(raw[id]));
      if (isFinite(ms) && ms >= 1 && ms <= 5000) {
        out[id] = ms;
      }
    }
  }
  return out;
}

// The best region: lowest ping among regions with a game server; without pings, the first region with one.
function mmChooseRegion(pings: { [region: string]: number }, withServers: string[], all: string[]): string {
  let best = "";
  let bestMs = Infinity;
  for (const id of withServers) {
    const ms = pings[id] !== undefined ? pings[id] : 4000 + all.indexOf(id);
    if (ms < bestMs) { best = id; bestMs = ms; }
  }
  return best !== "" ? best : (all[0] || MM_DEFAULT_REGION);
}

function rpcMmRegions(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const servers = mmServers(nk, Date.now());
  const list = mmRegionList(nk);
  return JSON.stringify({ default: list[0].id, regions: list.map(function (r) {
    return { id: r.id, name: r.name, ping_url: r.ping_url,
      servers: servers.filter(function (s) { return mmRegionOf(s) === r.id; }).length };
  }) });
}
interface MmAssignment { host: string; port: number; token: string; cert: string; duo: string; at: number;
  mode?: string; caseId?: string; groupId?: string; ranked?: boolean; }

function rpcFindMatch(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // signed-in players only; answers in their language (B-30)
  if (!accountReady(nk, me)) {
    // Say which step is missing: the closed-beta invite code (B-26) or the 18+ / terms gate.
    throw socError(socBetaOk(nk, me) ? "Confirm your age and accept the terms first." : "Enter your invite code first (closed beta).", 9);
  }
  socRequireNoBan(nk, me, "matchmaking");   // B-11
  const block = socMatchmakingBlock(nk, me);   // B-18 (H-2): leaver / AFK cool-down; the message says when it ends
  if (block.blocked) {
    throw socError(block.message, 9);
  }
  const mode = mmMode(payload);
  if (mode === "ranked") {
    mmRankedGate(nk, me);
  }
  const qkey = mmQueueKey(mode);
  const regionIds = mmRegionList(nk).map(function (r) { return r.id; });
  const live = mmServers(nk, Date.now()).map(mmRegionOf);
  const region = mmChooseRegion(mmPings(payload, regionIds), regionIds.filter(function (id) { return live.indexOf(id) >= 0; }), regionIds);
  for (let attempt = 0; ; attempt++) {
    const found = nk.storageRead([{ collection: MM, key: qkey, userId: SYSTEM_USER }]);
    const q = found.length > 0 ? socPlain(found[0].value) : {};
    const reply = mmStep(ctx, logger, nk, q, me, Date.now(), mode, region, mmWorldOf(nk, payload));
    try {
      nk.storageWrite([{ collection: MM, key: qkey, userId: SYSTEM_USER, value: q, permissionRead: 0, permissionWrite: 0,
        version: found.length > 0 ? found[0].version : "*" }]);
    } catch (e) {
      if (attempt < 4) {
        continue;   // someone else changed the queue at the same moment: read it again
      }
      throw socError("Matchmaking is busy. Try again in a moment.", 14);
    }
    return JSON.stringify(reply);
  }
}

function rpcMmCancel(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // signed-in players only; answers in their language (B-30)
  for (const mode of MM_MODES) {
    mmCancelIn(nk, mmQueueKey(mode), me);
  }
  return JSON.stringify({ ok: true });
}

function mmCancelIn(nk: nkruntime.Nakama, qkey: string, me: string): void {
  for (let attempt = 0; attempt < 5; attempt++) {
    const found = nk.storageRead([{ collection: MM, key: qkey, userId: SYSTEM_USER }]);
    if (found.length === 0) {
      break;
    }
    const q = socPlain(found[0].value);
    q.groups = (q.groups || []).filter(function (g: MmGroup) { return g.members.indexOf(me) < 0; });
    if (q.assigned) {
      delete q.assigned[me];
    }
    try {
      nk.storageWrite([{ collection: MM, key: qkey, userId: SYSTEM_USER, value: q, permissionRead: 0, permissionWrite: 0,
        version: found[0].version }]);
      break;
    } catch (e) {
      // changed meanwhile: try again
    }
  }
}

const RANKED_MIN_LEVEL_DEFAULT = 10;
const RANKED_MAX_GAP_DEFAULT = 900;
const RANKED_HUMANS_DEFAULT = 4;

function mmRankedRules(nk: nkruntime.Nakama): { minLevel: number; maxGap: number; rankedOnly: boolean } {
  const o = socTuneObj(socTuning(nk).rank);
  return { minLevel: socTuneNum(o.min_level, RANKED_MIN_LEVEL_DEFAULT, 1, 100), maxGap: socTuneNum(o.max_party_gap, RANKED_MAX_GAP_DEFAULT, 100, 5000),
    rankedOnly: o.ranked_only === true };
}

function mmLevelOf(nk: nkruntime.Nakama, userId: string): number {
  return socLevelFromXp(Number(socRead(nk, userId, "progress").xp || 0), socXpCurve(socTuning(nk))).level;
}

// AC1 + party gap rule: throws with a clear reason when this player (or their party) can't queue ranked.
function mmRankedGate(nk: nkruntime.Nakama, me: string): void {
  const rules = mmRankedRules(nk);
  if (mmLevelOf(nk, me) < rules.minLevel) {
    throw socError("Ranked opens at level " + rules.minLevel + ". Play a few more matches first.", 9);
  }
  const p = socPartyOf(nk, me);
  if (p && socIsArray(p.members) && p.members.length >= 2) {
    const season = socSeasonId(nk);
    const members: string[] = p.members.slice(0, 2);
    for (const m of members) {
      if (m !== me && mmLevelOf(nk, m) < rules.minLevel) {
        throw socError("Your partner needs level " + rules.minLevel + " for ranked.", 9);
      }
    }
    const a = socRankNow(nk, members[0], season).rp;
    const b = socRankNow(nk, members[1], season).rp;
    if (Math.abs(a - b) > rules.maxGap) {
      throw socError("Your ranks are too far apart for ranked (at most " + rules.maxGap + " points). Play a normal match together instead.", 9);
    }
  }
}

// MM-011: was this match token handed out by the ranked queue?
function mmRankedMatch(nk: nkruntime.Nakama, token: string): boolean {
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return false;
  }
  return nk.storageRead([{ collection: MM, key: "rk_" + token, userId: SYSTEM_USER }]).length > 0;
}

// My ready party (everyone ready, everyone allowed to play), or just me.
function mmGroupOf(nk: nkruntime.Nakama, me: string): { id: string; members: string[] } {
  const p = socPartyOf(nk, me);
  if (!p || !socIsArray(p.members) || p.members.length < 2) {
    return { id: "s:" + me, members: [me] };
  }
  const members: string[] = p.members.slice(0, 2);
  for (let i = 0; i < members.length; i++) {
    if ((p.ready || {})[members[i]] !== true) {
      throw socError("Everyone in your party must tap Ready first.", 9);
    }
    if (members[i] !== me && (!accountReady(nk, members[i]) || hasBan(nk, members[i], "matchmaking") ||
        socMatchmakingBlock(nk, members[i]).blocked)) {
      throw socError("Your partner can't play right now.", 9);
    }
  }
  return { id: "p:" + p.id, members: members };
}

// One poll: tidy the queue, add/refresh my group, form duos, hand out servers. Changes `q` in place.
function mmStep(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, q: { [key: string]: any },
                me: string, now: number, mode?: string, region?: string, world?: string): { [key: string]: any } {
  mode = mode || "last_call";
  region = region && MM_REGION_RE.test(region) ? region : MM_DEFAULT_REGION;
  q.groups = ((q.groups || []) as MmGroup[]).filter(function (g) { return now - Number(g.seen) < MM_GONE_MS; });
  q.assigned = q.assigned || {};
  for (const uid in q.assigned) {
    if (now - Number(q.assigned[uid].at) > MM_ASSIGN_KEEP_MS) {
      delete q.assigned[uid];
    }
  }
  if (q.assigned[me]) {
    return mmPickUp(ctx, nk, q, me);   // my partner already found us a match (even if Ready was reset since)
  }
  const group = mmGroupOf(nk, me);
  // Join (or refresh). Anyone in my group leaves any other group first (e.g. was solo, then partied up).
  q.groups = (q.groups as MmGroup[]).filter(function (g) {
    return g.id === group.id || g.members.every(function (m) { return group.members.indexOf(m) < 0; });
  });
  let mine: MmGroup | null = null;
  for (const g of q.groups as MmGroup[]) {
    if (g.id === group.id) { mine = g; }
  }
  if (!mine) {
    mine = { id: group.id, members: group.members, joined: now, seen: now };
    q.groups.push(mine);
  }
  // CON-003: a rematch agreed in the Afterparty sends this group to the same match as the rest of its lobby.
  const lobby = socRematchFor(nk, me);
  (mine as any).lobby = lobby.length > 1 ? "r" + (mysHash("rematch|" + lobby.slice().sort().join("|")) >>> 0).toString(16) : "";
  mine.seen = now;
  mine.members = group.members;
  mine.region = region;   // MM-006: where this group plays (its best region with a server, refreshed every poll)
  mine.world = world || "";   // SYS-C4: the World the group plays in (its weather goes to the match server)

  const soloWait = mmSoloWait(ctx);
  const groups = q.groups as MmGroup[];
  const entries = socDuoEntries(nk, groups.map(function (g) {
    return { id: g.id, members: g.members, waited_s: (now - Number(g.joined)) / 1000 };
  }));
  const formed = mode === "job" ? { duos: [], waiting: [] as string[] } : mmFormByRegion(entries, groups);
  const ready: { members: string[]; mmr: number }[] = formed.duos.slice();
  for (const e of entries) {
    if (mode === "job") {
      ready.push({ members: e.members.slice(0, MM_JOB_CREW), mmr: e.mmr });   // a crew never waits for strangers
    } else if (mode !== "ranked" && formed.waiting.indexOf(e.id) >= 0 && e.waited_s >= soloWait) {
      ready.push({ members: e.members, mmr: e.mmr });   // nobody fits yet: play with a bot partner
    }
  }
  const servers = mmServers(nk, now);
  let full = false;
  for (const duo of ready) {
    const lobbyKey = mmLobbyOf(groups, duo.members);
    const s = mmPickServer(ctx, nk, servers, duo.members.length, now, mode, lobbyKey, duo.mmr, mmRegionFor(groups, duo.members),
      mmWorldFor(groups, duo.members));
    if (!s) {
      logger.warn("find_match: no game server free (%s known)", String(servers.length));
      full = true;
      break;
    }
    const key = duo.members.length >= 2 ? nk.uuidv4().replace(/-/g, "").substring(0, 12) : "";
    const groupId = mmGroupIdFor(groups, duo.members);
    for (const m of duo.members) {
      q.assigned[m] = { host: s.host, port: s.port, token: s.token || "", cert: s.cert || "", duo: key, at: now,
        mode: mode === "ranked" ? "last_call" : mode, caseId: s.caseId || "", groupId: groupId, ranked: mode === "ranked" };
    }
    // HUB-002: remember how long this duo waited (last MM_WAITS_KEPT), for the typical wait in mm_stats.
    for (const g of groups) {
      if (g.members.some(function (m) { return duo.members.indexOf(m) >= 0; })) {
        q.waits = ((q.waits || []) as number[]).concat([Math.round((now - Number(g.joined)) / 1000)]).slice(-MM_WAITS_KEPT);
        break;
      }
    }
    q.groups = (q.groups as MmGroup[]).filter(function (g) {
      return g.members.every(function (m) { return duo.members.indexOf(m) < 0; });
    });
  }
  if (q.assigned[me]) {
    return mmPickUp(ctx, nk, q, me);
  }
  return { queued: true, waited_s: Math.floor((now - mine.joined) / 1000), ranked: mode === "ranked",
    message: full ? "No game server is free right now — still trying…"
      : mode === "ranked" ? "Finding ranked players… Ranked has no bots, so it can take longer." : "Finding players…" };
}

function mmPickUp(ctx: nkruntime.Context, nk: nkruntime.Nakama, q: { [key: string]: any }, me: string): { [key: string]: any } {
  const a = q.assigned[me] as MmAssignment;
  delete q.assigned[me];
  return { host: a.host, port: a.port, token: a.token, cert: a.cert, duo: a.duo, ticket: matchTicket(ctx, nk, me, a.token),
    mode: a.mode || "last_call", case_id: a.caseId || "", group_id: a.groupId || "", ranked: a.ranked === true };
}

// SYS-M6 group id for a duo: the party id if they queued as a party, pair_<hash> for two strangers, solo_<user>
// for one player with a bot partner.
function mmGroupIdFor(groups: MmGroup[], members: string[]): string {
  for (const g of groups) {
    if (g.id.indexOf("p:") === 0 && members.every(function (m) { return g.members.indexOf(m) >= 0; })) {
      return g.id.substring(2).replace(/[^A-Za-z0-9_-]/g, "").substring(0, 64);
    }
  }
  if (members.length >= 2) {
    return mysPairGroupId(members[0], members[1]);
  }
  return "solo_" + members[0];
}

// The rematch lobby key of these players' group(s), or "" (CON-003).
function mmLobbyOf(groups: MmGroup[], members: string[]): string {
  for (const g of groups) {
    if (members.some(function (m) { return g.members.indexOf(m) >= 0; }) && (g as any).lobby) {
      return String((g as any).lobby);
    }
  }
  return "";
}

function mmSoloWait(ctx: nkruntime.Context): number {
  const v = parseFloat(ctx.env["MM_SOLO_WAIT_S"] || "");
  return isNaN(v) || v < 0 ? MM_SOLO_WAIT_DEFAULT_S : v;
}

function mmServers(nk: nkruntime.Nakama, now: number): GameServer[] {
  const listing = nk.storageList(SYSTEM_USER, SERVERS, 100);
  return (listing.objects || []).map(function (o) {
    const s = socPlain(o.value) as GameServer;
    s._v = o.version;
    return s;
  }).filter(function (s) { return now - s.lastSeen < STALE_MS; });
}

// A server already gathering players with room for this group, else an idle one with a brand-new match token.
// Room = the humans the match waits for (MATCH_HUMANS); seats handed out but not joined yet count as taken.
// ---------------------------------------------------------------- deploy drain (OPS-007 AC3)

const MM_ALLOCATOR = "allocator";
const MM_DRAIN_MAX_MS = 40 * 60 * 1000;   // a 16-minute match plus lobby and slack; then drain ends by itself

function mmDraining(nk: nkruntime.Nakama, now: number): boolean {
  const got = nk.storageRead([{ collection: MM_ALLOCATOR, key: "drain", userId: SYSTEM_USER }]);
  return got.length > 0 && Number((got[0].value as any).until || 0) > now;
}

function rpcServerDrain(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const now = Date.now();
  nk.storageWrite([{ collection: MM_ALLOCATOR, key: "drain", userId: SYSTEM_USER,
    value: { until: req.on === true ? now + MM_DRAIN_MAX_MS : 0 }, permissionRead: 0, permissionWrite: 0 }]);
  const busy = mmServers(nk, now).filter(function (s) {
    return s.state === "in_match" || ((s.state === "lobby" || s.state === "survive") && s.players > 0);
  }).length;
  logger.info("allocator drain=" + (req.on === true) + " busy=" + busy);
  return JSON.stringify({ on: req.on === true, busy: busy });
}

// MM-001: pairs form inside each region first; a group that has waited MM_REGION_MERGE_S may pair across regions.
function mmFormByRegion(entries: SocQueueEntry[], groups: MmGroup[]): { duos: { members: string[]; mmr: number }[]; waiting: string[] } {
  const regionOf: { [id: string]: string } = {};
  for (const g of groups) { regionOf[g.id] = g.region || MM_DEFAULT_REGION; }
  const regions: string[] = [];
  for (const e of entries) {
    const r = regionOf[e.id] || MM_DEFAULT_REGION;
    if (regions.indexOf(r) < 0) { regions.push(r); }
  }
  if (regions.length <= 1) {
    return formDuos(entries);   // one region (today): exactly the old pairing
  }
  const duos: { members: string[]; mmr: number }[] = [];
  let left: string[] = [];
  for (const r of regions) {
    const f = formDuos(entries.filter(function (e) { return (regionOf[e.id] || MM_DEFAULT_REGION) === r; }));
    for (const d of f.duos) { duos.push(d); }
    left = left.concat(f.waiting);
  }
  const patient = entries.filter(function (e) { return left.indexOf(e.id) >= 0 && e.waited_s >= MM_REGION_MERGE_S; });
  const cross = formDuos(patient);
  for (const d of cross.duos) { duos.push(d); }
  const paired: string[] = [];
  for (const d of cross.duos) {
    for (const e of patient) {
      if (e.members.some(function (m) { return d.members.indexOf(m) >= 0; })) { paired.push(e.id); }
    }
  }
  return { duos: duos, waiting: left.filter(function (id) { return paired.indexOf(id) < 0; }) };
}

// The region of the group holding the first of these members.
// SYS-C4 (D-1188): find_match {world_id} names the player's World; a World that doesn't exist is ignored.
function mmWorldOf(nk: nkruntime.Nakama, payload: string): string {
  const id = String(parseJson(payload).world_id || "");
  return id !== "" && wldRecord(nk, id) ? id : "";
}

function mmWorldFor(groups: MmGroup[], members: string[]): string {
  for (const g of groups) {
    if (g.members.indexOf(members[0]) >= 0) { return g.world || ""; }
  }
  return "";
}

// The weather a new match starts with: the World's coast region (the Harbour) now, from the seeded schedule
// (world/weather.ts), so the match matches what players see on their phones' weather app. "" = the default.
const MM_MATCH_WEATHER_REGION = "coast";

function mmMatchWeather(nk: nkruntime.Nakama, worldId: string, now: number): string {
  const w = worldId !== "" ? wldRecord(nk, worldId) : null;
  if (!w || !weatherRegionOk(w, MM_MATCH_WEATHER_REGION)) {
    return "";
  }
  return weatherAt(String(w.seed), MM_MATCH_WEATHER_REGION, weatherSlot(w, now).slot, weatherEase(w, now));
}

function mmRegionFor(groups: MmGroup[], members: string[]): string {
  for (const g of groups) {
    if (g.members.indexOf(members[0]) >= 0) { return g.region || MM_DEFAULT_REGION; }
  }
  return MM_DEFAULT_REGION;
}

function mmPickServer(ctx: nkruntime.Context, nk: nkruntime.Nakama, servers: GameServer[], size: number, now: number,
                      mode?: string, lobbyKey?: string, mmr?: number, region?: string, world?: string): GameServer | null {
  if (mmDraining(nk, now)) {
    return null;   // a deploy is waiting for running matches to end; players keep queueing until it's done
  }
  if (region) {
    // MM-006: a server in the group's region if one fits; otherwise any region (AC3 fallback).
    const local = servers.filter(function (s) { return mmRegionOf(s) === region; });
    const picked = local.length > 0 && local.length < servers.length ? mmPickServer(ctx, nk, local, size, now, mode, lobbyKey, mmr, undefined, world) : null;
    if (picked) {
      return picked;
    }
  }
  mode = mode || "last_call";
  lobbyKey = lobbyKey || "";
  const ranked = mode === "ranked";
  const gameMode = ranked ? "last_call" : mode;   // a ranked match is a LAST CALL match
  let pick: GameServer | null = null;
  const fits = function (s: GameServer): boolean {
    const room = Number(s.humansExpected || MAX_HUMANS);
    return !!s.token && s.state !== "in_match" && s.state !== "ended" && (s.mode || "last_call") === gameMode &&
      (s.ranked === true) === ranked &&
      Math.max(s.players, Number(s.reserved || 0)) + size <= room;
  };
  // A rematch lobby goes back together (CON-003); otherwise any gathering match of this mode with room.
  for (const s of servers) {
    if (lobbyKey !== "" && fits(s) && s.lobby === lobbyKey) { pick = s; break; }
  }
  if (!pick) {
    for (const s of servers) {
      if (fits(s) && (s.lobby || "") === lobbyKey) { pick = s; break; }
    }
  }
  if (!pick) {
    for (const s of servers) {
      if (!s.token && s.state === "idle") {
        s.token = nk.uuidv4().replace(/-/g, "");
        s.weather = mmMatchWeather(nk, world || "", now);   // SYS-C4 (D-1188): the World's coast weather right now
        s.seed = Math.floor(Math.random() * 1000000) + 1;
        s.assigned = now;
        s.humansExpected = mode === "job" ? size   // the whole crew joins; nobody else is added to a job
          : ranked ? Math.max(2, Math.min(MAX_HUMANS, Number(ctx.env["RANKED_HUMANS"] || String(RANKED_HUMANS_DEFAULT))))
          : Math.max(1, Math.min(MAX_HUMANS, Number(ctx.env["MATCH_HUMANS"] || "2")));
        s.reserved = 0;
        s.mode = gameMode;
        s.ranked = ranked;
        s.lobby = lobbyKey;
        s.caseId = "";
        s.room = false;   // only room_start makes room matches (MM-007)
        s.bots = !ranked; // MM-011 AC3: ranked has no bots
        if (ranked) {
          nk.storageWrite([{ collection: MM, key: "rk_" + s.token, userId: SYSTEM_USER, value: { at: now },
            permissionRead: 0, permissionWrite: 0 }]);
        }
        s.mmrSum = 0;
        s.mmrCount = 0;
        if (mode === "clue_hunt") {
          // One case per match (SYS-M6 hand-off): the same template set as Case Files, picked by the match seed.
          s.caseId = mysCaseForMatch(nk, "m" + s.token.substring(0, 24), MM_CLUE_HUNT_TEMPLATES[s.seed % MM_CLUE_HUNT_TEMPLATES.length]);
        }
        pick = s;
        break;
      }
    }
  }
  if (pick) {
    pick.reserved = Number(pick.reserved || 0) + size;
    // LC-012: the lobby's average MMR sets how good its bots are (mmBotSkill); only a 0–1 skill leaves Nakama.
    pick.mmrSum = Number(pick.mmrSum || 0) + (isFinite(Number(mmr)) ? Number(mmr) : MMR_START) * size;
    pick.mmrCount = Number(pick.mmrCount || 0) + size;
    // Only if the server didn't check in meanwhile; otherwise skip it this time (the next poll sees fresh data).
    if (!writeServerIf(nk, pick, pick._v || "*")) {
      servers.splice(servers.indexOf(pick), 1);
      return null;
    }
  }
  return pick;
}

// LC-012 (D-1023): bot difficulty for a lobby with this average hidden MMR. MMR 1000 (a new player) → 0.4, the
// old fixed middle; every 100 MMR moves it 0.05. Capped at 0.15–0.75 so bots are never helpless and never sharp
// (their aim always wobbles: BotBrain). Only this number goes to the game server, never anyone's MMR.
function mmBotSkill(mmr: number): number {
  const v = 0.4 + (Number(mmr) - MMR_START) / 2000;
  return Math.round(Math.max(0.15, Math.min(0.75, isFinite(v) ? v : 0.4)) * 100) / 100;
}

// ---------------------------------------------------------------- live status for admins (OPS-014)
// ops_status → {servers: [{id, state, players, seen_s}], up, in_match, players, queue: {groups, players}}
// Admins only (AH_ADMIN_IDS / admin list, Agent B's socRequireAdmin). Nothing personal: no user ids or names.
// HUB-002 AC2: how many are playing and searching in each online mode, and the typical wait (median of the
// last MM_WAITS_KEPT matches found; with none yet, the bot-partner wait). Counts only, never who.
function rpcMmStats(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const now = Date.now();
  const servers = mmServers(nk, now);
  const modes: { [mode: string]: any } = {};
  for (const mode of MM_MODES) {
    const found = nk.storageRead([{ collection: MM, key: mmQueueKey(mode), userId: SYSTEM_USER }]);
    const q: { [key: string]: any } = found.length > 0 ? socPlain(found[0].value) : {};
    const groups = ((q.groups || []) as MmGroup[]).filter(function (g) { return now - Number(g.seen) < MM_GONE_MS; });
    modes[mode] = {
      playing: servers.filter(function (s) { return (s.mode || "last_call") === mode && s.state === "in_match"; })
        .reduce(function (n, s) { return n + Number(s.players || 0); }, 0),
      searching: groups.reduce(function (n, g) { return n + g.members.length; }, 0),
      wait_s: mmTypicalWait((q.waits || []) as number[], mmSoloWait(ctx)),
    };
  }
  return JSON.stringify({ modes: modes, servers_up: servers.length > 0 });
}

function mmTypicalWait(waits: number[], fallback: number): number {
  if (waits.length === 0) {
    return fallback;
  }
  const sorted = waits.map(Number).sort(function (a, b) { return a - b; });
  return sorted[Math.floor(sorted.length / 2)];
}

function rpcOpsStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const now = Date.now();
  const listing = nk.storageList(SYSTEM_USER, SERVERS, 100);
  const all: GameServer[] = (listing.objects || []).map(function (o) { return socPlain(o.value) as GameServer; });
  const up = all.filter(function (s) { return now - s.lastSeen < STALE_MS; });
  const found = nk.storageRead([{ collection: MM, key: MM_QUEUE, userId: SYSTEM_USER }]);
  const q = found.length > 0 ? socPlain(found[0].value) : {};
  const groups = ((q.groups || []) as MmGroup[]).filter(function (g) { return now - Number(g.seen) < MM_GONE_MS; });
  return JSON.stringify({
    servers: all.map(function (s) {
      return { id: s.id, state: s.state, players: s.players, seen_s: Math.floor((now - s.lastSeen) / 1000) };
    }),
    up: up.length,
    in_match: up.filter(function (s) { return s.state === "in_match"; }).length,
    players: up.reduce(function (n, s) { return n + Number(s.players || 0); }, 0),
    queue: { groups: groups.length, players: groups.reduce(function (n, g) { return n + g.members.length; }, 0) },
  });
}
