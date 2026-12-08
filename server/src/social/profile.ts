// Profiles, usernames, privacy and online status (Agent B task B-1: PRO-001, PRO-005, PRO-007, ACC-006).
// Decisions: D-100 (usernames), D-101 (privacy defaults), D-102 (online status), T-100 (storage & Nakama account).
//
// RPCs (signed-in players):
//   username_check {name}           → {available, reason?, message?}
//   username_set {name}             → {ok, username, next_change_at?}
//   profile_get {user_id?}          → own profile (no user_id), or {found: false} / another player's public profile
//   profile_update {avatar_id?, vibe?, favorite_mode?, bio?, frame?, badges?} → {ok, profile}
//       bio: ≤ 150 characters through text safety; contact details, slurs or anything flagged are refused (PRO-002).
//       vibe: up to 5 tags. frame: a frame you own (store / events) or "". badges: up to 3 badges you EARNED (PRO-008).
//   privacy_get                     → {online_status, crew, match_history, connection_requests}
//   privacy_set {…same fields…}     → {ok, privacy}
//   presence_update {status}        → {ok}   status: online | in_match | away | invisible
//
// Stage 2 profiles hold no real name, photo, age or city: those come with the Slow Reveal rules (Stage 3).

const USERNAMES = "usernames";                 // index: key = lower-case name, owned by the system user
const NAME_MIN = 3;
const NAME_MAX = 16;
const NAME_FREE_CHANGES = 1;                   // D-100: one free change after the first pick
const NAME_CHANGE_GAP_MS = 30 * SOC_DAY_MS;    // D-100: then at most one change per 30 days
const NAME_HOLD_MS = 30 * SOC_DAY_MS;          // D-100: an old name stays reserved for its owner this long
const NAME_CHECKS_PER_HOUR = 120;
const NAME_SETS_PER_DAY = 10;
const ONLINE_WINDOW_MS = 3 * 60 * 1000;        // D-102: no presence update for 3 minutes = offline
const HOUR_MS = 60 * 60 * 1000;

// Names that could pretend to be staff or the game. "contains" = blocked anywhere in the name.
const RESERVED_CONTAINS = ["admin", "moderator", "afterhours", "official", "support", "staff", "system", "traitor"];   // traitor: DR-066 AC4
const RESERVED_EXACT = ["mod", "gm", "dev", "developer", "help", "safety", "team", "root", "null", "undefined",
  "you", "partner", "bot", "player", "anonymous"];

// PRO-002: up to 5 tags from a fixed list (no free text).
const VIBES = ["chill", "tryhard", "night owl", "talker", "quiet", "strategist", "medic", "driver", "sniper", "funny",
  "competitive", "casual", "explorer", "early bird", "story lover", "mic on", "mic off"];
const VIBES_MAX = 5;
const BIO_MAX = 150;
const PROFILE_EDITS_PER_DAY = 30;
const MODES = ["last_call"];
const VISIBILITY = ["everyone", "connections", "nobody"];
const REQUESTS_FROM = ["everyone", "played_with", "nobody"];
const PRESENCE = ["online", "in_match", "away", "invisible"];
const CHAT_FILTERS = ["off", "standard", "strict"];

// D-101 defaults: private-leaning, so nobody is exposed before they choose.
const PRIVACY_DEFAULTS: { [key: string]: string } = {
  online_status: "connections",
  crew: "everyone",
  match_history: "connections",
  connection_requests: "played_with",
  chat_filter: "standard",              // SAF-004 / D-44: off | standard | strict, the RECEIVER's choice (B-6)
  leaderboard: "show",                  // B-31: show | hidden — appear on the season leaderboard
  show_world: "nobody",                 // DR-011: everyone | connections | nobody — "where my friends are" cards
  public_figure: "auto",                // DR-074: auto | on | off — auto = on at fame tier 4+
  stranger_limits: "auto",              // DR-074: auto | normal | strict
};

// ---------------------------------------------------------------- usernames (ACC-006)

