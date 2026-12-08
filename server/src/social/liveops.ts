// Analytics events, remote config and feature flags (Agent B task B-10: LIVE-001, LIVE-004, LIVE-007).
// Decisions: D-117 (event list, consent, daily counters), D-118 (remote config and flags).
//
// Players:
//   track {events: [{name, props}]} → {ok, stored, dropped}   only with analytics consent (consent screen, account.ts)
//   config_get                       → {version, values, flags: {name: true/false}}   flags already decided for you
// Admins (user ids in a server-only list, admin/<system>/admins {ids: [...]}, added by the owner; also used by B-11):
//   config_set {values?, flags?}     → {ok, version}     a new version; the last 10 are kept
//   config_rollback {version}        → {ok, version}     brings an older version back as a new one
//   analytics_day {day: "YYYY-MM-DD"} → {day, active, counts: {"event|field=value": n}}
//
// Privacy: no names, ids, chat or free text are ever stored in analytics. Only whitelisted event names with
// whitelisted fields whose values are fixed choices or small whole numbers. Stored as DAILY COUNTERS (not rows),
// split over 8 shards so many players can write at once.

const ANALYTICS = "analytics";
const LIVEOPS = "liveops";
const ADMIN = "admin";
const TRACK_BATCH = 50;
const TRACK_CALLS_PER_HOUR = 60;
const ANALYTICS_SHARDS = 8;
const CONFIG_HISTORY = 10;
const CONFIG_MAX_BYTES = 20000;

// D-117: the events and the only values their fields may have. [min, max] = whole number range; array = choices.
const EVENTS: { [name: string]: { [field: string]: any } } = {
  app_open: {},
  tutorial_step: { step: [1, 30] },
  match_start: { mode: ["last_call", "bot_practice", "training"] },
  match_end: { mode: ["last_call", "bot_practice"], placement: [1, 12], extracted: ["true", "false"] },
  extraction: { kind: ["boat", "heli", "metro", "last_call"] },
  connection_sent: {},
  connection_accepted: {},
  chat_opened: {},
  date_invite_sent: {},
  date_started: { spot: ["rooftop", "night_market", "bonfire", "ferris_wheel", "drive", "cinema"] },
  store_view: {},
  purchase: { item_type: ["outfit", "hair", "accessory", "weapon_skin", "emote", "frame", "pass"] },
  quality_tier: { tier: ["low", "medium", "high"] },
  colour_mode: { mode: ["normal", "protanopia", "deuteranopia", "tritanopia"] },   // UX-004 (Lead)
  low_data: { on: ["true", "false"] },
  pack_download: { result: ["ok", "bad_checksum"] },   // OPS-012 (Lead)   // UX-008 (Lead)
  night_bell: {},   // DR-049: the midnight bell rang on a phone (Lead)
  night_clock_min: { on: ["true", "false"] },   // DR-049: HUD clock minimised (Lead)
  night_report: { action: ["view", "share"] },   // DR-049: dawn report seen / image saved (Lead)
  night_now_card: {},
  night_briefing: { action: ["start", "skip"] },
  contract_start: { kind: ["delivery", "escort", "recon", "recover", "stakeout"] },   // DR-051 (Lead)
  contract_end: { kind: ["delivery", "escort", "recon", "recover", "stakeout"], ok: ["true", "false"] },   // DR-049: 8 PM radio briefing started / skipped (Lead)   // DR-049: "happening now" card shown on arrival (Lead)
  match_data: { mb: [0, 500], low_data: ["true", "false"] },   // UX-008: whole MB per online match
  settings_changed: { setting: ["graphics", "controls", "audio", "privacy", "language"] },
};

// ---------------------------------------------------------------- analytics (LIVE-001)

function socDay(ms: number): string {
  return new Date(ms).toISOString().substring(0, 10);
}

// Small stable hash (FNV-1a, 32 bit) → 0 … mod−1. Used for shards and percentage rollouts.
function socHash(text: string, mod: number): number {
  let h = 0x811c9dc5;
  for (let i = 0; i < text.length; i++) {
    h ^= text.charCodeAt(i);
    // × 16777619 written as shifts, so it stays exact in every JavaScript engine (no Math.imul needed)
    h = (h + (h << 1) + (h << 4) + (h << 7) + (h << 8) + (h << 24)) >>> 0;
  }
  return h % mod;
}

