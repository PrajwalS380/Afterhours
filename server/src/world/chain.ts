// Chain types and the Drift vote (DR-083, ₹0 code per D-203). Decision D-1013.
//
//   chain_start {from_world, world_id}   (admins, audited) → {ok, type}   the new Chain's type follows from the old
//                                        World's decided ending (DR-047): stop → Still, let run → Wild, control → Steered,
//                                        or Syndicate-ruled when the Syndicate won control (siege held by the Syndicate
//                                        or its influence 50 %+). Stored once per World (AC1). A Syndicate-ruled World
//                                        starts occupied (every district's Syndicate influence at the rules' level).
//   chain_get {world_id, seen?}          → {type, reason, rules, schedule, vote, intro}   everyone: the type and the ending
//                                        that caused it (AC5); `intro` is true until the player sends seen: true
//   chain_vote_open {world_id, options: [a, b], days?}  (admins) → {ok, chapter} | {interval: true, missing}
//                                        Steered only. Every destination needs ready content (a valid season template,
//                                        AC4); otherwise the chapter is an interval season (Case Files and events)
//   chain_vote {world_id, option}        → {ok}   DR-047 rules: Trust Level 2 and 30 days in the World, one secret vote
//                                        (changeable while open); alts on one phone and banned voters are voided (AC2, AC6)
//   chain_siege {world_id, holder, final?}  SERVERS ONLY: the Drift siege; a crash keeps the last saved state
//   chain_vote_compute {world_id}        (admins or servers) after it closes → {ok}   once, create-only
// Scoring: vote share × vote weight + siege holder × siege weight (frozen when the vote opens; config
// `chain_vote_weights`, default 60 / 40). Low turnout (edge case): below `min_turnout` voters the vote counts less and
// the siege gets the rest. Ties go to the siege holder, then to the first listed option. Counts are public; votes never.
// Type rules are data (AC3), remote config `chain_types` overrides any field: Wild Drifts every 42 days with disasters ×2.

const CHAIN_TYPES: { [type: string]: { [key: string]: any } } = {
  still: { drifts: false, drift_every_days: 0, disaster_mult: 1, drift_vote: false, occupied: 0, focus: { wars: 1.5, elections: 1.5, economy: 1.25 } },
  steered: { drifts: true, drift_every_days: 0, disaster_mult: 1, drift_vote: true, occupied: 0, focus: {} },
  wild: { drifts: true, drift_every_days: 42, disaster_mult: 2, drift_vote: false, occupied: 0, focus: {} },
  syndicate: { drifts: false, drift_every_days: 0, disaster_mult: 1, drift_vote: false, occupied: 70, focus: { liberation: 1 } },
};
const CHAIN_SYND_WIN = 0.5;                        // Syndicate influence share that makes "control" a Syndicate win
const CHAIN_VOTE_DEFAULT = { vote: 60, siege: 40, min_turnout: 20 };
const CHAIN_DESTINATIONS_DEFAULT = [
  { id: "tidewater_reach", template: "tidewater" },
  { id: "ember_shoals", template: "ember_shoals" },
  { id: "glass_atoll", template: "glass_atoll" },
];

function chainKey(worldId: string, part: string): string {
  return worldId + "_" + part;
}

