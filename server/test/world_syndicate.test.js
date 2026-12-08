// DR-080: the Syndicate. Membership secrecy in every payload (AC1); operation limits and the beatability check (AC2);
// influence math and caps as data (AC3); the Board and boss consent flags (AC4); atomic exposure and defection (AC5).
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = { __now: Date.UTC(2026, 11, 1, 10, 0, 0) };
vm.createContext(sandbox);
vm.runInContext("Date.now = function () { return __now; };", sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {}, registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, reports sent by these tests get each player's ticket signed for the match token.
const TICKET_SECRET = "test-game-server-secret";
const SERVER_CTX = { env: { GAME_SERVER_TOKEN: TICKET_SECRET }, node: "t" };
const ticketFor = (uid, token) => uid + "." + require("crypto").createHmac("sha256", TICKET_SECRET)
  .update("ticket|" + uid + "|" + token).digest("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
const withTickets = (body) => {
  const token = body.token || "tok-" + body.match_id;
  const t = (id) => ticketFor(String(id), token);
  const players = Array.isArray(body.players) ? body.players.map((p) => {
    if (!p || typeof p !== "object" || p.user_id === undefined) return p;
    const copy = { ...p, ticket: t(p.user_id) };
    delete copy.user_id;
    return copy;
  }) : body.players;
  const events = Array.isArray(body.events) ? body.events.map((e) => ({ ...e, by: t(e.by), for: t(e.for) })) : body.events;
  return { ...body, token, players, events };
};
for (const name of ["match_roster", "match_result"]) {
  const real = rpc[name];
  if (real) rpc[name] = (ctx, lg, nkk, payload) => (ctx.userId ? real(ctx, lg, nkk, payload)
    : real(SERVER_CTX, lg, nkk, JSON.stringify(withTickets(JSON.parse(payload)))));
}
const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
const wallets = {};
const ledger = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version, value: goValue(store[k(x)].value),
  })),
  storageWrite: (objs) => {
    for (const o of objs) {
      const cur = store[k(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => { store[k(o)] = { ...clone(o), version: "v" + (++ver) }; });
  },
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  walletUpdate: (userId, changeset, metadata) => {
    const next = { ...(wallets[userId] || {}) };
    for (const c in changeset) {
      next[c] = (next[c] || 0) + changeset[c];
      if (next[c] < 0) throw new Error("wallet update rejected, negative value");
    }
    wallets[userId] = next;
    (ledger[userId] = ledger[userId] || []).unshift({ changeset: clone(changeset), metadata: clone(metadata) });
    return {};
  },
  accountGetId: (userId) => ({ wallet: JSON.stringify(wallets[userId] || {}) }),
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms).
const _realRead = nk.storageRead;
nk.storageRead = (keys) => {
  const found = _realRead(keys);
  const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
  for (const x of keys) {
    if (x.collection === "account" && x.key === "gate" && !found.some((f) => f.collection === "account" && f.userId === x.userId)) {
      const consent = {};
      for (const d in versions) consent[d] = { version: versions[d], at: 1 };
      found.push({ collection: "account", key: "gate", userId: x.userId, version: "ready", value: { adult: true, consent } });
    }
  }
  return found;
};
const logger = { info: (...a) => logs.push(a.join(" ")), warn: (...a) => logs.push(a.join(" ")), error: (...a) => logs.push(a.join(" ")) };
const u = (i) => "cdcdcdcd-6666-6666-6666-" + String(i).padStart(12, "0");
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const fails = (name, uid, body, re) => assert.throws(() => call(name, uid, body), re);
// Groups of 2+ agree on the board first (SYS-M5); these tests drive the accusation itself (SYS-M6) directly.
const acc = (uid, body) => plain(sandbox.mysAccuse(nk, logger, uid, sandbox.mysLoadForMember(nk, uid, body.case_id),
  sandbox.mysCheckAnswer(sandbox.mysTemplateById(sandbox.mysCaseLoad(nk, body.case_id).templateId), body.answer)));
const accFails = (uid, body, re) => assert.throws(() => acc(uid, body), re);
const server = (name, body) => JSON.parse(rpc[name]({ env: {}, node: "t" }, logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const SYS = "00000000-0000-0000-0000-000000000000";
const plain = (x) => JSON.parse(JSON.stringify(x));
let mid = 0;
const P = (id, team, extra) => Object.assign({ user_id: id, team, placement: team + 1, extracted: true, alive_s: 600 }, extra || {});
const huntMatch = (caseId, players, events) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6,
  duration_s: 960, players, events: events || [], case_id: caseId });
const lastCall = (players) => server("match_result", { match_id: "lc" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players });

const caseOf = (id) => plain(sandbox.mysCaseLoad(nk, id));
const tpl = (c) => plain(sandbox.mysTemplateById(c.templateId));
const wrongAnswer = (c, right) => {   // an answer with exactly `right` slots correct
  const t = tpl(c);
  const out = {};
  t.slots.forEach((s, i) => { out[s.id] = i < right ? c.truth[s.id] : s.candidates.find((x) => x.id !== c.truth[s.id]).id; });
  return out;
};
const coins = (uid) => sandbox.socBalance(nk, uid);
const xp = (uid) => call("progress_get", uid).xp;
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);

