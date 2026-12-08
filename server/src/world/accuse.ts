// The accusation vote and the traitor mark (DR-066, Agent B acting as Lead, D-1122). A crew that suspects a spy puts
// it to a vote that needs evidence; false accusations cost the crew.
//   accuse_open {world_id, accused, evidence: [ids]} leaders/officers → {accusation}   at least 2 evidence items from
//                                    the crew's counter-intel board (leak ids, plan-board views "view:<at>") (AC1);
//                                    never the same person twice within 7 days (AC5)
//   accuse_get {world_id}            → {accusation | null, mark | null}   the crew's open accusation, my traitor mark
//   accuse_statement {world_id, text} the accused → {accusation}   once, before the vote ends (text safety)
//   accuse_vote {world_id, vote: "guilty" | "not_guilty"} → {accusation}   members active in the last 7 days (AC2)
//   accuse_result {world_id}         → {accusation}   closes it when everyone eligible voted or 24 hours passed
//   traitor_mark {world_id, user}    → {marked, until, crew}   shown on the character card while it lasts
// Outcomes (AC3, applied once): guilty (two-thirds of eligible voters; a tie or less is not guilty) → kicked from
// the crew (a leader's crew passes to an officer, else the longest member) and a traitor mark until the season ends
// (30 days without a season). Not guilty → an apology of 1,000 to the accused and the crew loses 20 trust points
// (everyone's trust score drops; it returns at 5 a week). "Traitor" can't be used in names (profile.ts).

const ACCUSE_EVIDENCE_MIN = 2;
const ACCUSE_VOTE_MS = 24 * 60 * 60 * 1000;
const ACCUSE_ACTIVE_MS = 7 * SOC_DAY_MS;
const ACCUSE_COOLDOWN_MS = 7 * SOC_DAY_MS;
const ACCUSE_APOLOGY = 1000;
const ACCUSE_TRUST_COST = 20;
const ACCUSE_TRUST_BACK_WEEK = 5;
const ACCUSE_MARK_MS = 30 * SOC_DAY_MS;
const ACCUSE_STATEMENT_LEN = 280;

function accuseKey(worldId: string, crewId: string): string {
  return worldId + "_accuse_" + crewId;
}

function accuseRead(nk: nkruntime.Nakama, worldId: string, crewId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: accuseKey(worldId, crewId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

// The crew's trust cost from false accusations, after it has partly come back.
function accuseTrustCost(rec: { [key: string]: any }, now: number): number {
  const costs: any[] = socIsArray(rec.costs) ? rec.costs : [];
  return costs.reduce(function (sum: number, c: any) {
    const back = Math.floor((now - Number(c.at)) / (7 * SOC_DAY_MS)) * ACCUSE_TRUST_BACK_WEEK;
    return sum + Math.max(0, ACCUSE_TRUST_COST - back);
  }, 0);
}

function accuseActive(nk: nkruntime.Nakama, c: any, user: string, now: number): boolean {
  const m = (c.members || []).filter(function (x: any) { return x.id === user; })[0];
  if (!m) { return false; }
  const p = socRead(nk, user, "presence");
  const seen = Math.max(Number(p.lastSeen || 0), Number(m.at || 0));
  return now - seen <= ACCUSE_ACTIVE_MS;
}

function accuseCtx(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { me: string; worldId: string; w: any; req: any; crew: any } {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const crew = socMyCrew(nk, me);
  return { me: me, worldId: worldId, w: w, req: req, crew: crew };
}

function accuseView(nk: nkruntime.Nakama, a: any, me: string): { [key: string]: any } | null {
  if (!a) { return null; }
  const ids = [String(a.accused), String(a.by)];
  const profiles = socProfiles(nk, ids);
  const votes = a.votes || {};
  const tally = { guilty: 0, not_guilty: 0 };
  Object.keys(votes).forEach(function (k) { if (votes[k] === "guilty") { tally.guilty++; } else { tally.not_guilty++; } });
  return { id: a.id, accused: socPerson(String(a.accused), profiles[String(a.accused)]), by: socPerson(String(a.by), profiles[String(a.by)]),
    evidence: a.evidence, statement: a.statement || "", opened_at: a.at, ends_at: Number(a.at) + ACCUSE_VOTE_MS,
    eligible: (a.eligible || []).length, voted: Object.keys(votes).length, can_vote: (a.eligible || []).indexOf(me) >= 0,
    my_vote: votes[me] || "", status: a.status, outcome: a.outcome || "", tally: a.status === "open" ? null : tally,
    i_am_accused: a.accused === me };
}

function rpcAccuseOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = accuseCtx(ctx, nk, payload);
  const now = socNow();
  if (!s.crew || !insiderOfficer(s.crew, s.me)) {
    throw socError("Only leaders and officers can open an accusation.", 7);
  }
  const accused = socUserIdFrom(s.req, "accused");
  if (accused === s.me || !socCrewHas(s.crew, accused)) {
    throw socError("Pick someone in your crew.", 3);
  }
  if (isBlocked(nk, s.me, accused)) {
    throw socError("You can't do that.", 7);
  }
  // AC1: at least two different pieces of evidence from the crew's own counter-intel record.
  const raw: any[] = socIsArray(s.req.evidence) ? s.req.evidence : [];
  const intel = insiderCrewRead(nk, s.worldId, String(s.crew.id));
  const known: { [id: string]: any } = {};
  (intel.leaks || []).forEach(function (l: any) { known[String(l.id)] = { kind: "leak", how: l.traced_to ? "trace" : "" }; });
  (intel.views || []).forEach(function (v: any) { if (v.user === accused) { known["view:" + v.at] = { kind: "view" }; } });
  const evidence: string[] = [];
  raw.forEach(function (x: any) {
    const id = String(x);
    if (known[id] && evidence.indexOf(id) < 0) { evidence.push(id); }
  });
  if (evidence.length < ACCUSE_EVIDENCE_MIN) {
    throw socError("An accusation needs at least " + ACCUSE_EVIDENCE_MIN + " pieces of evidence.", 9);
  }
  const eligible = (s.crew.members || []).map(function (m: any) { return String(m.id); }).filter(function (u: string) {
    return u !== accused && accuseActive(nk, s.crew, u, now);   // AC2
  });
  let problem: any = null;
  let out: any = null;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: accuseKey(s.worldId, String(s.crew.id)), edit: function (v) {
    problem = null;
    if (v.open && v.open.status === "open") {
      problem = socError("Your crew already has an accusation open.", 9);
      return;
    }
    const last = (v.history || []).filter(function (h: any) { return h.accused === accused; }).slice(-1)[0];
    if (last && now - Number(last.at) < ACCUSE_COOLDOWN_MS) {
      problem = socError("This member was accused in the last 7 days.", 8);   // AC5
      return;
    }
    v.open = { id: nk.uuidv4(), accused: accused, by: s.me, evidence: evidence, at: now, eligible: eligible, votes: {}, status: "open", statement: "" };
    out = v.open;
  } }]);
  if (problem) { throw problem; }
  socNotify(nk, accused, "crew_plan", s.me, { crew_id: s.crew.id, kind: "accused" });
  insiderAudit(nk, s.worldId, { at: now, user: s.me, action: "accuse_open", accused: accused, crew: String(s.crew.id), evidence: evidence });
  return JSON.stringify({ accusation: accuseView(nk, out, s.me) });
}

