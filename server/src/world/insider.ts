// Handlers, information items, traces and marked plans (DR-065, Agent B acting as Lead, D-1121). The engine behind the
// Insider (DR-064). Everything is per World; crews are the social crews.
//   insider_prefs {offers: bool}            → {offers}   AC8 (DR-064): offers can be switched off entirely
//   insider_offer {world_id}                → {offer | null, reason?, status}   at most one offer a week (AC1)
//   insider_answer {world_id, offer_id, answer: "accept" | "refuse" | "tell_crew"} → {status}
//                                             tell_crew: a double agent with the crew's blessing (a crew event)
//   insider_quit {world_id}                 → {status}
//   insider_tasks {world_id}                → {tasks: [{id, kind, text}], leaks_left_week, status}
//                                             tasks come from real crew activity (the live plan, an open war, a job)
//   plan_variant_get {world_id}             → {plan | null, meet: {place, minutes_before}}   the crew's live plan as
//                                             this member sees it; a marked plan's meeting point differs per member
//                                             (AC4) and nothing shows which; low-trust members see less (no notes)
//   info_copy {world_id, kind: "plan" | "war_target"} → {traced, paid, leaks_left_week}   the Insider's copy: needs the
//                                             plan board opened in the last 10 minutes, 3 leaks a week (AC3); a trace
//                                             (15–40 %, lower with Insider rank) names the Insider in the crew's log
//   insider_report {world_id, user_id, task: "plant_tracker" | "open_door", match_id}   SERVERS ONLY: a task done
//                                             inside a job match, validated by the game server (DR-064 AC2)
//   insider_mark_plan {world_id}            leaders/officers → {marked}   marked plans for the live plan (3 a week)
//   insider_canary {world_id, suspect}      leaders/officers → {ok}   one suspect sees a fake plan (2 a week, AC5)
//   insider_board {world_id}                leaders/officers → {leaks, views, trust}   counter-intelligence: who
//                                             opened the plan board and when, each leak with what it reveals
//   trust_score {world_id}                  → {trust}   my own trust in my crew (0–100)
//   insider_audit {world_id}                admins → {items}   every Insider action (AC6)
// Walls (AC5): information kinds are only plans, war targets and in-match job tasks. Anything touching dating, Slow
// Reveal, partners, matches or private chats is rejected by `insiderWall` on every path, and no task ever asks for
// real-world information (D-88). A crew of one has no Insider tasks and no marked plans.

const INSIDER_HANDLERS: { [id: string]: { name: string; faction: string; ask: string; pay: number } } = {
  rao: { name: "Inspector Rao", faction: "police", ask: "Tell me where your crew meets before the next job.", pay: 600 },
  tanners: { name: "Vik of the Tanners", faction: "rival", ask: "Copy your crew's plan for me. Quietly.", pay: 800 },
  seth: { name: "Mr. Seth", faction: "syndicate", ask: "Your crew's war target, before they move.", pay: 1000 },
};
const INSIDER_KINDS = ["plan", "war_target", "plant_tracker", "open_door"];
const INSIDER_WALLED = ["date", "dating", "reveal", "slow_reveal", "partner", "partners", "match", "matches", "private_chat",
  "dm", "chat", "phone_number", "social_media", "real_name", "photo"];
const INSIDER_LEAKS_WEEK = 3;
const INSIDER_TRACE_MAX = 40;                  // % for a new Insider
const INSIDER_TRACE_MIN = 15;
const INSIDER_TRACE_STEP = 8;                  // % less per Insider rank (a rank per 3 leaks, max 3)
const INSIDER_VIEW_MS = 10 * 60 * 1000;        // the copy happens at the planning table
const INSIDER_MARKS_WEEK = 3;
const INSIDER_CANARIES_WEEK = 2;
const INSIDER_LOW_TRUST = 35;
const INSIDER_WEEK_MS = 7 * SOC_DAY_MS;
const INSIDER_PLACES = ["the dockside crane", "the old mill gate", "the night bus depot", "the fish market loading bay",
  "the flyover pillar 9", "the shuttered cinema"];
