// Crew wars: the war board, declarations, objective scores, upkeep, treaties (DR-053, ₹0 code per D-203). Decision D-183.
//
//   war_declare {world_id, target_crew, cause}  → {war_id, state}   leader or officer; cause: theft | border | betrayal |
//                                   bounty | insult (theft and border need a recent World event between the crews)
//   war_vote {world_id, war_id, yes}             members of a crew over 20 vote; a majority within 24 h starts it (AC1)
//   war_board {world_id}                         → {wars: [...]}   public: crews, cause, state, score, allies, times
//   war_score_event {world_id, war_id, crew, objective, ref, user_id?}   SERVERS ONLY (also `world.war` in match reports):
//                                   vault 30, leader_capture 20, supply_line 15, control_point 10 (once per point a
//                                   night); kills score nothing; first to 100 wins (AC3)
//   war_treaty_propose {world_id, war_id, terms: {pay?, points?, apology?}}  a side's leader: pay = World money from
//                                   the proposer's crew bank to the other; points = SYS-W7 points the proposer hands
//                                   over; apology = a short public text (safetyCheck)
//   war_treaty_accept {world_id, war_id, proposal_id}   the other side's leader: executed in one write (AC5)
//   war_protection {world_id, war_id}            a much smaller defender calls city protection once per season (AC6)
// States (AC2): declared → preparing (24 h) → active → talks (after 7 real days) → ended; every change is in the war's
// log and a public World event. The hourly World tick moves states, charges upkeep from the crew banks (1,000 a war
// day, +10 % each day; can't pay → that crew loses, AC4), ends wars nobody played for 7 days, and ends a war when a
// crew disbands (the other side wins). Talks end after 48 h: a treaty, or the higher score wins.
// Cooldown: the same two crews can't start a war for 7 days after one ends. A crew twice the size of its target pays
// double to declare and scores half (AC6).

const WAR_CAUSES = ["theft", "border", "betrayal", "bounty", "insult"];
const WAR_POINTS: { [objective: string]: number } = { vault: 30, leader_capture: 20, supply_line: 15, control_point: 10, kill: 0 };
const WAR_TARGET = 100;
const WAR_PREP_MS = 24 * 3600000;
const WAR_ACTIVE_MS = 7 * SOC_DAY_MS;
const WAR_TALKS_MS = 2 * SOC_DAY_MS;
const WAR_VOTE_OVER = 20;
const WAR_DECLARE_FEE = 2000;
const WAR_UPKEEP = 1000;

function warKey(worldId: string, id: string): string {
  return worldId + "_war_" + id;
}

function warIndex(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_wars", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : { open: [], recent: [], pairs: {}, protection: {} };
}

