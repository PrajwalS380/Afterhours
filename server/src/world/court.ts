// Courtroom trials with an opt-in jury and one appeal (DR-060, ₹0 code per D-203). Decision D-187.
//
//   jury_optin {world_id, on}                → {on}   "available for jury duty": off by default, off any time
//   trial_create {world_id, case_id}         → {trial_id}   the case's detective (or a server), once the case is
//                                               submitted with score ≥ 60 (DR-059)
//   trial_state {world_id, trial_id}          → {phase, ends_at, roles, jurors: n, my_role, chat, evidence, verdict}
//   trial_action {world_id, trial_id, action, text?, item?, target?}
//        say      participants (jurors only in the questions phase); text through safetyCheck; real-world accusations
//                 are refused with a pointer to Report (AC6)
//        present  prosecutor or defence, evidence phase: an item of the case goes on screen (the defence sees it now)
//        mute     the judge: mutes a role ("prosecutor", "defence", "juror 3")
//        end      the judge ends a trial used to harass; it goes to moderators
//        leave    a juror leaves; a replacement comes from the pool (edge case)
//   trial_vote {world_id, trial_id, guilty}   jurors, vote phase
//   trial_appeal {world_id, trial_id}         the convicted player, within 3 real days, only with new evidence, once
// Phases (AC1): opening 2 min → evidence 5 → questions 3 → closing 2 → vote 1 → verdict. State is computed from the
// start time, so a restart resumes where it was. Verdict: majority of 3+ jury votes (a tie acquits); otherwise the NPC
// rule (guilty at case score ≥ 70). No judge online → the NPC judge (AC3).
// Jury (AC2): 5 random players from the opt-in pool who are online, Trust Level ≥ 2, fairness ≥ 50, and have no
// connection, crew, recent match or block with either side; jurors are "Juror 1–5" to everyone else.
// Fairness (AC4): voting against very strong (≥ 85) or very weak (≤ 65) evidence costs 10; a normal vote gains 2.

const TRIAL_PHASES: { id: string; min: number }[] = [
  { id: "opening", min: 2 }, { id: "evidence", min: 5 }, { id: "questions", min: 3 }, { id: "closing", min: 2 }, { id: "vote", min: 1 },
];
const TRIAL_JURY = 5;
const TRIAL_FAIR_MIN = 50;
const TRIAL_REAL_WORLD = /\b(irl|in real life|real life|police complaint|fir|lawsuit|sue you|real police|my lawyer will)\b/i;

function trialKey(worldId: string, id: string): string {
  return worldId + "_trial_" + id;
}

function trialRead(nk: nkruntime.Nakama, worldId: string, id: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: trialKey(worldId, id), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function trialPhase(t: { [key: string]: any }, now: number): { id: string; endsAt: number } {
  if (t.status !== "running") {
    return { id: t.status, endsAt: 0 };
  }
  let at = Number(t.startedAt);
  for (let i = 0; i < TRIAL_PHASES.length; i++) {
    at += TRIAL_PHASES[i].min * 60000;
    if (now < at) { return { id: TRIAL_PHASES[i].id, endsAt: at }; }
  }
  return { id: "verdict", endsAt: at };
}

function trialFairness(nk: nkruntime.Nakama, user: string): number {
  const v = socRead(nk, user, "juror");
  return v.fairness === undefined ? 80 : Number(v.fairness);
}

// Players who may sit on this trial's jury (AC2), in a fixed seeded order.
function trialJuryPool(nk: nkruntime.Nakama, worldId: string, t: { [key: string]: any }): string[] {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_jury_pool", userId: SYSTEM_USER }]);
  const pool: string[] = got.length > 0 ? socPlain(got[0].value).ids || [] : [];
  const sides = [t.suspect, t.prosecutor, t.defence].filter(function (x: string, i: number, a: string[]) { return x && a.indexOf(x) === i; });
  const crews = sides.map(function (s: string) { const c = socMyCrew(nk, s); return c ? c.id : ""; });
  const taken = sides.concat([t.judge]).concat(t.jurors || []).concat(t.leftJurors || []);
  const ok = pool.filter(function (u) {
    if (taken.indexOf(u) >= 0 || !wldChar(nk, u, worldId) || !mysOnline(nk, u) || socTrustLevel(nk, u) < 2 || trialFairness(nk, u) < TRIAL_FAIR_MIN) { return false; }
    const c = socMyCrew(nk, u);
    return sides.every(function (s: string, i: number) {
      return !isBlocked(nk, u, s) && !socAreConnected(nk, u, s) && !socPlayedTogether(nk, u, s) && !(c && crews[i] && c.id === crews[i]);
    });
  });
  return mysShuffle(mysRng(mysHash("jury|" + t.id + "|" + (t.leftJurors || []).length)), ok);
}

function rpcJuryOptin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const on = req.on === true;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_jury_pool", edit: function (v) {
    v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (x: string) { return x !== me; }).concat(on ? [me] : []).slice(-20000);
  } }]);
  return JSON.stringify({ on: on });
}

function rpcTrialCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = ctx.userId ? socMe(ctx, nk) : "";
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = caseRead(nk, worldId, String(req.case_id || ""));
  if (!c || (me !== "" && me !== c.detective)) {
    throw socError("That case isn't yours.", 7);
  }
  if (c.status !== "submitted" || caseScore(c) < evidenceRules(nk).trial) {
    throw socError("This case isn't strong enough for a trial yet.", 8);
  }
  return JSON.stringify({ trial_id: trialStart(nk, worldId, c, false) });
}

function trialStart(nk: nkruntime.Nakama, worldId: string, c: { [key: string]: any }, appeal: boolean): string {
  const id = nk.uuidv4();
  const now = socNow();
  const judges: string[] = (socPlain((nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_judges", userId: SYSTEM_USER }])[0] || { value: {} }).value).ids || [])
    .filter(function (j: string) { return j !== c.detective && j !== c.suspect && !isBlocked(nk, j, c.suspect) && !isBlocked(nk, j, c.detective) && mysOnline(nk, j); });
  const t: { [key: string]: any } = { id: id, world: worldId, caseId: c.id, appeal: appeal, suspect: c.suspect, prosecutor: c.detective,
    defence: String(c.defence || c.suspect), judge: judges.length > 0 ? judges[0] : "npc", jurors: [], leftJurors: [], status: "running",
    startedAt: now, chat: [], muted: [], votes: {}, present: [], score: caseScore(c) };
  t.jurors = trialJuryPool(nk, worldId, t).slice(0, TRIAL_JURY);
  nk.storageWrite([{ collection: WORLD_STATE, key: trialKey(worldId, id), userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0, value: t }]);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, c.id), edit: function (v) {
    v.status = "trial"; v.trial = id;
    caseLog(v, "court", appeal ? "appeal_trial" : "trial", id);
  } }]);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_trials", edit: function (v) {
    v.open = (socIsArray(v.open) ? v.open : []).concat([id]).slice(-500);
  } }]);
  wldAppend(nk, worldId, [{ type: "trial", at: now, by: "court", visibility: "public", actors: [], data: { trial: id, appeal: appeal, stage: "started" } }]);
  return id;
}

// After the vote phase: the verdict (jury or NPC rule), fairness, the case closes. Idempotent; returns the trial.
function trialSettle(nk: nkruntime.Nakama, worldId: string, id: string, now: number): { [key: string]: any } | null {
  let settled: any = null;
  let fresh = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: trialKey(worldId, id), edit: function (t) {
    fresh = false;
    settled = t;
    if (t.status !== "running" || trialPhase(t, now).id !== "verdict") { return; }
    const votes = Object.keys(t.votes || {}).filter(function (j) { return (t.jurors || []).indexOf(j) >= 0; });
    const guiltyVotes = votes.filter(function (j) { return t.votes[j] === true; }).length;
    const byJury = votes.length >= 3;
    const guilty = byJury ? guiltyVotes * 2 > votes.length : Number(t.score) >= 70;
    t.status = "done";
    t.verdict = { guilty: guilty, by: byJury ? "jury" : "npc", at: now, votes: votes.length };
    fresh = true;
  } }]);
  if (!fresh || !settled) {
    return settled;
  }
  const t = settled;
  // AC4: juror fairness.
  Object.keys(t.votes || {}).forEach(function (j) {
    const against = (Number(t.score) >= 85 && t.votes[j] === false) || (Number(t.score) <= 65 && t.votes[j] === true);
    socUpdate(nk, [{ userId: j, key: "juror", edit: function (v) {
      const f = v.fairness === undefined ? 80 : Number(v.fairness);
      v.fairness = Math.max(0, Math.min(100, f + (against ? -10 : 2)));
    } }]);
  });
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, t.caseId), edit: function (v) {
    v.status = "tried"; v.verdict = t.verdict; v.verdictTrial = t.id;
    caseLog(v, "court", t.verdict.guilty ? "guilty" : "not_guilty", t.id);
  } }]);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_trials", edit: function (v) {
    v.open = (socIsArray(v.open) ? v.open : []).filter(function (x: string) { return x !== t.id; });
  } }]);
  wldAppend(nk, worldId, [{ type: "trial", at: now, by: "court", visibility: "public", actors: [], data: { trial: t.id, stage: "verdict", guilty: t.verdict.guilty,
    winner: t.verdict.guilty ? t.prosecutor : t.suspect, loser: t.verdict.guilty ? t.suspect : t.prosecutor } }]);   // DR-074 fame
  trialOnVerdict(nk, worldId, t);
  return t;
}

