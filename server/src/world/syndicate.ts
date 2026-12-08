// The Syndicate: secret ranks, cell-blind cells, beatable operations, district influence and the Board
// (DR-080, ₹0 code per D-203). Decision D-1003. The client (secret app, planner) is DR-079; bosses are DR-081.
//
//   syndicate_apply {world_id}        secretly ask to join (needs a character); a handler then gives a test mission
//   syndicate_test_result {world_id, user_id, passed}   SERVERS ONLY: passed → a codename and rank Runner
//   syndicate_me {world_id}           → your codename, rank, points, cell (size only) and, for Cell Leaders, the cell code
//   syndicate_cell_create {world_id}  rank Cell Leader+: a new cell (max 8) with a join code
//   syndicate_cell_join {world_id, code}  join a cell by its code (members only learn the code in-game)
//   syndicate_cell {world_id}         Cell Leaders: their members (codename, rank). Nobody else gets member lists (AC1)
//   syndicate_op_plan {world_id, target_kind, target, district, at, agents, squads, routes_blocked, warning_min}
//                                     Cell Leaders: 2 per cell per week; the beatability check; repeat-target limits (AC2)
//   syndicate_op_result {world_id, op_id, success, exposed: [user ids]}   SERVERS ONLY: influence, points, exposure (AC5)
//   syndicate_counter {world_id, district, kind}   SERVERS ONLY: a Resistance / police counter lowers influence
//   syndicate_influence {world_id}    → every district: influence, cap, effects, Resistance bonus missions (AC3)
//   syndicate_defect {world_id, evidence: [op ids]}  hand your cell's operations to the Resistance (AC5)
//   syndicate_leave {world_id}        membership ends any time
//   syndicate_season_end {world_id}   SERVERS / admins: the Board (top 5 by season points) (AC4)
//   syndicate_board {world_id}        → the Board's codenames only
//   syndicate_boss_consent {world_id, consent, fictional_face}  Board members: DR-081 boss consent (withdraw any time)
//   syndicate_audit {world_id}        (admins) everything, with real accounts
// Nothing here appears in profiles, crews or public World events with a player's id, except an exposure's city
// bounty (that is the exposure). Operations target districts, crews, events and story objects, never one player.

const SYND_RANKS = ["runner", "operative", "lieutenant", "cell_leader", "board"];
const SYND_RANK_POINTS = [0, 100, 300, 600];
const SYND_CELL_MAX = 8;
const SYND_OPS_PER_WEEK = 2;
const SYND_TARGETS = ["district", "crew", "event", "story"];
const SYND_CODENAMES = ["Wren", "Kite", "Heron", "Myna", "Koel", "Shrike", "Egret", "Lark", "Finch", "Ibis", "Drongo", "Bulbul",
  "Hoopoe", "Sparrow", "Crane", "Osprey", "Plover", "Swift", "Tern", "Robin", "Raven", "Rook", "Jay", "Owl", "Falcon", "Kestrel",
  "Hawk", "Merlin", "Pipit", "Babbler", "Barbet", "Minivet", "Sunbird", "Tailor", "Oriole", "Magpie", "Starling", "Curlew", "Stork", "Teal"];
// The beatability check (AC2), as data: a counter path must exist.
const SYND_BEAT = { routes: 3, maxRoutesBlocked: 2, maxStrength: 60, squadStrength: 10, agentStrength: 5, minWarningMin: 10, minLeadMs: 30 * 60 * 1000,
  crewRepeatMs: 7 * SOC_DAY_MS, districtPerWeek: 1 };
// Influence (AC3), as data.
const SYND_INFLUENCE = { success: 10, fail: -5, counter: -8, cap: 70, capNoResistance: 100, resistanceAbsentMs: 7 * SOC_DAY_MS };
const SYND_EFFECTS = [
  { min: 0, cost: 1.0, squads: 0, police: 1.0 }, { min: 30, cost: 1.1, squads: 1, police: 0.9 },
  { min: 60, cost: 1.25, squads: 2, police: 0.8 }, { min: 85, cost: 1.5, squads: 3, police: 0.7 },
];
const SYND_OP_POINTS = { success: 40, fail: 10 };
const SYND_EXPOSURE_BOUNTY = 5 * 1000;            // 5× the base city bounty
const SYND_LEADER_IDLE_MS = 7 * SOC_DAY_MS;

function syndKey(worldId: string): string {
  return worldId + "_syndicate";
}

function syndRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: syndKey(worldId), userId: SYSTEM_USER }]);
  return syndInit(got.length > 0 ? socPlain(got[0].value) : {});
}

function syndInit(v: { [key: string]: any }): { [key: string]: any } {
  v.members = v.members || {}; v.cells = v.cells || {}; v.ops = v.ops || {}; v.influence = v.influence || {};
  v.resistanceSeen = v.resistanceSeen || {}; v.pending = v.pending || {}; v.resistance = v.resistance || {}; v.log = v.log || [];
  v.board = v.board || null; v.created = v.created || socNow();
  return v;
}

function syndEdit(nk: nkruntime.Nakama, worldId: string, edit: (v: { [key: string]: any }) => void, more?: SocEdit[]): void {
  const first: SocEdit = { collection: WORLD_STATE, userId: SYSTEM_USER, key: syndKey(worldId), edit: function (v: { [key: string]: any }) {
    syndInit(v); edit(v); v.log = v.log.slice(-500);
  } };
  socUpdate(nk, [first].concat(more || []));
}

function syndRankOf(points: number): string {
  let r = 0;
  SYND_RANK_POINTS.forEach(function (p, i) { if (points >= p) { r = i; } });
  return SYND_RANKS[r];
}

function syndMember(nk: nkruntime.Nakama, worldId: string, me: string): { v: { [key: string]: any }; m: { [key: string]: any } } {
  const v = syndRead(nk, worldId);
  const m = v.members[me];
  if (!m) {
    throw socError("Bad request.", 3);   // the same answer whether or not you were ever a member
  }
  return { v: v, m: m };
}

function syndCap(v: { [key: string]: any }, district: string, now: number): number {
  const seen = Number(v.resistanceSeen[district] || v.created || now);
  return now - seen >= SYND_INFLUENCE.resistanceAbsentMs ? SYND_INFLUENCE.capNoResistance : SYND_INFLUENCE.cap;
}

function syndInfluenceAdd(v: { [key: string]: any }, district: string, change: number, now: number): void {
  v.influence[district] = Math.max(0, Math.min(syndCap(v, district, now), Number(v.influence[district] || 0) + change));
}

function syndEffects(n: number): { [key: string]: number } {
  let e = SYND_EFFECTS[0];
  SYND_EFFECTS.forEach(function (x) { if (n >= x.min) { e = x; } });
  return { cost: e.cost, squads: e.squads, police: e.police };
}

function rpcSyndicateApply(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  syndEdit(nk, worldId, function (v) {
    if (!v.members[me] && !v.resistance[me]) { v.pending[me] = socNow(); }
  });
  return JSON.stringify({ ok: true });   // the same reply either way: nothing to learn here
}

function rpcSyndicateTestResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const user = socUserIdFrom(req, "user_id");
  let codename = "";
  syndEdit(nk, worldId, function (v) {
    codename = "";
    if (v.pending[user] === undefined || v.members[user]) { return; }
    delete v.pending[user];
    if (req.passed !== true) { return; }
    const used: { [name: string]: boolean } = {};
    Object.keys(v.members).forEach(function (u) { used[v.members[u].codename] = true; });
    const start = mysHash(worldId + "|" + user) % SYND_CODENAMES.length;
    for (let i = 0; i < SYND_CODENAMES.length * 10 && codename === ""; i++) {
      const name = SYND_CODENAMES[(start + i) % SYND_CODENAMES.length] + (i >= SYND_CODENAMES.length ? String(Math.floor(i / SYND_CODENAMES.length) + 1) : "");
      if (!used[name]) { codename = name; }
    }
    v.members[user] = { codename: codename, points: 0, season: 0, rank: "runner", cell: "", at: socNow(), lastActive: socNow() };
    v.log.push({ at: socNow(), kind: "joined", user: user });
  });
  return JSON.stringify({ ok: true, member: codename !== "" });
}

function rpcSyndicateMe(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const v = syndRead(nk, worldId);
  const m = v.members[me];
  if (!m) {
    return JSON.stringify({ member: false, applied: v.pending[me] !== undefined });
  }
  const cell = m.cell ? v.cells[m.cell] : null;
  const out: { [key: string]: any } = { member: true, codename: m.codename, rank: m.rank, points: m.points,
    cell: cell ? { size: cell.members.length, burnt: cell.burnt === true, leader: cell.leader === me } : null,
    board: !!v.board && (v.board.members || []).some(function (b: any) { return b.user === me; }) };
  if (cell && cell.leader === me) { out.cell.code = cell.code; }
  return JSON.stringify(out);
}

function rpcSyndicateCellCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const f = syndMember(nk, worldId, me);
  if (SYND_RANKS.indexOf(f.m.rank) < 3 || (f.m.cell && f.v.cells[f.m.cell] && f.v.cells[f.m.cell].leader === me)) {
    throw socError("Not at your rank.", 7);
  }
  const id = nk.uuidv4();
  const code = (mysHash(id + "|code") % 900000 + 100000).toString(36).toUpperCase();
  syndEdit(nk, worldId, function (v) {
    const m = v.members[me];
    if (m.cell && v.cells[m.cell]) {
      v.cells[m.cell].members = v.cells[m.cell].members.filter(function (u: string) { return u !== me; });
    }
    v.cells[id] = { id: id, code: code, leader: me, members: [me], ops: [], burnt: false, at: socNow() };
    m.cell = id;
    v.log.push({ at: socNow(), kind: "cell_create", user: me, cell: id });
  });
  return JSON.stringify({ ok: true, code: code });
}

function rpcSyndicateCellJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const code = String(req.code || "").toUpperCase().substring(0, 12);
  const f = syndMember(nk, worldId, me);
  const cell = Object.keys(f.v.cells).map(function (k) { return f.v.cells[k]; })
    .filter(function (c: any) { return c.code === code && !c.burnt; })[0];
  if (!cell || isBlocked(nk, me, cell.leader)) {
    throw socError("That code doesn't work.", 3);
  }
  let problem = "";
  syndEdit(nk, worldId, function (v) {
    const c = v.cells[cell.id];
    const m = v.members[me];
    problem = c.members.length >= SYND_CELL_MAX ? "full" : m.cell === c.id ? "same" : "";
    if (problem !== "") { return; }
    if (m.cell && v.cells[m.cell]) { v.cells[m.cell].members = v.cells[m.cell].members.filter(function (u: string) { return u !== me; }); }
    c.members.push(me);
    m.cell = c.id;
    v.log.push({ at: socNow(), kind: "cell_join", user: me, cell: c.id });
  });
  if (problem === "full") {
    throw socError("That cell is full.", 9);
  }
  return JSON.stringify({ ok: true });
}

function rpcSyndicateCell(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const f = syndMember(nk, worldId, me);
  const cell = f.m.cell ? f.v.cells[f.m.cell] : null;
  if (!cell || cell.leader !== me) {
    throw socError("Only the Cell Leader can do that.", 7);   // AC1: member lists for Cell Leaders only
  }
  return JSON.stringify({ members: cell.members.map(function (u: string) {
    return { codename: f.v.members[u].codename, rank: f.v.members[u].rank, you: u === me };
  }), ops: cell.ops.map(function (id: string) { const o = f.v.ops[id]; return { op_id: id, target_kind: o.kind, district: o.district, at: o.at, state: o.state }; }) });
}

// AC2: the beatability check. Returns the reasons a plan is rejected (empty = beatable).
function syndBeatable(p: { [key: string]: any }, now: number): string[] {
  const out: string[] = [];
  if (SYND_TARGETS.indexOf(p.kind) < 0) { out.push("target"); }   // never a single player (DR-079 AC4)
  if (CAL_DISTRICTS.indexOf(p.district) < 0) { out.push("district"); }
  if (p.routesBlocked > SYND_BEAT.maxRoutesBlocked) { out.push("no_escape_route"); }
  if (p.squads * SYND_BEAT.squadStrength + p.agents * SYND_BEAT.agentStrength > SYND_BEAT.maxStrength) { out.push("too_strong"); }
  if (p.warningMin < SYND_BEAT.minWarningMin) { out.push("no_warning"); }
  if (p.at < now + SYND_BEAT.minLeadMs) { out.push("too_soon"); }
  return out;
}