function warRead(nk: nkruntime.Nakama, worldId: string, id: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: warKey(worldId, id), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function warPair(a: string, b: string): string {
  return [a, b].sort().join("|");
}

function warSideOf(war: { [key: string]: any }, crew: string): string {
  if (war.attacker === crew || (war.allies.attacker || []).indexOf(crew) >= 0) { return "attacker"; }
  if (war.defender === crew || (war.allies.defender || []).indexOf(crew) >= 0) { return "defender"; }
  return "";
}

function warLog(nk: nkruntime.Nakama, worldId: string, war: { [key: string]: any }, from: string, to: string, reason: string): void {
  war.log = (war.log || []).concat([{ at: socNow(), from: from, to: to, reason: reason }]).slice(-50);
  try {
    wldAppend(nk, worldId, [{ type: "war_state", at: socNow(), by: "war", visibility: "public", actors: [war.attacker, war.defender],
      data: { war: war.id, crew: war.attacker, other: war.defender, from: from, to: to, reason: reason, winner: (war.result || {}).winner || "" } }]);
  } catch (e) {
    // the war record is the source of truth
  }
}

function warEnd(nk: nkruntime.Nakama, worldId: string, war: { [key: string]: any }, winner: string, reason: string): void {
  const from = war.state;
  war.state = "ended";
  war.endedAt = socNow();
  war.result = { winner: winner, reason: reason };
  warLog(nk, worldId, war, from, "ended", reason);
}

// Moves a war along its timers (lazily, on any read or write, and in the hourly tick). Returns true if it changed.
function warAdvance(nk: nkruntime.Nakama, worldId: string, war: { [key: string]: any }, now: number): boolean {
  const before = war.state;
  if (war.state === "declared" && now - Number(war.declaredAt) >= 24 * 3600000) {
    warEnd(nk, worldId, war, "", "the vote didn't pass");
  }
  if (war.state === "preparing" && now >= Number(war.activeAt)) {
    war.state = "active";
    war.lastActivity = now;
    warLog(nk, worldId, war, "preparing", "active", "preparation over");
  }
  if (war.state === "active" && now >= Number(war.activeAt) + WAR_ACTIVE_MS) {
    war.state = "talks";
    war.talksAt = now;
    warLog(nk, worldId, war, "active", "talks", "7 days: talks are forced");
  }
  if (war.state === "talks" && now >= Number(war.talksAt) + WAR_TALKS_MS) {
    const a = Number(war.score.attacker);
    const d = Number(war.score.defender);
    warEnd(nk, worldId, war, a > d ? war.attacker : d > a ? war.defender : "", "talks ended without a treaty");
  }
  return war.state !== before;
}

// Saves a war (versioned) after `edit`, keeping the index in step.
function warEdit(nk: nkruntime.Nakama, worldId: string, id: string, edit: (war: { [key: string]: any }) => void): { [key: string]: any } | null {
  let out: { [key: string]: any } | null = null;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: warKey(worldId, id), edit: function (v) {
    out = null;
    if (!v.id) { return; }
    warAdvance(nk, worldId, v, socNow());
    edit(v);
    out = JSON.parse(JSON.stringify(v));
  } }]);
  const w: any = out;
  if (w && w.state === "ended") {
    socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_wars", edit: function (v) {
      v.open = (v.open || []).filter(function (x: string) { return x !== id; });
      if ((v.recent || []).indexOf(id) < 0) { v.recent = (v.recent || []).concat([id]).slice(-30); }
      v.pairs = v.pairs || {};
      v.pairs[warPair(w.attacker, w.defender)] = Number(w.endedAt || socNow());   // the revenge cooldown starts
    } }]);
  }
  return out;
}

function warMembers(c: { [key: string]: any } | null): number {
  return c ? (c.members || []).length : 0;
}

function rpcWarDeclare(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const cause = String(req.cause || "");
  const mine = socMyCrew(nk, me);
  const target = socCrew(nk, String(req.target_crew || ""));
  if (!wldRecord(nk, worldId) || WAR_CAUSES.indexOf(cause) < 0 || !target) {
    throw socError("Bad request.", 3);
  }
  if (!mine || !bankIsOfficer(mine, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);   // AC1: rank
  }
  if (target.id === mine.id) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const idx = warIndex(nk, worldId);
  const pair = warPair(mine.id, target.id);
  const busy = (idx.open || []).some(function (id: string) {
    const w = warRead(nk, worldId, id);
    return w && w.state !== "ended" && (warSideOf(w, mine.id) !== "" && warSideOf(w, target.id) !== "");
  });
  if (busy || now - Number((idx.pairs || {})[pair] || 0) < 7 * SOC_DAY_MS) {
    throw socError("You can't declare war on this crew right now.", 7);   // AC6: one war per pair, revenge cooldown
  }
  // Theft and border need a recent World event that involves the target crew (a stolen clue, a contested point).
  if (cause === "theft" || cause === "border") {
    const w = wldRecord(nk, worldId);
    const top = Number(w ? w.seq : 0);
    const types = cause === "theft" ? ["clue"] : ["turf", "turf_take"];
    const found = wldReadEvents(nk, worldId, top - 499, top).some(function (e) {
      return types.indexOf(e.type) >= 0 && now - Number(e.at) < 7 * SOC_DAY_MS && (e.actors || []).indexOf(target.id) >= 0;
    });
    if (!found) {
      throw socError("There's nothing in the city that backs up that cause.", 7);
    }
  }
  const bigger = warMembers(mine) >= 2 * Math.max(1, warMembers(target));
  const fee = WAR_DECLARE_FEE * (bigger ? 2 : 1);
  let paid = false;
  bankEdit(nk, worldId, mine.id, function (v) {
    paid = Number(v.clean) >= fee;
    if (paid) { v.clean = Number(v.clean) - fee; bankEntry(v, "war", me, "", -fee, 0, "declaration"); }
  });
  if (!paid) {
    throw socError("The crew bank doesn't have that much.", 8);
  }
  const id = nk.uuidv4();
  const vote = warMembers(mine) > WAR_VOTE_OVER;
  const war = { id: id, world: worldId, attacker: mine.id, defender: target.id, cause: cause, declaredBy: me, declaredAt: now,
    state: vote ? "declared" : "preparing", activeAt: now + WAR_PREP_MS, score: { attacker: 0, defender: 0 }, factor: bigger ? 0.5 : 1,
    refs: [], nightPoints: {}, upkeepDays: 0, lastActivity: now, allies: { attacker: [], defender: [] }, votes: {}, proposals: [], log: [] };
  warLog(nk, worldId, war, "", "declared", cause);
  if (!vote) {
    warLog(nk, worldId, war, "declared", "preparing", "small crew: no vote needed");
  }
  nk.storageWrite([{ collection: WORLD_STATE, key: warKey(worldId, id), userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0, value: war }]);
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_wars", edit: function (v) {
    v.open = (v.open || []).concat([id]);
  } }]);
  return JSON.stringify({ war_id: id, state: war.state });
}

function rpcWarVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  const w0 = warRead(nk, worldId, id);
  if (!w0 || !mine || mine.id !== w0.attacker) {
    throw socError("Bad request.", 3);
  }
  const size = warMembers(mine);
  const w = warEdit(nk, worldId, id, function (war) {
    if (war.state !== "declared") { return; }
    war.votes[me] = req.yes === true;
    const yes = Object.keys(war.votes).filter(function (k) { return war.votes[k] === true; }).length;
    if (yes * 2 > size) {
      war.state = "preparing";
      war.activeAt = socNow() + WAR_PREP_MS;
      warLog(nk, worldId, war, "declared", "preparing", "the crew voted yes");
    }
  });
  return JSON.stringify({ ok: true, state: w ? w.state : "" });
}

function warView(nk: nkruntime.Nakama, war: { [key: string]: any }, names: { [id: string]: string }): { [key: string]: any } {
  const n = function (id: string) { return wldCrewName(nk, id, names); };
  return { war_id: war.id, attacker: n(war.attacker), defender: n(war.defender), cause: war.cause, state: war.state,
    score: war.score, target: WAR_TARGET, allies: { attacker: (war.allies.attacker || []).map(n), defender: (war.allies.defender || []).map(n) },
    active_at: war.activeAt, talks_at: war.talksAt || Number(war.activeAt) + WAR_ACTIVE_MS,
    winner: war.result && war.result.winner ? n(war.result.winner) : "", ended: war.result ? war.result.reason : "" };
}

function rpcWarBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const idx = warIndex(nk, worldId);
  const names: { [id: string]: string } = {};
  const now = socNow();
  const wars = (idx.open || []).concat((idx.recent || []).slice(-10)).map(function (id: string) {
    const w = warRead(nk, worldId, id);
    if (w && w.state !== "ended" && warAdvance(nk, worldId, w, now)) {
      warEdit(nk, worldId, id, function () { /* save the timer change */ });
    }
    return w;
  }).filter(function (w: any) { return w && (w.state !== "ended" || now - Number(w.endedAt) < 7 * SOC_DAY_MS); });
  return JSON.stringify({ wars: wars.map(function (w: any) { return warView(nk, w, names); }) });
}

