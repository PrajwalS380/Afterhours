// AFTERHOURS server-side logic running inside Nakama (OPS-005).
// Nakama finds registered functions by name, so every function here is a top-level named function.

const MODULE_VERSION = "0.1.0";

function InitModule(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, initializer: nkruntime.Initializer): void {
  initializer.registerRpc("healthcheck", rpcHealthcheck);
  initializer.registerRpc("dev_game_server", rpcDevGameServer);
  initializer.registerRpc("server_heartbeat", rpcServerHeartbeat);
  initializer.registerRpc("find_match", rpcFindMatch);
  // Account gate (ACC-004/005): src/account.ts
  initializer.registerRpc("account_status", rpcAccountStatus);
  initializer.registerRpc("age_confirm", rpcAgeConfirm);
  initializer.registerRpc("consent_set", rpcConsentSet);
  // Safety (SAF-001/002/003): src/safety.ts
  initializer.registerRpc("block_player", rpcBlockPlayer);
  initializer.registerRpc("unblock_player", rpcUnblockPlayer);
  initializer.registerRpc("list_blocks", rpcListBlocks);
  initializer.registerRpc("mute_player", rpcMutePlayer);
  initializer.registerRpc("unmute_player", rpcUnmutePlayer);
  initializer.registerRpc("list_mutes", rpcListMutes);
  initializer.registerRpc("report_player", rpcReportPlayer);
  // ---- AGENT B BLOCK (begin): social RPCs and hooks (server/src/social/). Agent B owns the lines between
  // these markers. Nakama finds functions only when they are registered directly inside InitModule —
  // never from a helper function — so every registration must be written here.
  // B-1: profiles, usernames, privacy, online status (social/profile.ts)
  initializer.registerRpc("username_check", rpcUsernameCheck);
  initializer.registerRpc("username_set", rpcUsernameSet);
  initializer.registerRpc("profile_get", rpcProfileGet);
  initializer.registerRpc("profile_update", rpcProfileUpdate);
  initializer.registerRpc("privacy_get", rpcPrivacyGet);
  initializer.registerRpc("privacy_set", rpcPrivacySet);
  initializer.registerRpc("presence_update", rpcPresenceUpdate);
  // B-2: connections and request limits (social/connections.ts)
  initializer.registerRpc("connection_request", rpcConnectionRequest);
  initializer.registerRpc("connection_respond", rpcConnectionRespond);
  initializer.registerRpc("connection_requests_incoming", rpcConnectionRequestsIncoming);
  initializer.registerRpc("connection_list", rpcConnectionList);
  initializer.registerRpc("connection_remove", rpcConnectionRemove);
  // B-3: recently played (social/recent.ts). match_roster is for game servers only (HTTP key, no user).
  initializer.registerRpc("match_roster", rpcMatchRoster);
  initializer.registerRpc("recently_played", rpcRecentlyPlayed);
  // B-4: vouches and Chemistry (social/trust.ts)
  initializer.registerRpc("vouch_give", rpcVouchGive);
  initializer.registerRpc("vouch_summary", rpcVouchSummary);
  initializer.registerRpc("chemistry_get", rpcChemistryGet);
  // B-5: delete account (social/delete.ts)
  initializer.registerRpc("account_delete", rpcAccountDelete);
  // B-6: chat between connections (social/chat.ts)
  initializer.registerRpc("chat_send", rpcChatSend);
  initializer.registerRpc("chat_history", rpcChatHistory);
  initializer.registerRpc("chat_threads", rpcChatThreads);
  // B-7: notifications center (social/notifications.ts)
  initializer.registerRpc("notifications_list", rpcNotificationsList);
  initializer.registerRpc("notifications_read", rpcNotificationsRead);
  // B-8: one match report → XP, levels, hidden MMR, match history (social/progress.ts). Game servers only.
  initializer.registerRpc("match_result", rpcMatchRoster);
  initializer.registerRpc("progress_get", rpcProgressGet);
  initializer.registerRpc("match_history", rpcMatchHistory);
  // B-9: party up and play again (social/party.ts)
  initializer.registerRpc("party_invite", rpcPartyInvite);
  initializer.registerRpc("party_accept", rpcPartyAccept);
  initializer.registerRpc("party_decline", rpcPartyDecline);
  initializer.registerRpc("party_leave", rpcPartyLeave);
  initializer.registerRpc("party_ready", rpcPartyReady);
  initializer.registerRpc("party_get", rpcPartyGet);
  initializer.registerRpc("play_again", rpcPlayAgain);
  // B-10: analytics counters, remote config, feature flags (social/liveops.ts)
  initializer.registerRpc("track", rpcTrack);
  initializer.registerRpc("config_get", rpcConfigGet);
  initializer.registerRpc("config_set", rpcConfigSet);
  initializer.registerRpc("config_rollback", rpcConfigRollback);
  initializer.registerRpc("analytics_day", rpcAnalyticsDay);
  // B-11: moderation backend (social/moderation.ts). mod_* need an admin (liveops.ts).
  initializer.registerRpc("mod_reports_list", rpcModReportsList);
  initializer.registerRpc("mod_report_resolve", rpcModReportResolve);
  initializer.registerRpc("mod_warn", rpcModWarn);
  initializer.registerRpc("mod_ban", rpcModBan);
  initializer.registerRpc("mod_unban", rpcModUnban);
  initializer.registerRpc("mod_appeals_list", rpcModAppealsList);
  initializer.registerRpc("mod_appeal_decide", rpcModAppealDecide);
  initializer.registerRpc("mod_audit_list", rpcModAuditList);
  initializer.registerRpc("mod_metrics", rpcModMetrics);
  initializer.registerRpc("mod_purge_deleted", rpcModPurgeDeleted);
  initializer.registerRpc("my_restrictions", rpcMyRestrictions);
  initializer.registerRpc("appeal_submit", rpcAppealSubmit);
  // B-12: Trust Level (social/trust_level.ts)
  initializer.registerRpc("trust_get", rpcTrustGet);
  // B-13: Slow Reveal and number sharing (social/reveal.ts)
  initializer.registerRpc("identity_set", rpcIdentitySet);
  initializer.registerRpc("reveal_set", rpcRevealSet);
  initializer.registerRpc("reveal_get", rpcRevealGet);
  initializer.registerRpc("numbers_request", rpcNumbersRequest);
  initializer.registerRpc("numbers_respond", rpcNumbersRespond);
  initializer.registerRpc("numbers_share", rpcNumbersShare);
  initializer.registerRpc("numbers_hide", rpcNumbersHide);
  // B-14: Date Night invites (social/dates.ts)
  initializer.registerRpc("date_invite", rpcDateInvite);
  initializer.registerRpc("date_respond", rpcDateRespond);
  initializer.registerRpc("date_list", rpcDateList);
  initializer.registerRpc("date_end", rpcDateEnd);
  initializer.registerRpc("date_prompts", rpcDatePrompts);
  // B-15: wallet and cosmetic store, test mode (social/economy.ts)
  initializer.registerRpc("wallet_get", rpcWalletGet);
  initializer.registerRpc("coins_claim_daily", rpcCoinsClaimDaily);
  initializer.registerRpc("store_list", rpcStoreList);
  initializer.registerRpc("store_buy", rpcStoreBuy);
  // B-16: crews (social/crews.ts)
  initializer.registerRpc("crew_create", rpcCrewCreate);
  initializer.registerRpc("crew_get", rpcCrewGet);
  initializer.registerRpc("crew_join", rpcCrewJoin);
  initializer.registerRpc("crew_requests", rpcCrewRequests);
  initializer.registerRpc("crew_request_respond", rpcCrewRequestRespond);
  initializer.registerRpc("crew_invite", rpcCrewInvite);
  initializer.registerRpc("crew_invite_respond", rpcCrewInviteRespond);
  initializer.registerRpc("crew_leave", rpcCrewLeave);
  initializer.registerRpc("crew_kick", rpcCrewKick);
  initializer.registerRpc("crew_role", rpcCrewRole);
  initializer.registerRpc("crew_make_leader", rpcCrewMakeLeader);
  initializer.registerRpc("crew_edit", rpcCrewEdit);
  initializer.registerRpc("crew_chat_send", rpcCrewChatSend);
  initializer.registerRpc("crew_chat_history", rpcCrewChatHistory);
  // B-17: data export (social/export.ts)
  initializer.registerRpc("account_export", rpcAccountExport);
  // Players can't change username / display name / avatar URL / location through Nakama's own account API.
  initializer.registerBeforeUpdateAccount(beforeUpdateAccountSocial);
  // B-5: Nakama's own account deletion runs the social cleanup first.
  initializer.registerBeforeDeleteAccount(beforeDeleteAccountSocial);
  // ---- AGENT B BLOCK (end)
  initializer.registerBeforeAuthenticateDevice(beforeAuthenticateDevice);
  logger.info("AFTERHOURS module %s loaded (device sign-in allowed: %s)", MODULE_VERSION, String(deviceAuthAllowed(ctx)));
}

