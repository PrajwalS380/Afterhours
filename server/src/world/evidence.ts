// Evidence, warrants and police case files (DR-059, ₹0 code per D-203). Decision D-186.
//
//   evidence_collect {world_id, detective, suspect, crime_ref, crime_at, type, quality, weather?, private?, ref}
//                     SERVERS ONLY (AC1): a detective bagged an item at a crime scene. Quality decays from the crime
//                     until it is bagged (per type and weather, data: AC2). Goes into the detective's case on that
//                     suspect (one open case per detective + suspect).
//   warrant_request {world_id, case_id, kind: "phone" | "search"} → {status: approved | refused | waiting}
//                     the case's detective; needs case score ≥ 40 (data). A judge player who is online decides
//                     (warrant_decide); with none online the NPC judge rule decides at once (AC3, deterministic).
//   warrant_decide {world_id, warrant_id, approve}   the World's judges
//   police_case_get {world_id, case_id} → the file (named so it doesn't clash with SYS-M7's case_file_get): police see everything; the suspect / defence see only items
//                     presented at trial (DR-060)
//   case_submit {world_id, case_id} → {ok, score}   score ≥ 60 sends it to trial
//   judge_appoint {world_id, user_id, on}  (admins) who may act as a judge player
// Scoring (AC4, on the server): Σ quality × type weight / 100, capped at 100. Phone records always need a warrant;
// a search warrant covers items marked private. Items bagged BEFORE the warrant they needed are struck out.
// Every action is in the case's custody log and the moderation audit (AC6). No free text, chats, dates or reports
// ever enter evidence (AC5).

const EVIDENCE_TYPES: { [type: string]: { weight: number; decay: number; warrant?: string } } = {
  casing: { weight: 15, decay: 3 }, print: { weight: 25, decay: 5 }, camera: { weight: 30, decay: 1 },
  dropped_item: { weight: 15, decay: 2 }, witness: { weight: 20, decay: 4 }, phone_records: { weight: 35, decay: 0, warrant: "phone" },
};
const EVIDENCE_WEATHER: { [w: string]: number } = { clear: 1, rain: 1.5, storm: 2 };
const EVIDENCE_WARRANT_MIN = 40;
const EVIDENCE_TRIAL_MIN = 60;

function evidenceRules(nk: nkruntime.Nakama): { warrant: number; trial: number; decay: { [t: string]: number } } {
  const t = socTuneObj(socTuning(nk).world_evidence);
  const d = socTuneObj(t.decay);
  const decay: { [t: string]: number } = {};
  Object.keys(EVIDENCE_TYPES).forEach(function (k) { decay[k] = socTuneNum(d[k], EVIDENCE_TYPES[k].decay, 0, 100); });
  return { warrant: socTuneNum(t.warrant_score, EVIDENCE_WARRANT_MIN, 0, 100), trial: socTuneNum(t.trial_score, EVIDENCE_TRIAL_MIN, 0, 100), decay: decay };
}

function caseKey(worldId: string, id: string): string {
  return worldId + "_pcase_" + id;
}

