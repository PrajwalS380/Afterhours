// The accusation vote and the traitor mark (DR-066, ₹0 code per D-203). Decision D-1002.
// Not the mystery accusation (mystery/accuse.ts, SYS-M6): this is a crew voting on a suspected Insider (DR-065).
//
//   accuse_open {world_id, user, evidence: [ids]}   crew leader / officers; ≥ 2 evidence ids from the crew's Insider
//                                     log (trace ids, leak ids: AC1); never yourself; the same member at most once in
//                                     7 days (AC5); the leader can be accused by officers
//   accuse_statement {world_id, accusation_id, text}  the accused, once, filtered (safetyCheck); voting opens when they
//                                     post or decline (text ""), or 2 h after opening, whichever is first
//   accuse_vote {world_id, accusation_id, guilty}    members who were active in this World in the last 7 days when
//                                     it opened (AC2), not the accused; one vote each, secret (only counts are shown)
//   accuse_get {world_id}             → your crew's open and recent accusations (members only)
//   accuse_result {world_id, accusation_id}  → the result; settles it once 24 h have passed or the outcome is certain
// Guilty needs 2/3 of the eligible voters (ties and missing votes count as not guilty). Guilty: kicked (leadership
// passes if it was the leader) and a "traitor" mark on the profile until the World's season ends. Not guilty: the
// accused gets an apology from the crew bank and the crew loses 20 trust. Each outcome is one atomic write (AC3).
// The hourly World tick settles accusations whose 24 h are up.

const ACCUSE_VOTE_MS = 24 * 60 * 60 * 1000;
const ACCUSE_STATEMENT_MS = 2 * 60 * 60 * 1000;
const ACCUSE_COOLDOWN_MS = 7 * SOC_DAY_MS;
const ACCUSE_ACTIVE_MS = 7 * SOC_DAY_MS;
const ACCUSE_APOLOGY = 2000;
const ACCUSE_TRUST_COST = 20;
const ACCUSE_MARK_DEFAULT_MS = 28 * SOC_DAY_MS;   // no season running: the mark lasts 4 weeks

function crewAccKey(worldId: string, crew: string): string {
  return worldId + "_accuse_" + crew;
}

function crewAccRead(nk: nkruntime.Nakama, worldId: string, crew: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: crewAccKey(worldId, crew), userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.items = v.items || {}; v.last = v.last || {};
  return v;
}

// When a mark made now fades: the end of the World's mystery season if one is running (AC3).
function crewAccMarkUntil(nk: nkruntime.Nakama, worldId: string, now: number): number {
  const st = mysSeasonLoad(nk, worldId);
  if (st && st.state === "open" && st.season) {
    const t = mysSeasonTemplateById(st.season.templateId);
    const end = Number(st.opened) + (t ? t.weeks : 8) * 7 * SOC_DAY_MS;
    if (end > now) { return end; }
  }
  return now + ACCUSE_MARK_DEFAULT_MS;
}

// AC4: marks can't be used in names (usernames, crew names) or chat titles.
const ACCUSE_MARK_WORDS = /tra[i1!l]t[o0]r|traitr|gh?add?aa?r|gh?ad+ar|snitch|mukhbir/i;
function crewAccNameRefused(name: string): boolean {
  return ACCUSE_MARK_WORDS.test(String(name || "").replace(/[ _.]/g, ""));
}

function crewAccEvidenceOk(nk: nkruntime.Nakama, worldId: string, crew: string, ids: string[]): boolean {
  const log: any[] = insRead(nk, worldId, crew).log;
  return ids.every(function (id) {
    return log.some(function (l: any) { return (l.kind === "trace" && l.trace === id) || (l.kind === "leak_seen" && l.ev === id); });
  });
}

function rpcAccuseOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const accused = socUserIdFrom(req, "user");
  const crew = socMyCrew(nk, me);
  if (!crew || !bankIsOfficer(crew, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  if (!wldRecord(nk, worldId) || accused === "" || accused === me || !socCrewHas(crew, accused)) {
    throw socError("Bad request.", 3);
  }
  if (isBlocked(nk, me, accused)) {
    throw socError("This player isn't available.", 7);   // another officer can open it
  }
  const evidence: string[] = (socIsArray(req.evidence) ? req.evidence : []).map(function (x: any) { return String(x).substring(0, 64); })
    .filter(function (x: string, i: number, a: string[]) { return x !== "" && a.indexOf(x) === i; }).slice(0, 10);
  if (evidence.length < 2 || !crewAccEvidenceOk(nk, worldId, crew.id, evidence)) {
    throw socError("You need at least 2 pieces of evidence from your crew's log.", 3);   // AC1
  }
  const now = socNow();
  // AC2: voters are the members active in this World in the last 7 days, except the accused.
  const voters = (crew.members || []).map(function (m: any) { return String(m.id); }).filter(function (u: string) {
    const ch = u === accused ? null : wldChar(nk, u, worldId);
    return ch !== null && now - Number(ch.lastSeen || 0) <= ACCUSE_ACTIVE_MS;
  });
  if (voters.length < 2) {
    throw socError("Not enough active members to vote.", 9);
  }
  const id = nk.uuidv4();
  let cooling = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: crewAccKey(worldId, crew.id), edit: function (v) {
    v.items = v.items || {}; v.last = v.last || {};
    cooling = now - Number(v.last[accused] || 0) < ACCUSE_COOLDOWN_MS;
    if (cooling) { return; }
    v.last[accused] = now;
    v.items[id] = { id: id, crew: crew.id, accused: accused, by: me, evidence: evidence, voters: voters, votes: {}, at: now,
      closes: now + ACCUSE_VOTE_MS, voteFrom: now + ACCUSE_STATEMENT_MS, statement: null, state: "open" };
  } }, { collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_accuse_open", edit: function (v) {
    if (!cooling) { v.items = v.items || {}; v.items[id] = crew.id; }
  } }]);
  if (cooling) {
    throw socError("This member was accused in the last 7 days.", 8);   // AC5
  }
  wldAppend(nk, worldId, [{ type: "crew_accusation", at: now, by: "accuse", visibility: "crew", actors: [crew.id], data: { crew: crew.id, accusation: id, accused: accused } }]);
  return JSON.stringify({ ok: true, accusation_id: id, voters: voters.length, needed: Math.ceil(voters.length * 2 / 3) });
}

function crewAccFind(nk: nkruntime.Nakama, worldId: string, me: string, id: string): { crew: { [key: string]: any }; acc: { [key: string]: any } } {
  const crew = socMyCrew(nk, me);
  const acc = crew ? crewAccRead(nk, worldId, crew.id).items[id] : null;
  if (!crew || !acc) {
    throw socError("Bad request.", 3);
  }
  return { crew: crew, acc: acc };
}

function rpcAccuseStatement(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const f = crewAccFind(nk, worldId, me, String(req.accusation_id || ""));
  const raw = String(req.text || "").substring(0, 400);
  if (f.acc.accused !== me) {
    throw socError("Bad request.", 3);
  }
  const safe = safetyCheck(raw, { shieldContacts: true, filter: "strict" });
  if (safe.review.length > 0 || safe.scam.length > 0 || safe.contactHidden) {
    throw socError("That can't be posted.", 3);
  }
  let ok = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: crewAccKey(worldId, f.crew.id), edit: function (v) {
    const a = (v.items || {})[f.acc.id];
    ok = !!a && a.state === "open" && a.statement === null;
    if (ok) { a.statement = safe.text; a.voteFrom = Math.min(Number(a.voteFrom), socNow()); }
  } }]);
  if (!ok) {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ ok: true, text: safe.text });
}

function rpcAccuseVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const f = crewAccFind(nk, worldId, me, String(req.accusation_id || ""));
  if (f.acc.voters.indexOf(me) < 0) {
    throw socError("You can't vote on this one.", 7);   // AC2
  }
  const now = socNow();
  let problem = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: crewAccKey(worldId, f.crew.id), edit: function (v) {
    const a = v.items[f.acc.id];
    problem = a.state !== "open" || now >= Number(a.closes) ? "closed" : now < Number(a.voteFrom) ? "statement" : a.votes[me] !== undefined ? "voted" : "";
    if (problem === "") { a.votes[me] = req.guilty === true; }
  } }]);
  if (problem === "statement") {
    throw socError("Voting opens after the accused answers (or in 2 hours).", 8);
  }
  if (problem !== "") {
    throw socError("Bad request.", 3);
  }
  let state = "open";
  try {
    state = crewAccSettle(nk, worldId, f.crew.id, f.acc.id, false).state;
  } catch (err) {
    // The vote is saved; accuse_result or the World tick settles it.
  }
  return JSON.stringify({ ok: true, state: state });
}

// Guilty needs 2/3 of eligible voters. Settles early only when the outcome can no longer change.
function crewAccTally(a: { [key: string]: any }, now: number): string {
  const n = a.voters.length;
  const need = Math.ceil(n * 2 / 3);
  let yes = 0;
  let cast = 0;
  Object.keys(a.votes).forEach(function (u) { cast++; if (a.votes[u] === true) { yes++; } });
  if (yes >= need) { return "guilty"; }
  if (yes + (n - cast) < need || now >= Number(a.closes)) { return "not_guilty"; }   // ties are not guilty
  return "open";
}

function crewAccSettle(nk: nkruntime.Nakama, worldId: string, crewId: string, id: string, timeUp: boolean): { [key: string]: any } {
  const now = socNow();
  const acc = crewAccRead(nk, worldId, crewId).items[id];
  if (!acc || acc.state !== "open") {
    return { state: acc ? acc.state : "" };
  }
  const outcome = crewAccTally(acc, now);
  if (outcome === "open") {
    return { state: "open" };
  }
  const crew = socCrew(nk, crewId);
  const accused = String(acc.accused);
  const stillMember = !!crew && socCrewHas(crew, accused);
  const until = crewAccMarkUntil(nk, worldId, now);
  const ch = wldChar(nk, accused, worldId);
  let paid = 0;
  let done = false;
  // AC3: one atomic write for the outcome (the accusation, the crew, the member, the money, the trust).
  const edits: SocEdit[] = [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: crewAccKey(worldId, crewId), edit: function (v) {
    const a = v.items[id];
    done = a.state === "open";
    if (done) { a.state = outcome; a.settled = now; }
  } }, { collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_accuse_open", edit: function (v) {
    v.items = v.items || {}; delete v.items[id];
  } }];
  if (outcome === "guilty" && stillMember) {
    edits.push({ collection: CREWS, userId: SYSTEM_USER, key: crewId, edit: function (v) {
      if (!done) { return; }
      v.members = (v.members || []).filter(function (m: any) { return m.id !== accused; });
      v.officers = (v.officers || []).filter(function (u: string) { return u !== accused; });
      if (v.leader === accused) {                       // edge case: leadership passes (to the officer who opened it if they can)
        v.leader = v.officers.indexOf(acc.by) >= 0 || acc.by === v.leader ? acc.by : v.officers.length > 0 ? v.officers[0] : v.members[0].id;
        v.officers = v.officers.filter(function (u: string) { return u !== v.leader; });
      }
    } });
    edits.push({ userId: accused, key: "crew", edit: function (v) { if (done && v.id === crewId) { v.id = ""; } } });
    edits.push({ userId: accused, key: "profile", edit: function (v) {
      if (done) { v.traitorMark = { world: worldId, until: until }; }   // visible on the profile; fades at season end
    } });
  }
  if (outcome === "not_guilty") {
    const bank = bankRead(nk, worldId, crewId);
    if (bank && ch) {
      edits.push({ collection: WORLD_STATE, userId: SYSTEM_USER, key: bankKey(worldId, crewId), edit: function (v) {
        paid = done ? Math.max(0, Math.min(ACCUSE_APOLOGY, Number(v.clean || 0))) : 0;
        if (paid > 0) { v.clean = Number(v.clean) - paid; bankEntry(v, "apology", "accuse", accused, -paid, 0, "accusation"); }
      } });
      edits.push({ collection: WORLD_CHARS, userId: accused, key: worldId, edit: function (v) {
        if (paid > 0) { v.money = Number(v.money || 0) + paid; }
      } });
    }
    edits.push({ collection: WORLD_STATE, userId: SYSTEM_USER, key: insKey(worldId, crewId), edit: function (v) {
      if (done) { v.crewTrust = Math.max(0, Number(v.crewTrust === undefined ? 100 : v.crewTrust) - ACCUSE_TRUST_COST); }
    } });
  }
  socUpdate(nk, edits);
  if (!done) {
    return { state: crewAccRead(nk, worldId, crewId).items[id].state };
  }
  if (paid > 0) {
    const after = wldChar(nk, accused, worldId);
    wldLedgerAdd(nk, accused, worldId, [{ at: now, change: paid, balance: Number(after ? after.money : 0), source: "crew_bank", reason: "accusation_apology" }]);
  }
  wldAppend(nk, worldId, [{ type: "crew_accusation_result", at: now, by: "accuse", visibility: "crew", actors: [crewId],
    data: { crew: crewId, accusation: id, result: outcome, apology: paid, time_up: timeUp } }], "accuse_result_" + id);
  return { state: outcome, apology: paid };
}

