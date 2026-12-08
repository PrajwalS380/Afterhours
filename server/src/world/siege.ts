// The weekly Siege of the Fort on the World (DR-021 part 5, Lead). Decision D-1109. ₹0: plain storage and RPCs.
// D-94 / D-200: holding the Fort pays nothing by itself; its money comes only from Fort jobs that members play.
//
// The week (one slot a week, data in remote config `world_siege`: weekday, hour_utc, minute, length_min):
//   signup  until 24 h before the slot: attacking crews register (max 10, AC1), the holder defends
//   prep    the last 24 h: each side spends its crew bank on items with caps (AC4); no new sign-ups
//   live    the slot itself: the game server plays it (siege_server gives it the line-up, orders and any saved state)
//   then    siege_result sets the holder; with no result the slot is treated as a crash: the saved state and the
//           line-up carry over to next week's slot (edge case "server crash mid-siege"); with no attackers the holder
//           keeps the Fort and gets the "held unopposed" badge only (no money: D-200)
//
//   siege_board {world_id}                    → the week, the holder (name, colour = its flag), sign-ups with size and
//                                               record, allies, my side and order, item caps and prices, history
//   siege_signup / siege_withdraw {world_id}  an attacking crew's leader or officer, during sign-up
//   siege_ally_invite {world_id, crew}        the holder's leader; siege_ally_accept {world_id} by the invited
//                                               crew's leader: up to 3 crews a side in an alliance (AC1, edge case)
//   siege_order {world_id, order: {kind: n}}  leader or officer of a side, during prep: the difference to the last
//                                               order is charged to (or refunded into) the crew bank's clean money
//   siege_bots {world_id, on}                 the holder's leader: fill empty defender seats with bots (AC8)
//   siege_server {world_id}                   SERVERS ONLY: the line-up for the slot (crews, members, orders, bots, resume)
//   siege_checkpoint {world_id, week, state}  SERVERS ONLY: the phase state, saved for a resume after a crash
//   siege_result {world_id, week, winner_crew, phase, players: [{user_id}]}   SERVERS ONLY, once a week: the holder,
//                                               a public World event, badges for everyone who fought (AC7)
//   fort_job_report {world_id, user_id, job, ref}   SERVERS ONLY: a member of the holding crew played a Fort job →
//                                               World money (source turf_job, capped per real day)

const SIEGE_ITEMS: { [kind: string]: { side: string; price: number; cap: number } } = {
  barricade: { side: "defend", price: 2000, cap: 12 }, gate_plate: { side: "defend", price: 5000, cap: 2 },
  mounted_light: { side: "defend", price: 1500, cap: 8 }, field_post: { side: "both", price: 4000, cap: 1 },
  ladder: { side: "attack", price: 1000, cap: 4 }, breach_charge: { side: "attack", price: 2500, cap: 3 },
  smoke: { side: "attack", price: 800, cap: 6 },
};
const SIEGE_MAX_CREWS = 10;
const SIEGE_ALLIANCE_MAX = 3;          // crews per side that are allied (wars' alliance rule, DR-054)
const SIEGE_PREP_MS = 24 * 3600000;
const SIEGE_GRACE_MS = 2 * 3600000;    // after the slot: time for the server's report before the week rolls
const FORT_JOBS: { [job: string]: number } = { fort_patrol: 300, fort_supply: 350 };
const FORT_PERKS = ["safe_route", "fort_jobs", "flag"];
const SIEGE_PHASES = ["walls", "courtyard", "tower"];

function siegeRules(nk: nkruntime.Nakama): { weekday: number; hour: number; minute: number; lengthMs: number } {
  const o = socTuneObj(socTuning(nk).world_siege);
  return { weekday: socTuneNum(o.weekday, 0, 0, 6), hour: socTuneNum(o.hour_utc, 15, 0, 23), minute: socTuneNum(o.minute, 30, 0, 59),
    lengthMs: socTuneNum(o.length_min, 50, 10, 180) * 60000 };
}