function caseRead(nk: nkruntime.Nakama, worldId: string, id: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: caseKey(worldId, id), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

// Which items count: a warrant-needing item counts only if bagged after an approved warrant of that kind.
function caseItemStruck(c: { [key: string]: any }, it: { [key: string]: any }): boolean {
  const need = it.type === "phone_records" ? "phone" : it.private ? "search" : "";
  if (need === "") { return false; }
  return !(c.warrants || []).some(function (w: any) { return w.kind === need && w.status === "approved" && Number(w.decidedAt) < Number(it.collectedAt); });   // bagged strictly after
}

function caseScore(c: { [key: string]: any }): number {
  let sum = 0;
  (c.items || []).forEach(function (it: any) {
    if (!caseItemStruck(c, it)) { sum += Number(it.quality) * (EVIDENCE_TYPES[it.type] || { weight: 0 }).weight / 100; }
  });
  return Math.min(100, Math.round(sum));
}

function caseIsPolice(nk: nkruntime.Nakama, user: string, worldId: string): boolean {
  const ch = wldChar(nk, user, worldId);
  const active = ch && ch.lives ? String(ch.lives.active || "") : "";
  return active === "police" || active === "detective";
}

function caseLog(c: { [key: string]: any }, by: string, action: string, item: string): void {
  c.log = (c.log || []).concat([{ at: socNow(), by: by, action: action, item: item }]).slice(-300);
}

function rpcEvidenceCollect(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);           // AC1: nobody can plant evidence from a phone
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const detective = socUserIdFrom(req, "detective");
  const suspect = socUserIdFrom(req, "suspect");
  const type = String(req.type || "");
  const ref = String(req.ref || "");
  const crimeRef = String(req.crime_ref || "");
  const crimeAt = Number(req.crime_at || 0);
  const now = socNow();
  if (!wldRecord(nk, worldId) || detective === "" || suspect === "" || detective === suspect || !EVIDENCE_TYPES[type] ||
      !/^[A-Za-z0-9:_-]{1,80}$/.test(ref) || !/^[A-Za-z0-9:_-]{1,80}$/.test(crimeRef) || !(crimeAt > 0 && crimeAt <= now) ||
      !caseIsPolice(nk, detective, worldId) || !wldChar(nk, suspect, worldId)) {
    throw socError("Bad request.", 3);
  }
  // AC2: quality decays from the crime until it is bagged now, faster in bad weather.
  const rules = evidenceRules(nk);
  const hours = (now - crimeAt) / 3600000;
  const weather = EVIDENCE_WEATHER[String(req.weather || "clear")] || 1;
  const q0 = Math.max(0, Math.min(100, Math.round(Number(req.quality) || 0)));
  const quality = Math.max(0, Math.round(q0 - rules.decay[type] * hours * weather));
  const id = String(mysHash(detective + "|" + suspect + "|" + worldId) >>> 0);
  let item = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, id), edit: function (c) {
    item = "";
    if (!c.id || c.status === "closed") {
      if (c.id && c.status === "closed") { return; }
      c.id = id; c.world = worldId; c.detective = detective; c.suspect = suspect; c.status = "open"; c.items = []; c.warrants = [];
      c.refs = []; c.opened = now;
    }
    if (c.refs.indexOf(ref) >= 0 || ["open", "submitted", "tried"].indexOf(c.status) < 0) { return; }   // tried: new evidence for an appeal
    c.refs = c.refs.concat([ref]).slice(-300);
    item = "e" + (c.items.length + 1);
    c.items.push({ id: item, type: type, crime: crimeRef, crimeAt: crimeAt, quality: quality, private: req.private === true,
      collectedBy: detective, collectedAt: now, custody: [{ at: now, by: detective, action: "bagged" }] });
    caseLog(c, detective, "collect", item);
  } }]);
  if (item !== "") {
    socAudit(nk, detective, "evidence_collect", { world: worldId, case: id, item: item, type: type });   // AC6
  }
  return JSON.stringify({ ok: true, case_id: id, item: item, quality: quality });
}

function caseForDetective(nk: nkruntime.Nakama, me: string, worldId: string, id: string): { [key: string]: any } {
  const c = caseRead(nk, worldId, id);
  if (!c || c.detective !== me) {
    throw socError("That case isn't yours.", 7);
  }
  return c;
}

function rpcWarrantRequest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const kind = String(req.kind || "");
  const c = caseForDetective(nk, me, worldId, String(req.case_id || ""));
  if (["phone", "search"].indexOf(kind) < 0 || c.status !== "open") {
    throw socError("Bad request.", 3);
  }
  const rules = evidenceRules(nk);
  const score = caseScore(c);
  const judges: string[] = (socPlain((nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_judges", userId: SYSTEM_USER }])[0] || { value: {} }).value).ids || [])
    .filter(function (j: string) { return j !== me && j !== c.suspect && !isBlocked(nk, j, c.suspect) && mysOnline(nk, j); });
  const id = nk.uuidv4();
  const now = socNow();
  // AC3: the NPC judge rule is deterministic: enough evidence and at most 2 warrants on this case a real day.
  const today = (c.warrants || []).filter(function (w: any) { return now - Number(w.at) < SOC_DAY_MS; }).length;
  const npc = score >= rules.warrant && today < 2 ? "approved" : "refused";
  const status = score < rules.warrant ? "refused" : judges.length > 0 ? "waiting" : npc;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, c.id), edit: function (v) {
    v.warrants = (v.warrants || []).concat([{ id: id, kind: kind, at: now, score: score, status: status, judge: status === "waiting" ? "player" : "npc",
      decidedAt: status === "waiting" ? 0 : now }]);
    caseLog(v, me, "warrant_" + status, id);
  } }]);
  socAudit(nk, me, "warrant_request", { world: worldId, case: c.id, kind: kind, status: status, score: score });
  return JSON.stringify({ ok: true, warrant_id: id, status: status, score: score });
}