function accuseMark(nk: nkruntime.Nakama, worldId: string, user: string): { [key: string]: any } | null {
  const ch = wldChar(nk, user, worldId);
  const m = ch && ch.traitor;
  return m && Number(m.until) > socNow() ? m : null;
}

function rpcAccuseGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = accuseCtx(ctx, nk, payload);
  const rec = s.crew ? accuseRead(nk, s.worldId, String(s.crew.id)) : {};
  const a = rec.open && rec.open.status === "open" ? rec.open : null;
  return JSON.stringify({ accusation: accuseView(nk, a, s.me), last: accuseView(nk, (rec.history || []).slice(-1)[0] || null, s.me),
    mark: accuseMark(nk, s.worldId, s.me) });
}

function accuseEditOpen(nk: nkruntime.Nakama, s: { worldId: string; crew: any }, edit: (a: any, v: any) => void): any {
  if (!s.crew) { throw socError("You're not in a crew.", 7); }
  let problem: any = null;
  let out: any = null;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: accuseKey(s.worldId, String(s.crew.id)), edit: function (v) {
    problem = null;
    if (!v.open || v.open.status !== "open") {
      problem = socError("There's no open accusation.", 9);
      return;
    }
    try { edit(v.open, v); } catch (e) { problem = e; return; }
    out = v.open;
  } }]);
  if (problem) { throw problem; }
  return out;
}

function rpcAccuseStatement(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = accuseCtx(ctx, nk, payload);
  const raw = String(s.req.text || "").replace(/^\s+|\s+$/g, "");
  if (raw === "" || raw.length > ACCUSE_STATEMENT_LEN) {
    throw socError("Say it in 1 to " + ACCUSE_STATEMENT_LEN + " characters.", 3);
  }
  const safe = safetyCheck(raw, { shieldContacts: true, filter: "standard" });
  if (safe.review.length > 0 || safe.scam.length > 0) {
    throw socError("That can't be said here.", 3);
  }
  const a = accuseEditOpen(nk, s, function (o) {
    if (o.accused !== s.me) { throw socError("Only the accused can answer.", 7); }
    if (o.statement) { throw socError("You've already said your piece.", 9); }
    if (socNow() > Number(o.at) + ACCUSE_VOTE_MS) { throw socError("The vote is over.", 9); }
    o.statement = safe.text;
  });
  return JSON.stringify({ accusation: accuseView(nk, a, s.me) });
}

function rpcAccuseVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = accuseCtx(ctx, nk, payload);
  const vote = String(s.req.vote || "");
  if (vote !== "guilty" && vote !== "not_guilty") {
    throw socError("Bad request.", 3);
  }
  const a = accuseEditOpen(nk, s, function (o) {
    if ((o.eligible || []).indexOf(s.me) < 0) { throw socError("You can't vote on this one.", 7); }
    if (socNow() > Number(o.at) + ACCUSE_VOTE_MS) { throw socError("The vote is over.", 9); }
    o.votes[s.me] = vote;
  });
  return JSON.stringify({ accusation: accuseView(nk, a, s.me) });
}

