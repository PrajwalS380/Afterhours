// DR-047: the ending vote. Eligibility, secret ballot and alt voiding (AC1); published, frozen weights (AC2); one
// immutable server-side result (AC3); ties to the siege (AC4); public shares, secret votes (AC5); postpone only (AC6).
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
const U = Array.from({ length: 10 }, (_, i) => u(i + 1));
U.forEach((id, i) => call("username_set", id, { name: "voter" + i }));
sandbox.__trust = {};
sandbox.__phones = {};
vm.runInContext("socTrustLevel = function (nk, u) { return __trust[u] === undefined ? 2 : __trust[u]; };", sandbox);
vm.runInContext("socSameDevice = function (nk, a, b) { return a !== b && __phones[a] !== undefined && __phones[a] === __phones[b]; };", sandbox);
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
U.slice(0, 9).forEach((id) => call("character_create", id, { world_id: W }));
later(31 * DAY);
call("character_create", U[9], { world_id: W });                  // a newcomer: 0 days in the World
const FINAL = sandbox.__now + 10 * DAY;
const vote = (id, option) => call("ending_vote", id, { world_id: W, option });

test("AC2: the schedule and rules are public before the vote; weights freeze when it opens", () => {
  fails("ending_open", U[0], { world_id: W, final_at: FINAL }, /./);
  assert.throws(() => call("ending_open", ADMIN, { world_id: W, final_at: sandbox.__now + DAY }), /Bad request/);
  call("ending_open", ADMIN, { world_id: W, final_at: FINAL });
  fails("ending_open", ADMIN, { world_id: W, final_at: FINAL }, /already scheduled/);
  let r = call("ending_rules", U[0], { world_id: W });
  assert.deepStrictEqual([r.frozen, r.rules.weights], [false, { vote: 50, faction: 25, siege: 25 }]);
  setConfig({ ending_weights: { vote: 60, faction: 20, siege: 20 } });
  assert.deepStrictEqual(call("ending_rules", U[0], { world_id: W }).rules.weights, { vote: 60, faction: 20, siege: 20 });
  fails("ending_vote", U[0], { world_id: W, option: "stop" }, /isn't open/);
  later(3 * DAY + MIN);                                            // the vote opens 7 days before the Final Night
  r = call("ending_rules", U[0], { world_id: W });
  assert.deepStrictEqual([r.frozen, r.rules.weights], [true, { vote: 60, faction: 20, siege: 20 }]);
  setConfig({ ending_weights: { vote: 100, faction: 0, siege: 0 } });
  assert.deepStrictEqual(call("ending_get", U[0], { world_id: W }).rules.weights, { vote: 60, faction: 20, siege: 20 });
});

test("AC1: one secret vote per eligible character (Trust Level 2, 30 days); changeable until it closes", () => {
  sandbox.__trust[U[8]] = 1;
  fails("ending_vote", U[8], { world_id: W, option: "stop" }, /Trust Level 2/);
  fails("ending_vote", U[9], { world_id: W, option: "stop" }, /Trust Level 2/);   // too new
  fails("ending_vote", U[0], { world_id: W, option: "burn_it" }, /Bad request/);
  vote(U[0], "control");
  vote(U[0], "stop");                                              // changed
  vote(U[1], "stop"); vote(U[2], "control"); vote(U[3], "control"); vote(U[4], "let_run");
  assert.strictEqual(call("ending_get", U[0], { world_id: W }).my_vote, "stop");
  const theirs = call("ending_get", U[5], { world_id: W });
  assert.strictEqual(theirs.my_vote, "");
  assert.ok(!JSON.stringify(theirs).includes(U[0]));
  assert.strictEqual(theirs.state, "voting");
});

test("siege state: servers only; a crash leaves the last saved state; the final result can't be overwritten", () => {
  fails("ending_siege", U[0], { world_id: W, holder: "syndicate" }, /Servers only/);
  server("ending_siege", { world_id: W, holder: "syndicate", top: [U[2], U[3]] });   // saved mid-siege
  server("ending_siege", { world_id: W, holder: "resistance", final: true, top: [U[0], U[1], U[5]] });
  server("ending_siege", { world_id: W, holder: "syndicate", final: true });
  assert.strictEqual(plain(sandbox.endingRead(nk, W)).siege.holder, "resistance");
});

test("AC3 + AC5: computed once on the server after the Final Night; alts voided; shares public, votes secret", () => {
  sandbox.__phones[U[5]] = "p1"; sandbox.__phones[U[3]] = "p1";      // U[5] votes later from U[3]'s phone
  vote(U[5], "control");
  fails("ending_compute", ADMIN, { world_id: W }, /isn't over/);
  later(7 * DAY);
  fails("ending_vote", U[6], { world_id: W, option: "stop" }, /isn't open/);
  fails("ending_compute", U[0], { world_id: W }, /./);
  call("ending_compute", ADMIN, { world_id: W });
  assert.strictEqual(call("ending_compute", ADMIN, { world_id: W }).already, true);
  const g = call("ending_get", U[7], { world_id: W });
  assert.strictEqual(g.state, "decided");
  assert.deepStrictEqual([g.result.voters, g.result.voided], [5, 1]);
  assert.deepStrictEqual(g.result.shares, [{ option: "stop", percent: 40 }, { option: "control", percent: 40 }, { option: "let_run", percent: 20 }]);
  // stop: 0.4×60 + 1×20 (no Syndicate influence) + 20 (siege) = 64; control 24; let_run 12.
  assert.deepStrictEqual(g.result.scores, { stop: 64, control: 24, let_run: 12 });
  assert.strictEqual(g.result.winner, "stop");
  assert.strictEqual(g.result.margin, 40);
  assert.ok(!U.some((id) => JSON.stringify(g).includes(id)), "no player ids");
  assert.deepStrictEqual(g.result.top, []);                        // nobody opted in to the hall of fame
  call("history_optin", U[1], { world_id: W, statue: true });
  assert.deepStrictEqual(call("ending_get", U[7], { world_id: W }).result.top, ["voter1"]);
  // Immutable: a second write can't replace it.
  assert.throws(() => nk.storageWrite([{ collection: vm.runInContext("WORLD_STATE", sandbox), key: W + "_ending_result", userId: SYS, version: "*", value: { winner: "control" } }]));
});

test("AC4: ties go to the siege; the outcome math is data-driven and deterministic", () => {
  const w = { vote: 50, faction: 25, siege: 25 };
  const t = plain(sandbox.endingOutcome({ stop: 1, control: 1 }, 0.5, "syndicate", w));
  assert.strictEqual(t.winner, "control");                         // 25+12.5+25 vs 25+12.5
  const tie = plain(sandbox.endingOutcome({ stop: 2, control: 1, let_run: 1 }, 0.4, "none", { vote: 40, faction: 20, siege: 40 }));
  // stop 20+12 = 32; control 10+8 = 18; let_run 10+40 = 50
  assert.strictEqual(tie.winner, "let_run");
  const exact = plain(sandbox.endingOutcome({ stop: 1, control: 1 }, 0.5, "resistance", { vote: 100, faction: 0, siege: 0 }));
  assert.deepStrictEqual([exact.winner, exact.tie_broken_by_siege], ["stop", true]);
  const exact2 = plain(sandbox.endingOutcome({ stop: 1, control: 1 }, 0.5, "syndicate", { vote: 100, faction: 0, siege: 0 }));
  assert.strictEqual(exact2.winner, "control");
});

test("AC6: admins can postpone the reveal, never change the outcome", () => {
  const W2 = "sundar";
  call("world_create", ADMIN, { world_id: W2, name: "Sundar" });
  call("ending_open", ADMIN, { world_id: W2, final_at: sandbox.__now + 8 * DAY });
  later(8 * DAY + MIN);
  call("ending_compute", ADMIN, { world_id: W2 });
  const before = plain(nk.storageRead([{ collection: vm.runInContext("WORLD_STATE", sandbox), key: W2 + "_ending_result", userId: SYS }])[0].value);
  fails("ending_postpone", U[0], { world_id: W2, hours: 5, reason: "x" }, /./);
  fails("ending_postpone", ADMIN, { world_id: W2, hours: 5 }, /Bad request/);
  call("ending_postpone", ADMIN, { world_id: W2, hours: 5, reason: "server trouble" });
  const g = call("ending_get", U[0], { world_id: W2 });
  assert.strictEqual(g.state, "counting");
  assert.strictEqual(g.result, undefined);
  later(5 * HOUR);
  assert.strictEqual(call("ending_get", U[0], { world_id: W2 }).result.winner, before.winner);
  assert.deepStrictEqual(plain(nk.storageRead([{ collection: vm.runInContext("WORLD_STATE", sandbox), key: W2 + "_ending_result", userId: SYS }])[0].value), before);
});

console.log("ALL ENDING TESTS PASSED (" + passed + ")");
