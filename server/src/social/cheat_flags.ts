// Cheat flags from game servers into moderation (SAF-016, server side). Decision D-167.
//
//   cheat_flag {match_id, token, ticket, flags: [{kind, value, limit, ping_ms, at_s}]}   game servers only (http key)
//     kind: movement | fire_rate | aim_snap. The player is named only by their signed match ticket (T-35). Flags of
//     one player in one match are gathered into ONE moderation item (category "cheat") with the match data: every
//     flag with its value, the limit it broke, the player's ping and when (AC2, AC3). Never an automatic ban.
//     Thresholds are the game server's (they account for ping, edge case "lag looks like cheating"); the ping is kept
//     so moderators can judge it.
//   mod_cheat_confirm {report_id, reason} (moderators) → {ok, devices}
//     Confirmed cheating (AC4): a permanent matchmaking ban, and every device of that account goes on the device ban
//     list (a keyed hash of the device id, nothing else), so a new account on the same phone can't come back.
//     Logged in the audit. A false flag is closed with mod_report_resolve {outcome: "no_action"} (edge case).
// Helper for the Lead's sign-in hook: socDeviceBanned(nk, deviceId) → true if that device is banned.

const CHEAT_KINDS = ["movement", "fire_rate", "aim_snap"];
const CHEAT_FLAGS_PER_MATCH = 50;
const DEVICE_BANS = "device_bans";

function rpcCheatFlag(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const matchId = String(req.match_id || "");
  if (!/^[A-Za-z0-9_\-]{1,64}$/.test(matchId)) {
    throw socError("Bad match id.", 3);
  }
  const user = matchTicketUser(ctx, nk, String(req.ticket || "").substring(0, 200), String(req.token || ""));
  if (user === "") {
    throw socError("Unknown player.", 3);
  }
  const num = function (x: any, hi: number): number { const n = Number(x); return isFinite(n) ? Math.max(0, Math.min(n, hi)) : 0; };
  const flags = (socIsArray(req.flags) ? req.flags : []).slice(0, 20).filter(function (f: any) {
    return f && CHEAT_KINDS.indexOf(String(f.kind)) >= 0;
  }).map(function (f: any) {
    return { kind: String(f.kind), value: num(f.value, 1e6), limit: num(f.limit, 1e6), ping_ms: Math.round(num(f.ping_ms, 10000)),
      at_s: Math.round(num(f.at_s, 3600)) };
  });
  if (flags.length === 0) {
    throw socError("Bad request.", 3);
  }
  const key = "cheat_" + matchId + "_" + user;
  const now = socNow();
  let stored = 0;
  socUpdate(nk, [{ collection: REPORTS, userId: SYSTEM_USER, key: key, edit: function (v) {
    if (!v.id) {
      v.id = key;
      v.reporter = "system";
      v.target = user;
      v.category = "cheat";
      v.priority = "normal";
      v.matchId = matchId;
      v.source = "game_server";
      v.createdAt = now;
      v.status = "open";
      v.match_data = { flags: [] };
    }
    const list: any[] = v.match_data.flags || [];
    const room = Math.max(0, CHEAT_FLAGS_PER_MATCH - list.length);
    stored = Math.min(room, flags.length);
    v.match_data.flags = list.concat(flags.slice(0, room));
    v.match_data.max_ping_ms = v.match_data.flags.reduce(function (m: number, f: any) { return Math.max(m, f.ping_ms); }, 0);
    const counts: { [kind: string]: number } = {};
    v.match_data.flags.forEach(function (f: any) { counts[f.kind] = Number(counts[f.kind] || 0) + 1; });
    v.note = "Automatic: game server flags " + Object.keys(counts).sort().map(function (k) { return k + " x" + counts[k]; }).join(", ");
    if (Object.keys(counts).length >= 2) {
      v.priority = "high";                       // more than one kind of impossible play in one match
    }
  } }]);
  logger.info("cheat flags stored=" + stored);   // telemetry, no ids
  return JSON.stringify({ ok: true, stored: stored });
}

function socDeviceBanKey(nk: nkruntime.Nakama, deviceId: string): string {
  return nk.base64UrlEncode(nk.hmacSha256Hash("ban|" + String(deviceId), mysSalt(nk)), false);
}

function socDeviceBanned(nk: nkruntime.Nakama, deviceId: string): boolean {
  if (String(deviceId || "") === "") {
    return false;
  }
  return nk.storageRead([{ collection: DEVICE_BANS, key: socDeviceBanKey(nk, deviceId), userId: SYSTEM_USER }]).length > 0;
}

function rpcModCheatConfirm(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.report_id || "");
  const reason = String(req.reason || "").substring(0, 300);
  const got = nk.storageRead([{ collection: REPORTS, key: id, userId: SYSTEM_USER }]);
  const r = got.length > 0 ? socPlain(got[0].value) : null;
  if (!r || r.category !== "cheat" || reason.trim() === "") {
    throw socError("Bad request.", 3);
  }
  const target = String(r.target);
  socAddBan(nk, target, "matchmaking", 0, reason, admin, id, false);   // days 0 = permanent
  let devices: string[] = [];
  try {
    const acc: any = nk.accountGetId(target);
    devices = (acc && socIsArray(acc.devices) ? acc.devices : []).map(function (d: any) { return String(d.id || ""); })
      .filter(function (d: string) { return d !== ""; });
  } catch (e) {
    devices = [];
  }
  if (devices.length > 0) {
    nk.storageWrite(devices.map(function (d) {
      return { collection: DEVICE_BANS, key: socDeviceBanKey(nk, d), userId: SYSTEM_USER, value: { at: socNow(), report: id },
        permissionRead: 0, permissionWrite: 0 };
    }));
  }
  socUpdate(nk, [{ collection: REPORTS, userId: SYSTEM_USER, key: id, edit: function (v) {
    v.status = "resolved";
    v.outcome = "action_taken";
    v.resolvedAt = socNow();
  } }]);
  socAudit(nk, admin, "cheat_confirm", { target: target, report: id, devices: devices.length, reason: reason });
  logger.info("cheat confirmed devices=" + devices.length);   // telemetry: confirmed cheats, no ids
  return JSON.stringify({ ok: true, devices: devices.length });
}