// Health check used by the app's Connect screen and by deploy checks.
function rpcHealthcheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return JSON.stringify({ ok: true, module: MODULE_VERSION, node: ctx.node });
}

// Stage 0 only (D-27): tells a signed-in dev client where the single always-running game server is.
// Replaced by the match allocator (OPS-008) in Stage 1, which hands out a fresh token per match.
function rpcDevGameServer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) {
    throw Error("Sign in first.");
  }
  const host = ctx.env["GAME_SERVER_PUBLIC_HOST"];
  const port = parseInt(ctx.env["GAME_SERVER_PORT"] || "7777", 10);
  const token = ctx.env["GAME_SERVER_TOKEN"];
  if (!host || !token) {
    logger.error("dev_game_server: GAME_SERVER_PUBLIC_HOST or GAME_SERVER_TOKEN not set");
    throw Error("Game server not configured.");
  }
  return JSON.stringify({ host: host, port: port, token: token });
}

// Device-ID sign-in is for dev builds only (D-27). Production uses Google sign-in (ACC-002, Stage 2).
function beforeAuthenticateDevice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama,
                                  data: nkruntime.AuthenticateDeviceRequest): nkruntime.AuthenticateDeviceRequest {
  if (!deviceAuthAllowed(ctx)) {
    logger.warn("Rejected device sign-in: AH_ALLOW_DEVICE_AUTH is not true on this server.");
    throw Error("Device sign-in is disabled on this server.");
  }
  // Usernames are chosen only through username_set (D-100 rules: unique, filtered, rate-limited).
  data.username = undefined;
  return data;
}