const INSIDER_MINUTES = [10, 15, 20, 25, 30];   // 6 places × 5 times = 30 versions, one per member (CREW_MAX)

// AC5: the wall. Throws for anything that isn't a spy-game kind, and for anything touching dating or private data.
function insiderWall(kind: string): void {
  const k = String(kind || "").toLowerCase();
  if (INSIDER_WALLED.some(function (w) { return k.indexOf(w) >= 0; })) {
    throw socError("Dating, partners and private chats are never part of the spy game.", 7);
  }
  if (INSIDER_KINDS.indexOf(k) < 0) {
    throw socError("Bad request.", 3);
  }
}

function insiderWeek(now: number): number {
  return Math.floor(now / INSIDER_WEEK_MS);
}

function insiderHash(s: string): number {
  let h = 17;
  for (let i = 0; i < s.length; i++) {
    h = (h * 31 + s.charCodeAt(i)) % 1000003;
  }
  return h;
}

// 0–99 from a fresh id (a chance roll the player can't influence or replay).
function insiderRoll(nk: nkruntime.Nakama): number {
  const id = nk.uuidv4().replace(/-/g, "");
  return parseInt(id.slice(-8), 16) % 100;
}

function insiderCrewKey(worldId: string, crewId: string): string {
  return worldId + "_insider_" + crewId;
}

function insiderCrewRead(nk: nkruntime.Nakama, worldId: string, crewId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: insiderCrewKey(worldId, crewId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

function insiderCrewEdit(nk: nkruntime.Nakama, worldId: string, crewId: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: insiderCrewKey(worldId, crewId), edit: function (v) {
    v.views = socIsArray(v.views) ? v.views : [];
    v.leaks = socIsArray(v.leaks) ? v.leaks : [];
    v.marks = socIsArray(v.marks) ? v.marks : [];          // [{plan_id, at}]
    v.canaries = socIsArray(v.canaries) ? v.canaries : []; // [{plan_id, suspect, at}]
    edit(v);
  } }]);
}

// AC6: every Insider action, for moderators.
function insiderAudit(nk: nkruntime.Nakama, worldId: string, entry: { [key: string]: any }): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_insider_audit", edit: function (v) {
    v.items = (socIsArray(v.items) ? v.items : []).concat([entry]).slice(-500);
  } }]);
  try {
    wldAppend(nk, worldId, [{ type: "insider_action", at: Number(entry.at), by: "insider", visibility: "staff", actors: [String(entry.user)], data: entry }]);
  } catch (e) {
    // the audit row above is the record
  }
}