// The start of the first slot whose end (plus grace) is still ahead of `now`.
function siegeSlotFrom(nk: nkruntime.Nakama, now: number): number {
  const r = siegeRules(nk);
  const d = new Date(now);
  const day = Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), d.getUTCDate());
  let start = day + ((r.weekday - d.getUTCDay() + 7) % 7) * SOC_DAY_MS + (r.hour * 60 + r.minute) * 60000;
  while (start + r.lengthMs + SIEGE_GRACE_MS <= now) {
    start += 7 * SOC_DAY_MS;
  }
  while (start - 7 * SOC_DAY_MS + r.lengthMs + SIEGE_GRACE_MS > now) {
    start -= 7 * SOC_DAY_MS;
  }
  return start;
}

function siegeKey(worldId: string): string {
  return worldId + "_siege";
}

function siegeRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  return wldPart(nk, worldId, "siege");
}

// Reads, rolls the week if its slot is over, edits, writes (versioned).
function siegeEdit(nk: nkruntime.Nakama, worldId: string, edit: (s: { [key: string]: any }) => void): { [key: string]: any } {
  let out: { [key: string]: any } = {};
  let unopposed = "";
  const now = socNow();
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: siegeKey(worldId), edit: function (s) {
    unopposed = siegeRoll(nk, s, now);
    edit(s);
    out = s;
  } }]);
  siegeUnopposed(nk, worldId, unopposed, now);
  return out;
}

function siegeNewWeek(start: number): { [key: string]: any } {
  return { start: start, signups: [], allies: [], invites: {}, orders: {}, bots: false, checkpoint: null, result: null, resumed: 0 };
}

// Moves the stored week on when its slot (plus grace) is over. Only changes `s`; returns the holder's crew id when it
// kept the Fort unopposed (the caller hands out the badge and the World event once the write went through).
function siegeRoll(nk: nkruntime.Nakama, s: { [key: string]: any }, now: number): string {
  const start = siegeSlotFrom(nk, now);
  if (!s.week) {
    s.week = siegeNewWeek(start);
    s.history = s.history || [];
    return "";
  }
  const w = s.week;
  if (Number(w.start) >= start) {
    return "";
  }
  if (!w.result && w.checkpoint && (w.signups || []).length > 0 && Number(w.resumed || 0) < 2) {
    w.start = start;                                     // the server went down mid-siege: resume at the next slot
    w.resumed = Number(w.resumed || 0) + 1;
    return "";
  }
  let unopposed = "";
  if (!w.result) {
    unopposed = (w.signups || []).length === 0 && s.holder ? String(s.holder) : "";
    s.history = (s.history || []).concat([{ week: w.start, holder: s.holder || "", winner: s.holder || "", phase: "",
      unopposed: unopposed !== "", played: false }]).slice(-20);
  }
  s.week = siegeNewWeek(start);
  return unopposed;
}

// Nobody signed up: the holder keeps the Fort and its members get a badge, never money (D-200).
function siegeUnopposed(nk: nkruntime.Nakama, worldId: string, crew: string, now: number): void {
  if (crew === "") {
    return;
  }
  const c = socCrew(nk, crew);
  (c ? c.members || [] : []).forEach(function (m: any) { socBadgeGrant(nk, String(m.id), "badge_fort_held_unopposed"); });
  wldAppend(nk, worldId, [{ type: "siege", at: now, by: "siege", visibility: "public", actors: [crew], data: { crew: crew, outcome: "unopposed" } }]);
}

function siegeState(nk: nkruntime.Nakama, w: { [key: string]: any }, now: number): string {
  const len = siegeRules(nk).lengthMs;
  if (w.result) { return "done"; }
  if (now < Number(w.start) - SIEGE_PREP_MS) { return "signup"; }
  if (now < Number(w.start)) { return "prep"; }
  if (now < Number(w.start) + len) { return "live"; }
  return "report";
}

function siegeSide(s: { [key: string]: any }, crew: string): string {
  if (crew === "") { return ""; }
  if (s.holder === crew || (s.week.allies || []).indexOf(crew) >= 0) { return "defend"; }
  return (s.week.signups || []).some(function (x: any) { return x.crew === crew; }) ? "attack" : "";
}

// Crews allied with `crew` in an open war (same side), itself included.
function siegeAlliance(nk: nkruntime.Nakama, worldId: string, crew: string): string[] {
  const out = [crew];
  (warIndex(nk, worldId).open || []).forEach(function (id: string) {
    const w = warRead(nk, worldId, id);
    if (!w || w.state === "ended") { return; }
    ["attacker", "defender"].forEach(function (side) {
      const crews = [String(w[side])].concat(((w.allies || {})[side] || []).map(String));
      if (crews.indexOf(crew) >= 0) {
        crews.forEach(function (c) { if (out.indexOf(c) < 0) { out.push(c); } });
      }
    });
  });
  return out;
}

