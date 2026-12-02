// DR-053: crew wars. Eligibility and votes (AC1), the state machine (AC2), server-computed scores from objectives
// (AC3), upkeep from the crew bank (AC4), structured treaties executed atomically (AC5), protections and cooldowns
// (AC6), and the no-activity / disband endings.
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
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const G = u(7);
[A, B, C, D, E, F, G].forEach((id, i) => call("username_set", id, { name: "war" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
call("crew_join", E, { crew_id: owls });
call("crew_role", A, { user: B, role: "officer" });
const rats = call("crew_create", C, { name: "Pier Rats", join: "open" }).crew.crew_id;
call("crew_join", G, { crew_id: rats });                  // 3 owls vs 2 rats: not "twice the size"
const cats = call("crew_create", D, { name: "Alley Cats", join: "open" }).crew.crew_id;
const loot = (crew, clean) => server("crew_bank_loot", { world_id: W, crew_id: crew, clean, dirty: 0, ref: "l" + (++mid) });
const bank = (crew) => plain(sandbox.bankRead(nk, W, crew) || { clean: 0 }).clean;
[owls, rats, cats].forEach((c) => loot(c, 50000));        // 10,000 each stays in the bank (20%)
const board = () => call("war_board", F, { world_id: W }).wars;
const war = (id) => plain(sandbox.warRead(nk, W, id));
const score = (id, crew, objective, ref, extra) => server("war_score_event", Object.assign({ world_id: W, war_id: id, crew, objective, ref }, extra || {})).points;
const tick = () => server("world_tick", { world_id: W });

let W1;
test("AC1: only leaders and officers declare, with a cause the city backs up", () => {
  fails("war_declare", E, { world_id: W, target_crew: rats, cause: "insult" }, /leader and officers/);
  fails("war_declare", B, { world_id: W, target_crew: rats, cause: "pirates" }, /Bad request/);
  fails("war_declare", B, { world_id: W, target_crew: rats, cause: "theft" }, /backs up that cause/);
  server("match_result", { match_id: "c1", mode: "last_call", teams: 2, duration_s: 900, players: [P(A, 0), P(C, 1)],
    world: { world_id: W, clues: [{ clue_id: "x1", crew: rats }] } });
  const before = bank(owls);
  const r = call("war_declare", B, { world_id: W, target_crew: rats, cause: "theft" });
  W1 = r.war_id;
  assert.strictEqual(r.state, "preparing", "a crew of 3 needs no vote");
  assert.strictEqual(bank(owls), before - 2000, "the declaration fee");
  fails("war_declare", C, { world_id: W, target_crew: owls, cause: "insult" }, /can't declare war on this crew/, "already at war");
});

test("AC2: declared → preparing (24 h) → active; the public board shows it; changes are logged", () => {
  const b = board().find((x) => x.war_id === W1);
  assert.deepStrictEqual([b.attacker, b.defender, b.cause, b.state], ["Dock Owls", "Pier Rats", "theft", "preparing"]);
  assert.strictEqual(score(W1, owls, "vault", "early"), 0, "no score while preparing");
  later(24 * HOUR + 1000);
  assert.strictEqual(board().find((x) => x.war_id === W1).state, "active");
  assert.deepStrictEqual(war(W1).log.map((l) => l.to), ["declared", "preparing", "active"]);
  assert.ok(call("world_events", F, { world_id: W }).events.some((e) => e.text === "Dock Owls declared war on Pier Rats."));
});

test("AC3: objectives score on the server: vault 30, leader 20, supply 15, point 10 a night, kills 0", () => {
  fails("war_score_event", A, { world_id: W, war_id: W1, crew: owls, objective: "vault", ref: "x" }, /Servers only/);
  assert.strictEqual(score(W1, owls, "vault", "s1"), 30);
  assert.strictEqual(score(W1, owls, "vault", "s1"), 0, "same ref");
  assert.strictEqual(score(W1, rats, "leader_capture", "s2"), 20);
  assert.strictEqual(score(W1, owls, "kill", "s3"), 0);
  assert.strictEqual(score(W1, owls, "control_point", "s4", { point: "pier4_depot" }), 10);
  assert.strictEqual(score(W1, owls, "control_point", "s5", { point: "pier4_depot" }), 0, "once per point per night");
  assert.strictEqual(score(W1, cats, "vault", "s6"), 0, "not in this war");
  server("match_result", { match_id: "m2", mode: "last_call", teams: 2, duration_s: 900, players: [P(A, 0), P(C, 1)],
    world: { world_id: W, war: [{ war_id: W1, crew: rats, objective: "supply_line" }] } });
  assert.deepStrictEqual(war(W1).score, { attacker: 40, defender: 35 });
});

test("AC4: upkeep is charged per war day from both banks, rising 10% a day", () => {
  const b0 = [bank(owls), bank(rats)];
  later(DAY); tick();
  assert.deepStrictEqual([bank(owls), bank(rats)], [b0[0] - 1000, b0[1] - 1000]);
  tick();
  assert.deepStrictEqual([bank(owls), bank(rats)], [b0[0] - 1000, b0[1] - 1000], "once per day");
  later(DAY); tick();
  assert.deepStrictEqual([bank(owls), bank(rats)], [b0[0] - 2100, b0[1] - 2100]);
});

test("AC5: treaties are structured; an insult is refused; acceptance moves money and points in one go", () => {
  // Owls hold a point to hand over.
  later(1000);
  server("match_result", { match_id: "p1", mode: "last_call", teams: 2, duration_s: 900, players: [P(A, 0), P(C, 1)],
    world: { world_id: W, points: [{ point: "ferry_office", crew: owls }] } });
  fails("war_treaty_propose", B, { world_id: W, war_id: W1, terms: { pay: 100 } }, /leader/);
  fails("war_treaty_propose", A, { world_id: W, war_id: W1, terms: { apology: "you lot are idiots, call 9876543210" } }, /apology can't be used/);
  fails("war_treaty_propose", A, { world_id: W, war_id: W1, terms: { points: ["tea_union"] } }, /Bad request/, "not theirs to give");
  const p = call("war_treaty_propose", A, { world_id: W, war_id: W1, terms: { pay: 3000, points: ["ferry_office"], apology: "We took what was not ours. Sorry." } });
  fails("war_treaty_accept", A, { world_id: W, war_id: W1, proposal_id: p.proposal_id }, /Bad request/, "the other side accepts");
  const b0 = [bank(owls), bank(rats)];
  call("war_treaty_accept", C, { world_id: W, war_id: W1, proposal_id: p.proposal_id });
  assert.deepStrictEqual([bank(owls), bank(rats)], [b0[0] - 3000, b0[1] + 3000]);
  assert.strictEqual(call("turf_map", F, { world_id: W }).points.find((x) => x.id === "ferry_office").crew, "Pier Rats");
  const w = war(W1);
  assert.deepStrictEqual([w.state, w.result.reason], ["ended", "treaty"]);
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "war_apology" && o.value.data.text === "We took what was not ours. Sorry."));
});

test("AC6: the same crews wait 7 days to fight again", () => {
  fails("war_declare", C, { world_id: W, target_crew: owls, cause: "insult" }, /can't declare war on this crew/);
  later(7 * DAY + 1000);
  const r = call("war_declare", C, { world_id: W, target_crew: owls, cause: "insult" });
  assert.strictEqual(r.state, "preparing");
  later(25 * HOUR);
  assert.strictEqual(score(r.war_id, rats, "vault", "z1"), 30);
  score(r.war_id, rats, "vault", "z2"); score(r.war_id, rats, "vault", "z3");
  assert.strictEqual(score(r.war_id, rats, "supply_line", "z4"), 15);
  const w = war(r.war_id);
  assert.deepStrictEqual([w.state, w.result.winner], ["ended", rats], "first to 100 wins");
});

test("AC6: a crew twice the size pays double and scores half; the small crew calls city protection once a season", () => {
  later(8 * DAY);
  call("crew_join", F, { crew_id: owls });           // owls 4, cats 1
  loot(owls, 50000);
  const b0 = bank(owls);
  const r = call("war_declare", A, { world_id: W, target_crew: cats, cause: "insult" });
  assert.strictEqual(bank(owls), b0 - 4000);
  later(25 * HOUR);
  assert.strictEqual(score(r.war_id, owls, "vault", "q1"), 15, "half points");
  fails("war_protection", A, { world_id: W, war_id: r.war_id }, /protection isn't available/);
  call("war_protection", D, { world_id: W, war_id: r.war_id });
  assert.strictEqual(war(r.war_id).result.reason, "city protection");
  assert.strictEqual(sandbox.socWarProtected(nk, W, owls, cats), true);
  later(8 * DAY);
  const r2 = call("war_declare", A, { world_id: W, target_crew: cats, cause: "insult" });
  fails("war_protection", D, { world_id: W, war_id: r2.war_id }, /protection isn't available/, "once per season");
});

test("AC4: a crew that can't pay upkeep loses", () => {
  const id = board().find((x) => x.state !== "ended" && x.defender === "Alley Cats").war_id;
  later(25 * HOUR);
  score(id, cats, "vault", "u1");
  const k = { collection: "world_state", key: W + "_bank_" + cats, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), clean: 500 } }]);
  later(DAY); tick();
  const w = war(id);
  assert.deepStrictEqual([w.state, w.result.winner, w.result.reason], ["ended", owls, "couldn't pay upkeep"]);
});

test("Edge cases: 7 days with no activity ends a war; a disbanded crew loses", () => {
  later(8 * DAY);
  const r = call("war_declare", C, { world_id: W, target_crew: cats, cause: "bounty" });
  later(25 * HOUR); tick();
  later(7 * DAY); tick();
  assert.strictEqual(war(r.war_id).result.reason, "nobody played for 7 days");
  later(8 * DAY);
  const r2 = call("war_declare", C, { world_id: W, target_crew: cats, cause: "bounty" });
  call("crew_leave", D, {});
  tick();
  const w = war(r2.war_id);
  assert.deepStrictEqual([w.result.winner, w.result.reason], [rats, "a crew disbanded"]);
});

test("AC1: a crew over 20 members needs a majority vote within 24 hours", () => {
  later(8 * DAY);
  const big = [];
  for (let i = 0; i < 21; i++) { const id = u(200 + i); call("username_set", id, { name: "horde" + i }); big.push(id); }
  const horde = call("crew_create", big[0], { name: "The Horde", join: "open" }).crew.crew_id;
  big.slice(1).forEach((id) => call("crew_join", id, { crew_id: horde }));
  loot(horde, 50000);
  const r = call("war_declare", big[0], { world_id: W, target_crew: rats, cause: "insult" });
  assert.strictEqual(r.state, "declared");
  for (let i = 0; i < 10; i++) call("war_vote", big[i], { world_id: W, war_id: r.war_id, yes: true });
  assert.strictEqual(war(r.war_id).state, "declared", "10 of 21 is not a majority");
  assert.strictEqual(call("war_vote", big[10], { world_id: W, war_id: r.war_id, yes: true }).state, "preparing");
  const r2 = call("war_declare", big[0], { world_id: W, target_crew: owls, cause: "insult" });
  later(25 * HOUR);
  assert.strictEqual(board().find((x) => x.war_id === r2.war_id).ended, "the vote didn't pass");
});

test("AC2: after 7 active days talks are forced (no more scoring); with no treaty in 48 h the higher score wins", () => {
  const id = board().find((x) => x.attacker === "The Horde" && x.defender === "Pier Rats" && x.state !== "ended").war_id;
  const horde = war(id).attacker;
  for (let i = 0; i < 4; i++) { loot(horde, 100000); loot(rats, 100000); }
  later(HOUR);
  assert.strictEqual(board().find((x) => x.war_id === id).state, "active");
  score(id, rats, "vault", "t1");
  for (let d = 0; d < 7; d++) { later(DAY); tick(); if (d % 3 === 0) score(id, horde, "supply_line", "t" + (d + 2)); }
  assert.strictEqual(board().find((x) => x.war_id === id).state, "talks");
  assert.strictEqual(score(id, horde, "vault", "late"), 0, "no scoring in talks");
  later(2 * DAY + HOUR); tick();
  const w = war(id);
  assert.deepStrictEqual([w.state, w.result.reason, w.result.winner, w.score], ["ended", "talks ended without a treaty", rats, { attacker: 16, defender: 30 }], "the Horde is 10x bigger: two supply lines at half points (8 each) lose to one vault; the third came during talks");
});

console.log(`world wars: ${passed} tests passed`);