function insiderCtx(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { me: string; worldId: string; w: any; req: any; crew: any } {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  return { me: me, worldId: worldId, w: w, req: req, crew: socMyCrew(nk, me) };
}

function insiderOfficer(c: any, me: string): boolean {
  const r = c ? socCrewRole(c, me) : "";
  return r === "leader" || r === "officer";
}

function insiderStatus(v: { [key: string]: any }): string {
  const s = v.insider;
  if (!s || !s.handler) { return "none"; }
  return s.double ? "double" : "insider";
}

function insiderRank(v: { [key: string]: any }): number {
  return Math.min(3, Math.floor(Number((v.insider || {}).total || 0) / 3));
}

function insiderLeaksThisWeek(v: { [key: string]: any }, now: number): number {
  const list: any[] = socIsArray((v.insider || {}).leaks) ? v.insider.leaks : [];
  return list.filter(function (x: any) { return now - Number(x.at) < INSIDER_WEEK_MS; }).length;
}

function rpcInsiderPrefs(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  let offers = true;
  socUpdate(nk, [{ userId: me, key: "insider_prefs", edit: function (v) {
    if (typeof req.offers === "boolean") { v.off = !req.offers; }
    offers = v.off !== true;
  } }]);
  return JSON.stringify({ offers: offers });
}

function rpcInsiderOffer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const now = socNow();
  if (socRead(nk, s.me, "insider_prefs").off === true) {
    return JSON.stringify({ offer: null, reason: "off", status: "none" });
  }
  if (!s.crew || (s.crew.members || []).length < 2) {
    return JSON.stringify({ offer: null, reason: "no_crew", status: "none" });   // edge case: a crew of one
  }
  let out: any = null;
  let status = "none";
  socCharEdit(nk, s.me, s.worldId, function (v) {
    status = insiderStatus(v);
    out = null;
    if (status !== "none") { return; }
    const week = insiderWeek(now);
    let o = v.insider_offer;
    if (!o || Number(o.week) !== week) {          // AC1: one offer a week, made the first time the phone asks
      const ids = Object.keys(INSIDER_HANDLERS);
      const handler = ids[insiderHash(s.me + ":" + week) % ids.length];
      o = { id: nk.uuidv4(), handler: handler, week: week, at: now, expires: (week + 1) * INSIDER_WEEK_MS, answer: "" };
      v.insider_offer = o;
    }
    if (o.answer === "") {
      const h = INSIDER_HANDLERS[o.handler];
      out = { id: o.id, handler: h.name, faction: h.faction, ask: h.ask, pay: h.pay,
        risk: "Every copy can leave a trace (" + INSIDER_TRACE_MIN + "–" + INSIDER_TRACE_MAX + " %). Your crew can set traps and vote you out.",
        expires_s: Math.max(0, Math.ceil((Number(o.expires) - now) / 1000)) };
    }
  });
  return JSON.stringify({ offer: out, reason: out ? "" : (status !== "none" ? "already" : "answered"), status: status });
}

function rpcInsiderAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const now = socNow();
  const answer = String(s.req.answer || "");
  if (["accept", "refuse", "tell_crew"].indexOf(answer) < 0) {
    throw socError("Bad request.", 3);
  }
  if (!s.crew || (s.crew.members || []).length < 2) {
    throw socError("You need a crew for that.", 9);
  }
  let problem: any = null;
  let status = "none";
  let handler = "";
  socCharEdit(nk, s.me, s.worldId, function (v) {
    problem = null;
    const o = v.insider_offer;
    if (!o || String(o.id) !== String(s.req.offer_id) || o.answer !== "" || now > Number(o.expires)) {
      problem = socError("That offer isn't open.", 9);
      return;
    }
    o.answer = answer;
    handler = String(o.handler);
    if (answer !== "refuse") {
      v.insider = { handler: handler, since: now, double: answer === "tell_crew", crew: String(s.crew.id), leaks: [], total: 0, done: [] };
    }
    status = insiderStatus(v);
  });
  if (problem) { throw problem; }
  insiderAudit(nk, s.worldId, { at: now, user: s.me, action: "answer", answer: answer, handler: handler, crew: String(s.crew.id) });
  if (answer === "tell_crew") {
    wldAppend(nk, s.worldId, [{ type: "insider_reported", at: now, by: "insider", visibility: "crew", actors: [String(s.crew.id), s.me],
      data: { user: s.me, handler: INSIDER_HANDLERS[handler].name } }]);
  }
  return JSON.stringify({ status: status });
}

function rpcInsiderQuit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  socCharEdit(nk, s.me, s.worldId, function (v) {
    if (v.insider) { v.insider = { total: Number(v.insider.total || 0) }; }
  });
  insiderAudit(nk, s.worldId, { at: socNow(), user: s.me, action: "quit" });
  return JSON.stringify({ status: "none" });
}

// The crew's open war (for the war-target task), or null.
function insiderWarOf(nk: nkruntime.Nakama, worldId: string, crewId: string): { [key: string]: any } | null {
  const idx = warIndex(nk, worldId);
  for (const id of idx.open || []) {
    const war = warRead(nk, worldId, String(id));
    if (war && (war.attacker === crewId || war.defender === crewId)) { return war; }
  }
  return null;
}

