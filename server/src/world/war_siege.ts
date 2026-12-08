// War sieges (DR-052 part 2, D-1113): during an active war (DR-053) the attacking crew books a siege of the defending
// crew's HQ, both sides buy siege items on the day before (caps and crew-bank money as at the Fort, D-1109), and in
// the slot one game server plays it with the siege engine (D-1110/D-1111). The result scores war objectives.
//
//   war_siege_list {world_id}                    → {wars: [{war_id, other, side, score, state, siege}]}   my crew's wars
//   war_siege_book {world_id, war_id, at}        the attacking crew's leader or officers; at: 24 h to 7 days ahead,
//                                                 on a quarter hour, before the war's talks; one siege at a time
//   war_siege_board {world_id, war_id}           → the Siege page's card (same shape as siege_board)
//   war_siege_order {world_id, war_id, order}    officers of either main crew, on the day before (bank pays the change)
//   war_siege_bots {world_id, war_id, on}        the defending leader: bots in empty defender seats (AC8)
//   war_siege_play {world_id, war_id}            members of either side while live → {match} | {queued}
// The game server reads the line-up with siege_server {token} and reports with siege_checkpoint / siege_result
// {token, ...}: they land here for a war booking (warSiegeServer, warSiegeCheckpoint, warSiegeResult).
// Scores (AC1, objectives from DR-053): walls breached = control point "walls" (10) for the attackers, courtyard taken
// = control point "courtyard" (10), the tower won = the vault (30). Defenders who hold score control point "hq" (10).
// The HQ's damage is saved from the last checkpoint (repairing it comes with crew HQs on the city map).

const WAR_SIEGE_MS = 45 * 60000;
const WAR_SIEGE_PREP_MS = 24 * 3600000;
const WAR_SIEGE_REPORT_MS = 2 * 3600000;

function warSiegeKey(worldId: string, warId: string): string {
  return worldId + "_wsg_" + warId;
}

function warSiegeRead(nk: nkruntime.Nakama, worldId: string, warId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: warSiegeKey(worldId, warId), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function warSiegeEdit(nk: nkruntime.Nakama, worldId: string, warId: string, edit: (s: { [key: string]: any }) => void): { [key: string]: any } {
  let out: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: warSiegeKey(worldId, warId), edit: function (v) {
    edit(v);
    out = v;
  } }]);
  return out;
}

// "none" (nothing booked, or the last one is over) | "booked" | "prep" | "live" | "report" | "done"
function warSiegeState(s: { [key: string]: any } | null, now: number): string {
  if (!s || !s.at) { return "none"; }
  if (s.result) { return now - Number(s.result.at) < 24 * 3600000 ? "done" : "none"; }
  const at = Number(s.at);
  if (now < at - WAR_SIEGE_PREP_MS) { return "booked"; }
  if (now < at) { return "prep"; }
  if (now < at + WAR_SIEGE_MS) { return "live"; }
  if (now < at + WAR_SIEGE_MS + WAR_SIEGE_REPORT_MS) { return "report"; }
  return "none";   // nobody reported: lapsed, a new one can be booked
}

// The war and which side my crew is on ("attacker" | "defender", allies included), or a refusal.
function warSiegeMine(nk: nkruntime.Nakama, me: string, worldId: string, warId: string): { war: { [key: string]: any }; crew: { [key: string]: any }; side: string } {
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const war = warRead(nk, worldId, warId);
  const crew = socMyCrew(nk, me);
  const side = war && crew ? warSideOf(war, String(crew.id)) : "";
  if (!war || !crew || side === "") {
    throw socError("Your crew isn't in this war.", 7);
  }
  return { war: war, crew: crew, side: side };
}

// Main crew of a side (allies fight with it but don't book or buy).
function warSiegeMainCrew(war: { [key: string]: any }, side: string): string {
  return String(side === "attacker" ? war.attacker : war.defender);
}