function siegeOrderCheck(side: string, order: any): { ok: boolean; cost: number; clean: { [kind: string]: number } } {
  const clean: { [kind: string]: number } = {};
  let cost = 0;
  let ok = order !== null && typeof order === "object" && !socIsArray(order);
  if (ok) {
    Object.keys(order).forEach(function (kind) {
      const it = SIEGE_ITEMS[kind];
      const n = Number(order[kind]);
      if (!it || (it.side !== "both" && it.side !== side) || !(n >= 0 && n <= it.cap && Math.floor(n) === n)) {
        ok = false;
        return;
      }
      if (n > 0) {
        clean[kind] = n;
        cost += n * it.price;
      }
    });
  }
  return { ok: ok, cost: cost, clean: clean };
}

function siegeColour(crew: string): string {
  return crew === "" ? "" : TURF_COLOURS[socHash(crew, TURF_COLOURS.length)];
}

function siegeWins(s: { [key: string]: any }, crew: string): number {
  return (s.history || []).filter(function (h: any) { return h.played && h.winner === crew; }).length;
}

function rpcSiegeBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const s = siegeEdit(nk, worldId, function () { /* roll the week if it is over */ });
  const w = s.week;
  const now = socNow();
  const names: { [id: string]: string } = {};
  const mine = socMyCrew(nk, me);
  const myId = mine ? String(mine.id) : "";
  const side = siegeSide(s, myId);
  const order = (w.orders || {})[myId] || { items: {}, cost: 0 };
  const bank = mine ? bankRead(nk, worldId, myId) : null;
  return JSON.stringify({
    state: siegeState(nk, w, now), starts_at: w.start, prep_at: Number(w.start) - SIEGE_PREP_MS,
    ends_at: Number(w.start) + siegeRules(nk).lengthMs, resumed: Number(w.resumed || 0) > 0,
    holder: s.holder ? { name: wldCrewName(nk, String(s.holder), names), colour: siegeColour(String(s.holder)), mine: s.holder === myId,
      since: s.holderSince || 0, perks: FORT_PERKS } : null,
    attackers: (w.signups || []).map(function (x: any) {
      const c = socCrew(nk, String(x.crew));
      return { name: wldCrewName(nk, String(x.crew), names), size: c ? (c.members || []).length : 0, wins: siegeWins(s, String(x.crew)),
        colour: siegeColour(String(x.crew)), mine: x.crew === myId };
    }),
    allies: (w.allies || []).map(function (id: string) { return wldCrewName(nk, id, names); }),
    bots: w.bots === true,
    my: { side: side, officer: mine ? bankIsOfficer(mine, me) : false, leader: mine ? mine.leader === me : false, order: order.items || {},
      cost: Number(order.cost || 0), bank: bank ? Number(bank.clean || 0) : 0, invited: mine ? !!(w.invites || {})[myId] : false },
    items: SIEGE_ITEMS, max_crews: SIEGE_MAX_CREWS,
    history: (s.history || []).slice(-5).map(function (h: any) {
      return { week: h.week, winner: h.winner ? wldCrewName(nk, String(h.winner), names) : "", phase: h.phase || "", unopposed: !!h.unopposed,
        played: !!h.played };
    }),
  });
}

function siegeOfficer(nk: nkruntime.Nakama, me: string, leaderOnly: boolean): { [key: string]: any } {
  const mine = socMyCrew(nk, me);
  if (!mine || !(leaderOnly ? mine.leader === me : bankIsOfficer(mine, me))) {
    throw socError(leaderOnly ? "Only the crew leader can do that." : "Only the crew leader and officers can do that.", 7);
  }
  return mine;
}