function insiderLivePlan(nk: nkruntime.Nakama, crewId: string): { [key: string]: any } | null {
  return crewPlanLive(crewPlanRead(nk, crewId).plan, socNow());
}

function rpcInsiderTasks(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const now = socNow();
  const v = wldChar(nk, s.me, s.worldId) || {};
  const status = insiderStatus(v);
  const tasks: any[] = [];
  if (status !== "none" && s.crew && (s.crew.members || []).length >= 2 && String(v.insider.crew) === String(s.crew.id)) {
    const done: string[] = socIsArray(v.insider.done) ? v.insider.done : [];
    const plan = insiderLivePlan(nk, String(s.crew.id));
    if (plan && done.indexOf("plan:" + plan.id) < 0) {
      tasks.push({ id: "plan:" + plan.id, kind: "plan", text: "Open the planning table and copy tonight's plan (hold COPY for 3 seconds)." });
      if (plan.target === "job") {
        tasks.push({ id: "tracker:" + plan.id, kind: "plant_tracker", text: "During the job, plant a tracker on the loot." });
        tasks.push({ id: "door:" + plan.id, kind: "open_door", text: "During the job, open the side door when the handler says." });
      }
    }
    const war = insiderWarOf(nk, s.worldId, String(s.crew.id));
    if (war && done.indexOf("war:" + war.id) < 0) {
      tasks.push({ id: "war:" + war.id, kind: "war_target", text: "Send your crew's war target through the notes app." });
    }
    tasks.forEach(function (t) { insiderWall(t.kind); });     // AC5: every task passes the wall
  }
  return JSON.stringify({ status: status, tasks: tasks, leaks_left_week: Math.max(0, INSIDER_LEAKS_WEEK - insiderLeaksThisWeek(v, now)),
    handler: status !== "none" ? INSIDER_HANDLERS[v.insider.handler].name : "" });
}

// The meeting point this member sees for this plan (AC4: unique per member, nothing marks it as a version).
function insiderMeet(planId: string, members: string[], user: string, canary: boolean): { place: string; minutes_before: number } {
  if (canary) {
    return { place: "the tram sheds", minutes_before: 45 };   // a canary's own version, never one a member could see
  }
  const sorted = members.slice().sort();
  const i = (sorted.indexOf(user) + insiderHash(planId)) % (INSIDER_PLACES.length * INSIDER_MINUTES.length);
  return { place: INSIDER_PLACES[i % INSIDER_PLACES.length], minutes_before: INSIDER_MINUTES[Math.floor(i / INSIDER_PLACES.length)] };
}

function insiderPlanMarked(rec: { [key: string]: any }, planId: string): boolean {
  return (rec.marks || []).some(function (m: any) { return m.plan_id === planId; });
}

function insiderCanaryFor(rec: { [key: string]: any }, planId: string, user: string): boolean {
  return (rec.canaries || []).some(function (c: any) { return c.plan_id === planId && c.suspect === user; });
}

// Trust in my crew (DR-065 step 5): time in the crew and plans done together; 0–100.
function insiderTrust(nk: nkruntime.Nakama, worldId: string, c: any, user: string, now: number): number {
  const m = (c.members || []).filter(function (x: any) { return x.id === user; })[0];
  if (!m) { return 0; }
  const days = Math.floor((now - Number(m.at || now)) / SOC_DAY_MS);
  const plans = (crewPlanRead(nk, String(c.id)).history || []).filter(function (p: any) {
    return p.status === "done" || p.result ? (p.slots || []).some(function (s: any) { return s.user === user; }) : false;
  }).length;
  const penalty = accuseTrustCost(accuseRead(nk, worldId, String(c.id)), now);   // DR-066: false accusations cost the crew
  return Math.max(0, Math.min(100, 20 + Math.min(40, days * 2) + Math.min(40, plans * 5) - penalty));
}

function rpcPlanVariantGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const now = socNow();
  if (!s.crew) {
    throw socError("You're not in a crew.", 7);
  }
  const crewId = String(s.crew.id);
  const plan = insiderLivePlan(nk, crewId);
  if (!plan) {
    return JSON.stringify({ plan: null, meet: null });
  }
  const members = (s.crew.members || []).map(function (m: any) { return String(m.id); });
  const rec = insiderCrewRead(nk, s.worldId, crewId);
  const canary = insiderCanaryFor(rec, String(plan.id), s.me);
  const view: any = crewPlanView(nk, s.me, plan);
  view.limited = false;
  if (canary) {                                   // the fake plan: another target, the same look
    view.target = PLAN_TARGETS[(PLAN_TARGETS.indexOf(String(plan.target)) + 1) % PLAN_TARGETS.length];
  }
  if (insiderTrust(nk, s.worldId, s.crew, s.me, now) < INSIDER_LOW_TRUST && !insiderOfficer(s.crew, s.me)) {
    view.backup = "";                             // low trust: the backup plan and the notes stay with trusted members
    view.note = "";
    view.slots = (view.slots || []).map(function (x: any) { x.note = ""; return x; });
    view.limited = true;
  }
  insiderCrewEdit(nk, s.worldId, crewId, function (v) {   // the access log (who opened the plan board and when)
    v.views = v.views.concat([{ user: s.me, plan_id: plan.id, at: now }]).slice(-60);
  });
  return JSON.stringify({ plan: view, meet: members.length >= 2 ? insiderMeet(String(plan.id), members, s.me, canary) : null });
}

// A leak: an information item for the handler, a possible trace for the crew, pay for the Insider.
function insiderLeak(nk: nkruntime.Nakama, worldId: string, w: any, user: string, crew: any, kind: string, sourceId: string,
  detail: { [key: string]: any }, now: number): { traced: boolean; paid: number; left: number } {
  insiderWall(kind);
  let problem: any = null;
  let traced = false;
  let paid = 0;
  let left = 0;
  let handler = "";
  let double = false;
  const roll = insiderRoll(nk);
  socCharEdit(nk, user, worldId, function (v) {
    problem = null;
    const ins = v.insider;
    if (!ins || !ins.handler || String(ins.crew) !== String(crew.id)) {
      problem = socError("You're not working for anyone.", 9);
      return;
    }
    const done: string[] = socIsArray(ins.done) ? ins.done : [];
    if (done.indexOf(sourceId) >= 0) {
      problem = socError("You've already passed that on.", 9);
      return;
    }
    if (insiderLeaksThisWeek(v, now) >= INSIDER_LEAKS_WEEK) {
      problem = socError("Your handler has enough for this week.", 8);   // AC3
      return;
    }
    const chance = Math.max(INSIDER_TRACE_MIN, INSIDER_TRACE_MAX - INSIDER_TRACE_STEP * insiderRank(v));
    traced = roll < chance;
    handler = String(ins.handler);
    double = ins.double === true;
    ins.done = done.concat([sourceId]).slice(-50);
    ins.leaks = (socIsArray(ins.leaks) ? ins.leaks : []).concat([{ at: now }]).slice(-20);
    ins.total = Number(ins.total || 0) + 1;
    left = Math.max(0, INSIDER_LEAKS_WEEK - insiderLeaksThisWeek(v, now));
  });
  if (problem) { throw problem; }
  paid = INSIDER_HANDLERS[handler].pay;
  wldPayTo(nk, user, worldId, paid, "insider:" + handler, "insider");
  const crewId = String(crew.id);
  insiderCrewEdit(nk, worldId, crewId, function (v) {
    v.leaks = v.leaks.concat([{ id: nk.uuidv4(), kind: kind, source: sourceId, detail: detail, at: now, traced_to: traced ? user : "",
      by: user, double: double, handler: INSIDER_HANDLERS[handler].faction }]).slice(-40);
  });
  if (traced) {                                   // AC2 (DR-065): the trace is a crew event, evidence for a vote
    wldAppend(nk, worldId, [{ type: "insider_trace", at: now, by: "insider", visibility: "crew", actors: [crewId, user],
      data: { user: user, kind: kind, source: sourceId } }]);
  }
  insiderAudit(nk, worldId, { at: now, user: user, action: "leak", kind: kind, source: sourceId, crew: crewId, traced: traced, handler: handler, roll: roll });
  return { traced: traced, paid: paid, left: left };
}