// Why a name can't be used, as {reason, message}; reason "" = fine (ignores whether it is taken).
function socUsernameProblem(name: string): { reason: string; message: string } {
  if (name.length < NAME_MIN || name.length > NAME_MAX) {
    return { reason: "length", message: "Use 3 to 16 characters." };
  }
  if (!/^[A-Za-z0-9_.]+$/.test(name)) {
    return { reason: "characters", message: "Use only letters, numbers, _ and ." };
  }
  if (crewAccNameRefused(name)) {
    return { reason: "taken", message: "That name isn't available." };   // DR-066 AC4: marks can't be used in names
  }
  if (!/^[A-Za-z0-9]/.test(name) || /\.$/.test(name) || name.indexOf("..") >= 0) {
    return { reason: "characters", message: "Start with a letter or number, and don't end with a dot or use two dots." };
  }
  if (!/[A-Za-z]/.test(name)) {
    return { reason: "characters", message: "Use at least one letter." };
  }
  const lower = name.toLowerCase();
  const letters = lower.replace(/[^a-z]/g, "");
  if (RESERVED_EXACT.indexOf(lower) >= 0 || RESERVED_EXACT.indexOf(letters) >= 0) {
    return { reason: "not_allowed", message: "That name isn't available." };
  }
  for (let i = 0; i < RESERVED_CONTAINS.length; i++) {
    if (letters.indexOf(RESERVED_CONTAINS[i]) >= 0) {
      return { reason: "not_allowed", message: "That name isn't available." };
    }
  }
  if (!socNameIsClean(name)) {
    // Don't say which word: that would teach people how to get around the filter.
    return { reason: "not_allowed", message: "That name isn't allowed. Pick another one." };
  }
  return { reason: "", message: "" };
}

// The shared text safety check (D-44) on the name, with _ and . treated as spaces so "bad_word" is two
// words; plus a squeezed check so words hidden inside a name ("xbadwordx") are caught too.
function socNameIsClean(name: string): boolean {
  // 8+ digits in a row (ignoring _ and .) could be a phone number, even glued to letters ("call98765…"),
  // which the shared contact shield doesn't look for inside a word.
  if (/[0-9]{8,}/.test(name.replace(/[_.]/g, ""))) {
    return false;
  }
  const spaced = name.replace(/[_.]/g, " ");
  // The shared filter reads "1" as "i"; in names it is just as often an "l" ("s1ut"), so check both.
  const asL = spaced.replace(/1/g, "l");
  const checks = [safetyCheck(name, { shieldContacts: true, filter: "strict" }),
    safetyCheck(spaced, { shieldContacts: true, filter: "strict" }),
    safetyCheck(asL, { shieldContacts: false, filter: "strict" })];
  for (let i = 0; i < checks.length; i++) {
    const r = checks[i];
    if (r.contactHidden || r.masked.length > 0 || r.review.length > 0 || r.scam.length > 0) {
      return false;
    }
  }
  // Squeezed: look-alikes mapped back (s3x → sex), repeated letters folded, only letters kept.
  // Only words of 5+ letters (plus "fuck") are searched inside names: short ones hide in normal words
  // ("rape" in "grape"), so they are only caught as whole words above.
  const squeezed = collapse(normalise(name).replace(/[^a-z]/g, ""));
  for (const cat in SAFETY_WORDS) {
    const list = SAFETY_WORDS[cat];
    for (let i = 0; i < list.length; i++) {
      const w = collapse(list[i]);
      if ((w.length >= 5 || w === "fuck") && squeezed.indexOf(w) >= 0) {
        return false;
      }
    }
  }
  return true;
}

function socNameOwner(nk: nkruntime.Nakama, lower: string): nkruntime.StorageObject | null {
  const found = nk.storageRead([{ collection: USERNAMES, key: lower, userId: SYSTEM_USER }]);
  return found.length > 0 ? found[0] : null;
}

// True if `me` may take this name: nobody has it, it's their own (reserved) old name, or its hold expired.
function socNameFreeFor(entry: nkruntime.StorageObject | null, me: string, now: number): boolean {
  if (!entry || !entry.value) {
    return true;
  }
  if (entry.value.userId === me) {
    return true;
  }
  const released = Number(entry.value.releasedAt || 0);
  return released > 0 && now - released >= NAME_HOLD_MS;
}

function rpcUsernameCheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "name_check", NAME_CHECKS_PER_HOUR, HOUR_MS, "Too many checks. Wait a little and try again.");
  const name = String(parseJson(payload).name || "").trim();
  const problem = socUsernameProblem(name);
  if (problem.reason !== "") {
    return JSON.stringify({ available: false, reason: problem.reason, message: problem.message });
  }
  if (socNameBlocked(name)) {
    return JSON.stringify({ available: false, reason: "not_allowed", message: "That name isn't allowed. Pick another one." });
  }
  if (!socNameFreeFor(socNameHolder(nk, name), me, socNow())) {
    return JSON.stringify({ available: false, reason: "taken", message: "Someone already has that name." });
  }
  return JSON.stringify({ available: true });
}

function rpcUsernameSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const name = String(parseJson(payload).name || "").trim();
  const problem = socUsernameProblem(name);
  if (problem.reason !== "") {
    throw socError(problem.message, 3);
  }
  if (socNameBlocked(name)) {
    throw socError("That name isn't allowed. Pick another one.", 3);   // DR-005 AC6: brands, famous people, look-alikes
  }
  const now = socNow();
  const lower = name.toLowerCase();
  const profile = socRead(nk, me, "profile");
  const current = String(profile.username || "");
  if (current === name) {
    return JSON.stringify({ ok: true, username: name });
  }
  const caseOnly = current !== "" && current.toLowerCase() === lower;   // "ravi" → "Ravi": free, same name
  const isChange = current !== "" && !caseOnly;
  if (isChange) {
    const changes = Number(profile.nameChanges || 0);
    const last = Number(profile.lastNameChangeAt || 0);
    if (changes >= NAME_FREE_CHANGES && now - last < NAME_CHANGE_GAP_MS) {
      const next = last + NAME_CHANGE_GAP_MS;
      throw socError("You can change your username again on " + new Date(next).toISOString().substring(0, 10) + ".", 8);
    }
  }
  socRateLimit(nk, me, "name_set", NAME_SETS_PER_DAY, SOC_DAY_MS, "Too many tries today. Try again tomorrow.");

  if (!caseOnly) {
    // Claim the new name. The conditional write ("*" = only if nobody has it; or the exact version we read)
    // makes two players picking the same name at the same moment safe: one of the writes fails.
    // DR-005: the name is also held under its look-alike key ("m0hit" → "mohit"), in the same all-or-nothing write.
    const entry = socNameOwner(nk, lower);
    const folded = socNameKey(name);
    const twin = folded !== lower ? socNameOwner(nk, folded) : null;
    if (!socNameFreeFor(entry, me, now) || !socNameFreeFor(twin, me, now)) {
      throw socError("Someone already has that name.", 7);
    }
    const claims: nkruntime.StorageWriteRequest[] = [{ collection: USERNAMES, key: lower, userId: SYSTEM_USER, value: { userId: me },
      version: entry ? entry.version : "*", permissionRead: 0, permissionWrite: 0 }];
    if (folded !== lower) {
      claims.push({ collection: USERNAMES, key: folded, userId: SYSTEM_USER, value: { userId: me },
        version: twin ? twin.version : "*", permissionRead: 0, permissionWrite: 0 });
    }
    try {
      nk.storageWrite(claims);
    } catch (e) {
      throw socError("Someone already has that name.", 7);
    }
    if (current !== "") {
      // Keep the old name reserved for its owner for a while, so nobody can pretend to be them right away.
      const releases: nkruntime.StorageWriteRequest[] = [{ collection: USERNAMES, key: current.toLowerCase(), userId: SYSTEM_USER,
        value: { userId: me, releasedAt: now }, permissionRead: 0, permissionWrite: 0 }];
      if (socNameKey(current) !== current.toLowerCase()) {
        releases.push({ collection: USERNAMES, key: socNameKey(current), userId: SYSTEM_USER,
          value: { userId: me, releasedAt: now }, permissionRead: 0, permissionWrite: 0 });
      }
      nk.storageWrite(releases);
    }
  }

  if (current === "") {
    profile.joinedAt = profile.joinedAt || now;
    profile.level = profile.level || 1;
    socFunnelStep(nk, me, "street_name");         // LIVE-002 funnel
  }
  if (isChange) {
    profile.nameChanges = Number(profile.nameChanges || 0) + 1;
    profile.lastNameChangeAt = now;
  }
  profile.username = name;
  socWrite(nk, me, "profile", profile);
  socSyncNakamaUsername(nk, logger, me, name);

  const reply: { [key: string]: any } = { ok: true, username: name };
  if (Number(profile.nameChanges || 0) >= NAME_FREE_CHANGES) {
    reply.next_change_at = Number(profile.lastNameChangeAt) + NAME_CHANGE_GAP_MS;
  }
  return JSON.stringify(reply);
}