function accuseSeasonEnd(nk: nkruntime.Nakama, now: number): number {
  const season = socSeason(socTuning(nk), now);
  return season ? Number(season.end) : now + ACCUSE_MARK_MS;
}

function rpcAccuseResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const s = accuseCtx(ctx, nk, payload);
  const now = socNow();
  if (!s.crew) { throw socError("You're not in a crew.", 7); }
  const crewId = String(s.crew.id);
  let closed: any = null;
  let problem: any = null;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: accuseKey(s.worldId, crewId), edit: function (v) {
    problem = null;
    closed = null;
    const o = v.open;
    if (!o || o.status !== "open") { problem = socError("There's no open accusation.", 9); return; }
    const eligible: string[] = o.eligible || [];
    const votes = o.votes || {};
    const all = eligible.every(function (u) { return votes[u]; });
    if (!all && now < Number(o.at) + ACCUSE_VOTE_MS) { problem = socError("The vote is still open.", 9); return; }
    const guilty = Object.keys(votes).filter(function (k) { return votes[k] === "guilty"; }).length;
    // Two-thirds of the eligible voters (not of those who voted); a tie or anything less is not guilty.
    o.outcome = eligible.length > 0 && guilty * 3 >= eligible.length * 2 ? "guilty" : "not_guilty";
    o.status = "closed";
    o.closed_at = now;
    if (o.outcome === "not_guilty") {
      v.costs = (socIsArray(v.costs) ? v.costs : []).concat([{ at: now }]).slice(-10);
    }
    v.history = (socIsArray(v.history) ? v.history : []).concat([o]).slice(-20);
    v.open = null;
    closed = o;
  } }]);
  if (problem) { throw problem; }
  const accused = String(closed.accused);
  // AC3: outcomes, once (only the request that closed it gets here).
  if (closed.outcome === "guilty") {
    const c = socCrew(nk, crewId);
    if (c && socCrewHas(c, accused)) { socCrewRemove(nk, c, accused); }   // a leader's crew passes on
    const until = accuseSeasonEnd(nk, now);
    socCharEdit(nk, accused, s.worldId, function (v) {
      v.traitor = { until: until, crew: String(s.crew.name || ""), at: now };
      if (v.insider) { v.insider = { total: Number(v.insider.total || 0) }; }   // the handler drops a burned Insider
    });
  } else {
    wldPayTo(nk, accused, s.worldId, ACCUSE_APOLOGY, "accuse_apology:" + closed.id, "apology");
  }
  try {
    wldAppend(nk, s.worldId, [{ type: "accusation_closed", at: now, by: "accuse", visibility: "crew", actors: [crewId, accused],
      data: { accused: accused, outcome: closed.outcome } }]);
  } catch (e) {
    // the outcome is stored above
  }
  insiderAudit(nk, s.worldId, { at: now, user: s.me, action: "accuse_result", accused: accused, crew: crewId, outcome: closed.outcome });
  return JSON.stringify({ accusation: accuseView(nk, closed, s.me) });
}

function rpcTraitorMark(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user");
  if (!wldRecord(nk, worldId) || user === "") {
    throw socError("Bad request.", 3);
  }
  if (user !== me && isBlocked(nk, me, user)) {
    return JSON.stringify({ marked: false });
  }
  const m = accuseMark(nk, worldId, user);
  return JSON.stringify(m ? { marked: true, until: m.until, crew: m.crew } : { marked: false });
}


// ---------------------------------------------------------------- helpers other modules use (from Agent B's DR-066)

const ACCUSE_MARK_DEFAULT_MS = 8 * 7 * SOC_DAY_MS;   // a traitor mark lasts the mystery season, else 8 weeks

// When a traitor mark made now ends: the end of the World's open Great Mystery season, else 8 weeks (DR-038 truces).
function crewAccMarkUntil(nk: nkruntime.Nakama, worldId: string, now: number): number {
  const st = mysSeasonLoad(nk, worldId);
  if (st && st.state === "open" && st.season) {
    const t = mysSeasonTemplateById(st.season.templateId);
    const end = Number(st.opened) + (t ? t.weeks : 8) * 7 * SOC_DAY_MS;
    if (end > now) { return end; }
  }
  return now + ACCUSE_MARK_DEFAULT_MS;
}

// AC4: marks can't be used in names (usernames, crew names, houses, community cases).
const ACCUSE_MARK_WORDS = /tra[i1!l]t[o0]r|traitr|gh?add?aa?r|gh?ad+ar|snitch|mukhbir/i;
function crewAccNameRefused(name: string): boolean {
  return ACCUSE_MARK_WORDS.test(String(name || "").replace(/[ _.]/g, ""));
}

// The World tick calls this; this version settles a vote when someone reads it after it closes (accuse_get /
// accuse_result), so there is nothing to do on the tick.
function wldAccuseTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  return;
}
