// Tonight's plan and the role call (DR-015, Stage A cut: no lives, no push; roles are match roles). Decision D-1048.
//
//   crew_plan_get                          → {plan | null, suggestion | null, my_role, targets, roles}
//   crew_plan_pin {target, start_at, slots: [{role, note?}], note?, backup?}   leader / officer → {plan}
//   crew_plan_suggest {same as pin}        any member → {suggestion}   an officer approves it (AC1)
//   crew_plan_approve                      leader / officer → {plan}   the suggestion becomes the plan
//   crew_plan_answer {answer: "in" | "cant" | "out", slot_id?} → {plan}   ≤ 2 taps from the hideout phone (AC4)
//   crew_plan_cancel                       leader / officer → {ok}    until 5 minutes before the start (AC8)
//   crew_plan_finish {outcome: "success" | "failed", summary?}   leader / officer → {plan}   the post-plan card (AC7)
//
// Rules: a plan has a target, a start time and 1–8 role slots; notes ≤ 80 characters through text safety (AC2).
// Any member can take any slot (no hard lock, AC3); one slot per member. Pinned or changed plans tell each member once
// per real day with an in-app notification (`crew_plan`; push comes with B-37 and its consent and quiet hours, AC5).
// Changes stop 5 minutes before the start (AC8). Two officers: a later pin while one is up needs the leader (edge case).
// Crew-only: everything here is visible only to the crew's members (AC7). Blocked players are never in one crew (DR-014).
//
// Storage: crews/<system>/plan_<crewId> {plan, suggestion, history: [last 10 finished plans]}

const PLAN_TARGETS = ["clue_hunt", "last_call", "job"];   // Stage A: the online modes a party can start; "job" = Glass Towers (D-1052)
const PLAN_ROLES = ["scout", "carrier", "cover", "medic", "driver", "shooter"];
const PLAN_MAX_SLOTS = 8;
const PLAN_NOTE_LEN = 80;
const PLAN_LOCK_MS = 5 * 60 * 1000;
const PLAN_HISTORY = 10;
const PLAN_STALE_MS = 6 * 60 * 60 * 1000;   // a pinned plan nobody closed lapses 6 hours after its start

// The current plan, or null when there is none or it lapsed (never closed within 6 hours of its start).
function crewPlanLive(p: any, now: number): { [key: string]: any } | null {
  if (!p || (p.status === "pinned" && now > Number(p.start_at) + PLAN_STALE_MS)) {
    return null;
  }
  return p;
}

function crewPlanKey(crewId: string): string {
  return "plan_" + crewId;
}

// My crew, or the crew I'm on a live trial with (DR-014 AC5: a trial member reads the plan and can take a role for
// the trial job, but never pins, suggests, approves, cancels or closes plans — those check the crew role first).
function crewPlanMine(nk: nkruntime.Nakama, me: string): { [key: string]: any } {
  const c = socChatCrew(nk, me);
  if (!c) {
    throw socError("You're not in a crew.", 7);
  }
  return c;
}

function crewPlanRead(nk: nkruntime.Nakama, crewId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: CREWS, key: crewPlanKey(crewId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

function crewPlanEdit(nk: nkruntime.Nakama, crewId: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: CREWS, userId: SYSTEM_USER, key: crewPlanKey(crewId), edit: edit }]);
}

function crewPlanNote(logger: nkruntime.Logger | null, raw: any): string {
  const text = String(raw || "").replace(/^\s+|\s+$/g, "");
  if (text.length > PLAN_NOTE_LEN) {
    throw socError("Notes can be up to " + PLAN_NOTE_LEN + " characters.", 3);
  }
  if (text === "") {
    return "";
  }
  const check = safetyCheck(text, { shieldContacts: true, filter: "standard" });
  if (check.review.length > 0) {
    throw socError("That note can't be used. Try other words.", 3);
  }
  return check.text;
}

// Checks a pin/suggest payload and builds the plan object.
function crewPlanBuild(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string, req: { [key: string]: any }, now: number): { [key: string]: any } {
  const target = String(req.target || "");
  if (PLAN_TARGETS.indexOf(target) < 0) {
    throw socError("Pick a target.", 3);
  }
  const startAt = Number(req.start_at || 0);
  if (!isFinite(startAt) || startAt < now + PLAN_LOCK_MS || startAt > now + 2 * SOC_DAY_MS) {
    throw socError("Pick a start time at least 5 minutes from now and within two days.", 3);
  }
  const raw: any[] = socIsArray(req.slots) ? req.slots : [];
  if (raw.length < 1 || raw.length > PLAN_MAX_SLOTS) {
    throw socError("A plan needs 1 to " + PLAN_MAX_SLOTS + " roles.", 3);
  }
  const slots = raw.map(function (s: any, i: number) {
    const role = String(s && s.role || "");
    if (PLAN_ROLES.indexOf(role) < 0) {
      throw socError("Unknown role.", 3);
    }
    return { id: "s" + (i + 1), role: role, note: crewPlanNote(logger, s.note), user: null };
  });
  return { id: nk.uuidv4(), by: me, target: target, start_at: startAt, slots: slots, cant: [],
    note: crewPlanNote(logger, req.note), backup: crewPlanNote(logger, req.backup), at: now, status: "pinned", rev: 1 };
}