function rpcWarrantDecide(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const wid = String(req.warrant_id || "");
  const judges: string[] = (socPlain((nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_judges", userId: SYSTEM_USER }])[0] || { value: {} }).value).ids || []);
  if (judges.indexOf(me) < 0) {
    throw socError("Only a judge can do that.", 7);
  }
  // Find the case holding this warrant among the detective's open cases (the id says which case).
  const caseId = String(req.case_id || "");
  let done = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, caseId), edit: function (v) {
    done = false;
    (v.warrants || []).forEach(function (w: any) {
      if (w.id === wid && w.status === "waiting" && v.suspect !== me && v.detective !== me) {
        w.status = req.approve === true && Number(w.score) >= evidenceRules(nk).warrant ? "approved" : "refused";
        w.decidedAt = socNow();
        w.judgeId = me;
        caseLog(v, me, "warrant_" + w.status, wid);
        done = true;
      }
    });
  } }]);
  if (!done) {
    throw socError("Bad request.", 3);
  }
  socAudit(nk, me, "warrant_decide", { world: worldId, case: caseId, warrant: wid, approve: req.approve === true });
  return JSON.stringify({ ok: true });
}

function caseView(c: { [key: string]: any }, police: boolean): { [key: string]: any } {
  const items = (c.items || []).filter(function (it: any) { return police || it.presented === true; }).map(function (it: any) {
    return { id: it.id, type: it.type, quality: it.quality, collected_at: it.collectedAt, struck: caseItemStruck(c, it),
      custody: (it.custody || []).map(function (x: any) { return { at: x.at, action: x.action }; }), presented: it.presented === true };
  });
  const out: { [key: string]: any } = { case_id: c.id, status: c.status, items: items };
  if (police) {
    out.score = caseScore(c);
    out.warrants = (c.warrants || []).map(function (w: any) { return { id: w.id, kind: w.kind, status: w.status, judge: w.judge }; });
  }
  return out;
}

function rpcPoliceCaseGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = caseRead(nk, worldId, String(req.case_id || ""));
  if (!c || (c.detective !== me && c.suspect !== me && (c.defence || "") !== me)) {
    throw socError("That case isn't yours.", 7);
  }
  return JSON.stringify(caseView(c, c.detective === me));   // AC5 + step 5: the defence sees only what was presented
}

function rpcCaseSubmit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = caseForDetective(nk, me, worldId, String(req.case_id || ""));
  const score = caseScore(c);
  if (c.status !== "open") {
    throw socError("Bad request.", 3);
  }
  if (score < evidenceRules(nk).trial) {
    throw socError("This case isn't strong enough for a trial yet.", 8);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: caseKey(worldId, c.id), edit: function (v) {
    v.status = "submitted"; v.submittedAt = socNow(); v.score = score;
    (v.items || []).forEach(function (it: any) { it.custody = (it.custody || []).concat([{ at: socNow(), by: me, action: "submitted" }]); });
    caseLog(v, me, "submit", "");
  } }]);
  socAudit(nk, me, "case_submit", { world: worldId, case: c.id, score: score });
  return JSON.stringify({ ok: true, score: score });
}

function rpcJudgeAppoint(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  if (!wldRecord(nk, worldId) || user === "") {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_judges", edit: function (v) {
    v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (x: string) { return x !== user; }).concat(req.on === false ? [] : [user]);
  } }]);
  socAudit(nk, admin, "judge_appoint", { world: worldId, target: user, on: req.on !== false });
  return JSON.stringify({ ok: true });
}