function rpcWarSiegeList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const crew = socMyCrew(nk, me);
  const now = socNow();
  const names: { [id: string]: string } = {};
  const out: any[] = [];
  (warIndex(nk, worldId).open || []).forEach(function (id: string) {
    const w = warRead(nk, worldId, id);
    const side = w && crew ? warSideOf(w, String(crew.id)) : "";
    if (!w || side === "" || w.state === "ended") { return; }
    const s = warSiegeRead(nk, worldId, id);
    const st = warSiegeState(s, now);
    out.push({ war_id: id, side: side, other: wldCrewName(nk, side === "attacker" ? String(w.defender) : String(w.attacker), names),
      state: w.state, score: w.score, target: WAR_TARGET, siege: { state: st, at: st === "none" ? 0 : Number(s ? s.at : 0) } });
  });
  return JSON.stringify({ wars: out });
}

function rpcWarSiegeBook(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const warId = String(req.war_id || "");
  const mine = warSiegeMine(nk, me, worldId, warId);
  if (String(mine.crew.id) !== String(mine.war.attacker) || !bankIsOfficer(mine.crew, me)) {
    throw socError("Only the attacking crew's leader and officers can book a siege.", 7);
  }
  const now = socNow();
  const at = Math.floor(Number(req.at) || 0);
  const talks = Number(mine.war.talksAt || Number(mine.war.activeAt) + WAR_ACTIVE_MS);
  if (mine.war.state !== "active") {
    throw socError("Sieges are booked while the war is active.", 9);
  }
  if (at % (15 * 60000) !== 0 || at < now + WAR_SIEGE_PREP_MS || at > now + 7 * SOC_DAY_MS || at + WAR_SIEGE_MS > talks) {
    throw socError("Pick a time between tomorrow and the start of talks.", 3);
  }
  let ok = false;
  warSiegeEdit(nk, worldId, warId, function (s) {
    ok = warSiegeState(s, now) === "none";
    if (ok) {
      Object.keys(s).forEach(function (k) { delete s[k]; });
      s.war = warId;
      s.attacker = String(mine.war.attacker);
      s.defender = String(mine.war.defender);
      s.at = at;
      s.by = me;
      s.orders = {};
      s.bots = false;
      s.hq = (s.hq || {});
    }
  });
  if (!ok) {
    throw socError("A siege is already booked in this war.", 9);
  }
  wldAppend(nk, worldId, [{ type: "war_siege", at: now, by: "war", visibility: "public", actors: [String(mine.war.attacker), String(mine.war.defender)],
    data: { crew: String(mine.war.attacker), other: String(mine.war.defender), outcome: "booked", at: at } }]);
  return JSON.stringify({ ok: true, at: at });
}

function rpcWarSiegeBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const mine = warSiegeMine(nk, me, worldId, String(req.war_id || ""));
  const s = warSiegeRead(nk, worldId, String(mine.war.id)) || {};
  const now = socNow();
  const names: { [id: string]: string } = {};
  const main = warSiegeMainCrew(mine.war, mine.side);
  const isMain = String(mine.crew.id) === main;
  const order = ((s.orders || {})[main] || {}) as { [key: string]: any };
  const attackers = [String(mine.war.attacker)].concat(mine.war.allies.attacker || []);
  return JSON.stringify({ war: true, state: warSiegeState(s, now), starts_at: Number(s.at || 0), bots: s.bots === true, max_crews: 1,
    holder: { name: wldCrewName(nk, String(mine.war.defender), names), colour: siegeColour(String(mine.war.defender)), mine: mine.side === "defender" },
    attackers: attackers.map(function (id: string) {
      const c = socCrew(nk, id);
      return { name: wldCrewName(nk, id, names), size: c ? (c.members || []).length : 0, mine: id === String(mine.crew.id) };
    }),
    allies: (mine.war.allies.defender || []).map(function (id: string) { return wldCrewName(nk, id, names); }),
    score: mine.war.score, target: WAR_TARGET, hq: s.hq || {}, result: s.result || null,
    my: { side: mine.side === "attacker" ? "attack" : "defend", officer: isMain && bankIsOfficer(mine.crew, me),
      leader: isMain && String(mine.crew.leader || "") === me, order: isMain ? order.items || {} : {}, cost: Number(order.cost || 0),
      bank: isMain ? Number((bankRead(nk, worldId, main) || { clean: 0 }).clean) : 0 } });
}