// What a member sees: names for slot holders; never anyone they blocked (they can't share a crew anyway, AC9).
function crewPlanView(nk: nkruntime.Nakama, me: string, p: { [key: string]: any } | null): { [key: string]: any } | null {
  if (!p) {
    return null;
  }
  const ids: string[] = [String(p.by)];
  for (const s of p.slots || []) {
    if (s.user) { ids.push(String(s.user)); }
  }
  const profiles = socProfiles(nk, ids);
  const mine = (p.slots || []).filter(function (s: any) { return s.user === me; })[0];
  return {
    id: p.id, target: p.target, start_at: p.start_at, note: p.note || "", backup: p.backup || "", status: p.status,
    by: socPerson(String(p.by), profiles[String(p.by)]), rev: p.rev || 1,
    slots: (p.slots || []).map(function (s: any) {
      return { id: s.id, role: s.role, note: s.note || "", user: s.user ? socPerson(String(s.user), profiles[String(s.user)]) : null,
        mine: s.user === me };
    }),
    cant_count: (p.cant || []).length, i_cant: (p.cant || []).indexOf(me) >= 0, my_slot: mine ? mine.id : "",
    filled: (p.slots || []).filter(function (s: any) { return !!s.user; }).length,
    locked: socNow() > Number(p.start_at) - PLAN_LOCK_MS, result: p.result || null,
  };
}

// One in-app notice per member per real day (AC5 / AC8: informed once). Never to the person who pinned it.
function crewPlanTell(nk: nkruntime.Nakama, c: { [key: string]: any }, from: string, kind: string): void {
  const day = Math.floor(socNow() / SOC_DAY_MS);
  for (const m of c.members || []) {
    const u = String(m.id);
    if (u === from) {
      continue;
    }
    try {
      let send = false;
      socUpdate(nk, [{ userId: u, key: "crew_plan_seen", edit: function (v) {
        send = Number(v.day || -1) !== day;
        v.day = day;
      } }]);
      if (send) {
        socNotify(nk, u, "crew_plan", "", { crew_id: c.id, kind: kind });
      }
    } catch (e) {
      // a notice never breaks the plan
    }
  }
}

function crewPlanOfficer(c: { [key: string]: any }, me: string): boolean {
  const r = socCrewRole(c, me);
  return r === "leader" || r === "officer";
}

function rpcCrewPlanGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const c = crewPlanMine(nk, me);
  const v = crewPlanRead(nk, String(c.id));
  const sugg = v.suggestion && crewPlanOfficer(c, me) ? crewPlanView(nk, me, v.suggestion) : null;
  return JSON.stringify({ plan: crewPlanView(nk, me, crewPlanLive(v.plan, socNow())), suggestion: sugg, my_role: socCrewRole(c, me) || "trial",
    targets: PLAN_TARGETS, roles: PLAN_ROLES, history: (v.history || []).slice(-3).map(function (p: any) { return crewPlanView(nk, me, p); }) });
}

function rpcCrewPlanPin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "crew_plan", 20, 60 * 60 * 1000, "Too many plan changes. Try again later.");
  const c = crewPlanMine(nk, me);
  if (!crewPlanOfficer(c, me)) {
    throw socError("Only the leader and officers pin plans. You can suggest one.", 7);
  }
  const now = socNow();
  const plan = crewPlanBuild(nk, logger, me, parseJson(payload), now);
  crewPlanEdit(nk, String(c.id), function (v) {
    const cur = crewPlanLive(v.plan, now);
    if (cur && cur.status === "pinned") {
      if (now > Number(cur.start_at) - PLAN_LOCK_MS) {
        throw socError("Tonight's plan is locked: it starts in less than 5 minutes.", 9);
      }
      if (cur.by !== me && socCrewRole(c, me) !== "leader") {
        throw socError("Another officer's plan is up. The leader can replace it.", 9);
      }
      plan.rev = Number(cur.rev || 1) + 1;
    }
    v.plan = plan;
  });
  crewPlanTell(nk, c, me, "pinned");
  return JSON.stringify({ plan: crewPlanView(nk, me, plan) });
}

function rpcCrewPlanSuggest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "crew_plan", 20, 60 * 60 * 1000, "Too many plan changes. Try again later.");
  const c = crewPlanMine(nk, me);
  if (socCrewRole(c, me) === "") {
    throw socError("Trial members can't suggest plans yet.", 7);
  }
  const s = crewPlanBuild(nk, logger, me, parseJson(payload), socNow());
  crewPlanEdit(nk, String(c.id), function (v) { v.suggestion = s; });
  return JSON.stringify({ suggestion: crewPlanView(nk, me, s) });
}

