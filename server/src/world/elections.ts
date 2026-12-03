// Elections and bounded powers (DR-032, ₹0 code per D-203). Decision D-199.
//
// Each island of a World elects a Mayor and a Police Commissioner every cycle (28 days, data):
//   days 0–7 nominations → 7–14 campaign → day 14 voting (24 h; admins can extend it) → count → results apply at the
//   next night's start (AC7) → term until the next results.
//   election_status {world_id, island}       → {cycle, phase, ends_at, candidates, officials, results, settings, recall}
//   election_nominate {world_id, island, office}     Trust Level ≥ 3, reputation ≥ 50, no ban, on that island (AC1)
//   campaign_post {world_id, island, kind: poster | speech, text}   candidates; safetyCheck + no real-world politics (AC8, AC9)
//   campaign_report {world_id, island, candidate, item}   3 reports remove an item; moderators see a report
//   vote_cast {world_id, island, office, candidate}  one vote per character per office per cycle; secret (AC2)
//   official_action {world_id, island, action, value}  a fixed menu of bounded settings, publicly logged (AC4, AC5)
//   recall_petition {world_id, island, office}  20 % of the last vote's voters → a 24 h recall vote (AC6)
//   recall_vote {world_id, island, office, remove}
//   election_extend {world_id, island, hours, reason}  (admins) election-night server trouble
// Secret ballot: ballots live in a server-only record (moderators can audit); players only ever see counts. At the
// count, eligibility is checked again and votes from accounts sharing a phone (B-29) count once (AC1, AC3). A tie goes
// to a runoff the next night. An official inactive for 7 days is replaced by the deputy (the runner-up).

const ELECTION_OFFICES = ["mayor", "commissioner"];
const ELECTION_CYCLE_DAYS = 28;
const ELECTION_POWERS: { [action: string]: { office: string; min?: number; max?: number; district?: boolean } } = {
  crew_tax: { office: "mayor", min: 0, max: 10 }, toll: { office: "mayor", min: 0, max: 15 }, curfew: { office: "mayor", district: true },
  rebuild_priority: { office: "mayor", district: true }, patrol_focus: { office: "commissioner", district: true },
  bounty_budget: { office: "commissioner", min: 0, max: 20000 }, response_time: { office: "commissioner", min: -1, max: 1 },
};
const ELECTION_DISTRICTS = ["docks", "market", "old_port", "harbour", "rail", "temple", "gold_souk", "glass_towers", "harbour_free_zone", "old_forts", "highway_nine", "oasis_quarter"];
// AC9: real-world politics, religions and castes are not part of the game. A word list + reports + moderators.
const ELECTION_BLOCKED = /\b(bjp|congress|aap|tmc|dmk|shiv ?sena|rss|modi|gandhi|kejriwal|yogi|mamata|rahul|amit shah|hindu|muslim|islam|christian|sikh|jain|buddhist|hindutva|brahmin|dalit|kshatriya|vaishya|shudra|caste|jati|mandir|masjid|church|gurdwara|pakistan|china|election commission|evm)\b/i;

function electionKey(worldId: string, island: string): string {
  return worldId + "_election_" + island;
}

