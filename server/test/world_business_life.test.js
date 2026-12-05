// DR-070 part 1 (D-1124): a business runs through action. Loops timed by the server with daily caps, income only from
// finished loops (to the owner, capped), fortify upgrades bought with World money, defence hours.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "inmate" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
patch(A, { lives: { active: "police" } });
let r = 0;
const crime = (id, c) => server("heat_event", { world_id: W, user_id: id, crime: c, ref: "h" + (++r) });
const verdict = (suspect, guilty, extra) => sandbox.justiceOnVerdict(nk, W, Object.assign({ suspect, caseId: "case-" + suspect.slice(-2), verdict: { guilty }, present: [], appeal: false }, extra || {}));
const sentence = (id) => call("sentence_get", id, { world_id: W });
const wledger = (id) => (plain(nk.storageRead([{ collection: "world_ledger", key: W, userId: id }])[0] || { value: { entries: [] } }).value.entries || []);
[A, B, C, D].forEach((id) => patch(id, { money: 50000 }));
call("property_buy", A, { world_id: W, property_id: "docks_garage" });
call("property_buy", B, { world_id: W, property_id: "oldport_cafe" });
const life = (id, prop) => call("business_life", id, { world_id: W, property_id: prop });
const start = (id, prop, loop) => call("business_loop_start", id, { world_id: W, property_id: prop, loop }).loop_id;
const finish = (id, l, done) => call("business_loop_finish", id, { world_id: W, loop_id: l, done: done !== false });
const money = (id) => ch(id).money || 0;

test("AC3: each kind has two action loops; only owners and staff see them", () => {
  const g = life(A, "docks_garage");
  assert.deepStrictEqual(g.loops.map((l) => l.id), ["repair", "tune"]);
  assert.deepStrictEqual(life(B, "oldport_cafe").loops.map((l) => l.id), ["supply", "delivery"]);
  assert.ok(g.loops.every((l) => l.left_today === 3));
  assert.strictEqual(g.upgrades.length, 5);
  fails("business_life", C, { world_id: W, property_id: "docks_garage" }, /isn't your business/);
  fails("business_loop_start", A, { world_id: W, property_id: "docks_garage", loop: "roulette" }, /Bad request/);
});

test("AC2: income only from finished loops, on the server's clock, to the owner", () => {
  const before = money(A);
  later(10 * DAY);                                        // days pass: an idle business earns nothing
  assert.strictEqual(money(A) <= before, true, "only upkeep runs while idle");
  const idle = money(A);
  let l = start(A, "docks_garage", "repair");
  later(20 * 1000);
  fails("business_loop_finish", A, { world_id: W, loop_id: l, done: true }, /Not finished/);
  later(45 * 1000);
  assert.strictEqual(finish(A, l).paid, 600);
  assert.strictEqual(money(A), idle + 600);
  fails("business_loop_finish", A, { world_id: W, loop_id: l, done: true }, /isn't yours/);
  l = start(A, "docks_garage", "tune");
  later(301 * 1000);
  fails("business_loop_finish", A, { world_id: W, loop_id: l, done: true }, /Too slow/);
  l = start(A, "docks_garage", "tune");
  later(60 * 1000);
  assert.strictEqual(finish(A, l, false).paid, 0, "given up: nothing");
  assert.strictEqual(life(A, "docks_garage").loops.find((x) => x.id === "tune").left_today, 3, "a dropped job doesn't count");
});

test("staff work earns the owner business income (staff are paid through shifts, DR-071)", () => {
  call("staff_hire", A, { world_id: W, property_id: "docks_garage", worker: C, role: "mechanic", pay: 300 });
  call("staff_accept", C, { world_id: W, property_id: "docks_garage" });
  const a = money(A);
  const c = money(C);
  const l = start(C, "docks_garage", "repair");
  later(70 * 1000);
  const r = finish(C, l);
  assert.deepStrictEqual([r.paid, r.to_owner], [600, true]);
  assert.strictEqual(money(A), a + 600);
  assert.strictEqual(money(C), c);
});

test("edge case: each loop counts 3 times a day per business", () => {
  for (let i = 0; i < 1; i++) {
    const l = start(A, "docks_garage", "repair");
    later(70 * 1000);
    finish(A, l);
  }
  assert.strictEqual(life(A, "docks_garage").loops.find((x) => x.id === "repair").left_today, 0);
  fails("business_loop_start", A, { world_id: W, property_id: "docks_garage", loop: "repair" }, /done for today/);
  later(DAY);
  assert.ok(start(A, "docks_garage", "repair"), "a new day");
});

test("fortify with World money; defence hours of 2 to 8 hours", () => {
  const m = money(B);
  fails("business_fortify", C, { world_id: W, property_id: "oldport_cafe", upgrade: "safe" }, /isn't your business/);
  assert.deepStrictEqual(call("business_fortify", B, { world_id: W, property_id: "oldport_cafe", upgrade: "shutters" }).fortify, { shutters: true });
  assert.strictEqual(money(B), m - 3000);
  fails("business_fortify", B, { world_id: W, property_id: "oldport_cafe", upgrade: "shutters" }, /Already built/);
  fails("business_fortify", B, { world_id: W, property_id: "oldport_cafe", upgrade: "casino" }, /Bad request/);
  patch(B, { money: 100 });
  fails("business_fortify", B, { world_id: W, property_id: "oldport_cafe", upgrade: "hidden_room" }, /Not enough money/);
  fails("business_defence", B, { world_id: W, property_id: "oldport_cafe", from_h: 20, to_h: 21 }, /2 to 8/);
  assert.deepStrictEqual(call("business_defence", B, { world_id: W, property_id: "oldport_cafe", from_h: 22, to_h: 2 }).defence, { from_h: 22, to_h: 2 });
  assert.deepStrictEqual(life(B, "oldport_cafe").fortify, { shutters: true });
});

console.log("world business life: " + passed + " passed");