function rpcSiegeSignup(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId) || !wldChar(nk, me, worldId)) {
    throw socError("Bad request.", 3);
  }
  const mine = siegeOfficer(nk, me, false);
  const alliance = siegeAlliance(nk, worldId, String(mine.id));
  let why = "";
  siegeEdit(nk, worldId, function (s) {
    why = "";
    const w = s.week;
    if (siegeState(nk, w, socNow()) !== "signup") { why = "Sign-up for this week's siege has closed."; return; }
    if (siegeSide(s, String(mine.id)) !== "") { why = "Your crew is already in this siege."; return; }
    if ((w.signups || []).length >= SIEGE_MAX_CREWS) { why = "This siege is full (10 attacking crews)."; return; }
    const allied = (w.signups || []).filter(function (x: any) { return alliance.indexOf(String(x.crew)) >= 0; }).length;
    if (allied >= SIEGE_ALLIANCE_MAX) { why = "Three crews from your alliance already signed up."; return; }
    w.signups = (w.signups || []).concat([{ crew: String(mine.id), by: me, at: socNow() }]);
  });
  if (why !== "") {
    throw socError(why, 9);
  }
  return JSON.stringify({ ok: true });
}

function rpcSiegeWithdraw(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const mine = siegeOfficer(nk, me, false);
  let ok = false;
  siegeEdit(nk, worldId, function (s) {
    ok = siegeState(nk, s.week, socNow()) === "signup" && siegeSide(s, String(mine.id)) === "attack";
    if (ok) {
      s.week.signups = s.week.signups.filter(function (x: any) { return x.crew !== mine.id; });
    }
  });
  if (!ok) {
    throw socError("You can only leave before the preparation day.", 9);
  }
  return JSON.stringify({ ok: true });
}

function rpcSiegeAllyInvite(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const ally = socCrew(nk, String(req.crew || ""));
  if (!wldRecord(nk, worldId) || !ally) {
    throw socError("Bad request.", 3);
  }
  const mine = siegeOfficer(nk, me, true);
  let why = "";
  siegeEdit(nk, worldId, function (s) {
    why = "";
    const w = s.week;
    if (s.holder !== mine.id) { why = "Only the Fort's holder can call allies."; return; }
    if (siegeState(nk, w, socNow()) !== "signup" || siegeSide(s, String(ally.id)) !== "") { why = "That crew can't join your side."; return; }
    if (1 + (w.allies || []).length >= SIEGE_ALLIANCE_MAX) { why = "Your side already has three crews."; return; }
    w.invites = w.invites || {};
    w.invites[String(ally.id)] = { by: me, at: socNow() };
  });
  if (why !== "") {
    throw socError(why, 9);
  }
  return JSON.stringify({ ok: true });
}

function rpcSiegeAllyAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const mine = siegeOfficer(nk, me, true);
  let ok = false;
  siegeEdit(nk, worldId, function (s) {
    const w = s.week;
    ok = !!(w.invites || {})[String(mine.id)] && siegeState(nk, w, socNow()) === "signup" && siegeSide(s, String(mine.id)) === ""
      && 1 + (w.allies || []).length < SIEGE_ALLIANCE_MAX;
    if (ok) {
      w.allies = (w.allies || []).concat([String(mine.id)]);
      delete w.invites[String(mine.id)];
    }
  });
  if (!ok) {
    throw socError("That invitation isn't open any more.", 9);
  }
  return JSON.stringify({ ok: true });
}

function rpcSiegeOrder(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const mine = siegeOfficer(nk, me, false);
  const s0 = siegeEdit(nk, worldId, function () { /* roll */ });
  const side = siegeSide(s0, String(mine.id));
  if (side === "" || siegeState(nk, s0.week, socNow()) !== "prep") {
    throw socError("Orders are placed on the preparation day by crews in the siege.", 9);
  }
  const check = siegeOrderCheck(side, req.order);
  if (!check.ok) {
    throw socError("That order breaks an item's cap.", 3);   // AC4: caps, so money can't win alone
  }
  // Charge the difference first (the bank's own versioned write), then record the order; refund if it changed meanwhile.
  const before = Number(((s0.week.orders || {})[String(mine.id)] || {}).cost || 0);
  const diff = check.cost - before;
  let paid = false;
  bankEdit(nk, worldId, String(mine.id), function (v) {
    paid = diff <= 0 || Number(v.clean) >= diff;
    if (paid && diff !== 0) {
      v.clean = Number(v.clean) - diff;
      bankEntry(v, "siege", me, "", -diff, 0, diff > 0 ? "siege order" : "siege order refund");
    }
  });
  if (!paid) {
    throw socError("The crew bank doesn't have that much.", 8);
  }
  let raced = false;
  siegeEdit(nk, worldId, function (s) {
    const cur = Number(((s.week.orders || {})[String(mine.id)] || {}).cost || 0);
    raced = cur !== before;
    if (!raced) {
      s.week.orders = s.week.orders || {};
      s.week.orders[String(mine.id)] = { items: check.clean, cost: check.cost, by: me, at: socNow() };
    }
  });
  if (raced) {
    bankEdit(nk, worldId, String(mine.id), function (v) {
      v.clean = Number(v.clean) + diff;
      bankEntry(v, "siege", me, "", diff, 0, "siege order undone");
    });
    throw socError("Someone else changed the order. Try again.", 10);
  }
  return JSON.stringify({ ok: true, cost: check.cost, charged: diff });
}