function rpcInfoCopy(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const now = socNow();
  const kind = String(s.req.kind || "");
  insiderWall(kind);
  if (kind !== "plan" && kind !== "war_target") {
    throw socError("That task happens inside a job.", 3);
  }
  if (!s.crew || (s.crew.members || []).length < 2) {
    throw socError("You need a crew for that.", 9);
  }
  const crewId = String(s.crew.id);
  let sourceId = "";
  let detail: any = {};
  if (kind === "plan") {
    const plan = insiderLivePlan(nk, crewId);
    if (!plan) { throw socError("Your crew has no plan to copy.", 9); }
    const rec = insiderCrewRead(nk, s.worldId, crewId);
    const seen = (rec.views || []).some(function (x: any) { return x.user === s.me && x.plan_id === plan.id && now - Number(x.at) <= INSIDER_VIEW_MS; });
    if (!seen) { throw socError("Open the planning table first.", 9); }
    const members = (s.crew.members || []).map(function (m: any) { return String(m.id); });
    const canary = insiderCanaryFor(rec, String(plan.id), s.me);
    sourceId = "plan:" + plan.id;
    detail = { meet: insiderMeet(String(plan.id), members, s.me, canary), marked: insiderPlanMarked(rec, String(plan.id)), canary: canary };
  } else {
    const war = insiderWarOf(nk, s.worldId, crewId);
    if (!war) { throw socError("Your crew isn't at war.", 9); }
    sourceId = "war:" + war.id;
    detail = { war: war.id };
  }
  const r = insiderLeak(nk, s.worldId, s.w, s.me, s.crew, kind, sourceId, detail, now);
  return JSON.stringify({ traced: r.traced, paid: r.paid, leaks_left_week: r.left });
}

function rpcInsiderReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  const user = socUserIdFrom(req, "user_id");
  const task = String(req.task || "");
  insiderWall(task);
  if (!w || user === "" || (task !== "plant_tracker" && task !== "open_door") || !/^[A-Za-z0-9:_-]{1,80}$/.test(String(req.match_id || ""))) {
    throw socError("Bad request.", 3);
  }
  const crew = socMyCrew(nk, user);
  if (!crew) { throw socError("Bad request.", 3); }
  const r = insiderLeak(nk, worldId, w, user, crew, task, task + ":" + String(req.match_id), { match: String(req.match_id) }, socNow());
  return JSON.stringify({ ok: true, traced: r.traced });
}

function insiderCounter(nk: nkruntime.Nakama, s: { me: string; worldId: string; crew: any }, action: string, max: number, edit: (v: any, now: number) => void): void {
  if (!s.crew || !insiderOfficer(s.crew, s.me)) {
    throw socError("Only leaders and officers can do that.", 7);
  }
  if ((s.crew.members || []).length < 2) {
    throw socError("A crew of one has no one to suspect.", 9);
  }
  const now = socNow();
  let problem: any = null;
  insiderCrewEdit(nk, s.worldId, String(s.crew.id), function (v) {
    problem = null;
    const list: any[] = v[action];
    if (list.filter(function (x: any) { return now - Number(x.at) < INSIDER_WEEK_MS; }).length >= max) {
      problem = socError("Your crew has used that " + max + " times this week.", 8);   // AC5 (DR-064): no endless canaries
      return;
    }
    edit(v, now);
  });
  if (problem) { throw problem; }
}