function deviceAuthAllowed(ctx: nkruntime.Context): boolean {
  return ctx.env["AH_ALLOW_DEVICE_AUTH"] === "true";
}

// ---------------------------------------------------------------- match allocator (OPS-008)
// Game servers check in every few seconds (server_heartbeat, called with the runtime HTTP key).
// Players call find_match: we pick a server already in its lobby (strangers fill duos together) or an idle
// one, give that match a fresh token, and return host/port/token. The server learns the token on its next
// heartbeat. Each server process hosts one match and exits; Docker starts it again, clean.

const SYSTEM_USER = "00000000-0000-0000-0000-000000000000";
const SERVERS = "game_servers";
const STALE_MS = 10000;          // a server that hasn't checked in for 10 s is ignored
const MAX_HUMANS = 12;

interface GameServer {
  id: string; host: string; port: number; state: string; players: number; lastSeen: number;
  token?: string; seed?: number; assigned?: number; humansExpected?: number;
  cert?: string;   // the server's DTLS certificate (public); phones accept only this one (T-32)
}

function validCert(c: unknown): string {
  const pem = String(c || "");
  return pem.indexOf("-----BEGIN CERTIFICATE-----") === 0 && pem.length < 4096 ? pem : "";
}

function readServer(nk: nkruntime.Nakama, id: string): GameServer | null {
  const found = nk.storageRead([{ collection: SERVERS, key: id, userId: SYSTEM_USER }]);
  return found.length > 0 ? (found[0].value as GameServer) : null;
}

function writeServer(nk: nkruntime.Nakama, s: GameServer): void {
  nk.storageWrite([{ collection: SERVERS, key: s.id, userId: SYSTEM_USER, value: s, permissionRead: 0, permissionWrite: 0 }]);
}

