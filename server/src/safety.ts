// Block, mute and report (SAF-001, SAF-002, SAF-003, SAF-013). Engine-independent server logic.
// Every social feature must call isBlocked() before showing, matching, messaging or calling someone.
//
// RPCs (signed-in players only):
//   block_player {target}     unblock_player {target}    list_blocks → {ids}
//   mute_player {target|name} unmute_player {target|name} list_mutes  → {ids, names}
//   (`name` = a username: in a match the app only knows names, SAF-002)
//   report_player {target, category, match_id?, note?} → {ok, id}

const SAFETY = "safety";               // per-user lists (blocks, mutes, report log), readable only by the server
const REPORTS = "reports";             // moderator queue, owned by the system user
const MAX_LIST = 500;
const REPORTS_PER_DAY = 10;
const SAME_TARGET_GAP_MS = 60 * 60 * 1000;
const REPORT_CATEGORIES = ["harassment", "sexual_content", "hate", "scam", "underage", "cheating", "impersonation", "other"];

function rpcBlockPlayer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  const target = targetFrom(payload, me);
  editList(nk, me, "blocks", target, true);
  editList(nk, me, "mutes", target, true);   // blocking also silences them in matches
  socOnBlock(nk, me, target);                 // and ends any connection or waiting request (social/connections.ts)
  return JSON.stringify({ ok: true });
}

function rpcUnblockPlayer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  editList(nk, me, "blocks", targetFrom(payload, me), false);
  return JSON.stringify({ ok: true });
}

function rpcListBlocks(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return JSON.stringify({ ids: readList(nk, socMe(ctx, nk), "blocks") });
}

function rpcMutePlayer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  editList(nk, me, "mutes", muteTargetFrom(nk, payload, me), true);
  return JSON.stringify({ ok: true });
}

function rpcUnmutePlayer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  editList(nk, me, "mutes", muteTargetFrom(nk, payload, me), false);
  return JSON.stringify({ ok: true });
}

// SAF-002: the ids plus the current usernames, so the app can hide quick chat by the name a match shows.
function rpcListMutes(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const ids = readList(nk, socMe(ctx, nk), "mutes");
  const profiles = socProfiles(nk, ids);
  const names = ids.map((id) => String((profiles[id] || {}).username || "")).filter((n) => n !== "");
  return JSON.stringify({ ids: ids, names: names });
}

// `target` (a user id) or `name` (a username). An unknown name gets the same answer as an unknown id.
function muteTargetFrom(nk: nkruntime.Nakama, payload: string, me: string): string {
  const req = parseJson(payload);
  if (req.target === undefined && typeof req.name === "string" && req.name !== "") {
    const entry = socNameOwner(nk, String(req.name).slice(0, 40).toLowerCase());
    const owner = entry && entry.value && !entry.value.releasedAt ? String(entry.value.userId || "") : "";
    if (owner === "") {
      throw socError("Unknown player.", 3);
    }
    return targetFrom(JSON.stringify({ target: owner }), me);
  }
  return targetFrom(payload, me);
}

function rpcReportPlayer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  const req = parseJson(payload);
  const target = targetFrom(payload, me);
  const category = String(req.category || "");
  if (REPORT_CATEGORIES.indexOf(category) < 0) {
    throw socError("Pick a report reason.", 3);
  }
  return JSON.stringify(socFileReport(nk, logger, me, target, category, String(req.match_id || ""), String(req.note || ""), null));
}