function electionRead(nk: nkruntime.Nakama, worldId: string, island: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: electionKey(worldId, island), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

// The phase of a cycle at a time (pure).
function electionPhase(e: { [key: string]: any }, now: number): { phase: string; endsAt: number } {
  const s = Number(e.startAt || 0);
  const d = SOC_DAY_MS;
  const voteEnd = s + 15 * d + Number(e.extendMs || 0);
  if (!s) { return { phase: "none", endsAt: 0 }; }
  if (e.runoffUntil && now < Number(e.runoffUntil)) { return { phase: "runoff", endsAt: Number(e.runoffUntil) }; }
  if (now < s + 7 * d) { return { phase: "nominations", endsAt: s + 7 * d }; }
  if (now < s + 14 * d) { return { phase: "campaign", endsAt: s + 14 * d }; }
  if (now < voteEnd) { return { phase: "voting", endsAt: voteEnd }; }
  return { phase: "counted", endsAt: s + ELECTION_CYCLE_DAYS * d };
}

function electionIsland(ch: { [key: string]: any } | null): string {
  return ch ? String(ch.island || "kalapur") : "";
}

function electionEligible(nk: nkruntime.Nakama, user: string, worldId: string, island: string): boolean {
  const ch = wldChar(nk, user, worldId);
  const f = socTrustFacts(nk, user);
  return !!ch && electionIsland(ch) === island && Number(ch.reputation || 0) >= 50 && socLevelFromFacts(f) >= 3 && !f.banned && !f.restricted;
}

// Starts (or rolls over) the cycle; applies pending results at the next night's start; deputies for inactive officials.
function electionAdvance(nk: nkruntime.Nakama, worldId: string, island: string, now: number): { [key: string]: any } {
  const w = wldRecord(nk, worldId);
  if (!w) {
    return {};
  }
  let e = electionRead(nk, worldId, island);
  if (!e.startAt || now >= Number(e.startAt) + ELECTION_CYCLE_DAYS * SOC_DAY_MS) {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
      if (v.startAt && now < Number(v.startAt) + ELECTION_CYCLE_DAYS * SOC_DAY_MS) { return; }
      v.cycle = Number(v.cycle || 0) + 1;
      v.startAt = v.startAt ? Number(v.startAt) + ELECTION_CYCLE_DAYS * SOC_DAY_MS : now;
      v.candidates = {}; v.results = null; v.extendMs = 0; v.runoffUntil = 0; v.runoff = null; v.pending = null; v.counted = false;
      v.officials = v.officials || {}; v.settings = v.settings || {}; v.recall = {};
    } }]);
    e = electionRead(nk, worldId, island);
  }
  const ph = electionPhase(e, now);
  if ((ph.phase === "counted" && !e.counted) || (e.runoff && !e.runoffCounted && now >= Number(e.runoffUntil))) {
    electionCount(nk, worldId, island, now);
    e = electionRead(nk, worldId, island);
  }
  if (e.pending && now >= Number(e.pending.applyAt)) {
    // AC7: one write puts every result in place at the next night's start.
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
      if (!v.pending || now < Number(v.pending.applyAt)) { return; }
      Object.keys(v.pending.officials).forEach(function (o) { v.officials[o] = v.pending.officials[o]; });
      v.pending = null;
    } }]);
    wldAppend(nk, worldId, [{ type: "election_result", at: now, by: "election", visibility: "public", actors: [], data: { island: island, cycle: e.cycle } }]);
    e = electionRead(nk, worldId, island);
  }
  // Deputies: an official who hasn't been seen for 7 days is replaced by the runner-up.
  ELECTION_OFFICES.forEach(function (o) {
    const off = (e.officials || {})[o];
    if (!off || !off.user) { return; }
    const ch = wldChar(nk, off.user, worldId);
    if (ch && now - Number(ch.lastSeen || 0) > 7 * SOC_DAY_MS && off.deputy) {
      socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
        if (v.officials[o] && v.officials[o].user === off.user) { v.officials[o] = { user: off.deputy, deputy: "", since: now, by: "deputy" }; }
      } }]);
      electionLog(nk, worldId, island, o, "deputy_took_over", "");
    }
  });
  return electionRead(nk, worldId, island);
}

function electionLog(nk: nkruntime.Nakama, worldId: string, island: string, office: string, action: string, value: any): void {
  wldAppend(nk, worldId, [{ type: "official_action", at: socNow(), by: "election", visibility: "public", actors: [], data: { island: island, office: office, action: action, value: value } }]);
}

