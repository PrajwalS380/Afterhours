// DR-055 (D-1092): scouting nights and the heist plan board. Findings per crew and target, plans unlock from them,
// twists never reach the phone, the game server gets the plan and intel with the layout.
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
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
const W = () => plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
const state = () => call("night_state", A, { world_id: "kalapur" });
const srv = (name, body) => call(name, "", body);   // the game server (no user)
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, st) => JSON.parse(rpc.server_heartbeat(SERVER_CTX, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: st || "idle", players: 0, cert: CERT })));
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: "kalapur" }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
[B, C].forEach((id) => call("crew_join", id, { crew_id: owls }));
const bank = () => plain(sandbox.bankRead(nk, "kalapur", owls)) || {};
const play = (uid, target, extra) => call("heist_play", uid, Object.assign({ world_id: "kalapur", target: target || "museum" }, extra || {}));
const hsReport = (token, who, success, path) => server("match_result", { match_id: "hs-" + token.substring(0, 8), token, mode: "heist",
  duration_s: 600, players: who.map((id) => ({ user_id: id, team: 0, alive_s: 600 })), heist: { success, path: path || "quiet" } });
const targets = () => call("heist_targets", A, { world_id: "kalapur" }).targets;
const scout = (uid, target, body) => call("heist_scout_" + body.op, uid, Object.assign({ world_id: "kalapur", target: target }, body.args || {}));
const board = (uid, target) => call("heist_scout_board", uid, { world_id: "kalapur", target });
const realLayout = (target) => { const s = plain(sandbox.heistTarget(nk, "kalapur", target)); return plain(sandbox.heistGenerate(target, s.seed, "crew", s.security)); };

test("the board starts empty: only the loud plan is open, and it says what the others need", () => {
  fails("heist_scout_board", D, { world_id: "kalapur", target: "bank_vault" }, /Join a crew/);
  const b = board(A, "bank_vault");
  assert.strictEqual(b.nights_used, 0);
  assert.strictEqual(b.can_scout, true);
  assert.strictEqual(b.plans.loud.ok, true);
  assert.strictEqual(b.plans.smart.ok, false);
  assert.deepStrictEqual(b.plans.smart.missing, ["uniform_or_insider"]);
  assert.strictEqual(b.plans.quiet.ok, false);
  assert.ok(b.plans.quiet.missing.includes("blueprints"));
  assert.strictEqual(b.plan, "loud");
  noSecrets("board", b);
  assert.ok(!JSON.stringify(b).includes("twists") && !JSON.stringify(b).includes("steps"));
  assert.ok(targets().every((t) => t.twists === undefined), "the targets list never shows twists");
});

let run = null;
test("a scouting run gets the target without tonight's twists", () => {
  run = call("heist_scout_start", A, { world_id: "kalapur", target: "bank_vault" });
  const real = realLayout("bank_vault");
  assert.deepStrictEqual(run.layout.twists, []);
  assert.deepStrictEqual(run.layout.sealed, []);
  assert.ok(run.layout.cameras.every((c) => c.always === false));
  const extra = real.twists.includes("extra_patrol") ? 1 : 0;
  assert.strictEqual(run.layout.guards.length, real.guards.length - extra, "the extra guard is a surprise");
  assert.deepStrictEqual(run.layout.rooms, real.rooms);
  assert.strictEqual(run.layout.proof, undefined);
  assert.strictEqual(run.nights_used, 1);
});