function rpcSyndicateOpPlan(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const f = syndMember(nk, worldId, me);
  const cell = f.m.cell ? f.v.cells[f.m.cell] : null;
  if (!cell || cell.leader !== me || cell.burnt) {
    throw socError("Only the Cell Leader can do that.", 7);
  }
  const now = socNow();
  const p = { kind: String(req.target_kind || ""), target: String(req.target || "").substring(0, 64), district: String(req.district || ""),
    at: Math.floor(Number(req.at) || 0), agents: Math.max(0, Math.floor(Number(req.agents) || 0)), squads: Math.max(0, Math.floor(Number(req.squads) || 0)),
    routesBlocked: Math.max(0, Math.floor(Number(req.routes_blocked) || 0)), warningMin: Math.max(0, Math.floor(Number(req.warning_min) || 0)) };
  const reasons = syndBeatable(p, now);
  if (p.agents > cell.members.length) { reasons.push("agents"); }
  if (p.kind === "crew" && !socCrew(nk, p.target)) { reasons.push("target"); }
  if (reasons.length > 0) {
    return JSON.stringify({ ok: false, reasons: reasons });   // DR-079 AC3: rejected plans show why
  }
  const id = nk.uuidv4();
  let limit = "";
  syndEdit(nk, worldId, function (v) {
    const c = v.cells[cell.id];
    const mine = c.ops.map(function (o: string) { return v.ops[o]; }).filter(function (o: any) { return o && now - Number(o.planned) < 7 * SOC_DAY_MS; });
    const all = Object.keys(v.ops).map(function (k) { return v.ops[k]; });
    limit = mine.length >= SYND_OPS_PER_WEEK ? "week"
      : p.kind === "crew" && all.some(function (o: any) { return o.kind === "crew" && o.target === p.target && now - Number(o.planned) < SYND_BEAT.crewRepeatMs; }) ? "crew"
      : mine.filter(function (o: any) { return o.district === p.district; }).length >= SYND_BEAT.districtPerWeek ? "district" : "";
    if (limit !== "") { return; }
    v.ops[id] = { id: id, cell: c.id, kind: p.kind, target: p.target, district: p.district, at: p.at, agents: p.agents, squads: p.squads,
      planned: now, state: "planned", members: c.members.slice() };
    c.ops.push(id);
    v.log.push({ at: now, kind: "op_plan", user: me, op: id });
  });
  if (limit !== "") {
    return JSON.stringify({ ok: false, reasons: ["limit_" + limit] });
  }
  return JSON.stringify({ ok: true, op_id: id, risk: Math.min(90, 20 + p.agents * 5 + p.squads * 3) });
}

// Exposure (AC5): rank −1, the cell burnt if the leader is exposed, and a 5× city bounty. Applied inside a syndEdit.
function syndExpose(v: { [key: string]: any }, user: string, now: number): boolean {
  const m = v.members[user];
  if (!m) { return false; }
  const r = Math.max(0, Math.min(3, SYND_RANKS.indexOf(m.rank)) - 1);
  m.rank = SYND_RANKS[r];
  m.points = Math.min(Number(m.points), SYND_RANK_POINTS[r]);
  m.exposedAt = now;
  const cell = m.cell ? v.cells[m.cell] : null;
  if (cell && cell.leader === user) {
    cell.burnt = true;
    cell.members.forEach(function (u: string) { if (v.members[u]) { v.members[u].cell = ""; } });
    cell.members = [];
  }
  v.log.push({ at: now, kind: "exposed", user: user });
  return true;
}

function rpcSyndicateOpResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const opId = String(req.op_id || "");
  const success = req.success === true;
  const exposedIn: string[] = (socIsArray(req.exposed) ? req.exposed : []).map(function (x: any) { return String(x); });
  const now = socNow();
  let op: any = null;
  let exposed: string[] = [];
  // AC5: the op, influence, points, exposures and their bounties in one write.
  syndEdit(nk, worldId, function (v) {
    op = v.ops[opId] && v.ops[opId].state === "planned" ? v.ops[opId] : null;
    exposed = [];
    if (!op) { return; }
    op.state = success ? "success" : "failed";
    op.done = now;
    syndInfluenceAdd(v, op.district, success ? SYND_INFLUENCE.success : SYND_INFLUENCE.fail, now);
    (op.members || []).forEach(function (u: string) {
      const m = v.members[u];
      if (!m) { return; }
      const pts = success ? SYND_OP_POINTS.success : SYND_OP_POINTS.fail;
      m.points = Number(m.points) + pts; m.season = Number(m.season || 0) + pts; m.lastActive = now;
      const earned = syndRankOf(m.points);
      if (SYND_RANKS.indexOf(earned) > SYND_RANKS.indexOf(m.rank)) { m.rank = earned; }
    });
    exposedIn.forEach(function (u) { if ((op.members || []).indexOf(u) >= 0 && syndExpose(v, u, now)) { exposed.push(u); } });
  }, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_bounties", edit: function (b) {
    b.items = (b.items || []).concat(exposed.map(function (u) {
      return { id: "synd_" + opId + "_" + u, target: u, placer: "city", amount: SYND_EXPOSURE_BOUNTY, at: now, expires: now + BOUNTY_DAYS * SOC_DAY_MS, status: "open" };
    }));
  } }]);
  if (!op) {
    return JSON.stringify({ ok: true, applied: false });
  }
  // DR-079 AC6: every operation leaves evidence the Resistance and police can find. No identities here.
  wldAppend(nk, worldId, [{ type: "syndicate_op", at: now, by: "syndicate", visibility: "public", actors: [], data: { op: opId, district: op.district, kind: op.kind, result: op.state } }], "synd_op_" + opId);
  exposed.forEach(function (u) { heatLog(nk, worldId, "bounty_placed", "public", [u], { bounty: "synd_" + opId + "_" + u, amount: SYND_EXPOSURE_BOUNTY, city: true }); });
  return JSON.stringify({ ok: true, applied: true, exposed: exposed.length });
}