// The count (AC1, AC3): eligibility again, one vote per phone, ties → a runoff the next night.
function electionCount(nk: nkruntime.Nakama, worldId: string, island: string, now: number): void {
  const e = electionRead(nk, worldId, island);
  const runoff = !!e.runoff;
  const bkey = worldId + "_ballots_" + island + "_" + e.cycle + (runoff ? "_runoff" : "");
  const got = nk.storageRead([{ collection: "ballots", key: bkey, userId: SYSTEM_USER }]);
  const ballots: any[] = got.length > 0 ? socPlain(got[0].value).items || [] : [];
  const results: { [office: string]: any } = {};
  let voided = 0;
  const offices = runoff ? Object.keys(e.runoff) : ELECTION_OFFICES;
  offices.forEach(function (o) {
    const counted: string[] = [];
    const tally: { [c: string]: number } = {};
    ballots.filter(function (b) { return b.office === o; }).forEach(function (b) {
      const eligible = electionEligible(nk, b.candidate, worldId, island);
      const alt = counted.some(function (u) { return socSameDevice(nk, u, b.voter); });
      if (!eligible || alt) { voided++; return; }
      counted.push(b.voter);
      tally[b.candidate] = Number(tally[b.candidate] || 0) + 1;
    });
    const order = Object.keys(tally).sort(function (a, b) { return tally[b] - tally[a]; });
    results[o] = { counts: tally, winner: order[0] || "", deputy: order[1] || "", tie: order.length > 1 && tally[order[0]] === tally[order[1]], voters: counted.length };
  });
  const ties = Object.keys(results).filter(function (o) { return results[o].tie && !runoff; });
  const w = wldRecord(nk, worldId);
  const nextNight = w ? nightStartOf(w, nightAt(w, now).night + 1) : now;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    if (runoff) { v.runoffCounted = true; } else { v.counted = true; }
    v.results = Object.assign(v.results || {}, results);
    v.voided = Number(v.voided || 0) + voided;
    if (ties.length > 0) {
      v.runoff = {};
      ties.forEach(function (o) { const top = Math.max.apply(null, Object.keys(results[o].counts).map(function (c) { return results[o].counts[c]; }));
        v.runoff[o] = Object.keys(results[o].counts).filter(function (c) { return results[o].counts[c] === top; }); });
      v.runoffUntil = nextNight + SOC_DAY_MS;       // the runoff votes the next night
      v.runoffCounted = false;
    }
    const decided: { [o: string]: any } = {};
    Object.keys(results).forEach(function (o) {
      if (results[o].winner && (runoff || !results[o].tie)) { decided[o] = { user: results[o].winner, deputy: results[o].deputy, since: nextNight }; }
    });
    if (Object.keys(decided).length > 0) { v.pending = { officials: Object.assign((v.pending || {}).officials || {}, decided), applyAt: nextNight }; }
  } }]);
}

function rpcElectionStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const now = socNow();
  const e = electionAdvance(nk, worldId, island, now);
  if (!e.startAt) {
    throw socError("No such World.", 5);
  }
  const ph = electionPhase(e, now);
  const name = function (u: string) { return u ? String(socRead(nk, u, "profile").username || "a former player") : ""; };
  const cands: any[] = [];
  Object.keys(e.candidates || {}).forEach(function (o) {
    Object.keys(e.candidates[o]).forEach(function (u) {
      const c = e.candidates[o][u];
      cands.push({ office: o, user_id: u, name: name(u), items: (c.items || []).filter(function (i: any) { return !i.removed; }).map(function (i: any) { return { id: i.id, kind: i.kind, text: i.text }; }) });
    });
  });
  const officials: { [o: string]: string } = {};
  ELECTION_OFFICES.forEach(function (o) { officials[o] = name(((e.officials || {})[o] || {}).user || ""); });
  const results = e.results ? Object.keys(e.results).reduce(function (acc: any, o) {
    acc[o] = Object.keys(e.results[o].counts).map(function (u) { return { name: name(u), votes: e.results[o].counts[u] }; });   // counts only (AC2)
    return acc;
  }, {}) : null;
  return JSON.stringify({ cycle: e.cycle, phase: ph.phase, ends_at: ph.endsAt, candidates: cands, officials: officials, results: results,
    runoff: e.runoff || null, settings: e.settings || {}, recall: Object.keys(e.recall || {}).reduce(function (acc: any, o) {
      acc[o] = { signatures: (e.recall[o].signers || []).length, vote_until: e.recall[o].voteUntil || 0 }; return acc; }, {}) });
}