// Files one report from `me` about `target` (shared by the report screen and the in-match chat report, D-111).
// Same-target reports within SAME_TARGET_GAP_MS count once; at most REPORTS_PER_DAY a day. `evidence` (optional) is
// text the GAME SERVER vouches for, kept server-only like chat evidence (and cleared after retention, D-109).
function socFileReport(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string, target: string, category: string,
    matchId: string, note: string, evidence: any): any {
  const now = Date.now();
  const logObj = readObj(nk, me, "report_log");
  const recent: any[] = (logObj.items || []).filter(function (r: any) { return now - Number(r.at) < 24 * 60 * 60 * 1000; });
  for (let i = 0; i < recent.length; i++) {
    if (recent[i].target === target && now - Number(recent[i].at) < SAME_TARGET_GAP_MS) {
      return { ok: true, id: recent[i].id, duplicate: true };   // already reported; don't double-count
    }
  }
  if (recent.length >= REPORTS_PER_DAY) {
    throw socError("You've sent a lot of reports today. Our team is on it — try again tomorrow.", 8);
  }
  const id = nk.uuidv4();
  const urgent = category === "underage";   // SAF-013 fast path
  const value: any = {
    id: id, reporter: me, target: target, category: category, priority: urgent ? "urgent" : "normal",
    matchId: matchId.substring(0, 64), note: note.substring(0, 500), createdAt: now, status: "open",
  };
  if (evidence) {
    value.evidence = evidence;
  }
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: value }]);
  recent.push({ id: id, target: target, at: now });
  writeObj(nk, me, "report_log", { items: recent });
  if (urgent) {
    logger.warn("URGENT report %s (underage) — review within the fast-path time limit", id);
    // SAF-013 (D-120): reports from 2 different players within 7 days restrict social features at once, pending review.
    socUnderageSignal(nk, target, me, id);
  }
  return { ok: true, id: id };
}

// True if either player has blocked the other. Use before any social contact between two players.
function isBlocked(nk: nkruntime.Nakama, a: string, b: string): boolean {
  return readList(nk, a, "blocks").indexOf(b) >= 0 || readList(nk, b, "blocks").indexOf(a) >= 0;
}

// ---------------------------------------------------------------- helpers

function requireUser(ctx: nkruntime.Context): string {
  if (!ctx.userId) {
    throw socError("Sign in first.", 16);   // 16 = UNAUTHENTICATED
  }
  return ctx.userId;
}

function parseJson(payload: string): { [key: string]: any } {
  try {
    const v = JSON.parse(payload || "{}");
    return v && typeof v === "object" ? v : {};
  } catch (e) {
    throw socError("Bad request.", 3);
  }
}

function targetFrom(payload: string, me: string): string {
  const target = String(parseJson(payload).target || "");
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/.test(target)) {
    throw socError("Unknown player.", 3);
  }
  if (target === me) {
    throw socError("That's you.", 3);
  }
  return target;
}

function readObj(nk: nkruntime.Nakama, userId: string, key: string): { [key: string]: any } {
  const found = nk.storageRead([{ collection: SAFETY, key: key, userId: userId }]);
  // Plain JSON copy: real Nakama hands stored values over as wrapped Go objects, where array checks and
  // in-place edits don't behave like normal JavaScript (found by Agent B, T-100).
  return found.length > 0 && found[0].value ? JSON.parse(JSON.stringify(found[0].value)) : {};
}

function writeObj(nk: nkruntime.Nakama, userId: string, key: string, value: { [key: string]: any }): void {
  // permissionRead 0: only the server reads these (nobody can see who blocked or reported them).
  nk.storageWrite([{ collection: SAFETY, key: key, userId: userId, value: value, permissionRead: 0, permissionWrite: 0 }]);
}

function readList(nk: nkruntime.Nakama, userId: string, key: string): string[] {
  const ids = readObj(nk, userId, key).ids;
  return Object.prototype.toString.call(ids) === "[object Array]" ? ids : [];
}

function editList(nk: nkruntime.Nakama, userId: string, key: string, target: string, add: boolean): void {
  const ids = readList(nk, userId, key).filter(function (x) { return x !== target; });
  if (add) {
    ids.push(target);
    while (ids.length > MAX_LIST) {
      ids.shift();
    }
  }
  writeObj(nk, userId, key, { ids: ids });
}
