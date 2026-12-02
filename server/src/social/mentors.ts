// Mentorship (DR-036). Decision D-193. Opt-in on both sides; safety first.
//
//   mentor_optin {on, languages?, play_times?, lives?}   veterans: Trust Level ≥ 3, no active ban, no upheld report in
//                                                90 days, 50+ matches (data); checked now and again at every match
//                                                and accept (AC1)
//   mentee_optin {on, languages?, play_times?, lives?, women_only?}   women_only only if your private identity
//                                                (PRO-004, optional) is woman; it is never shown to anyone
//   mentor_matches {}          → {mentors: [{user_id, username, languages, play_times, score}]}   up to 5; never
//                                blocked pairs, report history between the two, or the same phone (AC2)
//   mentor_request {mentor}  /  mentor_accept {mentee}   the mentee asks, the mentor accepts (max active mentees, AC6);
//                                they become connections (kind "mentor") so they can chat and party with every rule
//   mentorship_end {with}      either side, any time; the mentor connection goes too (AC3)
//   mentorship_report {block?, note?}   the mentee: one tap ends it, files a report and can block; the mentor is paused
//                                from new mentees until moderators decide (mentor_review, admins)
//   mentor_status {}           → {mentees, rewards: {points, titles}}   rewards from mentees' milestones only (AC4)
// The contact shield stays on between a mentor and mentee whatever their Trust Levels (AC5, socContactsAllowed).

const MENTOR_MAX_MENTEES = 3;
const MENTOR_MIN_MATCHES = 50;
const MENTOR_MILESTONES = [10, 25, 50];              // mentee matches played
const MENTOR_WEEKLY_REWARDS = 10;
const MENTOR_TITLES: { [n: number]: string } = { 3: "Guide", 10: "Kalapur Mentor" };

function mentorPool(nk: nkruntime.Nakama): { [key: string]: any } {
  const got = nk.storageRead([{ collection: "mentors", key: "pool", userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.mentors = v.mentors || {};
  v.mentees = v.mentees || {};
  return v;
}

function mentorEditPool(nk: nkruntime.Nakama, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: "mentors", userId: SYSTEM_USER, key: "pool", edit: function (v) {
    v.mentors = v.mentors || {};
    v.mentees = v.mentees || {};
    edit(v);
  } }]);
}

// AC1: who may mentor.
function mentorEligible(nk: nkruntime.Nakama, user: string): boolean {
  const f = socTrustFacts(nk, user);
  const min = socTuneNum(socTuneObj(socTuning(nk).mentors).min_matches, MENTOR_MIN_MATCHES, 0, 10000);
  return socLevelFromFacts(f) >= 3 && !f.banned && !f.restricted && f.upheld === 0 && f.matches >= min;
}

function mentorList(v: any, field: string, allowed: string[]): string[] {
  return (socIsArray(v[field]) ? v[field] : []).map(function (x: any) { return String(x); }).filter(function (x: string) { return allowed.indexOf(x) >= 0; }).slice(0, 6);
}

const MENTOR_LANGS = ["en", "hi", "hinglish", "mr", "ta", "te", "bn", "gu", "kn", "ml", "pa"];
const MENTOR_TIMES = ["evening", "night", "late", "weekend"];

function socPrivateGender(nk: nkruntime.Nakama, user: string): string {
  return String((socRead(nk, user, "discovery").prefs || {}).gender || "");
}

function rpcMentorOptin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  if (req.on === true && !mentorEligible(nk, me)) {
    throw socError("Mentoring opens at Trust Level 3 with a clean record and 50 matches.", 7);
  }
  mentorEditPool(nk, function (v) {
    if (req.on === true) {
      v.mentors[me] = { langs: mentorList(req, "languages", MENTOR_LANGS), times: mentorList(req, "play_times", MENTOR_TIMES),
        lives: mentorList(req, "lives", ["police", "medic", "detective", "racer", "reporter", "driver", "hacker", "fighter", "crew_shooter"]),
        since: socNow(), suspended: (v.mentors[me] || {}).suspended === true };
    } else {
      delete v.mentors[me];
    }
  });
  return JSON.stringify({ ok: true });
}

function rpcMenteeOptin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const womenOnly = req.women_only === true;
  if (womenOnly && socPrivateGender(nk, me) !== "woman") {
    throw socError("Bad request.", 3);             // the filter exists only for players who set it privately
  }
  mentorEditPool(nk, function (v) {
    if (req.on === true) {
      v.mentees[me] = { langs: mentorList(req, "languages", MENTOR_LANGS), times: mentorList(req, "play_times", MENTOR_TIMES),
        lives: mentorList(req, "lives", ["police", "medic", "detective", "racer", "reporter", "driver", "hacker", "fighter", "crew_shooter"]),
        womenOnly: womenOnly, since: socNow() };
    } else {
      delete v.mentees[me];
    }
  });
  return JSON.stringify({ ok: true });
}