function rpcSiegeBots(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const mine = siegeOfficer(nk, me, true);
  let ok = false;
  siegeEdit(nk, worldId, function (s) {
    ok = s.holder === mine.id && ["signup", "prep"].indexOf(siegeState(nk, s.week, socNow())) >= 0;
    if (ok) {
      s.week.bots = req.on === true;
    }
  });
  if (!ok) {
    throw socError("Only the Fort's holder can choose that, before the siege.", 9);
  }
  return JSON.stringify({ ok: true });
}

function siegeCrewLine(nk: nkruntime.Nakama, worldId: string, s: { [key: string]: any }, crew: string, side: string): { [key: string]: any } {
  const c = socCrew(nk, crew);
  return { crew: crew, name: c ? String(c.name) : "", side: side, colour: siegeColour(crew),
    members: (c ? c.members || [] : []).map(function (m: any) { return String(m.id); }).filter(function (id: string) { return !!wldChar(nk, id, worldId); }),
    order: ((s.week.orders || {})[crew] || {}).items || {} };
}

// The week's booking behind a game server's token: {world, week}, or null.
function siegeBooking(nk: nkruntime.Nakama, token: string): any {
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return null;
  }
  const got = nk.storageRead([{ collection: MM, key: "sg_m_" + token, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function siegeMatchInfo(ctx: nkruntime.Context, nk: nkruntime.Nakama, me: string, gs: any): any {
  return { host: gs.host, port: gs.port, token: gs.token, cert: gs.cert || "", ticket: matchTicket(ctx, nk, me, String(gs.token)),
    mode: "siege" };
}

// A member of a crew in this week's line-up (either side) gets the week's siege server while the slot is live. The
// first one books a free game server for the whole siege; everyone after joins the same one (D-1110).
function rpcSiegePlay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const crew = socMyCrew(nk, me);
  const s = siegeEdit(nk, worldId, function () { /* roll */ });
  const now = socNow();
  if (!crew || siegeSide(s, String(crew.id)) === "") {
    throw socError("Your crew isn't in this week's siege.", 9);
  }
  if (siegeState(nk, s.week, now) !== "live") {
    throw socError("The siege isn't on right now.", 9);
  }
  let roster = 0;
  [String(s.holder || "")].concat(s.week.allies || []).concat((s.week.signups || []).map(function (x: any) { return String(x.crew); }))
    .forEach(function (id: string) {
      const c = id ? socCrew(nk, id) : null;
      roster += c ? (c.members || []).length : 0;
    });
  return JSON.stringify(siegeBookServer(ctx, nk, me, "sg_w_" + worldId, Number(s.week.start), roster, { world: worldId, week: Number(s.week.start) }));
}

// One game server per siege (the Fort's week, or a war's booked slot), for both sides: whoever writes the booking
// record `bKey` first books a free server; everyone after joins it. A booked server that went away is replaced after a
// minute (it resumes from the checkpoint). Returns {match} or {queued}. `booking` is what the server's token maps to.
function siegeBookServer(ctx: nkruntime.Context, nk: nkruntime.Nakama, me: string, bKey: string, period: number, roster: number,
                         booking: { [key: string]: any }): { [key: string]: any } {
  const now = socNow();
  const servers = mmServers(nk, now);
  const got = nk.storageRead([{ collection: MM, key: bKey, userId: SYSTEM_USER }]);
  const booked = got.length > 0 ? socPlain(got[0].value) : null;
  if (booked && Number(booked.week) === period) {
    for (const gs of servers) {
      if (gs.token === booked.token) {
        return { match: siegeMatchInfo(ctx, nk, me, gs) };
      }
    }
    if (now - Number(booked.at || 0) < 60000) {
      return { queued: true };   // the server is starting up: try again in a moment
    }
  }
  for (const gs of servers) {
    if (gs.token || gs.state !== "idle") {
      continue;
    }
    const token = nk.uuidv4().replace(/-/g, "");
    try {   // one server per siege: whoever writes the booking first wins
      nk.storageWrite([{ collection: MM, key: bKey, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
        value: { token: token, week: period, at: now }, version: got.length > 0 ? got[0].version : "*" }]);
    } catch (e) {
      return { queued: true };
    }
    gs.token = token;
    gs.seed = Math.floor(Math.random() * 1000000) + 1;
    gs.assigned = now;
    gs.humansExpected = Math.max(1, Math.min(60, roster));
    gs.reserved = gs.humansExpected;
    gs.mode = "siege";
    gs.lobby = "";
    gs.caseId = String(booking.world || "");
    gs.room = false;
    gs.ranked = false;
    gs.bots = true;
    if (!writeServerIf(nk, gs, gs._v || "*")) {
      nk.storageDelete([{ collection: MM, key: bKey, userId: SYSTEM_USER }]);
      return { queued: true };
    }
    nk.storageWrite([{ collection: MM, key: "sg_m_" + token, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
      value: Object.assign({ at: now }, booking) }]);
    return { match: siegeMatchInfo(ctx, nk, me, gs) };
  }
  return { queued: true };
}

// Servers only: each ticket → its user id if really signed for this siege's token, else "" (seats go by user, T-35).
function rpcSiegeWho(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const p = parseJson(payload);
  const token = String(p.token || "");
  if (!siegeBooking(nk, token)) {
    throw socError("No such siege.", 5);
  }
  const raw: any[] = socIsArray(p.tickets) ? p.tickets.slice(0, 80) : [];
  return JSON.stringify({ users: raw.map(function (t) { return matchTicketUser(ctx, nk, String(t || "").substring(0, 200), token); }) });
}

function rpcSiegeServer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  let worldId = String(req.world_id || "");
  if (req.token !== undefined) {
    const b = siegeBooking(nk, String(req.token));
    if (!b) {
      throw socError("No such siege.", 5);
    }
    if (b.war) {
      return JSON.stringify(warSiegeServer(nk, b));   // a war siege on a crew's HQ (DR-052)
    }
    worldId = String(b.world);
  }
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const s = siegeEdit(nk, worldId, function () { /* roll */ });
  const w = s.week;
  const defend = s.holder ? [siegeCrewLine(nk, worldId, s, String(s.holder), "defend")] : [];
  (w.allies || []).forEach(function (id: string) { defend.push(siegeCrewLine(nk, worldId, s, id, "defend")); });
  return JSON.stringify({ world_id: worldId, week: w.start, state: siegeState(nk, w, socNow()), length_ms: siegeRules(nk).lengthMs, defend: defend,
    attack: (w.signups || []).map(function (x: any) { return siegeCrewLine(nk, worldId, s, String(x.crew), "attack"); }),
    bots: w.bots === true, resume: w.checkpoint || null });
}

function rpcSiegeCheckpoint(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const wb = req.token !== undefined ? siegeBooking(nk, String(req.token)) : null;
  if (wb && wb.war) {
    return JSON.stringify({ ok: warSiegeCheckpoint(nk, wb, req) });
  }
  const worldId = String(req.world_id || "");
  const st = req.state;
  if (!wldRecord(nk, worldId) || !st || typeof st !== "object" || SIEGE_PHASES.indexOf(String(st.phase)) < 0 || JSON.stringify(st).length > 8000) {
    throw socError("Bad request.", 3);
  }
  let ok = false;
  siegeEdit(nk, worldId, function (s) {
    ok = Number(s.week.start) === Number(req.week) && !s.week.result;
    if (ok) {
      s.week.checkpoint = { phase: String(st.phase), stage_time: Number(st.stage_time) || 0, props: st.props || {}, score: st.score || {},
        tower_hold: st.tower_hold || {}, at: socNow() };
    }
  });
  return JSON.stringify({ ok: ok });
}

function rpcSiegeResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const wb = req.token !== undefined ? siegeBooking(nk, String(req.token)) : null;
  if (wb && wb.war) {
    return JSON.stringify(warSiegeResult(nk, wb, req));
  }
  const worldId = String(req.world_id || "");
  const winner = String(req.winner_crew || "");
  const phase = String(req.phase || "");
  if (!wldRecord(nk, worldId) || SIEGE_PHASES.indexOf(phase) < 0) {
    throw socError("Bad request.", 3);
  }
  const players = (socIsArray(req.players) ? req.players : []).slice(0, 120).map(function (p: any) { return socUserIdFrom(p || {}, "user_id"); })
    .filter(function (id: string) { return id !== ""; });
  let outcome = "";
  let holder = "";
  let before = "";
  let lineup: string[] = [];
  siegeEdit(nk, worldId, function (s) {
    outcome = "";
    const w = s.week;
    if (Number(w.start) !== Number(req.week) || w.result || ["live", "report"].indexOf(siegeState(nk, w, socNow())) < 0) { return; }
    before = String(s.holder || "");
    lineup = [before].concat(w.allies || []).concat((w.signups || []).map(function (x: any) { return String(x.crew); }));
    // Only one crew can win (edge case): an attacker takes it; anything else (the holder, an ally, nobody) holds it.
    const side = siegeSide(s, winner);
    holder = side === "attack" ? winner : before;
    outcome = side === "attack" ? "taken" : "held";
    w.result = { winner: holder, phase: phase, at: socNow() };
    if (holder !== before) {
      s.holder = holder;
      s.holderSince = socNow();
    }
    s.history = (s.history || []).concat([{ week: w.start, holder: before, winner: holder, phase: phase, unopposed: false, played: true }]).slice(-20);
  });
  if (outcome === "") {
    return JSON.stringify({ ok: false });
  }
  // Badges for everyone who fought in a crew of the line-up (Memory Book moments come from the badges, AC7).
  players.forEach(function (id: string) {
    const c = socMyCrew(nk, id);
    const crew = c ? String(c.id) : "";
    if (lineup.indexOf(crew) < 0) { return; }
    socBadgeGrant(nk, id, "badge_fort_siege");
    if (crew === holder && outcome === "taken") { socBadgeGrant(nk, id, "badge_fort_taken"); }
    if (crew === holder && outcome === "held" && holder !== "") { socBadgeGrant(nk, id, "badge_fort_defended"); }
  });
  wldAppend(nk, worldId, [{ type: "siege", at: socNow(), by: "siege", visibility: "public", actors: [holder, before].filter(function (x) { return x !== ""; }),
    data: { crew: holder, other: before, outcome: outcome, phase: phase } }]);
  return JSON.stringify({ ok: true, outcome: outcome });
}

