// Do-not-disturb and quiet hours (Agent B task B-24, PHN-008). Decision D-134.
//
//   dnd_get → {dnd, until, quiet: {start, end} | null, tz_offset_min, calls_off: [user ids], active}
//   dnd_set {dnd?: bool, until?: ms (0 = until I turn it off), quiet?: {start: "22:00", end: "08:00"} | null,
//            tz_offset_min?: -720…840, calls_off_add?: user id, calls_off_remove?: user id} → same as dnd_get
//
// Rules:
//   • While do-not-disturb is on (or during your quiet hours), notifications are still stored but marked
//     `silent: true`, so the app shows them without a sound or a buzz.
//   • Date invites to you are refused politely while it's on: "They're not taking invites right now."
//   • Calls (PHN, later): socCallAllowed(nk, from, to) is false while do-not-disturb or quiet hours are on, or if
//     `to` switched off calls from `from` (per-contact, PHN-008). The future call invite must use it.
//   • Quiet hours use your own time zone offset (default India, +330 minutes) and may cross midnight.
//   • Nobody else sees your settings; only invites are refused.

const DND_DEFAULT_TZ = 330;
const DND_CALLS_OFF_MAX = 200;

function socDndSettings(nk: nkruntime.Nakama, userId: string): { [key: string]: any } {
  const v = socRead(nk, userId, "dnd");
  return {
    dnd: v.dnd === true, until: Number(v.until || 0),
    quiet: v.quiet && typeof v.quiet === "object" ? { start: Number(v.quiet.start), end: Number(v.quiet.end) } : null,
    tz_offset_min: v.tz_offset_min === undefined ? DND_DEFAULT_TZ : Number(v.tz_offset_min),
    calls_off: socIsArray(v.calls_off) ? v.calls_off : [],
  };
}

function socDndActiveFrom(s: { [key: string]: any }, now: number): boolean {
  if (s.dnd === true && (Number(s.until) === 0 || now < Number(s.until))) {
    return true;
  }
  if (!s.quiet) {
    return false;
  }
  const minute = Math.floor(((now + Number(s.tz_offset_min) * 60000) % SOC_DAY_MS + SOC_DAY_MS) % SOC_DAY_MS / 60000);
  const start = Number(s.quiet.start);
  const end = Number(s.quiet.end);
  return start <= end ? minute >= start && minute < end : minute >= start || minute < end;
}

// Is do-not-disturb (or quiet hours) on for this player right now?
function socDndActive(nk: nkruntime.Nakama, userId: string): boolean {
  return socDndActiveFrom(socDndSettings(nk, userId), socNow());
}

// For a future call invite (PHN): may `from` ring `to` now?
function socCallAllowed(nk: nkruntime.Nakama, from: string, to: string): boolean {
  const s = socDndSettings(nk, to);
  return !socDndActiveFrom(s, socNow()) && s.calls_off.indexOf(from) < 0 && !isBlocked(nk, from, to);
}

function socDndView(s: { [key: string]: any }): { [key: string]: any } {
  const hhmm = function (m: number) { return ("0" + Math.floor(m / 60)).slice(-2) + ":" + ("0" + (m % 60)).slice(-2); };
  return { dnd: s.dnd, until: s.until, quiet: s.quiet ? { start: hhmm(s.quiet.start), end: hhmm(s.quiet.end) } : null,
    tz_offset_min: s.tz_offset_min, calls_off: s.calls_off, active: socDndActiveFrom(s, socNow()) };
}

function socParseHhmm(v: any): number {
  const m = /^(\d{1,2}):(\d{2})$/.exec(String(v || ""));
  if (!m || Number(m[1]) > 23 || Number(m[2]) > 59) {
    throw socError("Use a time like 22:00.", 3);
  }
  return Number(m[1]) * 60 + Number(m[2]);
}

function rpcDndGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return JSON.stringify(socDndView(socDndSettings(nk, requireUser(ctx))));
}

function rpcDndSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  const req = parseJson(payload);
  const now = socNow();
  const changes: { [key: string]: any } = {};
  if (req.dnd !== undefined) {
    changes.dnd = req.dnd === true;
  }
  if (req.until !== undefined) {
    const until = Number(req.until);
    if (!(until === 0 || (until > now && until <= now + 30 * SOC_DAY_MS))) {
      throw socError("Pick a time within the next 30 days, or 0 for until you turn it off.", 3);
    }
    changes.until = until;
  }
  if (req.quiet !== undefined) {
    if (req.quiet === null) {
      changes.quiet = null;
    } else {
      const start = socParseHhmm(req.quiet && req.quiet.start);
      const end = socParseHhmm(req.quiet && req.quiet.end);
      if (start === end) {
        throw socError("Quiet hours need a start and an end that differ.", 3);
      }
      changes.quiet = { start: start, end: end };
    }
  }
  if (req.tz_offset_min !== undefined) {
    const tz = Number(req.tz_offset_min);
    if (!(Math.floor(tz) === tz && tz >= -720 && tz <= 840)) {
      throw socError("Bad time zone.", 3);
    }
    changes.tz_offset_min = tz;
  }
  const add = socUserIdFrom(req, "calls_off_add");
  const remove = socUserIdFrom(req, "calls_off_remove");
  socUpdate(nk, [{ userId: me, key: "dnd", edit: function (v) {
    for (const k in changes) {
      v[k] = changes[k];
    }
    let off: string[] = socIsArray(v.calls_off) ? v.calls_off : [];
    if (add !== "" && add !== me && off.indexOf(add) < 0) {
      off.push(add);
    }
    if (remove !== "") {
      off = off.filter(function (id) { return id !== remove; });
    }
    v.calls_off = off.slice(-DND_CALLS_OFF_MAX);
  } }]);
  return JSON.stringify(socDndView(socDndSettings(nk, me)));
}