function rpcWarSiegeOrder(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const mine = warSiegeMine(nk, me, worldId, String(req.war_id || ""));
  const warId = String(mine.war.id);
  const main = warSiegeMainCrew(mine.war, mine.side);
  if (String(mine.crew.id) !== main || !bankIsOfficer(mine.crew, me)) {
    throw socError("Only the leader and officers can do that.", 7);
  }
  const s0 = warSiegeRead(nk, worldId, warId);
  if (warSiegeState(s0, socNow()) !== "prep") {
    throw socError("Orders are placed on the day before the siege.", 9);
  }
  const check = siegeOrderCheck(mine.side === "attacker" ? "attack" : "defend", req.order);
  if (!check.ok) {
    throw socError("That order breaks an item's cap.", 3);
  }
  const before = Number((((s0 || {}).orders || {})[main] || {}).cost || 0);
  const diff = check.cost - before;
  let paid = false;
  bankEdit(nk, worldId, main, function (v) {
    paid = diff <= 0 || Number(v.clean) >= diff;
    if (paid && diff !== 0) {
      v.clean = Number(v.clean) - diff;
      bankEntry(v, "siege", me, "", -diff, 0, diff > 0 ? "war siege order" : "war siege order refund");
    }
  });
  if (!paid) {
    throw socError("The crew bank doesn't have that much.", 8);
  }
  let raced = false;
  warSiegeEdit(nk, worldId, warId, function (s) {
    raced = Number(((s.orders || {})[main] || {}).cost || 0) !== before || Number(s.at) !== Number((s0 || {}).at);
    if (!raced) {
      s.orders = s.orders || {};
      s.orders[main] = { items: check.clean, cost: check.cost, by: me, at: socNow() };
    }
  });
  if (raced) {
    bankEdit(nk, worldId, main, function (v) {
      v.clean = Number(v.clean) + diff;
      bankEntry(v, "siege", me, "", diff, 0, "war siege order undone");
    });
    throw socError("Someone else changed the order. Try again.", 10);
  }
  return JSON.stringify({ ok: true, cost: check.cost, charged: diff });
}

function rpcWarSiegeBots(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const mine = warSiegeMine(nk, me, worldId, String(req.war_id || ""));
  if (String(mine.crew.id) !== String(mine.war.defender) || String(mine.crew.leader || "") !== me) {
    throw socError("Only the defending crew's leader can choose that.", 7);
  }
  let ok = false;
  warSiegeEdit(nk, worldId, String(mine.war.id), function (s) {
    ok = ["booked", "prep"].indexOf(warSiegeState(s, socNow())) >= 0;
    if (ok) { s.bots = req.on === true; }
  });
  if (!ok) {
    throw socError("That can be chosen only before the siege.", 9);
  }
  return JSON.stringify({ ok: true });
}

function rpcWarSiegePlay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const mine = warSiegeMine(nk, me, worldId, String(req.war_id || ""));
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const warId = String(mine.war.id);
  const s = warSiegeRead(nk, worldId, warId);
  if (warSiegeState(s, socNow()) !== "live" || mine.war.state !== "active") {
    throw socError("The siege isn't on right now.", 9);
  }
  let roster = 0;
  warSiegeCrews(mine.war, "attacker").concat(warSiegeCrews(mine.war, "defender")).forEach(function (id: string) {
    const c = socCrew(nk, id);
    roster += c ? (c.members || []).length : 0;
  });
  return JSON.stringify(siegeBookServer(ctx, nk, me, "sg_war_" + warId, Number(s ? s.at : 0), roster,
    { world: worldId, war: warId, week: Number(s ? s.at : 0) }));
}

function warSiegeCrews(war: { [key: string]: any }, side: string): string[] {
  return [warSiegeMainCrew(war, side)].concat((war.allies || {})[side] || []).map(String);
}

// One side as one line-up entry: the main crew and its allies play as one team.
function warSiegeLine(nk: nkruntime.Nakama, worldId: string, war: { [key: string]: any }, s: { [key: string]: any }, side: string): { [key: string]: any } {
  const main = warSiegeMainCrew(war, side);
  const c = socCrew(nk, main);
  const members: string[] = [];
  warSiegeCrews(war, side).forEach(function (id: string) {
    const crew = socCrew(nk, id);
    (crew ? crew.members || [] : []).forEach(function (m: any) {
      const uid = String(m.id);
      if (members.indexOf(uid) < 0 && wldChar(nk, uid, worldId)) { members.push(uid); }
    });
  });
  return { crew: main, name: c ? String(c.name) : "", side: side === "attacker" ? "attack" : "defend", colour: siegeColour(main),
    members: members, order: ((s.orders || {})[main] || {}).items || {} };
}