test("findings are checked, too-quick runs count for nothing, and plans open from them", () => {
  const real = realLayout("bank_vault");
  const guards = real.guards.length - (real.twists.includes("extra_patrol") ? 1 : 0);
  fails("heist_scout_finish", A, { world_id: "kalapur", target: "bank_vault", token: "wrong" }, /No scouting run/);
  later(5000);
  let b = call("heist_scout_finish", A, { world_id: "kalapur", target: "bank_vault", token: run.token, found: { guards: [0], blueprints: true } });
  assert.strictEqual(b.found.guards, 0, "a 5 s run reports nothing");
  run = call("heist_scout_start", B, { world_id: "kalapur", target: "bank_vault" });
  assert.strictEqual(run.nights_used, 1, "the same night again");
  later(60000);
  b = call("heist_scout_finish", B, { world_id: "kalapur", target: "bank_vault", token: run.token,
    found: { guards: [0, 0, 99, -1, "x"], cameras: [0], keycards: ["vault", "nope"], blueprints: true, disguise: true } });
  assert.strictEqual(b.found.guards, 1, "out-of-range and repeated guards are ignored");
  assert.deepStrictEqual(b.found.keycards, ["vault"]);
  assert.strictEqual(b.found.blueprints, true);
  assert.strictEqual(b.plans.smart.ok, true, "the uniform locker opens the smart plan");
  assert.strictEqual(b.plans.quiet.ok, guards <= 1);
  if (guards > 1) assert.deepStrictEqual(b.plans.quiet.missing, ["guard_rounds:" + (guards - 1)]);
  fails("heist_plan_set", A, { world_id: "kalapur", target: "bank_vault", plan: guards > 1 ? "quiet" : "nope" }, guards > 1 ? /hasn't scouted enough/ : /Bad request/);
  assert.strictEqual(call("heist_plan_set", A, { world_id: "kalapur", target: "bank_vault", plan: "smart" }).plan, "smart");
  // Log every guard on the next scouting run.
  run = call("heist_scout_start", C, { world_id: "kalapur", target: "bank_vault" });
  later(60000);
  b = call("heist_scout_finish", C, { world_id: "kalapur", target: "bank_vault", token: run.token,
    found: { guards: [...Array(guards).keys()] }, caught: true });
  assert.strictEqual(b.plans.quiet.ok, true);
  assert.strictEqual(b.alert, 1, "caught: the target is on alert for this crew");
  assert.strictEqual(b.found.guards, guards, "findings stay");
});

test("three scouting nights at most; the alarm test notes the police time and raises the alert", () => {
  later(DAY);
  run = call("heist_scout_start", A, { world_id: "kalapur", target: "bank_vault" });
  assert.strictEqual(run.nights_used, 2);
  later(60000);
  const b = call("heist_scout_finish", A, { world_id: "kalapur", target: "bank_vault", token: run.token, found: { alarm: true } });
  assert.strictEqual(b.found.alarm, true);
  assert.ok(b.found.police_s > 0);
  assert.strictEqual(b.alert, 2);
  later(DAY);
  run = call("heist_scout_start", A, { world_id: "kalapur", target: "bank_vault" });
  assert.strictEqual(run.nights_used, 3);
  later(60000);
  const b2 = call("heist_scout_finish", A, { world_id: "kalapur", target: "bank_vault", token: run.token, found: {}, caught: true });
  assert.strictEqual(b2.alert, 2, "the alert stops at 2");
  assert.strictEqual(b2.can_scout, true, "tonight is already a scouting night");
  later(DAY);
  fails("heist_scout_start", A, { world_id: "kalapur", target: "bank_vault" }, /3 scouting nights/);
});

test("a bribe has a fixed price shown first, opens the smart plan, and needs the money", () => {
  let b = board(A, "museum");
  assert.strictEqual(b.bribe_cost, 1500);
  fails("heist_scout_bribe", A, { world_id: "kalapur", target: "museum" }, /Not enough money/);
  sandbox.socCharEdit(nk, A, "kalapur", (v) => { v.money = 2000; });
  b = call("heist_scout_bribe", A, { world_id: "kalapur", target: "museum" });
  assert.strictEqual(b.found.insider, true);
  assert.strictEqual(b.plans.smart.ok, true);
  assert.strictEqual(plain(sandbox.wldChar(nk, A, "kalapur")).money, 500);
  fails("heist_scout_bribe", A, { world_id: "kalapur", target: "museum" }, /already on your side/);
});

test("the game server gets the crew's plan, alert and intel with the layout", () => {
  hb("gs-1");
  const m = call("heist_play", A, { world_id: "kalapur", target: "bank_vault" }).match;
  const sv = srv("heist_server", { token: m.token });
  assert.strictEqual(sv.plan, "smart");
  assert.strictEqual(sv.alert, 2);
  assert.strictEqual(sv.intel.blueprints, true);
  assert.strictEqual(sv.intel.smart, true);
  assert.deepStrictEqual(sv.intel.keycards, ["vault"]);
  assert.ok(sv.intel.guards.length >= 1);
});

test("a robbery regenerates the target: the crew's findings start again", () => {
  const m = call("heist_play", A, { world_id: "kalapur", target: "bank_vault" }).match;
  hsReport(m.token, [A, B, C], true, "smart");
  later(4 * DAY);
  const b = board(A, "bank_vault");
  assert.strictEqual(b.nights_used, 0);
  assert.strictEqual(b.found.guards, 0);
  assert.strictEqual(b.alert, 0);
  assert.strictEqual(b.plan, "loud");
});

console.log(passed + " passed");