// Called by game servers (HTTP key only — never by players).
function rpcServerHeartbeat(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw Error("Servers only.");
  }
  const hb = parseJson(payload);
  if (typeof hb.id !== "string" || !/^[a-z0-9-]{1,40}$/.test(hb.id)) {
    throw Error("Bad server id.");
  }
  const now = Date.now();
  const prev = readServer(nk, hb.id);
  const s: GameServer = {
    id: hb.id, host: String(hb.host || ""), port: Math.floor(Number(hb.port)) || 7777, state: String(hb.state || "idle"),
    players: Math.max(0, Math.floor(Number(hb.players)) || 0), lastSeen: now, cert: validCert(hb.cert),
  };
  // A fresh process (state idle, 0 players) forgets any old assignment.
  if (prev && prev.token && !(s.state === "idle" && s.players === 0 && prev.assigned && now - prev.assigned > 30000)) {
    s.token = prev.token; s.seed = prev.seed; s.assigned = prev.assigned; s.humansExpected = prev.humansExpected;
  }
  writeServer(nk, s);
  return JSON.stringify(s.token ? { token: s.token, seed: s.seed, humans: s.humansExpected } : {});
}

// Called by players (signed in).
function rpcFindMatch(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) {
    throw Error("Sign in first.");
  }
  if (!accountReady(nk, ctx.userId)) {
    throw Error("Confirm your age and accept the terms first.");
  }
  const now = Date.now();
  const listing = nk.storageList(SYSTEM_USER, SERVERS, 100);
  const servers: GameServer[] = (listing.objects || []).map(function (o) { return o.value as GameServer; })
    .filter(function (s) { return now - s.lastSeen < STALE_MS; });
  // 1) a server already gathering players for a match with room left
  let pick: GameServer | null = null;
  for (const s of servers) {
    if (s.token && s.state !== "in_match" && s.state !== "ended" && s.players < MAX_HUMANS) { pick = s; break; }
  }
  // 2) otherwise an idle server, with a brand-new match token
  if (!pick) {
    for (const s of servers) {
      if (!s.token && s.state === "idle") {
        s.token = nk.uuidv4().replace(/-/g, "");
        s.seed = Math.floor(Math.random() * 1000000) + 1;
        s.assigned = now;
        s.humansExpected = Number(ctx.env["MATCH_HUMANS"] || "2");
        writeServer(nk, s);
        pick = s;
        break;
      }
    }
  }
  if (!pick) {
    logger.warn("find_match: no game server free (%s known)", String(servers.length));
    throw Error("No game server is free right now — try again in a moment.");
  }
  return JSON.stringify({ host: pick.host, port: pick.port, token: pick.token, cert: pick.cert || "",
    ticket: matchTicket(ctx, nk, ctx.userId, pick.token || "") });
}

// ---------------------------------------------------------------- match tickets (T-35)
// find_match gives each player a ticket: "<user id>.<signature>", signed for that one match token. The app passes
// it to the game server in its hello; the game server puts it in the match report; matchTicketUser() turns it
// back into the user id, so a game server can't credit (or blame) anyone who wasn't really in that match.

function matchTicket(ctx: nkruntime.Context, nk: nkruntime.Nakama, userId: string, matchToken: string): string {
  return userId + "." + matchTicketSig(ctx, nk, userId, matchToken);
}

// The user id of a valid ticket for this match token, or "" if the ticket is fake, for another match, or the
// server has no secret configured.
function matchTicketUser(ctx: nkruntime.Context, nk: nkruntime.Nakama, ticket: string, matchToken: string): string {
  const t = String(ticket || "");
  const dot = t.indexOf(".");
  if (dot <= 0 || !matchToken) {
    return "";
  }
  const userId = t.substring(0, dot);
  const sig = matchTicketSig(ctx, nk, userId, matchToken);
  return sig !== "" && t.substring(dot + 1) === sig ? userId : "";
}

function matchTicketSig(ctx: nkruntime.Context, nk: nkruntime.Nakama, userId: string, matchToken: string): string {
  const secret = ctx.env["GAME_SERVER_TOKEN"] || "";
  if (!secret || !userId || !matchToken) {
    return "";
  }
  return nk.base64UrlEncode(nk.hmacSha256Hash("ticket|" + userId + "|" + matchToken, secret), false);
}
