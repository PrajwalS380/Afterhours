// The World's choice: the Chain's ending vote (DR-047, ₹0 code per D-203). Decision D-1011.
//
//   ending_open {world_id, final_at}  (admins / servers) schedules the Final Night; the vote opens 7 days before it and
//                                     the weights and thresholds are frozen and published at that moment (AC2)
//   ending_rules {world_id}           → options, weights, eligibility, the schedule (public, before anyone votes)
//   ending_vote {world_id, option: stop | control | let_run}   one secret vote per character with Trust Level ≥ 2 and
//                                     30+ days in the World (AC1); you may change it until the vote closes
//   ending_siege {world_id, holder: resistance | syndicate | none, final?, top?: [user ids]}   SERVERS ONLY: the final
//                                     siege's state (edge case: a crash uses the last saved state)
//   ending_compute {world_id}         (admins / maintenance) once, after the Final Night: alt signals void votes, then
//                                     outcome = weighted vote share + faction points + siege points (AC3); ties go to
//                                     the siege (AC4); stored create-only
//   ending_get {world_id}             → state, rules and, once revealed, the result: shares, points, margin, the engine
//                                     holder and opted-in top contributors; never anyone's vote (AC5)
//   ending_postpone {world_id, hours, reason}   (admins) delays the reveal for technical reasons; can't change it (AC6)

const ENDING_OPTIONS = ["stop", "control", "let_run"];
const ENDING_SIDE: { [holder: string]: string } = { resistance: "stop", syndicate: "control", none: "let_run" };
const ENDING_RULES = { weights: { vote: 50, faction: 25, siege: 25 }, minTrust: 2, minDays: 30, voteDays: 7 };
const ENDING_BALLOTS = "ballots";

function endingKey(worldId: string): string {
  return worldId + "_ending";
}

function endingRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: endingKey(worldId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function endingResult(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_ending_result", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

// The rules can be tuned in remote config until the vote opens; then the copy in the World is what counts (AC2).
function endingRulesNow(nk: nkruntime.Nakama): { [key: string]: any } {
  const o = socTuning(nk).ending_weights || {};
  const w = { vote: socTuneNum(o.vote, ENDING_RULES.weights.vote, 0, 100), faction: socTuneNum(o.faction, ENDING_RULES.weights.faction, 0, 100),
    siege: socTuneNum(o.siege, ENDING_RULES.weights.siege, 0, 100) };
  if (w.vote + w.faction + w.siege !== 100) { w.vote = 50; w.faction = 25; w.siege = 25; }
  return { weights: w, minTrust: ENDING_RULES.minTrust, minDays: ENDING_RULES.minDays };
}

function rpcEndingOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { socRequireAdmin(ctx, nk); }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const finalAt = Math.floor(Number(req.final_at) || 0);
  const now = socNow();
  if (!wldRecord(nk, worldId) || finalAt < now + ENDING_RULES.voteDays * SOC_DAY_MS) {
    throw socError("Bad request.", 3);
  }
  try {
    nk.storageWrite([{ collection: WORLD_STATE, key: endingKey(worldId), userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
      value: { finalAt: finalAt, opensAt: finalAt - ENDING_RULES.voteDays * SOC_DAY_MS, rules: null, siege: null, revealAt: finalAt } }]);
  } catch (e) {
    throw socError("The ending is already scheduled.", 6);
  }
  return JSON.stringify({ ok: true, opens_at: finalAt - ENDING_RULES.voteDays * SOC_DAY_MS });
}

// Frozen at the first look after the vote opens (published to everyone through ending_rules / ending_get).
function endingFreeze(nk: nkruntime.Nakama, worldId: string, now: number): { [key: string]: any } | null {
  const e = endingRead(nk, worldId);
  if (!e || e.rules || now < e.opensAt) { return e; }
  const rules = endingRulesNow(nk);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: endingKey(worldId), edit: function (v) { if (!v.rules) { v.rules = rules; v.frozenAt = now; } } }]);
  return endingRead(nk, worldId);
}

function endingView(e: { [key: string]: any }, nk: nkruntime.Nakama): { [key: string]: any } {
  return { options: ENDING_OPTIONS, rules: e.rules || endingRulesNow(nk), frozen: !!e.rules, opens_at: e.opensAt, final_at: e.finalAt };
}

