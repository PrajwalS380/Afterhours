// SYS-W7: crew turf. Points change only through World events from match reports (AC1); hold timer, upkeep and limits
// in the hourly tick (AC2); money only from turf jobs, capped (AC3); the map for everyone and the history (AC4).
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "turf" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F].forEach((id) => call("character_create", id, { world_id: W }));
const X = call("crew_create", A, { name: "Tide Runners", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: X });
const Y = call("crew_create", C, { name: "Salt Kings", join: "open" }).crew.crew_id;
const Z = call("crew_create", D, { name: "Lamp Boys", join: "open" }).crew.crew_id;
let m = 0;
const report = (points, at) => (at ? 0 : later(1000), server("match_result", { match_id: "t" + (++m), mode: "last_call", teams: 2, duration_s: 900,
  players: [P(A, 0), P(C, 1)], world: { world_id: W, at: at || sandbox.__now, points } }));
const map = (id) => call("turf_map", id || F, { world_id: W });
const owner = (pt) => { const p = map().points.find((x) => x.id === pt); return p.crew; };
const tick = () => server("world_tick", { world_id: W });
const ticks = (hours) => { for (let i = 0; i < hours; i++) { later(HOUR); tick(); } };
const bankLoot = (crew, clean) => server("crew_bank_loot", { world_id: W, crew_id: crew, clean, dirty: 0, ref: "l" + (++m) });
const money = (id) => plain(nk.storageRead([{ collection: "world_chars", key: W, userId: id }])[0].value).money || 0;
const job = (id, point, ref) => server("turf_job_report", { world_id: W, user_id: id, point, job: "delivery", ref }).paid;

test("AC1: a point changes only through a match report applied as a World event", () => {
  assert.ok(!Object.keys(rpc).some((k) => /turf_(claim|take|set)$/.test(k)), "no client RPC takes a point");
  fails("turf_job_report", A, { world_id: W, user_id: A, point: "pier4_depot", job: "delivery", ref: "x" }, /Servers only/);
  report([{ point: "pier4_depot", crew: X }, { point: "no_such_point", crew: X }]);
  assert.strictEqual(owner("pier4_depot"), "Tide Runners");
  const ev = call("world_events", ADMIN, { world_id: W }).events.filter((e) => e.type === "turf_take");
  assert.strictEqual(ev.length, 1);
});

test("AC2: limits — 1 point per district, 3 per crew", () => {
  report([{ point: "crane_relay", crew: X }]);
  assert.strictEqual(owner("crane_relay"), "", "already one in the docks");
  report([{ point: "tea_union", crew: X }, { point: "clock_relay", crew: X }, { point: "ferry_office", crew: X }]);
  assert.deepStrictEqual(["tea_union", "clock_relay", "ferry_office"].map(owner), ["Tide Runners", "Tide Runners", ""], "max 3");
});

test("AC2: held for 3 real days in the hourly tick → the crew's, with perks", () => {
  bankLoot(X, 50000);                               // 10,000 stays in the crew bank for upkeep
  ticks(71);
  assert.strictEqual(map().points.find((p) => p.id === "pier4_depot").held, false);
  ticks(1);
  assert.strictEqual(map().points.find((p) => p.id === "pier4_depot").held, true);
  assert.deepStrictEqual(map(A).my_perks.sort(), ["radio_relay", "rumours", "safe_parking"].sort());
  assert.strictEqual(sandbox.socTurfPerk(nk, B, W, "safe_parking"), true);
  assert.strictEqual(sandbox.socTurfPerk(nk, C, W, "safe_parking"), false);
});

test("AC3: holding pays nothing; turf jobs pay World money, once per ref, capped per day", () => {
  const before = money(A);
  ticks(2);
  assert.strictEqual(money(A), before, "no income for holding (D-94)");
  const pay = job(A, "pier4_depot", "j1");
  assert.ok(pay > 0);
  assert.strictEqual(job(A, "pier4_depot", "j1"), 0, "same ref again");
  assert.strictEqual(job(C, "pier4_depot", "j2"), 0, "not your crew's point");
  let total = pay;
  for (let i = 0; i < 20; i++) total += job(A, "pier4_depot", "k" + i);
  assert.strictEqual(total, 2000, "turf_job cap per real day");
  assert.strictEqual(money(A), before + 2000);
});