// siege_server for a war booking: the defending side, the attacking side as one crew, bots, saved state.
function warSiegeServer(nk: nkruntime.Nakama, b: { [key: string]: any }): { [key: string]: any } {
  const worldId = String(b.world);
  const war = warRead(nk, worldId, String(b.war));
  const s = warSiegeRead(nk, worldId, String(b.war));
  if (!war || !s) {
    throw socError("No such siege.", 5);
  }
  return { world_id: worldId, war_id: String(b.war), week: Number(s.at), state: warSiegeState(s, socNow()), length_ms: WAR_SIEGE_MS,
    defend: [warSiegeLine(nk, worldId, war, s, "defender")], attack: [warSiegeLine(nk, worldId, war, s, "attacker")],
    bots: s.bots === true, resume: s.checkpoint || null };
}

function warSiegeCheckpoint(nk: nkruntime.Nakama, b: { [key: string]: any }, req: { [key: string]: any }): boolean {
  const st = req.state;
  if (!st || typeof st !== "object" || SIEGE_PHASES.indexOf(String(st.phase)) < 0 || JSON.stringify(st).length > 8000) {
    throw socError("Bad request.", 3);
  }
  let ok = false;
  warSiegeEdit(nk, String(b.world), String(b.war), function (s) {
    ok = Number(s.at) === Number(b.week) && !s.result;
    if (ok) {
      s.checkpoint = { phase: String(st.phase), stage_time: Number(st.stage_time) || 0, props: st.props || {},
        tower_hold: st.tower_hold || {}, at: socNow() };
    }
  });
  return ok;
}

// The war siege's result: war objectives for how far the attack got (or the defenders' hold), the HQ's damage, a
// public World event. Once per booking.
function warSiegeResult(nk: nkruntime.Nakama, b: { [key: string]: any }, req: { [key: string]: any }): { [key: string]: any } {
  const worldId = String(b.world);
  const warId = String(b.war);
  const phase = String(req.phase || "");
  if (SIEGE_PHASES.indexOf(phase) < 0) {
    throw socError("Bad request.", 3);
  }
  const war = warRead(nk, worldId, warId);
  let done = false;
  let rec: { [key: string]: any } = {};
  warSiegeEdit(nk, worldId, warId, function (s) {
    done = Number(s.at) === Number(b.week) && !s.result && ["live", "report"].indexOf(warSiegeState(s, socNow())) >= 0;
    if (done) {
      const won = war !== null && String(req.winner_crew || "") === String(war.attacker);
      s.result = { winner: won ? "attacker" : "defender", phase: phase, at: socNow() };
      s.hq = ((s.checkpoint || {}).props) || s.hq || {};
      rec = s;
    }
  });
  if (!done || !war) {
    return { ok: false };
  }
  const won = rec.result.winner === "attacker";
  const reached = SIEGE_PHASES.indexOf(phase);   // the attack got past the walls when it ended in the courtyard or later
  const ref = "wsg:" + warId + ":" + String(rec.at) + ":";
  const objectives: any[] = [];
  if (reached >= 1 || won) { objectives.push(["attacker", "control_point", "walls"]); }
  if (reached >= 2 || won) { objectives.push(["attacker", "control_point", "courtyard"]); }
  if (won) { objectives.push(["attacker", "vault", ""]); }
  if (!won) { objectives.push(["defender", "control_point", "hq"]); }
  let points = 0;
  objectives.forEach(function (o: any[]) {
    points += warScore(nk, worldId, warId, o[0] === "attacker" ? String(war.attacker) : String(war.defender), o[1], ref + o[1] + o[2], o[2], "");
  });
  wldAppend(nk, worldId, [{ type: "war_siege", at: socNow(), by: "war", visibility: "public", actors: [String(war.attacker), String(war.defender)],
    data: { crew: String(war.attacker), other: String(war.defender), outcome: won ? "taken" : "held", phase: phase } }]);
  return { ok: true, outcome: won ? "taken" : "held", points: points };
}
