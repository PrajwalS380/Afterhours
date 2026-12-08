// Mercenaries and war alliances (DR-054, ₹0 code per D-203). Decision D-184.
//
// Alliances (fields in the war record, DR-053):
//   war_ally_invite {world_id, war_id, crew}   the leader of a side's main crew invites a crew
//   war_ally_accept {world_id, war_id}         that crew's leader accepts: up to 3 crews per side (AC4); allies'
//                                              objectives count for their side (warSideOf)
// Mercenary contracts (world_state/<system>/<worldId>_mercs):
//   merc_contract_post {world_id, war_id, pay, per: "day" | "objective", units, slots} → {contract_id}
//                     a leader / officer of a crew on a side; pay × units × slots World money is escrowed from the
//                     crew bank (AC1)
//   merc_contracts {world_id}                  open contracts (crews by name, pay, slots left)
//   merc_sign {world_id, contract_id}          a player outside the war's crews; mercenaries ≤ 25 % of the side's
//                                              players (AC2); never alongside someone they blocked or who blocked them
//   merc_switch {world_id, contract_id}        once per war, to the other side; −10 reputation; never during a
//                                              match (AC5)
//   merc_contract_cancel {world_id, contract_id}  the poster: unpaid escrow goes back to the crew bank (AC1)
//   merc_profile {user_id?}                    → {rating, done, missed}   from contract outcomes only (AC3)
// Payouts: per objective when a server reports an objective by the mercenary (war_score_event user_id); per day for
// each real day of the war the mercenary played a match in the World (checked by the hourly tick; a day without play
// is a no-show). When a war ends or a contract is used up, what's left of the escrow is refunded.

const MERC_SHARE = 0.25;
const MERC_SWITCH_REP = 10;

function mercAll(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_mercs", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : { contracts: {} };
}

function mercEdit(nk: nkruntime.Nakama, worldId: string, edit: (v: { [key: string]: any }) => void): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_mercs", edit: function (v) {
    v.contracts = v.contracts || {};
    edit(v);
  } }]);
}

function mercSideCrews(war: { [key: string]: any }, side: string): string[] {
  return [side === "attacker" ? war.attacker : war.defender].concat(war.allies[side] || []);
}

// ---------------------------------------------------------------- alliances

function rpcWarAllyInvite(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  const ally = socCrew(nk, String(req.crew || ""));
  const w0 = warRead(nk, worldId, id);
  if (!w0 || !mine || mine.leader !== me || (mine.id !== w0.attacker && mine.id !== w0.defender) || !ally) {
    throw socError("Only the crew leader can do that.", 7);
  }
  const side = mine.id === w0.attacker ? "attacker" : "defender";
  const w = warEdit(nk, worldId, id, function (war) {
    if (war.state === "ended" || warSideOf(war, ally.id) !== "" || mercSideCrews(war, side).length >= 3) { return; }
    war.allyInvites = war.allyInvites || {};
    war.allyInvites[ally.id] = { side: side, at: socNow() };
  });
  if (!w || !(w.allyInvites || {})[ally.id]) {
    throw socError("That crew can't join this side.", 7);
  }
  return JSON.stringify({ ok: true });
}

function rpcWarAllyAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const id = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  if (!mine || mine.leader !== me) {
    throw socError("Only the crew leader can do that.", 7);
  }
  let joined = "";
  warEdit(nk, worldId, id, function (war) {
    joined = "";
    const inv = (war.allyInvites || {})[mine.id];
    if (!inv || war.state === "ended" || warSideOf(war, mine.id) !== "" || mercSideCrews(war, inv.side).length >= 3) { return; }   // AC4
    war.allies[inv.side] = (war.allies[inv.side] || []).concat([mine.id]);
    delete war.allyInvites[mine.id];
    joined = inv.side;
    warLog(nk, worldId, war, war.state, war.state, "an ally joined the " + inv.side);
  });
  if (joined === "") {
    throw socError("That crew can't join this side.", 7);
  }
  return JSON.stringify({ ok: true, side: joined });
}

// ---------------------------------------------------------------- contracts