// Any report between the two, either way (AC2). Reports are scanned in pages (Stage B scale).
function mentorReportedPair(nk: nkruntime.Nakama, a: string, b: string): boolean {
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 20; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, REPORTS, 100, cursor);
    const hit = (listed.objects || []).some(function (o) {
      const r = socPlain(o.value);
      return (r.reporter === a && r.target === b) || (r.reporter === b && r.target === a);
    });
    if (hit) { return true; }
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  return false;
}

function mentorState(nk: nkruntime.Nakama, user: string): { [key: string]: any } {
  const v = socRead(nk, user, "mentorship");
  v.mentees = socIsArray(v.mentees) ? v.mentees : [];
  v.requests = socIsArray(v.requests) ? v.requests : [];
  return v;
}

function mentorPairOk(nk: nkruntime.Nakama, mentor: string, mentee: string, pool: { [key: string]: any }): boolean {
  const m = pool.mentors[mentor];
  const e = pool.mentees[mentee];
  if (!m || !e || m.suspended === true || mentor === mentee) { return false; }
  if (e.womenOnly === true && socPrivateGender(nk, mentor) !== "woman") { return false; }
  return !isBlocked(nk, mentor, mentee) && !socSameDevice(nk, mentor, mentee) && !mentorReportedPair(nk, mentor, mentee);
}

function rpcMentorMatches(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const pool = mentorPool(nk);
  const e = pool.mentees[me];
  if (!e) {
    throw socError("Turn on 'find a mentor' first.", 7);
  }
  const overlap = function (a: string[], b: string[]) { return a.filter(function (x) { return b.indexOf(x) >= 0; }).length; };
  const list = Object.keys(pool.mentors).filter(function (id) {
    return mentorState(nk, id).mentees.length < MENTOR_MAX_MENTEES && mentorEligible(nk, id) && mentorPairOk(nk, id, me, pool);   // AC1 again
  }).map(function (id) {
    const m = pool.mentors[id];
    return { user_id: id, username: String(socRead(nk, id, "profile").username || ""), languages: m.langs, play_times: m.times,
      score: overlap(m.langs, e.langs) * 3 + overlap(m.times, e.times) * 2 + overlap(m.lives, e.lives) };
  }).sort(function (a, b) { return b.score - a.score || (a.user_id < b.user_id ? -1 : 1); }).slice(0, 5);
  return JSON.stringify({ mentors: list });
}

function rpcMentorRequest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const mentor = targetFrom(JSON.stringify({ target: parseJson(payload).mentor }), me);
  if (mentorState(nk, me).mentor) {
    throw socError("You already have a mentor.", 7);
  }
  if (!mentorPairOk(nk, mentor, me, mentorPool(nk)) || !mentorEligible(nk, mentor)) {
    throw socError("This mentor isn't available.", 7);   // one answer for every reason
  }
  socUpdate(nk, [{ userId: mentor, key: "mentorship", edit: function (v) {
    v.requests = (socIsArray(v.requests) ? v.requests : []).filter(function (x: string) { return x !== me; }).concat([me]).slice(-20);
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcMentorAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const mentee = socUserIdFrom(parseJson(payload), "mentee");
  const st = mentorState(nk, me);
  if (st.requests.indexOf(mentee) < 0 || !mentorEligible(nk, me) || !mentorPairOk(nk, me, mentee, mentorPool(nk))) {
    throw socError("This request isn't open.", 5);
  }
  if (st.mentees.length >= MENTOR_MAX_MENTEES) {
    throw socError("You already guide as many mentees as allowed.", 8);   // AC6
  }
  const now = socNow();
  let taken = false;
  socUpdate(nk, [{ userId: mentee, key: "mentorship", edit: function (v) {
    taken = !!v.mentor;
    if (!taken) { v.mentor = me; v.since = now; v.startMatches = Number(socRead(nk, mentee, "progress").matches || 0); v.rewarded = []; }
  } }]);
  if (taken) {
    throw socError("This request isn't open.", 5);
  }
  socUpdate(nk, [{ userId: me, key: "mentorship", edit: function (v) {
    v.requests = (socIsArray(v.requests) ? v.requests : []).filter(function (x: string) { return x !== mentee; });
    v.mentees = (socIsArray(v.mentees) ? v.mentees : []).concat([mentee]);
  } }]);
  if (!socAreConnected(nk, me, mentee)) {
    socConnect(nk, me, mentee, { kind: "mentor" }, now);   // so they can chat and party, under every safety rule
    socUpdate(nk, [{ userId: mentee, key: "mentorship", edit: function (v) { v.connected = true; } }]);
  }
  return JSON.stringify({ ok: true });
}

function mentorEnd(nk: nkruntime.Nakama, mentor: string, mentee: string): void {
  let connected = false;
  socUpdate(nk, [{ userId: mentee, key: "mentorship", edit: function (v) {
    connected = v.connected === true && v.mentor === mentor;
    if (v.mentor === mentor) { v.mentor = ""; v.connected = false; }
  } }]);
  socUpdate(nk, [{ userId: mentor, key: "mentorship", edit: function (v) {
    v.mentees = (socIsArray(v.mentees) ? v.mentees : []).filter(function (x: string) { return x !== mentee; });
  } }]);
  if (connected) {
    socUnlink(nk, mentor, mentee);                 // the connection made for the mentorship goes with it
  }
}

function rpcMentorshipEnd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const other = socUserIdFrom(parseJson(payload), "with");
  const mine = mentorState(nk, me);
  if (mine.mentor === other) {
    mentorEnd(nk, other, me);
  } else if (mine.mentees.indexOf(other) >= 0) {
    mentorEnd(nk, me, other);
  } else {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ ok: true });
}

function rpcMentorshipReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const mentor = String(mentorState(nk, me).mentor || "");
  if (mentor === "") {
    throw socError("Bad request.", 3);
  }
  mentorEnd(nk, mentor, me);
  const id = nk.uuidv4();
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
    id: id, reporter: me, target: mentor, category: "harassment", priority: "normal", matchId: "", note: String(req.note || "").substring(0, 500),
    source: "mentorship", createdAt: socNow(), status: "open" } }]);
  mentorEditPool(nk, function (v) { if (v.mentors[mentor]) { v.mentors[mentor].suspended = true; } });   // no new mentees until reviewed
  if (req.block === true) {
    rpcBlockPlayer({ userId: me, env: {} } as any, logger, nk, JSON.stringify({ target: mentor }));
  }
  return JSON.stringify({ ok: true, report_id: id });
}