// "match_end|extracted=true|mode=last_call|placement=2", or "" if the event or any field isn't allowed.
function socEventKey(ev: any): string {
  if (!ev || typeof ev !== "object") {
    return "";
  }
  const name = String(ev.name || "");
  const spec = EVENTS[name];
  if (!spec) {
    return "";
  }
  const props = ev.props && typeof ev.props === "object" ? ev.props : {};
  const parts: string[] = [];
  for (const field in props) {
    const rule = spec[field];
    if (rule === undefined) {
      return "";
    }
    const value = String(props[field]);
    if (typeof rule[0] === "number") {
      const x = Number(value);
      if (!(x >= rule[0] && x <= rule[1]) || Math.floor(x) !== x) {
        return "";
      }
    } else if (rule.indexOf(value) < 0) {
      return "";
    }
    parts.push(field + "=" + value);
  }
  parts.sort();
  return [name].concat(parts).join("|");
}

function rpcTrack(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const events: any[] = parseJson(payload).events;
  if (!socIsArray(events)) {
    throw socError("No events.", 3);
  }
  if ((accountGate(nk, me).consent || {}).analytics !== true) {
    return JSON.stringify({ ok: true, stored: 0, dropped: events.length });   // no analytics consent (account.ts): nothing kept
  }
  socRateLimit(nk, me, "track", TRACK_CALLS_PER_HOUR, 60 * 60 * 1000, "Too many analytics calls.");
  const keys: string[] = [];
  const batch = events.slice(0, TRACK_BATCH);
  for (let i = 0; i < batch.length; i++) {
    const key = socEventKey(batch[i]);
    if (key !== "") {
      keys.push(key);
    }
  }
  const now = socNow();
  const day = socDay(now);
  const firstToday = String(socRead(nk, me, "analytics").day || "") !== day;
  if (keys.length > 0 || firstToday) {
    const shard = "day_" + day + "_" + socHash(me, ANALYTICS_SHARDS);
    const edits: SocEdit[] = [{ collection: ANALYTICS, userId: SYSTEM_USER, key: shard, edit: function (v) {
      v.counts = v.counts || {};
      for (let i = 0; i < keys.length; i++) {
        v.counts[keys[i]] = Number(v.counts[keys[i]] || 0) + 1;
      }
      if (firstToday) {
        v.active = Number(v.active || 0) + 1;   // a count of players, never who
      }
    } }];
    if (firstToday) {
      edits.push({ userId: me, key: "analytics", edit: function (v) { v.day = day; } });
    }
    socUpdate(nk, edits);
    if (firstToday) {
      socRetentionSeen(nk, me, now);              // LIVE-002: D1 / D7 / D30 (consenting players only)
    }
  }
  return JSON.stringify({ ok: true, stored: keys.length, dropped: events.length - keys.length });
}

// ---------------------------------------------------------------- admins

// Admins: the AH_ADMIN_IDS runtime variable (D-127, set by the owner) plus the admin/admins storage list.
function socIsAdmin(nk: nkruntime.Nakama, userId: string, ctx?: nkruntime.Context): boolean {
  if (ctx && socEnvAdmins(ctx).indexOf(String(userId).toLowerCase()) >= 0) {
    return true;
  }
  const found = nk.storageRead([{ collection: ADMIN, key: "admins", userId: SYSTEM_USER }]);
  const ids = found.length > 0 ? socPlain(found[0].value).ids : [];
  return socIsArray(ids) && ids.indexOf(userId) >= 0;
}

function socRequireAdmin(ctx: nkruntime.Context, nk: nkruntime.Nakama): string {
  const me = socMe(ctx, nk);
  if (!socIsAdmin(nk, me, ctx)) {
    throw socError("Not allowed.", 7);
  }
  return me;
}

function rpcAnalyticsDay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const day = String(parseJson(payload).day || socDay(socNow()));
  if (!/^\d{4}-\d{2}-\d{2}$/.test(day)) {
    throw socError("Use a day like 2026-12-01.", 3);
  }
  const keys: nkruntime.StorageReadRequest[] = [];
  for (let s = 0; s < ANALYTICS_SHARDS; s++) {
    keys.push({ collection: ANALYTICS, key: "day_" + day + "_" + s, userId: SYSTEM_USER });
  }
  const counts: { [key: string]: number } = {};
  let active = 0;
  const found = nk.storageRead(keys);
  for (let i = 0; i < found.length; i++) {
    const v = socPlain(found[i].value);
    active += Number(v.active || 0);
    for (const key in v.counts || {}) {
      counts[key] = (counts[key] || 0) + Number(v.counts[key]);
    }
  }
  return JSON.stringify({ day: day, active: active, counts: counts });
}

