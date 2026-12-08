// DR-063 part 2 (Lead, D-1120): breakouts on the city server. Open routes from the World seed, sealed routes and a
// 1-hour cooldown after a breakout, bribes paid in World money with the rule shown first, the manhunt and +10 minutes.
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
const plan = (id) => call("escape_plan", id, { world_id: W });
const money = (id) => ch(id).money || 0;
const start = (id, route, approach, bribe) => call("escape_start", id, { world_id: W, route, approach: approach || "blackout", bribe });
const finish = (id, e, result, how) => call("escape_finish", id, { world_id: W, escape_id: e, result, how });
const openRoutes = plan(A).routes.filter((x) => x.open).map((x) => x.id);
const closedRoute = plan(A).routes.find((x) => !x.open).id;

test("AC1: four routes and four approaches; the World's seed leaves three routes open; rules shown before paying", () => {
  const p = plan(A);
  assert.strictEqual(p.routes.length, 4);
  assert.strictEqual(openRoutes.length, 3);
  assert.deepStrictEqual(p.approaches, ["ambulance", "blackout", "breach", "bribe"]);
  assert.deepStrictEqual(p.bribes.map((b) => [b.id, b.price]), [["new_hire", 2500], ["old_hand", 1500]]);
  assert.ok(p.bribes.every((b) => b.rule.length > 10), "AC7: each guard type's rule in words");
  assert.deepStrictEqual(plan(A).routes, p.routes, "the same World, the same prison");
  assert.strictEqual(p.in_jail, false);
});

test("a breakout needs a sentence, an open route and a real plan", () => {
  fails("escape_start", A, { world_id: W, route: openRoutes[0], approach: "blackout" }, /not serving/);
  crime(A, "heist");
  verdict(A, true);
  assert.strictEqual(plan(A).in_jail, true);
  fails("escape_start", A, { world_id: W, route: "teleport", approach: "blackout" }, /Bad request/);
  fails("escape_start", A, { world_id: W, route: openRoutes[0], approach: "bribe", bribe: "warden" }, /Bad request/);
  fails("escape_start", A, { world_id: W, route: closedRoute, approach: "blackout" }, /doesn't exist/);
});

test("AC6: caught adds 10 minutes, never past the 60-minute cap", () => {
  const before = sentence(A);
  let e = start(A, openRoutes[0]).escape_id;
  later(90 * 1000);
  let r = finish(A, e, "caught", "grabbed");
  assert.strictEqual(r.result, "caught");
  assert.strictEqual(r.minutes, before.minutes + 10);
  fails("escape_finish", A, { world_id: W, escape_id: e, result: "caught" }, /isn't yours/);
  for (let i = 0; i < 3; i++) {
    later(60 * 1000);
    e = start(A, openRoutes[0]).escape_id;
    r = finish(A, e, "caught", "morning");
  }
  assert.strictEqual(r.minutes, 60, "capped at the 60-minute sentence cap (DR-062)");
});

test("AC7: a bribe is paid in World money before the night; not enough money, no bribe", () => {
  later(61 * 60 * 1000);                              // the rate limit (4 an hour) and the old sentence run out
  crime(A, "heist");
  verdict(A, true);
  patch(A, { money: 2000 });
  fails("escape_start", A, { world_id: W, route: openRoutes[0], approach: "bribe", bribe: "new_hire" }, /Not enough money/);
  const r = start(A, openRoutes[0], "bribe", "old_hand");
  assert.strictEqual(r.money, 500);
  assert.strictEqual(money(A), 500);
  assert.deepStrictEqual(r.routes_open, openRoutes);
  assert.ok(wledger(A).some((x) => x.source === "fine:escape_bribe_old_hand" && x.change === -1500));
  finish(A, r.escape_id, "caught", "grabbed");
});

test("a 'free' report must fit the plan and the server's clock", () => {
  const e = start(A, openRoutes[0]).escape_id;
  later(10 * 1000);
  fails("escape_finish", A, { world_id: W, escape_id: e, result: "free", how: openRoutes[0] }, /doesn't believe/);
  later(60 * 1000);
  fails("escape_finish", A, { world_id: W, escape_id: e, result: "free", how: openRoutes[1] }, /doesn't believe/);
  fails("escape_finish", A, { world_id: W, escape_id: e, result: "free", how: "breach" }, /doesn't believe/);
  later(15 * 60 * 1000);
  fails("escape_finish", A, { world_id: W, escape_id: e, result: "free", how: openRoutes[0] }, /doesn't believe/);
  assert.strictEqual(sentence(A).in_jail, true);
});

test("AC2, AC3, AC5: free — the manhunt, a city bounty, the route sealed and the prison on alert", () => {
  const e = start(A, openRoutes[0]).escape_id;
  later(4 * 60 * 1000);
  const r = finish(A, e, "free", openRoutes[0]);
  assert.strictEqual(r.result, "free");
  assert.ok(r.stars >= 4, "the manhunt: 4★ Heat");
  assert.strictEqual(r.manhunt_s, 1800);
  assert.strictEqual(sentence(A).in_jail, false);
  assert.strictEqual(call("heat_get", A, { world_id: W }).stars >= 4, true);
  const bounties = plain(nk.storageRead([{ collection: "world_state", key: W + "_bounties", userId: SYS }])[0].value).items;
  assert.ok(bounties.some((b) => b.target === A && b.placer === "city" && b.amount === 1500));
  const events = Object.values(store).filter((o) => o.collection === "world_events" || o.collection === "world_log").map((o) => JSON.stringify(o.value)).join(" ");
  assert.ok(events.includes("manhunt"), "the manhunt is a World event the police see");
  // Another prisoner: the route used is sealed, and the whole prison waits an hour.
  const p = plan(B);
  assert.ok(p.routes.find((x) => x.id === openRoutes[0]).sealed_s > 2 * 24 * 3600);
  assert.ok(p.cooldown_s > 3500 && p.cooldown_s <= 3600);
  assert.strictEqual(p.security, 1);
  fails("escape_start", B, { world_id: W, route: openRoutes[1], approach: "blackout" }, /high alert/);
  later(61 * 60 * 1000);
  crime(B, "heist");
  verdict(B, true);
  fails("escape_start", B, { world_id: W, route: openRoutes[0], approach: "blackout" }, /sealed/);
  const e2 = start(B, openRoutes[1], "breach").escape_id;
  later(3 * 60 * 1000 + 5000);
  assert.strictEqual(finish(B, e2, "free", "breach").result, "free", "out through the smashed fence");
  later(61 * 60 * 1000);
  assert.strictEqual(plan(C).routes.find((x) => x.id === openRoutes[1]).sealed_s, 0, "a breach seals no inside route");
  assert.strictEqual(plan(C).security, 2);
});

test("a breakout from an earlier sentence doesn't count for a new one", () => {
  crime(C, "heist");
  verdict(C, true);
  const e = start(C, openRoutes[1]).escape_id;
  const v = ch(C);
  v.jail.from -= 1;
  nk.storageWrite([{ ...ck(C), value: v }]);
  later(2 * 60 * 1000);
  fails("escape_finish", C, { world_id: W, escape_id: e, result: "free", how: openRoutes[1] }, /any more/);
});

console.log("world escape: " + passed + " passed");