// Keeps Nakama's own account username (used by its built-in chat/friends screens) the same as ours.
// Best effort: our index is the source of truth. Never logs the name (no personal data in logs).
function socSyncNakamaUsername(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string, name: string): void {
  if (typeof nk.accountUpdateId !== "function") {
    return;
  }
  try {
    nk.accountUpdateId(me, name, null, null, null, null, null, null);
  } catch (e) {
    logger.warn("username_set: Nakama account username not updated for one player");
  }
}

// Players may not change username, display name, avatar URL or location through Nakama's own account API:
// that would skip every rule above (and a display name could be a real name). Only language and time zone.
function beforeUpdateAccountSocial(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama,
                                   data: nkruntime.UserUpdateAccount): nkruntime.UserUpdateAccount {
  const blocked = [data.username, data.displayName, data.avatarUrl, data.location];
  for (let i = 0; i < blocked.length; i++) {
    if (blocked[i] !== undefined && blocked[i] !== null && String(blocked[i]) !== "") {
      throw socError("Change your username in the game.", 7);
    }
  }
  return data;
}

// ---------------------------------------------------------------- profiles (PRO-001)

function socFormatDay(ms: number): string {
  return ms > 0 ? new Date(ms).toISOString().substring(0, 10) : "";
}

// What anyone allowed to see the profile gets. Never real name, photo, age, city or contact details.
function socPublicProfile(userId: string, p: { [key: string]: any }): { [key: string]: any } {
  return {
    user_id: userId,
    username: String(p.username || ""),
    avatar_id: String(p.avatarId || ""),
    vibe: socIsArray(p.vibe) ? p.vibe : [],
    favorite_mode: String(p.favoriteMode || ""),
    level: Number(p.level || 1),
    joined: socFormatDay(Number(p.joinedAt || 0)),
    bio: String(p.bio || ""),
    truce_breaker: p.truceBreaker && Number(p.truceBreaker.until) > socNow() ? { world_id: String(p.truceBreaker.world), fades: socFormatDay(Number(p.truceBreaker.until)) } : null,
    traitor_mark: p.traitorMark && Number(p.traitorMark.until) > socNow() ? { world_id: String(p.traitorMark.world), fades: socFormatDay(Number(p.traitorMark.until)) } : null,
    frame: String(p.frame || ""),
    badges: socIsArray(p.badges) ? p.badges : [],
  };
}

// The real level and rank title from XP (B-8), for profiles (PRO-001).
function socWithLevel(nk: nkruntime.Nakama, userId: string, out: { [key: string]: any }): { [key: string]: any } {
  const lv = socLevelFromXp(Number(socRead(nk, userId, "progress").xp || 0), socXpCurve(socTuning(nk))).level;
  out.level = lv;
  out.rank = socRankTitle(lv);
  const rp = socRankNow(nk, userId, socSeasonId(nk)).rp;   // B-31: the season badge
  out.rank_tier = socRankTier(rp);
  out.rank_points = rp;
  return out;
}

function rpcProfileGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const target = socUserIdFrom(parseJson(payload), "user_id");
  if (target === "" || target === me) {
    const own = socRead(nk, me, "profile");
    const out = socWithLevel(nk, me, socPublicProfile(me, own));
    out.found = true;
    out.has_username = String(own.username || "") !== "";
    out.privacy = socPrivacy(nk, me);
    out.status = socPresenceFor(nk, me).status;
    if (Number(own.nameChanges || 0) >= NAME_FREE_CHANGES) {
      out.next_name_change_at = Number(own.lastNameChangeAt) + NAME_CHANGE_GAP_MS;
    }
    return JSON.stringify(out);
  }
  socRequireReady(nk, me);   // B-0: other people's profiles need the account gate
  // Blocked either way: exactly the same answer as a player who doesn't exist.
  if (isBlocked(nk, me, target)) {
    return JSON.stringify({ found: false });
  }
  const p = socRead(nk, target, "profile");
  if (String(p.username || "") === "") {
    return JSON.stringify({ found: false });
  }
  const out = socWithLevel(nk, target, socPublicProfile(target, p));
  out.found = true;
  const privacy = socPrivacy(nk, target);
  if (socCanSee(nk, me, target, privacy.online_status)) {
    const presence = socPresenceFor(nk, target);
    out.status = presence.status;
    if (presence.last_seen > 0) {
      out.last_seen = presence.last_seen;
    }
  }
  out.vouches = socVouchCounts(nk, target);   // PRO-001 badges: how many different people, never who (B-4)
  out.connected = socAreConnected(nk, me, target);
  out.can_request = socRequestProblem(nk, me, target, socNow()) === "";   // privacy, blocks, pending, cooldown (B-2)
  const partner = socPartnerShown(nk, target);   // DR-077 AC2: only when BOTH partners chose to show it
  if (partner !== "" && !isBlocked(nk, me, partner)) {
    const pp = socProfiles(nk, [partner]);
    out.partner = { user_id: partner, username: pp[partner] ? String(pp[partner].username || "") : "" };
  }
  return JSON.stringify(out);
}