function rpcMercContractPost(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const warId = String(req.war_id || "");
  const mine = socMyCrew(nk, me);
  const war = warRead(nk, worldId, warId);
  const pay = Math.floor(Number(req.pay) || 0);
  const per = String(req.per || "");
  const units = Math.floor(Number(req.units) || 0);
  const slots = Math.floor(Number(req.slots) || 0);
  if (!war || !mine || !bankIsOfficer(mine, me) || warSideOf(war, mine.id) === "") {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  if (["day", "objective"].indexOf(per) < 0 || pay < 50 || pay > 20000 || units < 1 || units > 14 || slots < 1 || slots > 10 ||
      war.state === "ended") {
    throw socError("Bad request.", 3);
  }
  const escrow = pay * units * slots;
  const id = nk.uuidv4();
  let paid = false;
  bankEdit(nk, worldId, mine.id, function (v) {
    paid = Number(v.clean) >= escrow;
    if (paid) { v.clean = Number(v.clean) - escrow; bankEntry(v, "merc", me, "", -escrow, 0, "mercenary escrow"); }
  });
  if (!paid) {
    throw socError("The crew bank doesn't have that much.", 8);
  }
  mercEdit(nk, worldId, function (v) {
    v.contracts[id] = { id: id, war: warId, crew: mine.id, side: warSideOf(war, mine.id), pay: pay, per: per, units: units, slots: slots,
      escrow: escrow, signed: {}, status: "open", at: socNow() };
  });
  return JSON.stringify({ ok: true, contract_id: id });
}

function rpcMercContracts(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const all = mercAll(nk, worldId).contracts || {};
  const names: { [id: string]: string } = {};
  return JSON.stringify({ contracts: Object.keys(all).map(function (k) { return all[k]; }).filter(function (c: any) { return c.status === "open"; })
    .map(function (c: any) {
      return { contract_id: c.id, war_id: c.war, crew: wldCrewName(nk, c.crew, names), side: c.side, pay: c.pay, per: c.per, units: c.units,
        slots_left: c.slots - Object.keys(c.signed).filter(function (u) { return !c.signed[u].left; }).length };
    }) });
}

// How many mercenaries a side may have now: 25 % of the side's players (at least 1). AC2.
function mercCap(nk: nkruntime.Nakama, war: { [key: string]: any }, side: string): number {
  const players = mercSideCrews(war, side).reduce(function (n, c) { return n + warMembers(socCrew(nk, c)); }, 0);
  return Math.max(1, Math.floor(players * MERC_SHARE));
}

// The mercenaries on a side of a war right now (user ids), and in which contract.
function mercOnSide(all: { [key: string]: any }, warId: string, side: string): { [user: string]: string } {
  const out: { [user: string]: string } = {};
  Object.keys(all).forEach(function (k) {
    const c = all[k];
    if (c.war !== warId || c.side !== side || c.status !== "open") { return; }
    Object.keys(c.signed).forEach(function (u) { if (!c.signed[u].left) { out[u] = c.id; } });
  });
  return out;
}

// Joins `me` to a contract (shared by sign and switch). Throws a player-facing error.
function mercJoin(nk: nkruntime.Nakama, worldId: string, me: string, contractId: string, switching: boolean): void {
  const all = mercAll(nk, worldId).contracts || {};
  const c = all[contractId];
  const war = c ? warRead(nk, worldId, c.war) : null;
  if (!c || !war || c.status !== "open" || war.state === "ended" || !wldChar(nk, me, worldId)) {
    throw socError("This contract isn't open.", 5);
  }
  const myCrew = socMyCrew(nk, me);
  if (myCrew && warSideOf(war, myCrew.id) !== "") {
    throw socError("Your crew is in this war.", 7);
  }
  const here = mercOnSide(all, c.war, c.side);
  const there = mercOnSide(all, c.war, c.side === "attacker" ? "defender" : "attacker");
  if (here[me]) {
    throw socError("You're already on this side.", 7);
  }
  if (there[me] && !switching) {
    throw socError("You're on the other side. Switching has its own rules.", 7);
  }
  // Blocked pairs are never on the same side (edge case): crews' members and the other mercenaries.
  const sidePeople: string[] = Object.keys(here);
  mercSideCrews(war, c.side).forEach(function (cid) {
    const cr = socCrew(nk, cid);
    (cr ? cr.members || [] : []).forEach(function (m: any) { sidePeople.push(String(m.id)); });
  });
  if (sidePeople.some(function (u) { return isBlocked(nk, me, u); })) {
    throw socError("This contract isn't available.", 7);   // never says who
  }
  const cap = mercCap(nk, war, c.side);
  let problem = "";
  mercEdit(nk, worldId, function (v) {
    problem = "";
    const cc = v.contracts[contractId];
    const now = mercOnSide(v.contracts, cc.war, cc.side);
    if (Object.keys(now).length >= cap) { problem = "cap"; return; }                        // AC2, at signing
    if (Object.keys(cc.signed).filter(function (u) { return !cc.signed[u].left; }).length >= cc.slots) { problem = "full"; return; }
    cc.signed[me] = { at: socNow(), paidUnits: 0, missed: 0, days: [] };
  });
  if (problem === "cap") {
    throw socError("This side has enough mercenaries.", 8);
  }
  if (problem === "full") {
    throw socError("This contract is full.", 8);
  }
}

function rpcMercSign(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  mercJoin(nk, String(req.world_id || ""), me, String(req.contract_id || ""), false);
  return JSON.stringify({ ok: true });
}

function rpcMercSwitch(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const target = (mercAll(nk, worldId).contracts || {})[String(req.contract_id || "")];
  const war = target ? warRead(nk, worldId, target.war) : null;
  if (!target || !war) {
    throw socError("This contract isn't open.", 5);
  }
  const ch = wldChar(nk, me, worldId);
  if (ch && Number(ch.busy_until || 0) > socNow()) {
    throw socError("You can't switch sides during a match.", 7);   // AC5: never during a siege match
  }
  const other = target.side === "attacker" ? "defender" : "attacker";
  const from = mercOnSide(mercAll(nk, worldId).contracts || {}, war.id, other)[me];
  if (!from) {
    throw socError("Bad request.", 3);
  }
  if ((war.switched || []).indexOf(me) >= 0) {
    throw socError("You've already switched sides in this war.", 7);   // once per war
  }
  mercJoin(nk, worldId, me, target.id, true);
  mercEdit(nk, worldId, function (v) { if (v.contracts[from] && v.contracts[from].signed[me]) { v.contracts[from].signed[me].left = socNow(); } });
  warEdit(nk, worldId, war.id, function (w) { w.switched = (w.switched || []).concat([me]); });
  socCharEdit(nk, me, worldId, function (v) { v.reputation = Math.max(-1000, Number(v.reputation || 0) - MERC_SWITCH_REP); });
  return JSON.stringify({ ok: true });
}

// Pays a mercenary from a contract's escrow (whole units only). Returns the amount paid.
function mercPay(nk: nkruntime.Nakama, worldId: string, contractId: string, user: string, unit: string): number {
  let amount = 0;
  mercEdit(nk, worldId, function (v) {
    amount = 0;
    const c = v.contracts[contractId];
    const s = c ? c.signed[user] : null;
    if (!s || s.left || c.status !== "open" || s.paidUnits >= c.units || c.escrow < c.pay || (s.days || []).indexOf(unit) >= 0) { return; }
    s.paidUnits++;
    s.days = (s.days || []).concat([unit]).slice(-30);
    c.escrow -= c.pay;
    amount = c.pay;
  });
  if (amount > 0) {
    wldPayTo(nk, user, worldId, amount, "merc:" + contractId + ":" + unit, "mercenary pay");
  }
  return amount;
}

// From war_score_event: an objective by a mercenary on that side pays per-objective contracts.
function mercOnObjective(nk: nkruntime.Nakama, worldId: string, warId: string, crew: string, user: string, ref: string): number {
  if (user === "") {
    return 0;
  }
  const war = warRead(nk, worldId, warId);
  const side = war ? warSideOf(war, crew) : "";
  const all = mercAll(nk, worldId).contracts || {};
  const cid = side ? mercOnSide(all, warId, side)[user] : "";
  return cid && all[cid].per === "objective" ? mercPay(nk, worldId, cid, user, "obj:" + ref) : 0;
}

function mercReliability(nk: nkruntime.Nakama, user: string, done: number, missed: number): void {
  if (done === 0 && missed === 0) { return; }
  socUpdate(nk, [{ userId: user, key: "merc", edit: function (v) {
    v.done = Number(v.done || 0) + done;
    v.missed = Number(v.missed || 0) + missed;
  } }]);
}

// Hourly (from world_tick): per-day pay or no-shows for each finished real day; closing contracts of ended wars.
function wldMercsTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const all = mercAll(nk, worldId).contracts || {};
  const today = socDay(now);
  Object.keys(all).forEach(function (k) {
    const c = all[k];
    if (c.status !== "open") { return; }
    const war = warRead(nk, worldId, c.war);
    if (war && war.state !== "ended" && warAdvance(nk, worldId, war, now)) { warEdit(nk, worldId, war.id, function () { /* save */ }); }
    const ended = !war || war.state === "ended";
    if (c.per === "day") {
      Object.keys(c.signed).forEach(function (u) {
        const s = c.signed[u];
        if (s.left) { return; }
        const ch = wldChar(nk, u, worldId);
        const played: string[] = ch && socIsArray(ch.playDays) ? ch.playDays : [];
        // Every finished day since signing (until the war ended) is paid if played, else a no-show.
        for (let t = Number(s.at); socDay(t) !== today && t < now; t += SOC_DAY_MS) {
          const day = socDay(t);
          if ((s.days || []).indexOf(day) >= 0 || (s.missedDays || []).indexOf(day) >= 0) { continue; }
          if (war && war.endedAt && t > Number(war.endedAt)) { break; }
          if (played.indexOf(day) >= 0) {
            if (mercPay(nk, worldId, c.id, u, day) > 0) { mercReliability(nk, u, 1, 0); }
          } else {
            mercEdit(nk, worldId, function (v) { const x = v.contracts[c.id].signed[u]; x.missed = Number(x.missed || 0) + 1; x.missedDays = (x.missedDays || []).concat([day]).slice(-30); });
            mercReliability(nk, u, 0, 1);
          }
        }
      });
    }
    const fresh = mercAll(nk, worldId).contracts[c.id];
    const usedUp = Object.keys(fresh.signed).length > 0 && fresh.escrow < fresh.pay;
    if (ended || usedUp) {
      mercClose(nk, worldId, c.id, ended ? "war ended" : "used up");
    }
  });
}