// The verdict's consequences (DR-062 adds the sentence here).
function trialOnVerdict(nk: nkruntime.Nakama, worldId: string, t: { [key: string]: any }): void {
  justiceOnVerdict(nk, worldId, t);                 // DR-062: the sentence, or the acquittal, and bail
}

function trialRoleOf(t: { [key: string]: any }, me: string): string {
  if (t.judge === me) { return "judge"; }
  if (t.prosecutor === me) { return "prosecutor"; }
  if (t.defence === me) { return "defence"; }
  if (t.suspect === me) { return "suspect"; }
  const j = (t.jurors || []).indexOf(me);
  return j >= 0 ? "juror " + (j + 1) : "";
}

function trialName(nk: nkruntime.Nakama, id: string): string {
  return id === "npc" ? "NPC judge" : String(socRead(nk, id, "profile").username || "a former player");
}

function rpcTrialState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const now = socNow();
  const t = trialSettle(nk, worldId, String(req.trial_id || ""), now);
  if (!t) {
    throw socError("No such trial.", 5);
  }
  const c = caseRead(nk, worldId, t.caseId) || { items: [] };
  const ph = trialPhase(t, now);
  return JSON.stringify({ trial_id: t.id, appeal: t.appeal === true, phase: ph.id, ends_at: ph.endsAt, my_role: trialRoleOf(t, me),
    roles: { judge: trialName(nk, t.judge), prosecutor: trialName(nk, t.prosecutor), defence: trialName(nk, t.defence) },
    jurors: (t.jurors || []).length,                 // AC2: never who
    chat: (t.chat || []).map(function (m: any) { return { at: m.at, role: m.role, text: m.text }; }),
    evidence: (c.items || []).filter(function (it: any) { return it.presented === true; }).map(function (it: any) { return { id: it.id, type: it.type, quality: it.quality }; }),
    verdict: t.verdict ? { guilty: t.verdict.guilty, by: t.verdict.by } : null, status: t.status });
}