function rpcElectionNominate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const office = String(req.office || "");
  const e = electionAdvance(nk, worldId, island, socNow());
  if (ELECTION_OFFICES.indexOf(office) < 0 || electionPhase(e, socNow()).phase !== "nominations") {
    throw socError("Nominations aren't open.", 7);
  }
  if (!electionEligible(nk, me, worldId, island)) {
    throw socError("Standing for office needs Trust Level 3, reputation 50 and a clean record on this island.", 7);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    v.candidates = v.candidates || {};
    ELECTION_OFFICES.forEach(function (o) { if (v.candidates[o]) { delete v.candidates[o][me]; } });   // one office at a time
    v.candidates[office] = v.candidates[office] || {};
    v.candidates[office][me] = { at: socNow(), items: [] };
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcCampaignPost(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const kind = req.kind === "speech" ? "speech" : "poster";
  const raw = String(req.text || "").replace(/\s+/g, " ").trim();
  const e = electionAdvance(nk, worldId, island, socNow());
  const office = ELECTION_OFFICES.filter(function (o) { return ((e.candidates || {})[o] || {})[me]; })[0];
  const ph = electionPhase(e, socNow()).phase;
  if (!office || (ph !== "nominations" && ph !== "campaign")) {
    throw socError("Only candidates can campaign, before voting starts.", 7);
  }
  if (raw === "" || raw.length > (kind === "speech" ? 400 : 80)) {
    throw socError("Bad request.", 3);
  }
  if (ELECTION_BLOCKED.test(raw)) {
    throw socError("Keep campaigns about the game: no real-world politics, religions or castes.", 3);   // AC9
  }
  const safe = safetyCheck(raw, { shieldContacts: true, filter: "strict" });
  if (safe.review.length > 0 || safe.scam.length > 0 || safe.contactHidden || safe.text !== raw) {
    throw socError("That can't be posted.", 3);   // AC8
  }
  const id = nk.uuidv4();
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    const c = v.candidates[office][me];
    c.items = (c.items || []).concat([{ id: id, kind: kind, text: raw, at: socNow(), reports: [] }]).slice(-10);
  } }]);
  return JSON.stringify({ ok: true, item_id: id });
}

function rpcCampaignReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const cand = socUserIdFrom(req, "candidate");
  let removed = false;
  let text = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    removed = false;
    ELECTION_OFFICES.forEach(function (o) {
      const c = ((v.candidates || {})[o] || {})[cand];
      (c ? c.items : []).forEach(function (i: any) {
        if (i.id !== String(req.item || "") || i.removed) { return; }
        i.reports = (i.reports || []).filter(function (u: string) { return u !== me; }).concat([me]);
        if (i.reports.length >= 3) { i.removed = true; removed = true; text = i.text; }
      });
    });
  } }]);
  if (removed) {
    const rid = nk.uuidv4();
    nk.storageWrite([{ collection: REPORTS, key: rid, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: { id: rid, reporter: me, target: cand,
      category: "hate", priority: "normal", matchId: "", note: text.substring(0, 500), source: "campaign", createdAt: socNow(), status: "open" } }]);
  }
  return JSON.stringify({ ok: true, removed: removed });
}

function rpcVoteCast(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRequireNoBan(nk, me, "world");
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const office = String(req.office || "");
  const cand = socUserIdFrom(req, "candidate");
  const now = socNow();
  const e = electionAdvance(nk, worldId, island, now);
  const ph = electionPhase(e, now).phase;
  const runoff = ph === "runoff";
  if ((ph !== "voting" && !runoff) || (runoff && !(e.runoff || {})[office])) {
    throw socError("Voting isn't open.", 7);
  }
  if (electionIsland(wldChar(nk, me, worldId)) !== island) {
    throw socError("You can vote on the island where your character lives.", 7);
  }
  const allowed = runoff ? e.runoff[office] : Object.keys((e.candidates || {})[office] || {});
  if (allowed.indexOf(cand) < 0) {
    throw socError("Bad request.", 3);
  }
  const bkey = worldId + "_ballots_" + island + "_" + e.cycle + (runoff ? "_runoff" : "");
  let dup = false;
  socUpdate(nk, [{ collection: "ballots", userId: SYSTEM_USER, key: bkey, edit: function (v) {
    v.items = socIsArray(v.items) ? v.items : [];
    dup = v.items.some(function (b: any) { return b.voter === me && b.office === office; });
    if (!dup) { v.items.push({ voter: me, office: office, candidate: cand, at: now }); }   // server-only (AC2)
  } }]);
  if (dup) {
    throw socError("You've already voted for this office.", 7);
  }
  return JSON.stringify({ ok: true });
}

function electionOfficeOf(e: { [key: string]: any }, me: string): string {
  return ELECTION_OFFICES.filter(function (o) { return ((e.officials || {})[o] || {}).user === me; })[0] || "";
}