function rpcCrewPlanApprove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const c = crewPlanMine(nk, me);
  if (!crewPlanOfficer(c, me)) {
    throw socError("Only the leader and officers approve plans.", 7);
  }
  const now = socNow();
  let out: any = null;
  crewPlanEdit(nk, String(c.id), function (v) {
    const s = v.suggestion;
    if (!s) {
      throw socError("There's no suggestion to approve.", 5);
    }
    if (Number(s.start_at) < now + PLAN_LOCK_MS) {
      v.suggestion = null;
      throw socError("That suggestion's start time has passed.", 9);
    }
    const cur = crewPlanLive(v.plan, now);
    if (cur && cur.status === "pinned" && now > Number(cur.start_at) - PLAN_LOCK_MS) {
      throw socError("Tonight's plan is locked: it starts in less than 5 minutes.", 9);
    }
    s.rev = cur ? Number(cur.rev || 1) + 1 : 1;
    s.approved_by = me;
    v.plan = s;
    v.suggestion = null;
    out = s;
  });
  crewPlanTell(nk, c, me, "pinned");
  return JSON.stringify({ plan: crewPlanView(nk, me, out) });
}

function rpcCrewPlanAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRateLimit(nk, me, "crew_plan_answer", 30, 60 * 1000, "Slow down a little.");
  const c = crewPlanMine(nk, me);
  const req = parseJson(payload);
  const answer = String(req.answer || "");
  if (["in", "cant", "out"].indexOf(answer) < 0) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let out: any = null;
  crewPlanEdit(nk, String(c.id), function (v) {
    const p = crewPlanLive(v.plan, now);
    if (!p || p.status !== "pinned") {
      throw socError("There's no plan for tonight.", 5);
    }
    for (const s of p.slots) {                   // one slot per member: leave any slot first
      if (s.user === me) { s.user = null; }
    }
    p.cant = (p.cant || []).filter(function (u: string) { return u !== me; });
    if (answer === "in") {
      const slot = p.slots.filter(function (s: any) { return s.id === String(req.slot_id || ""); })[0];
      if (!slot) {
        throw socError("Pick a role.", 3);
      }
      if (slot.user) {
        throw socError("Someone just took that role.", 9);
      }
      slot.user = me;
    } else if (answer === "cant") {
      p.cant.push(me);
    }
    out = p;
  });
  return JSON.stringify({ plan: crewPlanView(nk, me, out) });
}

function rpcCrewPlanCancel(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const c = crewPlanMine(nk, me);
  if (!crewPlanOfficer(c, me)) {
    throw socError("Only the leader and officers cancel plans.", 7);
  }
  const now = socNow();
  crewPlanEdit(nk, String(c.id), function (v) {
    const cur = crewPlanLive(v.plan, now);
    if (!cur || cur.status !== "pinned") {
      throw socError("There's no plan for tonight.", 5);
    }
    if (now > Number(cur.start_at) - PLAN_LOCK_MS) {
      throw socError("Tonight's plan is locked: it starts in less than 5 minutes.", 9);
    }
    v.plan = null;
  });
  crewPlanTell(nk, c, me, "cancelled");
  return JSON.stringify({ ok: true });
}

function rpcCrewPlanFinish(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const c = crewPlanMine(nk, me);
  if (!crewPlanOfficer(c, me)) {
    throw socError("Only the leader and officers close a plan.", 7);
  }
  const req = parseJson(payload);
  const outcome = String(req.outcome || "");
  if (["success", "failed"].indexOf(outcome) < 0) {
    throw socError("Bad request.", 3);
  }
  const summary = crewPlanNote(logger, req.summary);
  const now = socNow();
  let out: any = null;
  crewPlanEdit(nk, String(c.id), function (v) {
    const p = crewPlanLive(v.plan, now);
    if (!p || p.status !== "pinned") {
      throw socError("There's no plan for tonight.", 5);
    }
    if (now < Number(p.start_at)) {
      throw socError("The plan hasn't started yet.", 9);
    }
    p.status = "done";
    p.result = { outcome: outcome, summary: summary, at: now,
      roles: p.slots.filter(function (s: any) { return !!s.user; }).map(function (s: any) { return { role: s.role, user: s.user }; }) };
    v.history = (socIsArray(v.history) ? v.history : []).concat([p]).slice(-PLAN_HISTORY);
    v.plan = p;
    out = p;
  });
  // DR-014 AC6: a trial member who held a role has now done the trial job; both sides can decide.
  for (const s of out.slots) {
    if (s.user && socCrewRole(c, String(s.user)) === "") {
      try { socCrewTrialJob(nk, String(c.id), String(s.user)); } catch (e) { /* the plan is closed either way */ }
    }
  }
  return JSON.stringify({ plan: crewPlanView(nk, me, out) });
}
