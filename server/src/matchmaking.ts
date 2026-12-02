// Matchmaking queue (MM-001/002/004, T-38). Lead-owned.
//
// find_match puts the caller's group (their ready party, or just them) in one shared queue, pairs duos with
// Agent B's formDuos() (similar MMR, never two players where one blocked the other, parties stay together) and
// gives each duo a game server. The app polls: it calls find_match every ~2 s until the reply has a `host`.
//   find_match → {host, port, token, cert, ticket, duo}       a server is ready: connect now
//             → {queued: true, waited_s, message}            still looking: call again in ~2 s
//   mm_cancel  → {ok}                                         leave the queue
// A solo player nobody fits after MM_SOLO_WAIT_S seconds (default 20) plays with a bot partner.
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

interface MmGroup { id: string; members: string[]; joined: number; seen: number; }
interface MmAssignment { host: string; port: number; token: string; cert: string; duo: string; at: number; }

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
  for (let attempt = 0; ; attempt++) {
    const found = nk.storageRead([{ collection: MM, key: MM_QUEUE, userId: SYSTEM_USER }]);
    const q = found.length > 0 ? socPlain(found[0].value) : {};
    const reply = mmStep(ctx, logger, nk, q, me, Date.now());
    try {
      nk.storageWrite([{ collection: MM, key: MM_QUEUE, userId: SYSTEM_USER, value: q, permissionRead: 0, permissionWrite: 0,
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
  for (let attempt = 0; attempt < 5; attempt++) {
    const found = nk.storageRead([{ collection: MM, key: MM_QUEUE, userId: SYSTEM_USER }]);
    if (found.length === 0) {
      break;
    }
    const q = socPlain(found[0].value);
    q.groups = (q.groups || []).filter(function (g: MmGroup) { return g.members.indexOf(me) < 0; });
    if (q.assigned) {
      delete q.assigned[me];
    }
    try {
      nk.storageWrite([{ collection: MM, key: MM_QUEUE, userId: SYSTEM_USER, value: q, permissionRead: 0, permissionWrite: 0,
        version: found[0].version }]);
      break;
    } catch (e) {
      // changed meanwhile: try again
    }
  }
  return JSON.stringify({ ok: true });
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
                me: string, now: number): { [key: string]: any } {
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
  mine.seen = now;
  mine.members = group.members;

  const soloWait = mmSoloWait(ctx);
  const groups = q.groups as MmGroup[];
  const entries = socDuoEntries(nk, groups.map(function (g) {
    return { id: g.id, members: g.members, waited_s: (now - Number(g.joined)) / 1000 };
  }));
  const formed = formDuos(entries);
  const ready: { members: string[]; mmr: number }[] = formed.duos.slice();
  for (const e of entries) {
    if (formed.waiting.indexOf(e.id) >= 0 && e.waited_s >= soloWait) {
      ready.push({ members: e.members, mmr: e.mmr });   // nobody fits yet: play with a bot partner
    }
  }
  const servers = mmServers(nk, now);
  let full = false;
  for (const duo of ready) {
    const s = mmPickServer(ctx, nk, servers, duo.members.length, now);
    if (!s) {
      logger.warn("find_match: no game server free (%s known)", String(servers.length));
      full = true;
      break;
    }
    const key = duo.members.length >= 2 ? nk.uuidv4().replace(/-/g, "").substring(0, 12) : "";
    for (const m of duo.members) {
      q.assigned[m] = { host: s.host, port: s.port, token: s.token || "", cert: s.cert || "", duo: key, at: now };
    }
    q.groups = (q.groups as MmGroup[]).filter(function (g) {
      return g.members.every(function (m) { return duo.members.indexOf(m) < 0; });
    });
  }
  if (q.assigned[me]) {
    return mmPickUp(ctx, nk, q, me);
  }
  return { queued: true, waited_s: Math.floor((now - mine.joined) / 1000),
    message: full ? "No game server is free right now — still trying…" : "Finding players…" };
}

function mmPickUp(ctx: nkruntime.Context, nk: nkruntime.Nakama, q: { [key: string]: any }, me: string): { [key: string]: any } {
  const a = q.assigned[me] as MmAssignment;
  delete q.assigned[me];
  return { host: a.host, port: a.port, token: a.token, cert: a.cert, duo: a.duo, ticket: matchTicket(ctx, nk, me, a.token) };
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
function mmPickServer(ctx: nkruntime.Context, nk: nkruntime.Nakama, servers: GameServer[], size: number, now: number): GameServer | null {
  let pick: GameServer | null = null;
  for (const s of servers) {
    const room = Number(s.humansExpected || MAX_HUMANS);
    if (s.token && s.state !== "in_match" && s.state !== "ended" && Math.max(s.players, Number(s.reserved || 0)) + size <= room) {
      pick = s;
      break;
    }
  }
  if (!pick) {
    for (const s of servers) {
      if (!s.token && s.state === "idle") {
        s.token = nk.uuidv4().replace(/-/g, "");
        s.seed = Math.floor(Math.random() * 1000000) + 1;
        s.assigned = now;
        s.humansExpected = Math.max(1, Math.min(MAX_HUMANS, Number(ctx.env["MATCH_HUMANS"] || "2")));
        s.reserved = 0;
        pick = s;
        break;
      }
    }
  }
  if (pick) {
    pick.reserved = Number(pick.reserved || 0) + size;
    // Only if the server didn't check in meanwhile; otherwise skip it this time (the next poll sees fresh data).
    if (!writeServerIf(nk, pick, pick._v || "*")) {
      servers.splice(servers.indexOf(pick), 1);
      return null;
    }
  }
  return pick;
}

// ---------------------------------------------------------------- live status for admins (OPS-014)
// ops_status → {servers: [{id, state, players, seen_s}], up, in_match, players, queue: {groups, players}}
// Admins only (AH_ADMIN_IDS / admin list, Agent B's socRequireAdmin). Nothing personal: no user ids or names.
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