// Closes a contract: per-objective mercenaries who scored count as done, others as missed; the rest of the escrow
// goes back to the crew bank (AC1).
function mercClose(nk: nkruntime.Nakama, worldId: string, id: string, reason: string): number {
  let refund = 0;
  let crew = "";
  let outcomes: { user: string; done: boolean }[] = [];
  mercEdit(nk, worldId, function (v) {
    const c = v.contracts[id];
    refund = 0;
    outcomes = [];
    if (!c || c.status !== "open") { return; }
    c.status = "closed";
    c.closed = { at: socNow(), reason: reason };
    refund = c.escrow;
    c.escrow = 0;
    crew = c.crew;
    if (c.per === "objective") {
      outcomes = Object.keys(c.signed).filter(function (u) { return !c.signed[u].left; }).map(function (u) { return { user: u, done: c.signed[u].paidUnits > 0 }; });
    }
  });
  outcomes.forEach(function (o) { mercReliability(nk, o.user, o.done ? 1 : 0, o.done ? 0 : 1); });
  if (refund > 0 && crew !== "") {
    bankEdit(nk, worldId, crew, function (v) { v.clean = Number(v.clean) + refund; bankEntry(v, "merc", "server", "", refund, 0, "escrow refund"); });
  }
  return refund;
}

function rpcMercContractCancel(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const c = (mercAll(nk, worldId).contracts || {})[String(req.contract_id || "")];
  const mine = socMyCrew(nk, me);
  if (!c || !mine || mine.id !== c.crew || !bankIsOfficer(mine, me)) {
    throw socError("Only the crew leader and officers can do that.", 7);
  }
  return JSON.stringify({ ok: true, refunded: mercClose(nk, worldId, c.id, "cancelled") });
}

function rpcMercProfile(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const user = socUserIdFrom(parseJson(payload), "user_id") || me;
  if (user !== me && isBlocked(nk, me, user)) {
    throw socError("Unknown player.", 5);
  }
  const v = socRead(nk, user, "merc");
  const done = Number(v.done || 0);
  const missed = Number(v.missed || 0);
  return JSON.stringify({ rating: done + missed > 0 ? Math.round(100 * done / (done + missed)) : null, done: done, missed: missed });
}