function rpcProfileUpdate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const profile = socRead(nk, me, "profile");
  if (String(profile.username || "") === "") {
    throw socError("Pick a username first.", 7);
  }
  const allowed = ["avatar_id", "vibe", "favorite_mode", "bio", "frame", "badges"];
  for (const field in req) {
    if (allowed.indexOf(field) < 0) {
      // Real name, photo, age, city … are not part of the profile (Slow Reveal, Stage 3).
      throw socError("Unknown profile field: " + String(field).substring(0, 32), 3);
    }
  }
  socRateLimit(nk, me, "profile_update", PROFILE_EDITS_PER_DAY, SOC_DAY_MS, "Too many changes today. Try again tomorrow.");   // PRO-002 AC4
  if (req.bio !== undefined) {
    const bio = String(req.bio).replace(/\s+/g, " ").trim();
    if (bio.length > BIO_MAX) {
      throw socError("Keep your bio to 150 characters.", 3);
    }
    if (bio !== "") {
      const r = safetyCheck(bio, { shieldContacts: true, filter: "strict" });
      if (r.contactHidden) {
        throw socError("No phone numbers, links or handles in your bio.", 3);
      }
      if (r.masked.length > 0 || r.review.length > 0 || r.scam.length > 0) {
        throw socError("That bio isn't allowed. Try different words.", 3);
      }
    }
    profile.bio = bio;
  }
  if (req.frame !== undefined) {
    profile.frame = socFrameCheck(nk, me, String(req.frame));
  }
  if (req.badges !== undefined) {
    profile.badges = socBadgesCheck(nk, me, req.badges);
  }
  if (req.avatar_id !== undefined) {
    const avatar = String(req.avatar_id);
    if (!/^[a-z0-9_\-]{0,32}$/.test(avatar)) {
      throw socError("Unknown avatar.", 3);
    }
    profile.avatarId = avatar;
  }
  if (req.vibe !== undefined) {
    if (!socIsArray(req.vibe) || req.vibe.length > VIBES_MAX) {
      throw socError("Pick up to 5 vibe tags.", 3);
    }
    const vibe: string[] = [];
    for (let i = 0; i < req.vibe.length; i++) {
      const tag = String(req.vibe[i]);
      if (VIBES.indexOf(tag) < 0) {
        throw socError("Unknown vibe tag.", 3);
      }
      if (vibe.indexOf(tag) < 0) {
        vibe.push(tag);
      }
    }
    profile.vibe = vibe;
  }
  if (req.favorite_mode !== undefined) {
    const mode = String(req.favorite_mode);
    if (mode !== "" && MODES.indexOf(mode) < 0) {
      throw socError("Unknown mode.", 3);
    }
    profile.favoriteMode = mode;
  }
  socWrite(nk, me, "profile", profile);
  return JSON.stringify({ ok: true, profile: socPublicProfile(me, profile) });
}

// ---------------------------------------------------------------- privacy (PRO-005)

// The player's own choices (defaults filled in), without the DR-074 overrides. privacy_set edits these.
function socPrivacySaved(nk: nkruntime.Nakama, userId: string): { [key: string]: string } {
  const saved = socRead(nk, userId, "privacy");
  const out: { [key: string]: string } = {};
  for (const key in PRIVACY_DEFAULTS) {
    out[key] = saved[key] !== undefined ? String(saved[key]) : PRIVACY_DEFAULTS[key];
  }
  return out;
}