// One objective for a crew in a war (servers / match reports). Returns the points given.
function warScore(nk: nkruntime.Nakama, worldId: string, id: string, crew: string, objective: string, ref: string, point: string, user: string): number {
  const base = WAR_POINTS[objective];
  if (base === undefined) {
    return 0;
  }
  let given = 0;
  const w = warRead(nk, worldId, id);
  const night = w ? nightAt(wldRecord(nk, worldId) || {}, socNow()).night : 0;
  warEdit(nk, worldId, id, function (war) {
    given = 0;
    const side = warSideOf(war, crew);
    if (war.state !== "active" || side === "" || war.refs.indexOf(ref) >= 0) { return; }
    war.refs = war.refs.concat([ref]).slice(-500);
    war.lastActivity = socNow();
    if (objective === "control_point") {
      const k = side + ":" + point + ":" + night;   // 10 per point per night
      if (war.nightPoints[k]) { return; }
      war.nightPoints[k] = true;
    }
    given = Math.round(base * (side === "attacker" ? Number(war.factor || 1) : 1));
    war.score[side] = Number(war.score[side]) + given;
    if (war.score[side] >= WAR_TARGET) {
      warEnd(nk, worldId, war, side === "attacker" ? war.attacker : war.defender, "reached " + WAR_TARGET);
    }
  });
  return given;
}

function rpcWarScoreEvent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const ref = String(req.ref || "");
  if (!wldRecord(nk, worldId) || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref) || WAR_POINTS[String(req.objective || "")] === undefined) {
    throw socError("Bad request.", 3);
  }
  const user = socUserIdFrom(req, "user_id");
  const given = warScore(nk, worldId, String(req.war_id || ""), String(req.crew || ""), String(req.objective), ref, String(req.point || ""), user);
  const paid = given > 0 ? mercOnObjective(nk, worldId, String(req.war_id || ""), String(req.crew || ""), user, ref) : 0;   // DR-054
  return JSON.stringify({ ok: true, points: given, merc_paid: paid });
}

// A match report's `world.war: [{war_id, crew, objective, point?}]` (called by wldFromMatch).
function warFromMatch(nk: nkruntime.Nakama, worldId: string, b: { [key: string]: any }, matchId: string): void {
  (socIsArray(b.war) ? b.war : []).slice(0, 20).forEach(function (x: any, i: number) {
    if (x && typeof x === "object") {
      warScore(nk, worldId, String(x.war_id || ""), String(x.crew || ""), String(x.objective || ""), matchId + ":" + i, String(x.point || ""), "");
    }
  });
}

function rpcWarTreatyPropose(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  const terms = req.terms && typeof req.terms === "object" ? req.terms : {};
  const pay = Math.floor(Number(terms.pay || 0));
  const points: string[] = socIsArray(terms.points) ? terms.points.map(function (p: any) { return String(p); }).slice(0, 3) : [];
  const apology = String(terms.apology || "").replace(/\s+/g, " ").trim();
  const w0 = warRead(nk, worldId, id);
  if (!w0 || !mine || mine.leader !== me || (mine.id !== w0.attacker && mine.id !== w0.defender)) {
    throw socError("Only the crew leader can do that.", 7);
  }
  if (!(pay >= 0 && pay <= 1000000) || apology.length > 140) {
    throw socError("Bad request.", 3);
  }
  if (apology !== "") {
    const safe = safetyCheck(apology, { shieldContacts: true, filter: "strict" });
    if (safe.review.length > 0 || safe.scam.length > 0 || safe.text !== apology || safe.contactHidden) {
      throw socError("That apology can't be used.", 3);   // insults removed
    }
  }
  const held = wldPart(nk, worldId, "points").points || {};
  if (points.some(function (p) { return !held[p] || held[p].owner !== mine.id; })) {
    throw socError("Bad request.", 3);             // you can only hand over points you hold
  }
  const pid = nk.uuidv4();
  const w = warEdit(nk, worldId, id, function (war) {
    if (war.state !== "active" && war.state !== "talks") { return; }
    war.proposals = (war.proposals || []).filter(function (p: any) { return p.by !== mine.id; })
      .concat([{ id: pid, by: mine.id, pay: pay, points: points, apology: apology, at: socNow() }]);
  });
  if (!w || (w.state !== "active" && w.state !== "talks")) {
    throw socError("This war isn't open for talks.", 7);
  }
  return JSON.stringify({ ok: true, proposal_id: pid });
}

function rpcWarTreatyAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  const w0 = warRead(nk, worldId, id);
  const p = w0 ? (w0.proposals || []).filter(function (x: any) { return x.id === String(req.proposal_id || ""); })[0] : null;
  if (!w0 || !p || !mine || mine.leader !== me || p.by === mine.id || (mine.id !== w0.attacker && mine.id !== w0.defender)) {
    throw socError("Bad request.", 3);
  }
  if (w0.state !== "active" && w0.state !== "talks") {
    throw socError("This war isn't open for talks.", 7);
  }
  const giver = String(p.by);
  const taker = mine.id;
  // The points must still be the giver's and fit the taker's limits (3 points, 1 per district).
  const rules = turfRules(nk);
  const held = wldPart(nk, worldId, "points").points || {};
  const takerPts = Object.keys(held).filter(function (k) { return held[k].owner === taker; });
  const districts = takerPts.map(function (k) { return held[k].district; });
  const ok = p.points.every(function (pt: string) { return held[pt] && held[pt].owner === giver; }) &&
    takerPts.length + p.points.length <= rules.maxPerCrew &&
    p.points.every(function (pt: string, i: number) {
      const d = held[pt].district;
      return districts.indexOf(d) < 0 && p.points.slice(0, i).every(function (q: string) { return held[q].district !== d; });
    });
  if (!ok) {
    throw socError("These terms can't be carried out any more.", 7);
  }
  // AC5: the money moves in ONE versioned write of both crew banks, or not at all.
  if (Number(p.pay) > 0) {
    bankEdit(nk, worldId, taker, function () { /* make sure the taker's bank exists */ });
    const keys = [{ collection: WORLD_STATE, key: bankKey(worldId, giver), userId: SYSTEM_USER },
      { collection: WORLD_STATE, key: bankKey(worldId, taker), userId: SYSTEM_USER }];
    let done = false;
    for (let attempt = 0; attempt < 4 && !done; attempt++) {
      const got = nk.storageRead(keys);
      const g = got.filter(function (o) { return o.key === keys[0].key; })[0];
      const t = got.filter(function (o) { return o.key === keys[1].key; })[0];
      if (!g || !t || Number(socPlain(g.value).clean) < Number(p.pay)) {
        throw socError("These terms can't be carried out any more.", 7);
      }
      const gv = socPlain(g.value);
      const tv = socPlain(t.value);
      gv.clean = Number(gv.clean) - Number(p.pay);
      tv.clean = Number(tv.clean) + Number(p.pay);
      bankEntry(gv, "treaty", "server", "", -Number(p.pay), 0, "war treaty");
      bankEntry(tv, "treaty", "server", "", Number(p.pay), 0, "war treaty");
      try {
        nk.storageWrite([{ collection: WORLD_STATE, key: g.key, userId: SYSTEM_USER, value: gv, version: g.version, permissionRead: 0, permissionWrite: 0 },
          { collection: WORLD_STATE, key: t.key, userId: SYSTEM_USER, value: tv, version: t.version, permissionRead: 0, permissionWrite: 0 }]);
        done = true;
      } catch (e) {
        // one of them changed: read both again
      }
    }
    if (!done) {
      throw socError("Busy right now. Try again.", 8);
    }
  }
  const now = socNow();
  const events: any[] = p.points.map(function (pt: string) {
    return { type: "turf_transfer", at: now, by: "war", visibility: "public", actors: [giver, taker], data: { point: pt, name: held[pt].name, crew: taker, from: giver } };
  });
  if (p.apology) {
    events.push({ type: "war_apology", at: now, by: "war", visibility: "public", actors: [giver], data: { crew: giver, text: p.apology } });
  }
  if (events.length > 0) {
    wldAppend(nk, worldId, events);
    wldApplyPending(nk, worldId);
  }
  warEdit(nk, worldId, id, function (war) {
    if (war.state !== "ended") { warEnd(nk, worldId, war, "", "treaty"); war.treaty = p; }
  });
  return JSON.stringify({ ok: true });
}