function chainState(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } | null {
  if (!wldIdOk(worldId)) {
    return null;
  }
  const got = nk.storageRead([{ collection: WORLD_STATE, key: chainKey(worldId, "chain"), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function chainVoteRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: chainKey(worldId, "chain_vote"), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : { chapter: 0, state: "none" };
}

// The ending → type mapping (pure).
function chainTypeFor(result: { [key: string]: any }): string {
  if (result.winner === "stop") { return "still"; }
  if (result.winner === "let_run") { return "wild"; }
  return result.siege_holder === "syndicate" || Number(result.faction_syndicate || 0) >= CHAIN_SYND_WIN * 100 ? "syndicate" : "steered";
}

// AC3: the type's rules, with any remote-config overrides (clamped).
function chainRules(nk: nkruntime.Nakama, type: string): { [key: string]: any } {
  const base = CHAIN_TYPES[type] || CHAIN_TYPES.still;
  const o = socTuneObj(socTuneObj(socTuning(nk).chain_types)[type]);
  return {
    drifts: o.drifts === undefined ? base.drifts : o.drifts === true,
    drift_every_days: socTuneNum(o.drift_every_days, base.drift_every_days, 0, 365),
    disaster_mult: socTuneNum(o.disaster_mult, base.disaster_mult, 0, 5),
    drift_vote: base.drift_vote,
    occupied: socTuneNum(o.occupied, base.occupied, 0, 100),
    focus: base.focus,
  };
}

// AC1: what the type means for the content schedule right now.
function chainSchedule(st: { [key: string]: any }, rules: { [key: string]: any }, now: number): { [key: string]: any } {
  const out: { [key: string]: any } = { drifts: rules.drifts, disaster_mult: rules.disaster_mult, focus: rules.focus };
  if (rules.drifts && rules.drift_every_days > 0) {
    const every = rules.drift_every_days * SOC_DAY_MS;
    const k = Math.max(1, Math.floor((now - Number(st.started)) / every) + 1);
    out.next_drift_at = Number(st.started) + k * every;
  }
  if (rules.drift_vote) { out.drift_by = "vote"; }
  if (rules.occupied > 0) { out.arc = "liberation"; }
  return out;
}

function chainDestinations(nk: nkruntime.Nakama): { id: string; template: string }[] {
  const raw = socTuning(nk).chain_destinations;
  const list = socIsArray(raw) ? raw : CHAIN_DESTINATIONS_DEFAULT;
  return list.filter(function (d: any) { return d && /^[a-z0-9_]{1,40}$/.test(String(d.id)); }).slice(0, 20)
    .map(function (d: any) { return { id: String(d.id), template: String(d.template || "") }; });
}

// AC4: a destination is ready when its season template exists and passes the template checks.
function chainContentReady(nk: nkruntime.Nakama, id: string): boolean {
  const d = chainDestinations(nk).filter(function (x) { return x.id === id; })[0];
  const t = d ? mysSeasonTemplateById(d.template) : null;
  return !!t && mysSeasonTemplateProblems(t).length === 0;
}

function rpcChainStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const from = String(req.from_world || "");
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || !wldRecord(nk, from) || from === worldId) {
    throw socError("No such World.", 5);
  }
  if (w.legend) {
    throw socError(LEGEND_READ_ONLY, 9);
  }
  const ending = endingResult(nk, from);
  if (!ending) {
    throw socError("The World's ending isn't decided yet.", 9);
  }
  const type = chainTypeFor(ending);
  const now = socNow();
  const st = { type: type, started: now, reason: { from_world: from, ending: ending.winner, siege_holder: ending.siege_holder || "none",
    syndicate_influence: Number(ending.faction_syndicate || 0) } };
  try {
    nk.storageWrite([{ collection: WORLD_STATE, key: chainKey(worldId, "chain"), userId: SYSTEM_USER, value: st, version: "*",
      permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    throw socError("This World's Chain has already started.", 6);
  }
  const rules = chainRules(nk, type);
  if (rules.occupied > 0) {
    syndEdit(nk, worldId, function (v) {                // the World starts occupied: the liberation arc
      CAL_DISTRICTS.forEach(function (d) { v.influence[d] = Math.max(Number(v.influence[d] || 0), rules.occupied); });
    });
  }
  socAudit(nk, admin, "chain_start", { world: worldId, from: from, type: type });
  logger.info("chain started type=" + type);       // telemetry: type distribution
  return JSON.stringify({ ok: true, type: type });
}

function chainVoteView(nk: nkruntime.Nakama, me: string, worldId: string, v: { [key: string]: any }): { [key: string]: any } | null {
  if (!v.state || v.state === "none") {
    return null;
  }
  const out: { [key: string]: any } = { chapter: v.chapter, state: v.state, options: v.options || [], opens_at: v.opensAt,
    closes_at: v.closesAt, rules: v.rules || null };
  if (v.state === "interval") {
    out.missing = v.missing || [];
    return out;
  }
  const b = nk.storageRead([{ collection: ENDING_BALLOTS, key: worldId + "_drift_" + v.chapter, userId: SYSTEM_USER }]);
  const mine = b.length > 0 ? (socPlain(b[0].value).items || {})[me] : null;
  out.my_vote = mine ? String(mine.option) : "";
  const r = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_drift_result_" + v.chapter, userId: SYSTEM_USER }]);
  if (r.length > 0) {
    const res = socPlain(r[0].value);
    out.result = { winner: res.winner, shares: res.shares, scores: res.scores, voters: res.voters, voided: res.voided,
      turnout_factor: res.turnout_factor, siege_holder: res.siege_holder };
  }
  return out;
}

function rpcChainGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const st = chainState(nk, worldId);
  if (!st) {
    throw socError("No Chain has started in this World yet.", 5);
  }
  let seen = socRead(nk, me, "chain")[worldId] === Number(st.started);
  if (req.seen === true && !seen) {
    socUpdate(nk, [{ userId: me, key: "chain", edit: function (v) { v[worldId] = Number(st.started); } }]);
    seen = true;
  }
  const rules = chainRules(nk, st.type);
  return JSON.stringify({ type: st.type, reason: st.reason, started: st.started, rules: rules,
    schedule: chainSchedule(st, rules, socNow()), vote: chainVoteView(nk, me, worldId, chainVoteRead(nk, worldId)), intro: !seen });
}

function rpcChainVoteOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const st = chainState(nk, worldId);
  if (!st) {
    throw socError("No Chain has started in this World yet.", 5);
  }
  if (!chainRules(nk, st.type).drift_vote) {
    throw socError("Only Steered Chains vote on the Drift.", 9);
  }
  const options: string[] = socIsArray(req.options) ? req.options.map(String) : [];
  const days = req.days === undefined ? 7 : Math.floor(Number(req.days));
  const known = chainDestinations(nk).map(function (d) { return d.id; });
  if (options.length !== 2 || options[0] === options[1] || options.some(function (o) { return known.indexOf(o) < 0; }) ||
    !(days >= 1 && days <= 14)) {
    throw socError("Bad request.", 3);
  }
  const missing = options.filter(function (o) { return !chainContentReady(nk, o); });
  const now = socNow();
  const o = socTuneObj(socTuning(nk).chain_vote_weights);
  const rules = { vote: socTuneNum(o.vote, CHAIN_VOTE_DEFAULT.vote, 0, 100), siege: socTuneNum(o.siege, CHAIN_VOTE_DEFAULT.siege, 0, 100),
    min_turnout: socTuneNum(o.min_turnout, CHAIN_VOTE_DEFAULT.min_turnout, 1, 100000) };
  let chapter = 0;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: chainKey(worldId, "chain_vote"), edit: function (v) {
    if (v.state === "open") { throw socError("A Drift vote is already open.", 6); }
    chapter = Number(v.chapter || 0) + 1;
    v.chapter = chapter;
    v.options = options;
    v.opensAt = now;
    v.closesAt = now + days * SOC_DAY_MS;
    v.rules = rules;                                // frozen for this vote
    v.siege = null;
    v.state = missing.length > 0 ? "interval" : "open";   // edge case: content not ready → an interval season
    v.missing = missing;
  } }]);
  socAudit(nk, admin, "chain_vote_open", { world: worldId, chapter: chapter, options: options, interval: missing.length > 0 });
  return JSON.stringify(missing.length > 0 ? { ok: false, interval: true, missing: missing, chapter: chapter } : { ok: true, chapter: chapter });
}

function rpcChainVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const option = String(req.option || "");
  const v = chainState(nk, worldId) ? chainVoteRead(nk, worldId) : { state: "none" };
  const now = socNow();
  if (v.state !== "open" || now >= Number(v.closesAt)) {
    throw socError("The vote isn't open.", 9);
  }
  if ((v.options || []).indexOf(option) < 0) {
    throw socError("Bad request.", 3);
  }
  if (!endingEligible(nk, me, worldId, Number(v.opensAt)) || hasBan(nk, me, "all")) {
    throw socError("You can vote with Trust Level 2 and 30 days in this World.", 7);
  }
  socRateLimit(nk, me, "chain_vote", 20, 3600000, "Too many changes. Wait a moment.");
  socUpdate(nk, [{ collection: ENDING_BALLOTS, userId: SYSTEM_USER, key: worldId + "_drift_" + v.chapter, edit: function (b) {
    b.items = b.items || {};
    b.items[me] = { option: option, at: b.items[me] ? b.items[me].at : now, changed: now };   // the first vote time decides alt order
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcChainSiege(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const holder = String(req.holder || "");
  const v = chainState(nk, worldId) ? chainVoteRead(nk, worldId) : { state: "none" };
  if (v.state !== "open" || (holder !== "none" && (v.options || []).indexOf(holder) < 0)) {
    throw socError("Bad request.", 3);
  }
  let saved = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: chainKey(worldId, "chain_vote"), edit: function (x) {
    saved = !(x.siege && x.siege.final === true) && x.chapter === v.chapter;
    if (saved) { x.siege = { holder: holder, final: req.final === true, at: socNow() }; }
  } }]);
  return JSON.stringify({ ok: true, saved: saved });
}

// Pure: the Drift vote's scores (exported for tests).
function chainVoteOutcome(options: string[], counts: { [o: string]: number }, holder: string, rules: { [key: string]: number }):
  { winner: string; scores: { [o: string]: number }; turnout_factor: number } {
  const total = options.reduce(function (s, o) { return s + Number(counts[o] || 0); }, 0);
  const t = Math.min(1, total / Math.max(1, rules.min_turnout));
  const voteW = rules.vote * t;
  const siegeW = rules.siege + rules.vote * (1 - t);   // low turnout: the siege decides more
  const scores: { [o: string]: number } = {};
  options.forEach(function (o) {
    const share = total > 0 ? Number(counts[o] || 0) / total : 0;
    scores[o] = Math.round((share * voteW + (holder === o ? siegeW : 0)) * 100) / 100;
  });
  const order = options.slice().sort(function (a, b) {
    return scores[b] - scores[a] || (a === holder ? -1 : b === holder ? 1 : options.indexOf(a) - options.indexOf(b));
  });
  return { winner: order[0], scores: scores, turnout_factor: Math.round(t * 100) / 100 };
}

function rpcChainVoteCompute(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { socRequireAdmin(ctx, nk); }
  const worldId = String(parseJson(payload).world_id || "");
  const v = chainState(nk, worldId) ? chainVoteRead(nk, worldId) : { state: "none" };
  const now = socNow();
  if (v.state === "decided") {
    return JSON.stringify({ ok: true, already: true });
  }
  if (v.state !== "open") {
    throw socError("The vote isn't open.", 9);
  }
  if (now < Number(v.closesAt)) {
    throw socError("The vote isn't over yet.", 9);
  }
  const got = nk.storageRead([{ collection: ENDING_BALLOTS, key: worldId + "_drift_" + v.chapter, userId: SYSTEM_USER }]);
  const ballots = got.length > 0 ? socPlain(got[0].value).items || {} : {};
  const tally = endingCount(nk, ballots, worldId, Number(v.opensAt));
  const holder = v.siege ? String(v.siege.holder) : "none";   // a crashed siege uses its last saved state
  const out = chainVoteOutcome(v.options, tally.counts, holder, v.rules);
  const total = tally.counted.length;
  const result = { chapter: v.chapter, winner: out.winner, scores: out.scores, turnout_factor: out.turnout_factor, voters: total,
    voided: tally.voided, siege_holder: holder, at: now,
    shares: v.options.map(function (o: string) { return { option: o, percent: total > 0 ? Math.round(Number(tally.counts[o] || 0) * 1000 / total) / 10 : 0 }; }) };
  try {
    nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_drift_result_" + v.chapter, userId: SYSTEM_USER, version: "*",
      permissionRead: 0, permissionWrite: 0, value: result }]);
  } catch (e) {
    // already written by a concurrent compute: the stored result stands
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: chainKey(worldId, "chain_vote"), edit: function (x) {
    if (x.chapter === v.chapter) { x.state = "decided"; }
  } }]);
  logger.info("drift vote turnout=" + total);      // telemetry: vote turnout, no ids
  return JSON.stringify({ ok: true });
}