function socPrivacy(nk: nkruntime.Nakama, userId: string): { [key: string]: string } {
  const out = socPrivacySaved(nk, userId);
  // DR-074 AC5: public-figure mode and strict stranger limits are enforced here, so every feature that reads privacy
  // follows them: online status hidden, the strict filter on what others send, requests only from people played with.
  if (socPublicFigure(nk, userId)) {
    out.online_status = "nobody";
    out.chat_filter = "strict";
  }
  if (socStrictStrangers(nk, userId) && out.connection_requests === "everyone") {
    out.connection_requests = "played_with";
  }
  return out;
}

// Can `viewer` see something of `owner` that is set to `level` (everyone / connections / nobody)?
function socCanSee(nk: nkruntime.Nakama, viewer: string, owner: string, level: string): boolean {
  if (viewer === owner) {
    return true;
  }
  if (isBlocked(nk, viewer, owner)) {
    return false;
  }
  if (level === "everyone") {
    return true;
  }
  if (level === "connections") {
    // Connections are always mutual, so read the VIEWER's list: a popular player's long list isn't read on every view.
    return socAreConnected(nk, viewer, owner);
  }
  return false;
}

// Does `to`'s privacy setting let `from` send them a connection request? (Rate limits and cooldowns are
// checked by connections, B-2.)
function socCanSendRequest(nk: nkruntime.Nakama, from: string, to: string): boolean {
  if (from === to || isBlocked(nk, from, to)) {
    return false;
  }
  const setting = socPrivacy(nk, to).connection_requests;
  if (setting === "everyone") {
    return true;
  }
  if (setting === "played_with") {
    return socPlayedTogether(nk, to, from) || socDiscoveryAllowsRequest(nk, from, to);   // B-20: found in discovery
  }
  return false;
}

function rpcPrivacyGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return JSON.stringify(socPrivacy(nk, socMe(ctx, nk)));
}

function rpcPrivacySet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const privacy = socPrivacySaved(nk, me);           // edit the player's own choices, never the DR-074 overrides
  for (const field in req) {
    if (PRIVACY_DEFAULTS[field] === undefined) {
      throw socError("Unknown privacy setting.", 3);
    }
    const value = String(req[field]);
    const allowed = field === "connection_requests" ? REQUESTS_FROM : field === "chat_filter" ? CHAT_FILTERS :
      field === "leaderboard" ? ["show", "hidden"] : field === "public_figure" ? ["auto", "on", "off"] :
      field === "stranger_limits" ? ["auto", "normal", "strict"] : VISIBILITY;
    if (allowed.indexOf(value) < 0) {
      throw socError("Unknown choice for " + field + ".", 3);
    }
    privacy[field] = value;
  }
  socWrite(nk, me, "privacy", privacy);
  if (req.leaderboard !== undefined) {
    const season = socSeasonId(nk);
    socBoardWrite(nk, season, me, socRankNow(nk, me, season).rp);   // B-31: hide or show me on the leaderboard now
  }
  return JSON.stringify({ ok: true, privacy: socPrivacy(nk, me) });   // what applies now
}

// ---------------------------------------------------------------- online status (PRO-007)

// The app calls this when it opens, about once a minute while open, and whenever the status changes.
function rpcPresenceUpdate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const status = String(parseJson(payload).status || "online");
  if (PRESENCE.indexOf(status) < 0) {
    throw socError("Unknown status.", 3);
  }
  const now = socNow();
  const presence = socRead(nk, me, "presence");
  presence.status = status;
  presence.lastSeen = now;
  if (status !== "invisible") {
    presence.lastVisible = now;   // invisible players look offline, "last seen" when they went invisible
  }
  socWrite(nk, me, "presence", presence);
  return JSON.stringify({ ok: true });
}

// What others see: online / in_match / away / offline, and a last-seen time rounded down to the hour.
function socPresenceFor(nk: nkruntime.Nakama, userId: string): { status: string; last_seen: number } {
  return socPresenceFrom(socRead(nk, userId, "presence"), socNow());
}

// The same, from an already-read presence object (B-39: batched reads).
function socPresenceFrom(p: { [key: string]: any }, now: number): { status: string; last_seen: number } {
  const lastVisible = Number(p.lastVisible || 0);
  const rounded = lastVisible > 0 ? lastVisible - (lastVisible % HOUR_MS) : 0;
  if (p.status === "invisible" || now - Number(p.lastSeen || 0) > ONLINE_WINDOW_MS) {
    return { status: "offline", last_seen: rounded };
  }
  return { status: String(p.status || "online"), last_seen: rounded };
}
