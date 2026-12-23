// KV-31: the way into a shared night (docs/kaalvansh/bible/29, D-1748).
//
//   kv_night_find → {host, port, token, cert, ticket, mode: "night"}   (players; the 18+ gate and bans hold here too)
//
// Night servers run all the time and check in like match servers, with the state "night". A player goes back to the island
// they just left, else to the fullest one with room, so people meet people. Who blocked whom is asked by the island itself
// (hub_blocks), so two of them may be on one island and never see each other.

const KV_ISLAND_MAX = 20;                // KvIsland.MOST
const KV_HANDED_MS = 20000;              // a place handed out counts as taken while the phone connects
const KV_SEAT = "kv_seat";               // the island a player was sent to last

function rpcKvNightFind(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (!accountReady(nk, me)) {
    throw socError(socBetaOk(nk, me) ? "Confirm your age and accept the terms first." : "Enter your invite code first (closed beta).", 9);
  }
  socRequireNoBan(nk, me, "matchmaking");
  socRateLimit(nk, me, "kv_night_find", 120, 3600 * 1000, "Try again in a little while.");
  const now = Date.now();
  const last = String((socRead(nk, me, KV_SEAT) as any).server || "");
  for (let attempt = 0; attempt < 5; attempt++) {
    const s = kvIslandPick(nk, mmServers(nk, now), last, now);
    if (s === null) break;
    if (!writeServerIf(nk, s, s._v || "*")) continue;      // somebody else got a place at the same moment: look again
    if (s.id !== last) socUpdate(nk, [{ userId: me, key: KV_SEAT, edit: function (v) { v.server = s.id; } }]);
    return JSON.stringify({ host: s.host, port: s.port, token: s.token, cert: s.cert || "", mode: "night", ticket: matchTicket(ctx, nk, me, String(s.token)) });
  }
  throw socError("Every island is full right now. Try again in a moment.", 14);
}

function kvIslandPick(nk: nkruntime.Nakama, servers: GameServer[], last: string, now: number): GameServer | null {
  let pick: GameServer | null = null;
  let best = -1;
  for (const s of servers) {
    if (s.state !== "night") continue;
    s.handed = (s.handed || []).filter(function (t: number) { return now - t < KV_HANDED_MS; });
    const taken = Number(s.players || 0) + s.handed.length;
    if (taken >= KV_ISLAND_MAX) continue;
    const worth = s.id === last ? KV_ISLAND_MAX : taken;
    if (worth > best) { best = worth; pick = s; }
  }
  if (pick === null) return null;
  if (!pick.token) {
    pick.token = nk.uuidv4().replace(/-/g, "");
    pick.assigned = now;
  }
  pick.mode = "night";
  pick.handed = (pick.handed || []).concat([now]);
  return pick;
}