function rpcSyndicateCounter(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const district = String(req.district || "");
  const kind = String(req.kind || "");
  if (!wldRecord(nk, worldId) || CAL_DISTRICTS.indexOf(district) < 0 || ["resistance", "police"].indexOf(kind) < 0) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  syndEdit(nk, worldId, function (v) {
    if (kind === "resistance") { v.resistanceSeen[district] = now; }
    syndInfluenceAdd(v, district, SYND_INFLUENCE.counter, now);
  });
  return JSON.stringify({ ok: true });
}

function rpcSyndicateInfluence(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const worldId = String(parseJson(payload).world_id || "");
  const v = syndRead(nk, worldId);
  const now = socNow();
  return JSON.stringify({ districts: CAL_DISTRICTS.map(function (d) {
    const n = Number(v.influence[d] || 0);
    const cap = syndCap(v, d, now);
    // Edge case: influence stuck at the cap opens Resistance bonus missions there.
    return { district: d, influence: n, cap: cap, effects: syndEffects(n), resistance_bonus: n >= cap };
  }) });
}

function rpcSyndicateDefect(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const f = syndMember(nk, worldId, me);
  const evidence: string[] = (socIsArray(req.evidence) ? req.evidence : []).map(function (x: any) { return String(x); })
    .filter(function (id: string, i: number, a: string[]) { return a.indexOf(id) === i && f.v.ops[id] && (f.v.ops[id].members || []).indexOf(me) >= 0; });
  if (evidence.length === 0) {
    throw socError("Bring evidence from an operation you were part of.", 3);
  }
  const now = socNow();
  // AC5: leave, hand the evidence over and convert the rank, in one write.
  syndEdit(nk, worldId, function (v) {
    const m = v.members[me];
    if (!m) { return; }
    const cell = m.cell ? v.cells[m.cell] : null;
    if (cell) {
      cell.members = cell.members.filter(function (u: string) { return u !== me; });
      if (cell.leader === me) { cell.burnt = true; cell.members.forEach(function (u: string) { if (v.members[u]) { v.members[u].cell = ""; } }); cell.members = []; }
    }
    evidence.forEach(function (id) { if (v.ops[id]) { v.ops[id].handedOver = now; } });
    v.resistance[me] = { rank: Math.max(0, SYND_RANKS.indexOf(m.rank) - 1), at: now, codename: m.codename };
    delete v.members[me];
    v.log.push({ at: now, kind: "defected", user: me, evidence: evidence });
  });
  wldAppend(nk, worldId, [{ type: "syndicate_defection", at: now, by: "syndicate", visibility: "public", actors: [],
    data: { evidence: evidence.map(function (id) { return { op: id, district: f.v.ops[id].district }; }) } }]);
  return JSON.stringify({ ok: true, resistance_rank: Math.max(0, SYND_RANKS.indexOf(f.m.rank) - 1) });
}

function rpcSyndicateLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  syndEdit(nk, worldId, function (v) {
    delete v.pending[me];
    const m = v.members[me];
    if (!m) { return; }
    const cell = m.cell ? v.cells[m.cell] : null;
    if (cell) {
      cell.members = cell.members.filter(function (u: string) { return u !== me; });
      if (cell.leader === me) { syndPassLeadership(v, cell); }
    }
    delete v.members[me];
    v.log.push({ at: socNow(), kind: "left", user: me });
  });
  return JSON.stringify({ ok: true });
}

