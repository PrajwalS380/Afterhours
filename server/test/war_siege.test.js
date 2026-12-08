// DR-052 part 2 (D-1113): war sieges on a crew's HQ: booked by the attacking crew in an active war, orders on the
// day before from the crew bank, one siege server for both sides (allies in their side's team), war score from the result.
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).map((key) => ({ value: clone(store[key].value), version: store[key].version })) }),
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const MIN = 60 * 1000, HOUR = 60 * MIN, DAY = 24 * HOUR;
// Start on a day boundary: 20:00 IST = 14:30 UTC.
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const srv = (name, body) => JSON.parse(rpc[name](SERVER_CTX, logger, nk, JSON.stringify(body || {})));
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, st) => JSON.parse(rpc.server_heartbeat(SERVER_CTX, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: st || "idle", players: 0, cert: CERT })));
const K = "kalapur";
call("world_create", ADMIN, { world_id: K, name: "Kalapur" });
[A, B, C, D, E, F].forEach((id) => call("character_create", id, { world_id: K }));
const att = call("crew_create", A, { name: "Ravens", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: att });
const def = call("crew_create", C, { name: "Harbour Kings", join: "open" }).crew.crew_id;
call("crew_join", D, { crew_id: def });
const ally = call("crew_create", E, { name: "Night Owls", join: "open" }).crew.crew_id;
// F has no crew.
const WAR = "aaaaaaaa-ffff-0000-0000-000000000009";
const now0 = sandbox.__now;
nk.storageWrite([{ collection: "world_state", key: K + "_war_" + WAR, userId: SYS, value: { id: WAR, world: K, state: "active", attacker: att,
  defender: def, cause: "insult", activeAt: now0 - HOUR, score: { attacker: 0, defender: 0 }, factor: 1, refs: [], nightPoints: {},
  upkeepDays: 0, lastActivity: now0, allies: { attacker: [ally], defender: [] }, votes: {}, proposals: [], log: [] } },
  { collection: "world_state", key: K + "_wars", userId: SYS, value: { open: [WAR], recent: [], pairs: {}, protection: {} } }]);
const loot = (crew, clean) => srv("crew_bank_loot", { world_id: K, crew_id: crew, clean, dirty: 0, ref: "l" + crew.substring(0, 8) });
loot(att, 50000);
loot(def, 50000);
const bank = (crew) => plain(sandbox.bankRead(nk, K, crew) || { clean: 0 }).clean;
const signed = (uid) => ({ env: SERVER_CTX.env, node: "t", userId: uid });
const play = (uid) => JSON.parse(rpc.war_siege_play(signed(uid), logger, nk, JSON.stringify({ world_id: K, war_id: WAR })));
const Q = 15 * MIN;
const WAR_LAPSE = 45 * MIN + 2 * HOUR + MIN;
const at = Math.ceil((now0 + DAY + HOUR) / Q) * Q;
const score = () => plain(sandbox.warRead(nk, K, WAR)).score;

