// DR-083: Chain types and the Drift vote. Type from the ending, stored and driving the schedule (AC1, AC5); DR-047 voting
// rules and anti-fraud (AC2, AC6); Wild rules as data (AC3); no destination without content (AC4).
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
const U = Array.from({ length: 8 }, (_, i) => u(i + 1));
U.forEach((id, i) => call("username_set", id, { name: "chain" + i }));
sandbox.__trust = {};
sandbox.__phones = {};
vm.runInContext("socTrustLevel = function (nk, u) { return __trust[u] === undefined ? 2 : __trust[u]; };", sandbox);
vm.runInContext("socSameDevice = function (nk, a, b) { return a !== b && __phones[a] !== undefined && __phones[a] === __phones[b]; };", sandbox);
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const WS = vm.runInContext("WORLD_STATE", sandbox);
const ending = (w, r) => { call("world_create", ADMIN, { world_id: w, name: w }); nk.storageWrite([{ collection: WS, key: w + "_ending_result", userId: SYS, value: r, permissionRead: 0, permissionWrite: 0 }]); };
ending("old_a", { winner: "stop", siege_holder: "resistance", faction_syndicate: 20 });
ending("old_b", { winner: "let_run", siege_holder: "none", faction_syndicate: 30 });
ending("old_c", { winner: "control", siege_holder: "resistance", faction_syndicate: 30 });
ending("old_d", { winner: "control", siege_holder: "syndicate", faction_syndicate: 40 });
call("world_create", ADMIN, { world_id: "old_e", name: "old_e" });                 // no ending yet
["new_a", "new_b", "new_c", "new_d"].forEach((w) => call("world_create", ADMIN, { world_id: w, name: w }));
const START = sandbox.__now;