// ---------------------------------------------------------------- remote config and flags (LIVE-004, LIVE-007)

// Is `flag` on for `userId`? Kill switch wins; then the explicit user list; then the percentage (stable per user).
function socFlagOn(flag: any, name: string, userId: string): boolean {
  if (!flag || flag.kill === true) {
    return false;
  }
  if (socIsArray(flag.users) && flag.users.indexOf(userId) >= 0) {
    return true;
  }
  if (flag.enabled !== true) {
    return false;
  }
  const percent = flag.percent === undefined ? 100 : Number(flag.percent);
  return socHash(userId + ":" + name, 100) < percent;
}

function socConfig(nk: nkruntime.Nakama): { [key: string]: any } {
  const found = nk.storageRead([{ collection: LIVEOPS, key: "config", userId: SYSTEM_USER }]);
  return found.length > 0 ? socPlain(found[0].value) : { version: 0, values: {}, flags: {}, history: [] };
}

// For other server code: is a feature on for this player? (e.g. socFeatureOn(nk, me, "dates"))
function socFeatureOn(nk: nkruntime.Nakama, userId: string, name: string): boolean {
  return socFlagOn((socConfig(nk).flags || {})[name], name, userId);
}

function rpcConfigGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socConfig(nk);
  const flags: { [name: string]: boolean } = {};
  for (const name in c.flags || {}) {
    flags[name] = socFlagOn(c.flags[name], name, me);   // never the percentages or other people's ids
  }
  return JSON.stringify({ version: Number(c.version || 0), values: c.values || {}, flags: flags });
}

function socCheckFlags(flags: any): void {
  for (const name in flags) {
    const f = flags[name];
    if (!/^[a-z0-9_]{1,40}$/.test(name) || !f || typeof f !== "object") {
      throw socError("Bad flag: " + String(name).substring(0, 40), 3);
    }
    const percent = f.percent === undefined ? 100 : Number(f.percent);
    if (!(percent >= 0 && percent <= 100)) {
      throw socError("Bad percent for " + name, 3);
    }
    if (f.users !== undefined && (!socIsArray(f.users) || f.users.length > 500 ||
        f.users.some(function (id: any) { return !SOC_UUID.test(String(id)); }))) {
      throw socError("Bad user list for " + name, 3);
    }
  }
}

function socSaveConfig(nk: nkruntime.Nakama, me: string, values: any, flags: any): number {
  let version = 0;
  socUpdate(nk, [{ collection: LIVEOPS, userId: SYSTEM_USER, key: "config", edit: function (v) {
    const history: any[] = socIsArray(v.history) ? v.history : [];
    if (v.version !== undefined) {
      history.push({ version: v.version, values: v.values || {}, flags: v.flags || {}, at: v.at, by: v.by });
    }
    v.history = history.slice(-CONFIG_HISTORY);
    v.version = Number(v.version || 0) + 1;
    v.values = values;
    v.flags = flags;
    v.at = socNow();
    v.by = me;
    version = v.version;
  } }]);
  return version;
}

function rpcConfigSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const current = socConfig(nk);
  const values = req.values !== undefined ? req.values : current.values || {};
  const flags = req.flags !== undefined ? req.flags : current.flags || {};
  if (typeof values !== "object" || socIsArray(values) || typeof flags !== "object" || socIsArray(flags)) {
    throw socError("values and flags must be objects.", 3);
  }
  socCheckFlags(flags);
  if (JSON.stringify(values).length + JSON.stringify(flags).length > CONFIG_MAX_BYTES) {
    throw socError("Config too big.", 3);
  }
  const version = socSaveConfig(nk, me, values, flags);
  logger.info("config_set: version %s saved", String(version));
  return JSON.stringify({ ok: true, version: version });
}

function rpcConfigRollback(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const want = Number(parseJson(payload).version);
  const old = (socConfig(nk).history || []).filter(function (h: any) { return Number(h.version) === want; })[0];
  if (!old) {
    throw socError("That version isn't kept any more.", 5);
  }
  const version = socSaveConfig(nk, me, old.values, old.flags);
  logger.info("config_rollback: version %s brought back as %s", String(want), String(version));
  return JSON.stringify({ ok: true, version: version });
}