function rpcInsiderMarkPlan(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const plan = s.crew ? insiderLivePlan(nk, String(s.crew.id)) : null;
  if (!plan) { throw socError("Your crew has no plan.", 9); }
  let already = false;
  insiderCounter(nk, s, "marks", INSIDER_MARKS_WEEK, function (v, now) {
    already = insiderPlanMarked(v, String(plan.id));
    if (!already) { v.marks = v.marks.concat([{ plan_id: plan.id, at: now, by: s.me }]).slice(-20); }
  });
  insiderAudit(nk, s.worldId, { at: socNow(), user: s.me, action: "mark_plan", crew: String(s.crew.id), plan: plan.id });
  return JSON.stringify({ marked: true });
}

function rpcInsiderCanary(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  const suspect = socUserIdFrom(s.req, "suspect");
  if (!s.crew || !socCrewHas(s.crew, suspect) || suspect === s.me) {
    throw socError("Pick someone in your crew.", 3);
  }
  const plan = insiderLivePlan(nk, String(s.crew.id));
  if (!plan) { throw socError("Your crew has no plan.", 9); }
  insiderCounter(nk, s, "canaries", INSIDER_CANARIES_WEEK, function (v, now) {
    v.canaries = v.canaries.filter(function (c: any) { return !(c.plan_id === plan.id && c.suspect === suspect); })
      .concat([{ plan_id: plan.id, suspect: suspect, at: now, by: s.me }]).slice(-20);
  });
  insiderAudit(nk, s.worldId, { at: socNow(), user: s.me, action: "canary", crew: String(s.crew.id), suspect: suspect });
  return JSON.stringify({ ok: true });
}

// Counter-intelligence board: leaks with what they reveal. A leak of a marked plan names the one member who saw that
// version (AC4); a canary's fake plan names its suspect; a trace names the Insider. Otherwise only the detail shows.
function rpcInsiderBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  if (!s.crew || !insiderOfficer(s.crew, s.me)) {
    throw socError("Only leaders and officers can do that.", 7);
  }
  const now = socNow();
  const rec = insiderCrewRead(nk, s.worldId, String(s.crew.id));
  const ids = (s.crew.members || []).map(function (m: any) { return String(m.id); });
  const profiles = socProfiles(nk, ids);
  const who = function (u: string): any { return u && profiles[u] ? socPerson(u, profiles[u]) : null; };
  const leaks = (rec.leaks || []).filter(function (l: any) { return !l.double; }).map(function (l: any) {
    const d = l.detail || {};
    let source = "";
    let how = "";
    if (l.traced_to) { source = l.traced_to; how = "trace"; }
    else if (d.canary) { source = l.by; how = "canary"; }
    else if (d.marked) { source = l.by; how = "marked_plan"; }
    return { id: l.id, at: l.at, kind: l.kind, handler: l.handler, meet: d.meet || null, source: who(source), how: how };
  });
  const views = (rec.views || []).slice(-30).map(function (x: any) { return { user: who(String(x.user)), at: x.at, plan_id: x.plan_id }; });
  const trust = ids.map(function (u: string) { return { user: who(u), trust: insiderTrust(nk, s.worldId, s.crew, u, now) }; });
  return JSON.stringify({ leaks: leaks, views: views, trust: trust,
    marks_left_week: Math.max(0, INSIDER_MARKS_WEEK - (rec.marks || []).filter(function (x: any) { return now - Number(x.at) < INSIDER_WEEK_MS; }).length),
    canaries_left_week: Math.max(0, INSIDER_CANARIES_WEEK - (rec.canaries || []).filter(function (x: any) { return now - Number(x.at) < INSIDER_WEEK_MS; }).length) });
}

function rpcTrustScore(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = insiderCtx(ctx, nk, payload);
  if (!s.crew) {
    throw socError("You're not in a crew.", 7);
  }
  const t = insiderTrust(nk, s.worldId, s.crew, s.me, socNow());
  return JSON.stringify({ trust: t, limited: t < INSIDER_LOW_TRUST && !insiderOfficer(s.crew, s.me) });
}

function rpcInsiderAudit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_insider_audit", userId: SYSTEM_USER }]);
  return JSON.stringify({ items: got.length > 0 ? (socPlain(got[0].value).items || []) : [] });
}