test("AC1 + AC5: the type follows the ending, is stored once and is shown with its reason", () => {
  fails("chain_start", U[0], { from_world: "old_a", world_id: "new_a" }, /./);
  fails("chain_start", ADMIN, { from_world: "old_e", world_id: "new_a" }, /isn't decided/);
  fails("chain_get", U[0], { world_id: "new_a" }, /No Chain/);
  const types = [["old_a", "new_a"], ["old_b", "new_b"], ["old_c", "new_c"], ["old_d", "new_d"]]
    .map(([f, w]) => call("chain_start", ADMIN, { from_world: f, world_id: w }).type);
  assert.deepStrictEqual(types, ["still", "wild", "steered", "syndicate"]);
  fails("chain_start", ADMIN, { from_world: "old_b", world_id: "new_a" }, /already started/);
  let g = call("chain_get", U[0], { world_id: "new_d" });
  assert.deepStrictEqual([g.type, g.reason.from_world, g.reason.ending, g.reason.siege_holder, g.intro], ["syndicate", "old_d", "control", "syndicate", true]);
  assert.strictEqual(g.schedule.arc, "liberation");
  assert.ok(Object.values(plain(sandbox.syndRead(nk, "new_d")).influence).every((x) => x === 70), "occupied");
  assert.strictEqual(call("chain_get", U[0], { world_id: "new_d", seen: true }).intro, false);
  assert.strictEqual(call("chain_get", U[0], { world_id: "new_d" }).intro, false);
  assert.strictEqual(call("chain_get", U[1], { world_id: "new_d" }).intro, true);
  g = call("chain_get", U[0], { world_id: "new_a" });
  assert.deepStrictEqual([g.schedule.drifts, g.schedule.next_drift_at, g.schedule.focus.wars], [false, undefined, 1.5]);
});

test("AC3: Wild Drifts every 6 weeks with disasters ×2, all from data", () => {
  let s = call("chain_get", U[0], { world_id: "new_b" }).schedule;
  assert.deepStrictEqual([s.drifts, s.disaster_mult, s.next_drift_at], [true, 2, START + 42 * DAY]);
  later(43 * DAY);
  assert.strictEqual(call("chain_get", U[0], { world_id: "new_b" }).schedule.next_drift_at, START + 84 * DAY);
  setConfig({ chain_types: { wild: { drift_every_days: 28, disaster_mult: 3 } } });
  s = call("chain_get", U[0], { world_id: "new_b" }).schedule;
  assert.deepStrictEqual([s.disaster_mult, s.next_drift_at], [3, START + 56 * DAY]);
  setConfig({});
});

test("AC4: no destination without content: missing content makes an interval season", () => {
  setConfig({ chain_destinations: [{ id: "north", template: "tidewater" }, { id: "south", template: "tidewater" }, { id: "ember", template: "ember" }] });
  fails("chain_vote_open", ADMIN, { world_id: "new_a", options: ["north", "south"] }, /Only Steered/);
  fails("chain_vote_open", ADMIN, { world_id: "new_c", options: ["north", "nowhere"] }, /Bad request/);
  const r = call("chain_vote_open", ADMIN, { world_id: "new_c", options: ["north", "ember"] });
  assert.deepStrictEqual([r.interval, r.missing], [true, ["ember"]]);
  assert.strictEqual(call("chain_get", U[0], { world_id: "new_c" }).vote.state, "interval");
  fails("chain_vote", U[0], { world_id: "new_c", option: "north" }, /isn't open/);
});

test("AC2 + AC6: DR-047 eligibility, secret changeable votes, alts voided, public counts; siege and turnout", () => {
  // Characters made at the Chain start are 43 days old now; U[7]'s is new.
  U.slice(0, 7).forEach((id) => { sandbox.socUpdate(nk, [{ collection: "world_chars", userId: id, key: "new_c", edit: (v) => { v.created = START; v.money = 0; } }]); });
  call("character_create", U[7], { world_id: "new_c" });
  setConfig({ chain_destinations: [{ id: "north", template: "tidewater" }, { id: "south", template: "tidewater" }],
    chain_vote_weights: { vote: 60, siege: 40, min_turnout: 4 } });
  const o = call("chain_vote_open", ADMIN, { world_id: "new_c", options: ["north", "south"], days: 3 });
  assert.deepStrictEqual([o.ok, o.chapter], [true, 2]);
  fails("chain_vote_open", ADMIN, { world_id: "new_c", options: ["north", "south"] }, /already open/);
  setConfig({ chain_destinations: [{ id: "north", template: "tidewater" }, { id: "south", template: "tidewater" }], chain_vote_weights: { vote: 0, siege: 100 } });
  sandbox.__trust[U[6]] = 1;
  fails("chain_vote", U[6], { world_id: "new_c", option: "north" }, /Trust Level 2/);
  fails("chain_vote", U[7], { world_id: "new_c", option: "north" }, /Trust Level 2/);
  fails("chain_vote", U[0], { world_id: "new_c", option: "east" }, /Bad request/);
  call("chain_vote", U[0], { world_id: "new_c", option: "south" });
  call("chain_vote", U[0], { world_id: "new_c", option: "north" });   // changed
  call("chain_vote", U[1], { world_id: "new_c", option: "north" });
  call("chain_vote", U[2], { world_id: "new_c", option: "south" });
  sandbox.__phones[U[2]] = "p"; sandbox.__phones[U[3]] = "p";
  later(MIN);
  call("chain_vote", U[3], { world_id: "new_c", option: "south" });   // an alt of U[2]: voided
  const mine = call("chain_get", U[0], { world_id: "new_c" }).vote;
  assert.strictEqual(mine.my_vote, "north");
  const other = call("chain_get", U[4], { world_id: "new_c" });
  assert.strictEqual(other.vote.my_vote, "");
  assert.ok(!JSON.stringify(other).includes(U[0]));
  fails("chain_siege", U[0], { world_id: "new_c", holder: "south" }, /Servers only/);
  server("chain_siege", { world_id: "new_c", holder: "north" });
  server("chain_siege", { world_id: "new_c", holder: "south", final: true });
  assert.strictEqual(server("chain_siege", { world_id: "new_c", holder: "north", final: true }).saved, false);
  fails("chain_vote_compute", ADMIN, { world_id: "new_c" }, /isn't over/);
  later(3 * DAY);
  fails("chain_vote", U[5], { world_id: "new_c", option: "north" }, /isn't open/);
  call("chain_vote_compute", ADMIN, { world_id: "new_c" });
  assert.strictEqual(call("chain_vote_compute", ADMIN, { world_id: "new_c" }).already, true);
  const res = call("chain_get", U[4], { world_id: "new_c" }).vote.result;
  // 3 counted voters (min turnout 4 → factor 0.75): vote weight 45, siege 40 + 15 = 55.
  // north: 2/3 × 45 = 30; south: 1/3 × 45 + 55 = 70 (frozen weights, not today's config).
  assert.deepStrictEqual([res.voters, res.voided, res.turnout_factor, res.siege_holder], [3, 1, 0.75, "south"]);
  assert.deepStrictEqual(res.scores, { north: 30, south: 70 });
  assert.strictEqual(res.winner, "south");
  assert.deepStrictEqual(res.shares, [{ option: "north", percent: 66.7 }, { option: "south", percent: 33.3 }]);
});

test("ties go to the siege holder, then to the first option; the math is deterministic", () => {
  const r = (c, h, rules) => plain(sandbox.chainVoteOutcome(["a", "b"], c, h, rules || { vote: 100, siege: 0, min_turnout: 1 }));
  assert.strictEqual(r({ a: 1, b: 1 }, "b").winner, "b");
  assert.strictEqual(r({ a: 1, b: 1 }, "none").winner, "a");
  assert.strictEqual(r({}, "none", { vote: 60, siege: 40, min_turnout: 20 }).turnout_factor, 0);
  assert.strictEqual(r({}, "b", { vote: 60, siege: 40, min_turnout: 20 }).scores.b, 100);   // nobody voted: the siege decides
  assert.deepStrictEqual(plain(sandbox.chainTypeFor({ winner: "control", siege_holder: "none", faction_syndicate: 50 })), "syndicate");
});

console.log("ALL CHAIN TESTS PASSED (" + passed + ")");
