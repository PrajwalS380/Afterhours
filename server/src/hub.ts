// Social hub: the Night Market district between matches (HUB-003, D-1069). Lead-owned.
//
// The hub runs on the same game servers as matches, in mode "hub": up to HUB_MAX people per instance walk around,
// use emotes and fixed quick lines (no free text, so nothing unfiltered is ever shown), and keep 1 m of personal
// space (HUB-004). Each phone moves its own character; the game server checks speed, bounds and personal space.
//
//   hub_find                       → {host, port, token, cert, ticket, mode: "hub"}   (players; 18+ gate, bans)
//     an instance with room (people there + seats handed out in the last 20 s < HUB_MAX), else an idle server.
//   hub_blocks {token, tickets: [ticket, …]} → {users: [user id | "" per ticket], pairs: [[i, j], …]}
//     GAME SERVERS ONLY. users: each ticket checked against this instance's token (only real ones get an id, so
//     a phone can't pretend to be someone else); pairs: ticket indexes where one blocked the other. The hub hides
//     each from the other completely: bodies, emotes, lines.
//   hub_report {seconds, people}   → {ok}                   GAME SERVERS ONLY: time spent in the hub (telemetry;
//     no ids). Sent when someone leaves.
//
// The hub's game server learns user ids only from the signed match tickets (T-35), so it can't be told a fake id.

const HUB_MAX = 30;                          // AC1: at most 30 people in one instance
const HUB_HANDED_MS = 20000;                 // a seat handed out counts as taken for 20 s (while the phone connects)
const HUB_FINDS_PER_HOUR = 120;

function rpcHubFind(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (!accountReady(nk, me)) {
    throw socError(socBetaOk(nk, me) ? "Confirm your age and accept the terms first." : "Enter your invite code first (closed beta).", 9);
  }
  socRequireNoBan(nk, me, "matchmaking");
  socRateLimit(nk, me, "hub_find", HUB_FINDS_PER_HOUR, 3600 * 1000, "Try the Night Market again in a little while.");
  const now = Date.now();
  for (let attempt = 0; attempt < 4; attempt++) {
    const servers = mmServers(nk, now);
    const s = hubPick(nk, servers, now);
    if (!s) {
      continue;
    }
    socMetric(nk, now, function (v) { v.hub_joins = Number(v.hub_joins || 0) + 1; });
    return JSON.stringify({ host: s.host, port: s.port, token: s.token, cert: s.cert || "", mode: "hub",
      ticket: matchTicket(ctx, nk, me, String(s.token)), duo: "" });
  }
  throw socError("The Night Market is full right now. Try again in a moment.", 14);
}

// The fullest hub instance that still has room (so people meet people), else an idle server made into a hub.
function hubPick(nk: nkruntime.Nakama, servers: GameServer[], now: number): GameServer | null {
  let pick: GameServer | null = null;
  let best = -1;
  for (const s of servers) {
    if (s.mode !== "hub" || !s.token || s.state === "ended") {
      continue;
    }
    const handed = (s.handed || []).filter(function (t: number) { return now - t < HUB_HANDED_MS; });
    const taken = Number(s.players || 0) + handed.length;
    if (taken < HUB_MAX && taken > best) {
      best = taken;
      pick = s;
      s.handed = handed;
    }
  }
  if (!pick) {
    for (const s of servers) {
      if (!s.token && s.state === "idle") {
        s.token = nk.uuidv4().replace(/-/g, "");
        s.seed = Math.floor(Math.random() * 1000000) + 1;
        s.assigned = now;
        s.humansExpected = HUB_MAX;
        s.reserved = 0;
        s.mode = "hub";
        s.lobby = "";
        s.caseId = "";
        s.room = false;
        s.bots = false;
        s.handed = [];
        pick = s;
        break;
      }
    }
  }
  if (!pick) {
    return null;
  }
  pick.handed = (pick.handed || []).concat([now]).slice(-HUB_MAX);
  return writeServerIf(nk, pick, pick._v || "*") ? pick : null;
}

function rpcHubBlocks(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const p = parseJson(payload || "{}");
  const token = String(p.token || "");
  const raw: any[] = socIsArray(p.tickets) ? p.tickets.slice(0, HUB_MAX + 10) : [];
  // Each ticket → its user id if it is really signed for this hub instance's token, else "" (T-35).
  const users = raw.map(function (t) { return token !== "" ? matchTicketUser(ctx, nk, String(t || "").substring(0, 200), token) : ""; });
  const pairs: number[][] = [];
  for (let i = 0; i < users.length; i++) {
    for (let j = i + 1; j < users.length; j++) {
      if (users[i] !== "" && users[j] !== "" && users[i] !== users[j] && isBlocked(nk, users[i], users[j])) {
        pairs.push([i, j]);
      }
    }
  }
  return JSON.stringify({ users: users, pairs: pairs });
}

function rpcHubReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const p = parseJson(payload || "{}");
  const seconds = Math.max(0, Math.min(4 * 3600, Math.floor(Number(p.seconds) || 0)));
  socMetric(nk, Date.now(), function (v) {
    v.hub_seconds = Number(v.hub_seconds || 0) + seconds;   // telemetry: hub time (no ids)
    v.hub_visits = Number(v.hub_visits || 0) + 1;
  });
  return JSON.stringify({ ok: true });
}