test("only the attacking crew's officers book, a day to a week ahead, on a quarter hour", () => {
  fails("war_siege_book", F, { world_id: K, war_id: WAR, at }, /isn't in this war/);
  fails("war_siege_book", C, { world_id: K, war_id: WAR, at }, /attacking crew's leader/);
  fails("war_siege_book", B, { world_id: K, war_id: WAR, at }, /attacking crew's leader/);
  fails("war_siege_book", A, { world_id: K, war_id: WAR, at: now0 + HOUR - (now0 % Q) }, /between tomorrow/);
  fails("war_siege_book", A, { world_id: K, war_id: WAR, at: at + 7 }, /between tomorrow/);
  assert.strictEqual(call("war_siege_book", A, { world_id: K, war_id: WAR, at }).at, at);
  fails("war_siege_book", A, { world_id: K, war_id: WAR, at: at + Q }, /already booked/);
  const list = call("war_siege_list", D, { world_id: K }).wars;
  assert.deepStrictEqual([list[0].side, list[0].other, list[0].siege.state], ["defender", "Ravens", "booked"]);
  assert.strictEqual(call("war_siege_list", E, { world_id: K }).wars[0].side, "attacker", "allies see it too");
});

test("orders on the day before, inside caps, from each main crew's bank; the defender's leader picks bots", () => {
  fails("war_siege_order", A, { world_id: K, war_id: WAR, order: { ladder: 2 } }, /day before/);
  call("war_siege_bots", C, { world_id: K, war_id: WAR, on: true });
  fails("war_siege_bots", A, { world_id: K, war_id: WAR, on: true }, /defending crew's leader/);
  sandbox.__now = at - 2 * HOUR;
  const [a0, d0] = [bank(att), bank(def)];
  fails("war_siege_order", A, { world_id: K, war_id: WAR, order: { barricade: 2 } }, /cap/);
  fails("war_siege_order", E, { world_id: K, war_id: WAR, order: { ladder: 1 } }, /leader and officers/);
  assert.strictEqual(call("war_siege_order", A, { world_id: K, war_id: WAR, order: { ladder: 2, breach_charge: 2 } }).charged, 7000);
  assert.strictEqual(call("war_siege_order", C, { world_id: K, war_id: WAR, order: { barricade: 4 } }).charged, 8000);
  assert.strictEqual(bank(att), a0 - 7000);
  assert.strictEqual(bank(def), d0 - 8000);
  const b = call("war_siege_board", A, { world_id: K, war_id: WAR });
  assert.deepStrictEqual([b.state, b.my.side, b.my.order.ladder, b.holder.name, b.bots], ["prep", "attack", 2, "Harbour Kings", true]);
  assert.deepStrictEqual(call("war_siege_board", E, { world_id: K, war_id: WAR }).my.order, {}, "allies don't see the main crew's order");
});

let token = "";
test("in the slot both sides get one server; the line-up puts allies on their side's team", () => {
  fails("war_siege_play", A, { world_id: K, war_id: WAR }, /isn't on/);
  sandbox.__now = at + MIN;
  hb("gs-1");
  const m = play(E).match;
  token = m.token;
  assert.strictEqual(play(C).match.token, token);
  const s = srv("siege_server", { token });
  assert.strictEqual(s.war_id, WAR);
  assert.strictEqual(s.attack.length, 1, "attacker and ally play as one team");
  assert.deepStrictEqual(s.attack[0].members.sort(), [A, B, E].sort());
  assert.deepStrictEqual(s.defend[0].members.sort(), [C, D].sort());
  assert.deepStrictEqual(s.attack[0].order, { ladder: 2, breach_charge: 2 });
  assert.strictEqual(s.bots, true);
  assert.deepStrictEqual(srv("siege_who", { token, tickets: [play(B).match.ticket] }).users, [B]);
});

test("the result scores war objectives once, saves the HQ's damage and posts it", () => {
  srv("siege_checkpoint", { token, week: at, state: { phase: "courtyard", stage_time: 3, props: { north_gate: 0 }, tower_hold: {} } });
  const r = srv("siege_result", { token, week: at, winner_crew: att, phase: "tower", players: [] });
  assert.deepStrictEqual([r.ok, r.outcome, r.points], [true, "taken", 50]);
  assert.deepStrictEqual(score(), { attacker: 50, defender: 0 });
  assert.strictEqual(srv("siege_result", { token, week: at, winner_crew: att, phase: "tower", players: [] }).ok, false, "once");
  const b = call("war_siege_board", C, { world_id: K, war_id: WAR });
  assert.deepStrictEqual([b.state, b.result.winner, b.hq.north_gate], ["done", "attacker", 0]);
  fails("war_siege_play", A, { world_id: K, war_id: WAR }, /isn't on/);
});

test("defenders who hold score the HQ point; a lapsed slot frees the war for a new booking", () => {
  sandbox.__now += 2 * DAY;
  const at2 = Math.ceil((sandbox.__now + DAY) / Q) * Q;
  call("war_siege_book", A, { world_id: K, war_id: WAR, at: at2 });
  sandbox.__now = at2 + MIN;
  hb("gs-2");
  const t2 = play(A).match.token;
  const r = srv("siege_result", { token: t2, week: at2, winner_crew: "", phase: "walls", players: [] });
  assert.deepStrictEqual([r.outcome, r.points], ["held", 10]);
  assert.deepStrictEqual(score(), { attacker: 50, defender: 10 });
  sandbox.__now += DAY + HOUR;   // a finished siege shows its result for a day, then a new one can be booked
  const at3 = Math.ceil((sandbox.__now + DAY) / Q) * Q;
  call("war_siege_book", A, { world_id: K, war_id: WAR, at: at3 });
  sandbox.__now = at3 + WAR_LAPSE;
  assert.strictEqual(call("war_siege_list", A, { world_id: K }).wars[0].siege.state, "none", "nobody reported: lapsed");
});

console.log(passed + " passed");