function rpcWarProtection(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  const w0 = warRead(nk, worldId, id);
  if (!w0 || !mine || mine.leader !== me || mine.id !== w0.defender || w0.state === "ended" || Number(w0.factor) !== 0.5) {
    throw socError("City protection isn't available for this war.", 7);
  }
  const st = mysSeasonLoad(nk, worldId);
  const season = String(st ? st.opened : 0);
  let used = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_wars", edit: function (v) {
    v.protection = v.protection || {};
    used = v.protection[mine.id] === season;
    if (!used) { v.protection[mine.id] = season; }
  } }]);
  if (used) {
    throw socError("City protection isn't available for this war.", 7);   // once per season
  }
  warEdit(nk, worldId, id, function (war) { if (war.state !== "ended") { warEnd(nk, worldId, war, "", "city protection"); } });
  return JSON.stringify({ ok: true });
}

// Hourly (from world_tick): timers, upkeep per war day, no-activity and disband endings.
function wldWarsTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const idx = warIndex(nk, worldId);
  (idx.open || []).forEach(function (id: string) {
    let charge: { crew: string; amount: number; day: number }[] = [];
    warEdit(nk, worldId, id, function (war) {
      charge = [];
      if (war.state === "ended") { return; }
      const a = socCrew(nk, war.attacker);
      const d = socCrew(nk, war.defender);
      if (!a || !d) {
        warEnd(nk, worldId, war, a ? war.attacker : d ? war.defender : "", "a crew disbanded");
        return;
      }
      if (now - Number(war.lastActivity || war.declaredAt) >= 7 * SOC_DAY_MS && war.state !== "declared" && war.state !== "preparing") {
        warEnd(nk, worldId, war, "", "nobody played for 7 days");
        return;
      }
      if (war.state === "active" || war.state === "talks") {
        const days = Math.floor((now - Number(war.activeAt)) / SOC_DAY_MS);   // completed war days
        for (let day = Number(war.upkeepDays || 0) + 1; day <= days; day++) {
          const amount = Math.round(WAR_UPKEEP * (1 + 0.1 * (day - 1)));
          charge.push({ crew: war.attacker, amount: amount, day: day }, { crew: war.defender, amount: amount, day: day });
        }
        war.upkeepDays = Math.max(Number(war.upkeepDays || 0), days);
      }
    });
    let loser = "";
    charge.forEach(function (c) {
      if (loser !== "") { return; }
      let paid = false;
      bankEdit(nk, worldId, c.crew, function (v) {
        const ref = "war:" + id + ":" + c.day;
        const refs: string[] = socIsArray(v.refs) ? v.refs : [];
        paid = refs.indexOf(ref) >= 0;
        if (paid || Number(v.clean) < c.amount) { return; }
        v.clean = Number(v.clean) - c.amount;
        v.refs = refs.concat([ref]).slice(-200);
        bankEntry(v, "war", "server", "", -c.amount, 0, "war upkeep day " + c.day);
        paid = true;
      });
      if (!paid) { loser = c.crew; }
    });
    if (loser !== "") {
      warEdit(nk, worldId, id, function (war) {
        if (war.state !== "ended") { warEnd(nk, worldId, war, loser === war.attacker ? war.defender : war.attacker, "couldn't pay upkeep"); }
      });
    }
  });
}

// For SYS-W7's "repeated targeting of a much smaller crew": is `crew` protected from `attacker` right now?
function socWarProtected(nk: nkruntime.Nakama, worldId: string, attacker: string, crew: string): boolean {
  const idx = warIndex(nk, worldId);
  return (idx.recent || []).some(function (id: string) {
    const w = warRead(nk, worldId, id);
    return w && w.attacker === attacker && w.defender === crew && w.result && w.result.reason === "city protection" &&
      socNow() - Number(w.endedAt) < 7 * SOC_DAY_MS;
  });
}

// Is this crew on a side of an open war? (DR-011: no moving Worlds during a war.)
function socCrewInWar(nk: nkruntime.Nakama, worldId: string, crew: string): boolean {
  return (warIndex(nk, worldId).open || []).some(function (id: string) {
    const w = warRead(nk, worldId, id);
    return w && w.state !== "ended" && warSideOf(w, crew) !== "";
  });
}