// The truth must never appear before a group's case is solved or closed (AC1, SYS-M1 AC5).
const SECRET = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "templateVersion", "answer", "missed"];
const keysOf = (x, out = []) => { if (x && typeof x === "object") for (const [k, v] of Object.entries(x)) { out.push(k); keysOf(v, out); } return out; };
const noSecrets = (label, payload) => keysOf(plain(payload)).forEach((k) => assert.ok(!SECRET.includes(k), label + " leaks " + k));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
nk.multiUpdate = (acc, objs) => { if (objs && objs.length) nk.storageWrite(objs); return {}; };
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const MIN = 60 * 1000;
const HOUR = 60 * MIN;
const DAY = 24 * HOUR;
const U = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].map(u);
U.forEach((id, i) => call("username_set", id, { name: "citizen" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
U.forEach((id) => call("character_create", id, { world_id: W }));
const leaksId = (label, payload) => { const s = JSON.stringify(payload); U.forEach((id) => assert.ok(!s.includes(id), label + " leaks a user id")); };
const join = (id) => { call("syndicate_apply", id, { world_id: W }); return server("syndicate_test_result", { world_id: W, user_id: id, passed: true }); };
const me = (id) => call("syndicate_me", id, { world_id: W });
const st = () => plain(sandbox.syndRead(nk, W));
const setPoints = (id, points) => sandbox.syndEdit(nk, W, (v) => { v.members[id].points = points; v.members[id].rank = sandbox.syndRankOf(points); });
const plan = (id, extra) => call("syndicate_op_plan", id, Object.assign({ world_id: W, target_kind: "district", target: "docks", district: "docks",
  at: sandbox.__now + HOUR, agents: 2, squads: 2, routes_blocked: 1, warning_min: 15 }, extra || {}));
const [L1, L2, M1, M2, M3, M4, M5, M6, M7, M8, OUT, OUT2] = U;
const X = call("crew_create", OUT, { name: "Harbour Kings", join: "open" }).crew.crew_id;

test("joining: a secret application, a test mission, a unique codename", () => {
  fails("syndicate_test_result", L1, { world_id: W, user_id: L1, passed: true }, /Servers only/);
  assert.deepStrictEqual(call("syndicate_apply", L1, { world_id: W }), { ok: true });
  assert.strictEqual(server("syndicate_test_result", { world_id: W, user_id: L1, passed: false }).member, false);
  assert.strictEqual(me(L1).member, false);
  assert.strictEqual(join(L1).member, true);
  assert.strictEqual(server("syndicate_test_result", { world_id: W, user_id: OUT2, passed: true }).member, false);   // never applied
  [L2, M1, M2, M3, M4, M5, M6, M7, M8].forEach(join);
  const names = [L1, L2, M1, M2, M3, M4, M5, M6, M7, M8].map((id) => me(id).codename);
  assert.strictEqual(new Set(names).size, 10);
  assert.strictEqual(me(L1).rank, "runner");
});

let code1 = "";
test("cells: Cell Leader rank to create; join by code; max 8; blocks make a code not work", () => {
  fails("syndicate_cell_create", L1, { world_id: W }, /Not at your rank/);
  fails("syndicate_cell_create", OUT, { world_id: W }, /Bad request/);
  setPoints(L1, 600); setPoints(L2, 600);
  code1 = call("syndicate_cell_create", L1, { world_id: W }).code;
  const code2 = call("syndicate_cell_create", L2, { world_id: W }).code;
  assert.notStrictEqual(code1, code2);
  call("block_player", M8, { target: L1 });
  fails("syndicate_cell_join", M8, { world_id: W, code: code1 }, /doesn't work/);
  call("unblock_player", M8, { target: L1 });
  [M1, M2, M3, M4, M5, M6, M7].forEach((id) => call("syndicate_cell_join", id, { world_id: W, code: code1 }));
  fails("syndicate_cell_join", M8, { world_id: W, code: code1 }, /full/);   // the leader + 7 = 8
  call("syndicate_cell_join", M8, { world_id: W, code: code2 });
  fails("syndicate_cell_join", OUT, { world_id: W, code: code1 }, /Bad request/);
  fails("syndicate_cell_join", M8, { world_id: W, code: "NOPE" }, /doesn't work/);
});

test("AC1: membership secrecy in every payload", () => {
  const m = me(M1);
  assert.deepStrictEqual(Object.keys(m.cell).sort(), ["burnt", "leader", "size"]);   // no code, no list
  assert.strictEqual(m.cell.size, 8);
  leaksId("member view", m);
  fails("syndicate_cell", M1, { world_id: W }, /Only the Cell Leader/);
  const list = call("syndicate_cell", L1, { world_id: W });
  assert.strictEqual(list.members.length, 8);
  leaksId("leader's list", list);              // codenames and ranks, never accounts
  assert.ok(me(L1).cell.code);
  // Non-members, never-members and outsiders get the same answers.
  assert.deepStrictEqual(me(OUT), { member: false, applied: false });
  fails("syndicate_cell", OUT, { world_id: W }, /Bad request/);
  // Profiles, influence, the board and public World events say nothing about who is in.
  ["syndicate", "codename", "rank_syn"].forEach((k) => assert.ok(!JSON.stringify(call("profile_get", OUT, { user_id: L1 })).toLowerCase().includes(k)));
  leaksId("influence", call("syndicate_influence", OUT, { world_id: W }));
  // Moderators see real accounts.
  assert.ok(call("syndicate_audit", ADMIN, { world_id: W }).members[L1]);
  fails("syndicate_audit", L1, { world_id: W }, /./);
});

let op1 = "";
test("AC2: the beatability check; never one player; 2 per cell per week; repeat-target limits", () => {
  fails("syndicate_op_plan", M1, { world_id: W }, /Only the Cell Leader/);
  const why = (extra) => plan(L1, extra).reasons;
  assert.deepStrictEqual(why({ target_kind: "player", target: OUT }), ["target"]);
  assert.deepStrictEqual(why({ routes_blocked: 3 }), ["no_escape_route"]);
  assert.deepStrictEqual(why({ squads: 6, agents: 1 }), ["too_strong"]);
  assert.deepStrictEqual(why({ warning_min: 5 }), ["no_warning"]);
  assert.deepStrictEqual(why({ at: sandbox.__now + 10 * MIN }), ["too_soon"]);
  assert.deepStrictEqual(why({ district: "moon" }), ["district"]);
  assert.deepStrictEqual(plan(L2, { agents: 3 }).reasons, ["agents"]);   // L2's cell has 2
  assert.deepStrictEqual(why({ target_kind: "crew", target: "no-such-crew" }), ["target"]);
  const a = plan(L1, { target_kind: "crew", target: X });
  assert.ok(a.ok && a.risk > 0);
  op1 = a.op_id;
  assert.deepStrictEqual(plan(L2, { target_kind: "crew", target: X, agents: 1 }).reasons, ["limit_crew"]);   // any cell, 7 days
  assert.deepStrictEqual(plan(L1).reasons, ["limit_district"]);     // docks again this week
  assert.ok(plan(L1, { district: "rail" }).ok);
  assert.deepStrictEqual(plan(L1, { district: "market" }).reasons, ["limit_week"]);
  assert.deepStrictEqual(plan(L2, { agents: 1, district: "market" }).ok, true);
  assert.deepStrictEqual(plan(L2, { agents: 1, district: "market" }).reasons, ["limit_district"]);
});

test("AC3: influence math and caps as data; effects; the Resistance absence rule; bonus missions at the cap", () => {
  const I = plain(vm.runInContext("SYND_INFLUENCE", sandbox));
  assert.deepStrictEqual([I.success, I.fail, I.counter, I.cap, I.capNoResistance], [10, -5, -8, 70, 100]);
  server("syndicate_op_result", { world_id: W, op_id: op1, success: true });
  assert.strictEqual(server("syndicate_op_result", { world_id: W, op_id: op1, success: true }).applied, false);   // once
  const d = () => call("syndicate_influence", OUT, { world_id: W }).districts.find((x) => x.district === "docks");
  assert.strictEqual(d().influence, 10);
  assert.strictEqual(d().cap, 70);
  sandbox.syndEdit(nk, W, (v) => { v.influence.docks = 68; });
  sandbox.syndEdit(nk, W, (v) => { sandbox.syndInfluenceAdd(v, "docks", 10, sandbox.__now); });
  assert.strictEqual(d().influence, 70);                                // capped while the Resistance is around
  assert.strictEqual(d().resistance_bonus, true);
  assert.deepStrictEqual(d().effects, { cost: 1.25, squads: 2, police: 0.8 });
  server("syndicate_counter", { world_id: W, district: "docks", kind: "resistance" });
  assert.strictEqual(d().influence, 62);
  later(7 * DAY + MIN);                                                 // no Resistance for a week
  assert.strictEqual(d().cap, 100);
  sandbox.syndEdit(nk, W, (v) => { sandbox.syndInfluenceAdd(v, "docks", 30, sandbox.__now); });
  assert.strictEqual(d().influence, 92);
  assert.deepStrictEqual(d().effects, { cost: 1.5, squads: 3, police: 0.7 });
  server("syndicate_counter", { world_id: W, district: "docks", kind: "police" });
  assert.strictEqual(d().influence, 84);
  fails("syndicate_counter", L1, { world_id: W, district: "docks", kind: "police" }, /Servers only/);
  // Points for the cell from the operation.
  assert.strictEqual(st().members[M1].points, 40);
});

test("AC5: exposure: rank −1, the cell burnt and a 5× city bounty, all in one write (crash-tested)", () => {
  const op = plan(L1).op_id;
  const real = nk.storageWrite;
  nk.storageWrite = (objs) => { if (objs.length > 1) throw new Error("crash"); return real(objs); };
  assert.throws(() => server("syndicate_op_result", { world_id: W, op_id: op, success: false, exposed: [L1, OUT] }), /Busy/);
  nk.storageWrite = real;
  assert.strictEqual(st().ops[op].state, "planned");
  assert.strictEqual(st().cells[st().members[L1].cell].burnt, false);
  const r = server("syndicate_op_result", { world_id: W, op_id: op, success: false, exposed: [L1, OUT] });
  assert.strictEqual(r.exposed, 1);                                     // OUT wasn't in the operation
  assert.strictEqual(me(L1).rank, "lieutenant");
  assert.strictEqual(me(L1).cell, null);
  assert.strictEqual(me(M1).cell, null);                                // the cell is burnt
  const b = plain(nk.storageRead([{ collection: vm.runInContext("WORLD_STATE", sandbox), key: W + "_bounties", userId: SYS }])[0].value);
  const bounty = b.items.find((x) => x.target === L1);
  assert.strictEqual(bounty.amount, 5000);
  assert.strictEqual(bounty.placer, "city");
  const ev = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((e) => e.type === "syndicate_op");
  assert.ok(ev.length >= 2);
  ev.forEach((e) => leaksId("op evidence", e));                         // DR-079 AC6: evidence without identities
});

test("AC5: defection hands your own operations to the Resistance and converts the rank, atomically", () => {
  fails("syndicate_defect", M1, { world_id: W, evidence: ["made-up"] }, /Bring evidence/);
  fails("syndicate_defect", M8, { world_id: W, evidence: [op1] }, /Bring evidence/);   // not in that op
  const r = call("syndicate_defect", M1, { world_id: W, evidence: [op1, op1] });
  assert.strictEqual(r.resistance_rank, 0);
  assert.strictEqual(me(M1).member, false);
  assert.ok(st().resistance[M1]);
  assert.ok(st().ops[op1].handedOver);
  const ev = plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq)).filter((e) => e.type === "syndicate_defection");
  assert.strictEqual(ev.length, 1);
  assert.deepStrictEqual(ev[0].data.evidence, [{ op: op1, district: "docks" }]);
  leaksId("defection event", ev[0]);
  call("syndicate_apply", M1, { world_id: W });                         // defectors can't quietly rejoin
  assert.strictEqual(server("syndicate_test_result", { world_id: W, user_id: M1, passed: true }).member, false);
});

test("edge case: a Cell Leader inactive for 7 days, or who leaves, hands over to the next rank", () => {
  const cell = st().members[L2].cell;
  setPoints(M8, 150);
  later(8 * DAY);
  sandbox.socCharEdit(nk, M8, W, (v) => { v.lastSeen = sandbox.__now; });
  server("world_tick", { world_id: W });
  assert.strictEqual(st().cells[cell].leader, M8);
  assert.strictEqual(me(M8).rank, "cell_leader");
  assert.strictEqual(me(M8).cell.leader, true);
  call("syndicate_leave", M8, { world_id: W });
  assert.strictEqual(me(M8).member, false);
  assert.strictEqual(st().cells[cell].leader, L2);
});

test("AC4: the Board is computed at season end; boss consent flags are stored and can be withdrawn", () => {
  fails("syndicate_season_end", L1, { world_id: W }, /./);
  sandbox.syndEdit(nk, W, (v) => { [L1, L2, M2, M3, M4, M5, M6].forEach((id, i) => { v.members[id].season = 100 + i * 10; }); });
  call("syndicate_season_end", ADMIN, { world_id: W });
  const board = call("syndicate_board", OUT, { world_id: W }).board;
  assert.strictEqual(board.length, 5);
  leaksId("board", board);
  assert.deepStrictEqual(board.map((b) => b.codename), [M6, M5, M4, M3, M2].map((id) => st().members[id].codename));
  assert.strictEqual(me(M6).rank, "board");
  assert.strictEqual(me(M6).board, true);
  assert.strictEqual(me(L1).board, false);
  assert.ok(st().board.members.every((b) => b.consent === null));
  call("syndicate_boss_consent", M6, { world_id: W, consent: true, fictional_face: false });
  assert.strictEqual(st().board.members.find((b) => b.user === M6).consent, true);
  call("syndicate_boss_consent", M6, { world_id: W, consent: false });  // withdrawn: a fictional face from now on
  const b6 = st().board.members.find((b) => b.user === M6);
  assert.strictEqual(b6.consent, false);
  assert.strictEqual(b6.fictionalFace, true);
  fails("syndicate_boss_consent", L1, { world_id: W, consent: true }, /Bad request/);
  assert.ok(Object.values(st().members).every((m) => m.season === 0));
  // The next season's Board replaces it; old Board members go back to their earned rank.
  sandbox.syndEdit(nk, W, (v) => { v.members[L1].season = 50; });
  call("syndicate_season_end", ADMIN, { world_id: W });
  assert.strictEqual(me(M6).rank, sandbox.syndRankOf(st().members[M6].points));
  assert.strictEqual(me(L1).rank, "board");
});

console.log("ALL SYNDICATE TESTS PASSED (" + passed + ")");