function crewAccView(a: { [key: string]: any }, me: string): { [key: string]: any } {
  let yes = 0;
  Object.keys(a.votes).forEach(function (u) { if (a.votes[u] === true) { yes++; } });
  const out: { [key: string]: any } = { accusation_id: a.id, accused: a.accused, by: a.by, evidence: a.evidence, statement: a.statement,
    state: a.state, closes_at: a.closes, vote_from: a.voteFrom, voters: a.voters.length, needed: Math.ceil(a.voters.length * 2 / 3),
    votes_cast: Object.keys(a.votes).length, can_vote: a.voters.indexOf(me) >= 0 && a.votes[me] === undefined };
  if (a.state !== "open") { out.guilty_votes = yes; }   // who voted how is never shown
  return out;
}

function rpcAccuseGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const crew = socMyCrew(nk, me);
  if (!crew) {
    throw socError("You're not in a crew.", 7);
  }
  const v = crewAccRead(nk, worldId, crew.id);
  const trust = insRead(nk, worldId, crew.id).crewTrust;
  return JSON.stringify({ crew_trust: trust === undefined ? 100 : Number(trust), items: Object.keys(v.items).map(function (k) { return v.items[k]; })
    .sort(function (a: any, b: any) { return b.at - a.at; }).slice(0, 20).map(function (a: any) { return crewAccView(a, me); }) });
}

function rpcAccuseResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.accusation_id || "");
  const crew = socMyCrew(nk, me);
  const acc = crew ? crewAccRead(nk, worldId, crew.id).items[id] : null;
  if (!crew || !acc) {
    throw socError("Bad request.", 3);
  }
  const res = crewAccSettle(nk, worldId, crew.id, id, socNow() >= Number(acc.closes));
  return JSON.stringify(Object.assign({ result: res.state }, crewAccView(crewAccRead(nk, worldId, crew.id).items[id], me)));
}

// The hourly World tick settles accusations whose 24 h are up.
function wldAccuseTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_accuse_open", userId: SYSTEM_USER }]);
  const open = got.length > 0 ? socPlain(got[0].value).items || {} : {};
  Object.keys(open).forEach(function (id) {
    const a = crewAccRead(nk, worldId, String(open[id])).items[id];
    if (!a || a.state !== "open" || now >= Number(a.closes)) {
      crewAccSettle(nk, worldId, String(open[id]), id, true);
      if (!a) {
        socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_accuse_open", edit: function (v) { delete (v.items || {})[id]; } }]);
      }
    }
  });
}