function rpcOfficialAction(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const action = String(req.action || "");
  const e = electionAdvance(nk, worldId, island, socNow());
  const office = electionOfficeOf(e, me);
  const p = ELECTION_POWERS[action];
  if (!p || office !== p.office) {
    throw socError("That isn't one of your powers.", 7);   // AC4: a fixed menu; nothing bans, mutes or reads private data
  }
  let value: any = null;
  if (p.district) {
    const d = String((req.value || {}).district || req.value || "");
    if (ELECTION_DISTRICTS.indexOf(d) < 0) { throw socError("Bad request.", 3); }
    value = action === "curfew" ? { district: d, on: (req.value || {}).on !== false } : d;
  } else {
    const n = Math.round(Number(req.value));
    if (!(n >= Number(p.min) && n <= Number(p.max))) { throw socError("That's outside the allowed range.", 3); }
    value = n;
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    v.settings = v.settings || {};
    if (action === "curfew") {
      const cur: string[] = (v.settings.curfews || []).filter(function (x: string) { return x !== value.district; });
      v.settings.curfews = value.on ? cur.concat([value.district]).slice(-2) : cur;   // at most 2 districts
    } else {
      v.settings[action] = value;
    }
  } }]);
  if (action === "toll") {                            // DR-030's pass tax follows the Mayor
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_treasury", edit: function (v) { v.tax_rate = value; } }]);
  }
  electionLog(nk, worldId, island, office, action, value);   // AC5
  return JSON.stringify({ ok: true });
}

function rpcRecallPetition(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const office = String(req.office || "");
  const now = socNow();
  const e = electionAdvance(nk, worldId, island, now);
  if (!((e.officials || {})[office] || {}).user || electionIsland(wldChar(nk, me, worldId)) !== island) {
    throw socError("Bad request.", 3);
  }
  const voters = Number(((e.results || {})[office] || {}).voters || 0);
  let started = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    v.recall = v.recall || {};
    const r = v.recall[office] || { signers: [], votes: {} };
    if (r.voteUntil) { return; }
    if (r.signers.indexOf(me) < 0) { r.signers.push(me); }
    if (r.signers.length * 100 >= Math.max(1, voters) * 20) { r.voteUntil = now + SOC_DAY_MS; started = true; }   // AC6: 20 %
    v.recall[office] = r;
  } }]);
  if (started) {
    electionLog(nk, worldId, island, office, "recall_vote_started", "");
  }
  return JSON.stringify({ ok: true, vote_started: started });
}

function rpcRecallVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const office = String(req.office || "");
  const now = socNow();
  const e = electionAdvance(nk, worldId, island, now);
  const r = (e.recall || {})[office];
  if (!r || !r.voteUntil || now >= Number(r.voteUntil) || electionIsland(wldChar(nk, me, worldId)) !== island) {
    throw socError("Voting isn't open.", 7);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
    const x = v.recall[office];
    if (x && !Object.keys(x.votes).some(function (u) { return socSameDevice(nk, u, me) && u !== me; })) { x.votes[me] = req.remove === true; }
  } }]);
  return JSON.stringify({ ok: true });
}

// Recall results (from the World tick): a majority to remove → the deputy takes office.
function electionRecallTick(nk: nkruntime.Nakama, worldId: string, island: string, now: number): void {
  const e = electionRead(nk, worldId, island);
  ELECTION_OFFICES.forEach(function (o) {
    const r = (e.recall || {})[o];
    if (!r || !r.voteUntil || now < Number(r.voteUntil)) { return; }
    const yes = Object.keys(r.votes).filter(function (u) { return r.votes[u] === true; }).length;
    const remove = yes * 2 > Object.keys(r.votes).length;
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) {
      if (!v.recall[o] || !v.recall[o].voteUntil) { return; }
      if (remove && v.officials[o]) { v.officials[o] = { user: v.officials[o].deputy || "", deputy: "", since: now, by: "recall" }; }
      delete v.recall[o];
    } }]);
    electionLog(nk, worldId, island, o, remove ? "recalled" : "recall_failed", "");
  });
}

function rpcElectionExtend(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const island = String(req.island || "kalapur");
  const hours = Math.max(1, Math.min(24, Math.floor(Number(req.hours) || 0)));
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: electionKey(worldId, island), edit: function (v) { v.extendMs = Number(v.extendMs || 0) + hours * 3600000; } }]);
  socAudit(nk, admin, "election_extend", { world: worldId, island: island, hours: hours, reason: String(req.reason || "").substring(0, 200) });
  return JSON.stringify({ ok: true });
}

// From the World tick.
function wldElectionsTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  ["kalapur"].concat((wldRecord(nk, worldId) || {}).phase === "after_drift" ? ["al_sahra"] : []).forEach(function (island) {
    electionAdvance(nk, worldId, island, now);
    electionRecallTick(nk, worldId, island, now);
  });
}