test("AC2: upkeep from the crew bank once per real day; unpaid → neutral", () => {
  const key = { collection: "world_state", key: W + "_bank_" + X, userId: SYS };
  nk.storageWrite([{ ...key, value: { ...plain(nk.storageRead([key])[0].value), clean: 1000 } }]);
  const bank = () => call("crew_bank_get", A, { world_id: W }).clean;
  later(DAY); tick();
  assert.strictEqual(bank(), 1000 - 3 * 300, "three held points, 300 each");
  tick();
  assert.strictEqual(bank(), 100, "once per day");
  later(DAY); tick();
  assert.deepStrictEqual(["pier4_depot", "tea_union", "clock_relay"].map(owner), ["", "", ""], "unpaid: neutral");
  assert.ok(call("world_events", F, { world_id: W }).events.some((e) => e.type === "turf_lost"));
});

test("Step 5: no retake of the same point for 2 nights after losing it", () => {
  report([{ point: "pier4_depot", crew: Y }]);
  assert.strictEqual(owner("pier4_depot"), "Salt Kings");
  report([{ point: "pier4_depot", crew: X }]);
  assert.strictEqual(owner("pier4_depot"), "Salt Kings", "X lost it (upkeep) this night: cooling down");
  const n0 = plain(sandbox.nightAt(sandbox.wldRecord(nk, W), sandbox.__now)).night;
  while (plain(sandbox.nightAt(sandbox.wldRecord(nk, W), sandbox.__now)).night <= n0 + 2) later(30 * 60 * 1000);
  report([{ point: "pier4_depot", crew: X }]);
  assert.strictEqual(owner("pier4_depot"), "Tide Runners");
  report([{ point: "pier4_depot", crew: Y }]);
  assert.strictEqual(owner("pier4_depot"), "Tide Runners", "Y just lost it to X: now Y cools down");
});

test("Edge case: results apply in the order matches ended; the same second keeps the owner", () => {
  later(10 * 60 * 1000);
  const t = sandbox.__now - 5000;
  report([{ point: "net_loft", crew: Z }], t);
  report([{ point: "net_loft", crew: Y }], t - 60000);
  assert.strictEqual(owner("net_loft"), "Lamp Boys", "the match that ended earlier doesn't overwrite a later one");
  report([{ point: "salt_godown", crew: Z }], t);
  report([{ point: "salt_godown", crew: X }], t + 300);
  assert.strictEqual(owner("salt_godown"), "", "same second: stays with its owner before both (nobody)");
});

test("Edge case: a crew that disbands loses its points on the next tick", () => {
  assert.strictEqual(owner("net_loft"), "Lamp Boys");
  call("crew_leave", D, {});
  tick();
  assert.strictEqual(owner("net_loft"), "");
});

test("AC4: the map shows colours to everyone; history is in the event log; rollback restores points", () => {
  const p = map(E).points.find((x) => x.crew !== "");
  assert.ok(/^#[0-9a-f]{6}$/.test(p.colour));
  const recap = call("world_events", E, { world_id: W }).events.filter((e) => e.type === "turf_take" || e.type === "turf_lost");
  assert.ok(recap.length >= 5 && recap.every((e) => typeof e.text === "string" && e.text.length > 0));
  assert.ok(!JSON.stringify(map(E)).includes(X), "crew names, not ids");
  const before = owner("pier4_depot");
  report([{ point: "spice_roof", crew: Y }]);
  assert.strictEqual(owner("spice_roof"), "Salt Kings");
  call("world_rollback", ADMIN, { world_id: W, last: 1, reason: "test" });
  assert.deepStrictEqual([owner("spice_roof"), owner("pier4_depot")], ["", before]);
});

console.log(`world turf: ${passed} tests passed`);