// The next rank takes over a cell (a leader who left, or one inactive for 7 days).
function syndPassLeadership(v: { [key: string]: any }, cell: { [key: string]: any }): void {
  const next = cell.members.filter(function (u: string) { return u !== cell.leader && v.members[u]; })
    .sort(function (a: string, b: string) { return Number(v.members[b].points) - Number(v.members[a].points) || (a < b ? -1 : 1); })[0];
  if (!next) {
    cell.burnt = true; cell.members = [];
    return;
  }
  cell.leader = next;
  if (SYND_RANKS.indexOf(v.members[next].rank) < 3) { v.members[next].rank = "cell_leader"; }
  v.log.push({ at: socNow(), kind: "cell_leader", user: next, cell: cell.id });
}

function rpcSyndicateSeasonEnd(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    socRequireAdmin(ctx, nk);
  }
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let board: any[] = [];
  syndEdit(nk, worldId, function (v) {
    board = Object.keys(v.members).filter(function (u) { return Number(v.members[u].season || 0) > 0; })
      .sort(function (a, b) { return Number(v.members[b].season) - Number(v.members[a].season) || (a < b ? -1 : 1); }).slice(0, 5)
      .map(function (u) { return { user: u, codename: v.members[u].codename, points: v.members[u].season }; });
    const old = v.board && v.board.members ? v.board.members : [];
    old.forEach(function (b: any) { const m = v.members[b.user]; if (m && m.rank === "board") { m.rank = syndRankOf(Number(m.points)); } });
    board.forEach(function (b) { v.members[b.user].rank = "board"; });
    Object.keys(v.members).forEach(function (u) { v.members[u].season = 0; });
    // AC4: DR-081's consent flags start unanswered; nobody becomes a boss without saying yes.
    v.board = { at: now, members: board.map(function (b) { return { user: b.user, codename: b.codename, points: b.points, consent: null, fictionalFace: false }; }) };
    v.log.push({ at: now, kind: "board", users: board.map(function (b) { return b.user; }) });
  });
  wldAppend(nk, worldId, [{ type: "syndicate_board", at: now, by: "syndicate", visibility: "public", actors: [], data: { codenames: board.map(function (b) { return b.codename; }) } }]);
  return JSON.stringify({ ok: true, board: board.length });
}

function rpcSyndicateBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const v = syndRead(nk, String(parseJson(payload).world_id || ""));
  return JSON.stringify({ board: v.board ? v.board.members.map(function (b: any) { return { codename: b.codename }; }) : [] });
}

function rpcSyndicateBossConsent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  let found = false;
  syndEdit(nk, worldId, function (v) {
    found = false;
    ((v.board || {}).members || []).forEach(function (b: any) {
      if (b.user === me) { found = true; b.consent = req.consent === true; b.fictionalFace = req.consent !== true || req.fictional_face === true; b.answered = socNow(); }
    });
  });
  if (!found) {
    throw socError("Bad request.", 3);
  }
  return JSON.stringify({ ok: true, consent: req.consent === true });
}

function rpcSyndicateAudit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const v = syndRead(nk, String(parseJson(payload).world_id || ""));
  return JSON.stringify({ members: v.members, cells: v.cells, ops: v.ops, resistance: v.resistance, board: v.board, log: v.log });
}

// The hourly World tick: Cell Leaders inactive for 7 days hand over to the next rank.
function wldSyndicateTick(nk: nkruntime.Nakama, worldId: string, now: number): void {
  const v = syndRead(nk, worldId);
  const idle = Object.keys(v.cells).filter(function (id) {
    const c = v.cells[id];
    const ch = c.burnt ? null : wldChar(nk, c.leader, worldId);
    return !c.burnt && now - Math.max(Number(ch ? ch.lastSeen || 0 : 0), Number((v.members[c.leader] || {}).lastActive || 0)) > SYND_LEADER_IDLE_MS;
  });
  if (idle.length === 0) {
    return;
  }
  syndEdit(nk, worldId, function (s) {
    idle.forEach(function (id) { if (s.cells[id] && !s.cells[id].burnt) { syndPassLeadership(s, s.cells[id]); } });
  });
}