function rpcEndingRules(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const worldId = String(parseJson(payload).world_id || "");
  const e = endingFreeze(nk, worldId, socNow());
  if (!e) { throw socError("No ending is scheduled yet.", 5); }
  return JSON.stringify(endingView(e, nk));
}

function endingEligible(nk: nkruntime.Nakama, user: string, worldId: string, at: number): boolean {
  const ch = wldChar(nk, user, worldId);
  return !!ch && at - Number(ch.created || at) >= ENDING_RULES.minDays * SOC_DAY_MS && socTrustLevel(nk, user) >= ENDING_RULES.minTrust;
}

function rpcEndingVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const option = String(req.option || "");
  const now = socNow();
  const e = endingFreeze(nk, worldId, now);
  if (!e || now < e.opensAt || now >= e.finalAt || endingResult(nk, worldId)) {
    throw socError("The vote isn't open.", 9);
  }
  if (ENDING_OPTIONS.indexOf(option) < 0) { throw socError("Bad request.", 3); }
  if (!endingEligible(nk, me, worldId, e.opensAt)) {
    throw socError("You can vote with Trust Level 2 and 30 days in this World.", 7);   // AC1
  }
  // Secret ballot: the ballot box is server-only and separate from the World's public state.
  socUpdate(nk, [{ collection: ENDING_BALLOTS, userId: SYSTEM_USER, key: worldId + "_ending", edit: function (v) {
    v.items = v.items || {};
    v.items[me] = { option: option, at: v.items[me] ? v.items[me].at : now };
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcEndingSiege(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { throw socError("Servers only.", 7); }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const holder = String(req.holder || "");
  if (!endingRead(nk, worldId) || ENDING_SIDE[holder] === undefined) { throw socError("Bad request.", 3); }
  const top: string[] = (socIsArray(req.top) ? req.top : []).map(function (x: any) { return String(x); }).slice(0, 10);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: endingKey(worldId), edit: function (v) {
    if (v.siege && v.siege.final) { return; }                 // the final result can't be overwritten
    v.siege = { holder: holder, final: req.final === true, top: top, at: socNow() };
  } }]);
  return JSON.stringify({ ok: true });
}

// The pure count (AC3, AC4): shares are percentages of counted votes; faction points from the Syndicate's average
// district influence (DR-080); siege points to the engine holder's option.
function endingOutcome(counts: { [o: string]: number }, synd: number, holder: string, w: { [k: string]: number }): { [key: string]: any } {
  const total = ENDING_OPTIONS.reduce(function (s, o) { return s + Number(counts[o] || 0); }, 0);
  const score: { [o: string]: number } = {};
  ENDING_OPTIONS.forEach(function (o) {
    const share = total > 0 ? Number(counts[o] || 0) / total : 0;
    const faction = o === "control" ? synd : o === "stop" ? 1 - synd : 0;
    score[o] = Math.round((share * w.vote + faction * w.faction + (ENDING_SIDE[holder] === o ? w.siege : 0)) * 100) / 100;
  });
  const order = ENDING_OPTIONS.slice().sort(function (a, b) {
    return score[b] - score[a] || (a === ENDING_SIDE[holder] ? -1 : b === ENDING_SIDE[holder] ? 1 : 0);   // ties → the siege
  });
  return { winner: order[0], scores: score, margin: Math.round((score[order[0]] - score[order[1]]) * 100) / 100,
    tie_broken_by_siege: score[order[0]] === score[order[1]] };
}

// AC1: eligibility again and one vote per phone (the earliest), before anything is counted. Also used by the Steered
// Chain's Drift votes (DR-083).
function endingCount(nk: nkruntime.Nakama, ballots: { [u: string]: any }, worldId: string, opensAt: number):
  { counted: string[]; counts: { [o: string]: number }; voided: number } {
  const counted: string[] = [];
  const counts: { [o: string]: number } = {};
  let voided = 0;
  Object.keys(ballots).sort(function (a, b) { return ballots[a].at - ballots[b].at || (a < b ? -1 : 1); }).forEach(function (u) {
    const alt = counted.some(function (c) { return socSameDevice(nk, c, u); });
    if (alt || !endingEligible(nk, u, worldId, opensAt) || hasBan(nk, u, "all")) { voided++; return; }
    counted.push(u);
    counts[ballots[u].option] = Number(counts[ballots[u].option] || 0) + 1;
  });
  return { counted: counted, counts: counts, voided: voided };
}

function rpcEndingCompute(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { socRequireAdmin(ctx, nk); }
  const worldId = String(parseJson(payload).world_id || "");
  const now = socNow();
  const e = endingFreeze(nk, worldId, now);
  if (!e || now < e.finalAt || !e.rules) { throw socError("The Final Night isn't over yet.", 9); }
  const done = endingResult(nk, worldId);
  if (done) { return JSON.stringify({ ok: true, already: true }); }
  const got = nk.storageRead([{ collection: ENDING_BALLOTS, key: worldId + "_ending", userId: SYSTEM_USER }]);
  const ballots: { [u: string]: any } = got.length > 0 ? socPlain(got[0].value).items || {} : {};
  const tally = endingCount(nk, ballots, worldId, e.opensAt);
  const counted = tally.counted;
  const counts = tally.counts;
  const voided = tally.voided;
  const s = syndRead(nk, worldId);
  const synd = CAL_DISTRICTS.reduce(function (sum, d) { return sum + Number(s.influence[d] || 0); }, 0) / (CAL_DISTRICTS.length * 100);
  const holder = e.siege ? String(e.siege.holder) : "none";   // edge case: a crashed siege uses its last saved state
  const out = endingOutcome(counts, synd, holder, e.rules.weights);
  const total = counted.length;
  const result = { winner: out.winner, scores: out.scores, margin: out.margin, tie_broken_by_siege: out.tie_broken_by_siege,
    shares: ENDING_OPTIONS.map(function (o) { return { option: o, percent: total > 0 ? Math.round(Number(counts[o] || 0) * 1000 / total) / 10 : 0 }; }),
    voters: total, voided: voided, faction_syndicate: Math.round(synd * 100), siege_holder: holder, siege_final: !!(e.siege && e.siege.final),
    top: e.siege ? e.siege.top || [] : [], rules: e.rules, at: now };
  try {
    // AC3: once, immutable.
    nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_ending_result", userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0, value: result }]);
  } catch (err) {
    return JSON.stringify({ ok: true, already: true });
  }
  return JSON.stringify({ ok: true, winner: out.winner });
}

function rpcEndingGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const worldId = String(parseJson(payload).world_id || "");
  const now = socNow();
  const e = endingFreeze(nk, worldId, now);
  if (!e) { throw socError("No ending is scheduled yet.", 5); }
  const out: { [key: string]: any } = endingView(e, nk);
  out.state = now < e.opensAt ? "scheduled" : now < e.finalAt ? "voting" : "counting";
  const r = endingResult(nk, worldId);
  out.reveal_at = e.revealAt;
  if (r && now >= Number(e.revealAt)) {
    out.state = "decided";
    // AC5: results and margins; never a single vote. Top contributors only with their hall-of-fame opt-in (DR-024).
    out.result = { winner: r.winner, scores: r.scores, margin: r.margin, shares: r.shares, voters: r.voters, voided: r.voided,
      faction_syndicate: r.faction_syndicate, siege_holder: r.siege_holder, tie_broken_by_siege: r.tie_broken_by_siege,
      top: (r.top || []).filter(function (u: string) { return socRead(nk, u, "history").statue === true; })
        .map(function (u: string) { return String(socRead(nk, u, "profile").username || ""); }).filter(function (n: string) { return n !== ""; }) };
  }
  if (ctx.userId) {
    const b = nk.storageRead([{ collection: ENDING_BALLOTS, key: worldId + "_ending", userId: SYSTEM_USER }]);
    const mine = b.length > 0 ? (socPlain(b[0].value).items || {})[ctx.userId] : null;
    out.my_vote = mine ? mine.option : "";            // only your own
  }
  return JSON.stringify(out);
}

function rpcEndingPostpone(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const hours = Math.max(1, Math.min(72, Math.floor(Number(req.hours) || 0)));
  const reason = String(req.reason || "").substring(0, 200);
  if (!endingRead(nk, worldId) || reason === "") { throw socError("Bad request.", 3); }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: endingKey(worldId), edit: function (v) {
    v.revealAt = Math.max(Number(v.revealAt), socNow()) + hours * 60 * 60 * 1000;   // AC6: later, never different
  } }]);
  socAudit(nk, String(ctx.userId), "ending_postpone", { world: worldId, hours: hours, reason: reason });
  return JSON.stringify({ ok: true });
}