function rpcTrialAction(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.trial_id || "");
  const action = String(req.action || "");
  const now = socNow();
  const t0 = trialSettle(nk, worldId, id, now);
  if (!t0 || t0.status !== "running") {
    throw socError("This trial isn't running.", 7);
  }
  const role = trialRoleOf(t0, me);
  const phase = trialPhase(t0, now).id;
  if (role === "") {
    throw socError("You're not part of this trial.", 7);
  }
  let text = "";
  if (action === "say") {
    const raw = String(req.text || "").replace(/\s+/g, " ").trim();
    if (raw === "" || raw.length > 280 || (role.indexOf("juror") === 0 && phase !== "questions") || (t0.muted || []).indexOf(role) >= 0) {
      throw socError("You can't speak right now.", 7);
    }
    if (TRIAL_REAL_WORLD.test(raw)) {
      throw socError("For real-world problems, use Report. Trials are about the game.", 3);   // AC6
    }
    const safe = safetyCheck(raw, { shieldContacts: true, filter: "standard" });
    if (safe.review.length > 0 || safe.scam.length > 0) {
      throw socError("That can't be said here.", 3);
    }
    text = safe.text;
  } else if (action === "present") {
    if ((role !== "prosecutor" && role !== "defence") || phase !== "evidence") {
      throw socError("You can't do that now.", 7);
    }
    let found = false;
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, t0.caseId), edit: function (v) {
      found = false;
      (v.items || []).forEach(function (it: any) {
        if (it.id === String(req.item || "") && !caseItemStruck(v, it)) {
          found = true;
          if (!it.presented) { it.presented = true; it.custody = (it.custody || []).concat([{ at: now, by: me, action: "presented" }]); }
        }
      });
    } }]);
    if (!found) {
      throw socError("Bad request.", 3);
    }
  } else if ((action === "mute" || action === "end") && role !== "judge") {
    throw socError("Only a judge can do that.", 7);
  } else if (action === "leave" && role.indexOf("juror") !== 0) {
    throw socError("Bad request.", 3);
  } else if (["mute", "end", "leave"].indexOf(action) < 0) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: trialKey(worldId, id), edit: function (t) {
    if (role === "suspect" || role === "defence") { t.present = (t.present || []).filter(function (x: string) { return x !== me; }).concat([me]); }
    if (action === "say") {
      t.chat = (t.chat || []).concat([{ at: now, role: role, text: text }]).slice(-200);
    } else if (action === "mute") {
      t.muted = (t.muted || []).filter(function (x: string) { return x !== String(req.target); }).concat([String(req.target || "")]);
    } else if (action === "end") {
      t.status = "ended_by_judge"; t.endedAt = now;
    } else if (action === "leave") {
      t.leftJurors = (t.leftJurors || []).concat([me]);
      const idx = t.jurors.indexOf(me);
      const next = trialJuryPool(nk, worldId, t)[0];                    // edge case: a replacement from the pool
      if (next) { t.jurors[idx] = next; } else { t.jurors.splice(idx, 1); }
      delete t.votes[me];
    }
  } }]);
  if (action === "end") {
    const rid = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: rid, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: rid, reporter: me, target: t0.prosecutor, category: "harassment", priority: "normal", matchId: "", note: "A judge ended a trial.",
      source: "trial", trial_id: id, createdAt: now, status: "open" } }]);
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, t0.caseId), edit: function (v) { v.status = "closed"; caseLog(v, me, "trial_ended_by_judge", id); } }]);
  }
  return JSON.stringify({ ok: true });
}

function rpcTrialVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.trial_id || "");
  const t = trialRead(nk, worldId, id);
  if (!t || t.status !== "running" || (t.jurors || []).indexOf(me) < 0) {
    throw socError("You're not on this jury.", 7);
  }
  if (trialPhase(t, socNow()).id !== "vote") {
    throw socError("You can't do that now.", 7);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: trialKey(worldId, id), edit: function (v) {
    v.votes = v.votes || {};
    v.votes[me] = req.guilty === true;
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcTrialAppeal(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const now = socNow();
  const t = trialSettle(nk, worldId, String(req.trial_id || ""), now);
  const c = t ? caseRead(nk, worldId, t.caseId) : null;
  if (!t || !c || t.suspect !== me || t.status !== "done" || !t.verdict || t.verdict.guilty !== true) {
    throw socError("Bad request.", 3);
  }
  if (c.appealed === true || t.appeal === true) {
    throw socError("This case has already been appealed.", 7);   // AC5: once
  }
  if (now - Number(t.verdict.at) > 3 * SOC_DAY_MS) {
    throw socError("The time to appeal has passed.", 7);
  }
  if (!(c.items || []).some(function (it: any) { return Number(it.collectedAt) > Number(t.verdict.at); })) {
    throw socError("An appeal needs new evidence.", 8);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, c.id), edit: function (v) { v.appealed = true; } }]);
  return JSON.stringify({ trial_id: trialStart(nk, worldId, caseRead(nk, worldId, c.id) || c, true) });
}

// Hourly (from world_tick): settle trials nobody looked at.
function wldTrialsTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_trials", userId: SYSTEM_USER }]);
  ((got.length > 0 ? socPlain(got[0].value).open : []) || []).forEach(function (id: string) { trialSettle(nk, worldId, id, now); });
}