function rpcMentorReview(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const mentor = socUserIdFrom(req, "mentor");
  mentorEditPool(nk, function (v) {
    if (req.remove === true) { delete v.mentors[mentor]; } else if (v.mentors[mentor]) { v.mentors[mentor].suspended = false; }
  });
  if (req.remove === true) {
    mentorState(nk, mentor).mentees.forEach(function (m: string) { mentorEnd(nk, mentor, m); });
    socUpdate(nk, [{ userId: mentor, key: "mentorship", edit: function (v) { v.banned = true; } }]);
  }
  socAudit(nk, admin, "mentor_review", { target: mentor, remove: req.remove === true });
  return JSON.stringify({ ok: true });
}

// AC4: rewards come only from the mentee's milestones (matches played since the start), capped per week, never for
// a mentee on the same phone (an alt).
function mentorRewardMilestones(nk: nkruntime.Nakama, mentor: string): void {
  const now = socNow();
  mentorState(nk, mentor).mentees.forEach(function (mentee: string) {
    if (socSameDevice(nk, mentor, mentee)) { return; }
    const played = Number(socRead(nk, mentee, "progress").matches || 0) - Number(mentorState(nk, mentee).startMatches || 0);
    let fresh: number[] = [];
    socUpdate(nk, [{ userId: mentee, key: "mentorship", edit: function (v) {
      fresh = MENTOR_MILESTONES.filter(function (m) { return played >= m && (v.rewarded || []).indexOf(m) < 0; });
      v.rewarded = (v.rewarded || []).concat(fresh);
    } }]);
    if (fresh.length === 0) { return; }
    socUpdate(nk, [{ userId: mentor, key: "mentor_rewards", edit: function (v) {
      v.week = (socIsArray(v.week) ? v.week : []).filter(function (t: number) { return now - t < 7 * SOC_DAY_MS; });
      fresh.forEach(function () {
        if (v.week.length >= MENTOR_WEEKLY_REWARDS) { return; }
        v.week.push(now);
        v.points = Number(v.points || 0) + 10;
        v.count = Number(v.count || 0) + 1;
        if (MENTOR_TITLES[v.count]) { v.titles = (socIsArray(v.titles) ? v.titles : []).concat([MENTOR_TITLES[v.count]]); }   // cosmetic only
      });
    } }]);
  });
}

function rpcMentorStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  mentorRewardMilestones(nk, me);
  const st = mentorState(nk, me);
  const r = socRead(nk, me, "mentor_rewards");
  return JSON.stringify({ mentor: st.mentor ? String(socRead(nk, st.mentor, "profile").username || "") : "",
    mentees: st.mentees.map(function (m: string) { return String(socRead(nk, m, "profile").username || ""); }), requests: st.requests.length,
    rewards: { points: Number(r.points || 0), titles: socIsArray(r.titles) ? r.titles : [] } });
}

// AC5: true while two players are mentor and mentee (the contact shield stays on).
function socMentorPair(nk: nkruntime.Nakama, a: string, b: string): boolean {
  return String(socRead(nk, a, "mentorship").mentor || "") === b || String(socRead(nk, b, "mentorship").mentor || "") === a;
}

// Account deletion: mentorships end and the player leaves the pool.
function socMentorsForget(nk: nkruntime.Nakama, me: string): void {
  const st = mentorState(nk, me);
  if (st.mentor) { mentorEnd(nk, st.mentor, me); }
  st.mentees.forEach(function (m: string) { mentorEnd(nk, me, m); });
  mentorEditPool(nk, function (v) { delete v.mentors[me]; delete v.mentees[me]; });
}