// The crew holding the Fort right now ("" = nobody).
function siegeHolder(nk: nkruntime.Nakama, worldId: string): string {
  return String(siegeRead(nk, worldId).holder || "");
}

function rpcFortJobReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  const base = FORT_JOBS[String(req.job || "")];
  const ref = String(req.ref || "");
  if (!wldRecord(nk, worldId) || user === "" || base === undefined || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref) || !wldChar(nk, user, worldId)) {
    throw socError("Bad request.", 3);
  }
  const c = socMyCrew(nk, user);
  if (!c || String(c.id) !== siegeHolder(nk, worldId)) {
    return JSON.stringify({ ok: true, paid: 0 });        // only the holding crew's members
  }
  let fresh = false;
  socCharEdit(nk, user, worldId, function (v) {
    const refs: string[] = socIsArray(v.fort_refs) ? v.fort_refs : [];
    fresh = refs.indexOf(ref) < 0;
    v.fort_refs = fresh ? refs.concat([ref]).slice(-200) : refs;
  });
  if (!fresh) {
    return JSON.stringify({ ok: true, paid: 0 });
  }
  return JSON.stringify({ ok: true, paid: wldEarn(nk, user, worldId, base, "turf_job", ref) });
}

// The hourly World tick: rolls a finished week (unopposed holds and crashes are handled there).
function wldSiegeTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  let unopposed = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: siegeKey(worldId), edit: function (s) {
    unopposed = siegeRoll(nk, s, now);
  } }]);
  siegeUnopposed(nk, worldId, unopposed, now);
}
