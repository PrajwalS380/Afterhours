// DR-044: cross-World arenas. Slots per World and capped open qualifiers (AC1); roster deadline and substitutes (AC2);
// results never touch World data (AC3); bans remove results (AC4); region-aware pairing with ping checks (AC5).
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
const U = Array.from({ length: 24 }, (_, i) => u(i + 1));
U.forEach((id, i) => call("username_set", id, { name: "arena" + i }));
sandbox.__now = Date.UTC(2027, 0, 2, 0, 0, 0);
const W1 = "kalapur";
const W2 = "sundar";
call("world_create", ADMIN, { world_id: W1, name: "Kalapur" });
call("world_create", ADMIN, { world_id: W2, name: "Sundar" });
const crews = {};
const mk = (key, idx, world) => {
  const m = idx.map((i) => U[i]);
  m.forEach((id) => call("character_create", id, { world_id: world }));
  const id = call("crew_create", m[0], { name: "Arena Crew " + key, join: "open" }).crew.crew_id;
  m.slice(1).forEach((x) => call("crew_join", x, { crew_id: id }));
  crews[key] = { id, lead: m[0], members: m, world };
};
mk("A", [0, 1, 2, 3], W1); mk("B", [4, 5, 6], W1); mk("C", [7, 8, 9], W1); mk("D", [10, 11, 12], W2); mk("E", [13, 14, 15], W2);
mk("F", [16, 17, 18], W2); mk("G", [19, 20, 21], W1);
const { A: CA, B: CB, C: CC, D: CD, E: CE, F: CF, G: CG } = crews;
let ref = 0;
const ladder = (c, kind) => server("league_world_result", { world_id: c.world, crew_id: c.id, kind, ref: "lr" + (++ref) });
ladder(CA, "war_win"); ladder(CB, "siege_win"); ladder(CC, "heist"); ladder(CD, "war_win"); ladder(CE, "heist"); ladder(CF, "heist"); ladder(CF, "heist");
const EV = "monsoon_cup";
const T = sandbox.__now;
const snapshot = () => JSON.stringify(Object.keys(store).filter((k) => !/arena|badges|limits/.test(k)).sort().map((k) => [k, store[k].value]));

test("events: admins create them with a format, dates and slots", () => {
  fails("arena_create", CA.lead, { event_id: EV }, /./);
  assert.throws(() => call("arena_create", ADMIN, { event_id: EV, format: "duel", starts: T + 2 * DAY, ends: T + 4 * DAY, roster_deadline: T + DAY }), /Bad request/);
  assert.throws(() => call("arena_create", ADMIN, { event_id: EV, format: "siege", starts: T + 2 * DAY, ends: T + 4 * DAY, roster_deadline: T + 3 * DAY }), /Bad request/);
  call("arena_create", ADMIN, { event_id: EV, format: "siege", starts: T + 2 * DAY, ends: T + 4 * DAY, roster_deadline: T + DAY, slots_per_world: 2, open_slots: 2 });
  fails("arena_create", ADMIN, { event_id: EV, format: "siege", starts: T + 2 * DAY, ends: T + 4 * DAY, roster_deadline: T + DAY }, /already exists/);
  assert.strictEqual(call("arena_events", CA.lead).events[0].format, "siege");
});

test("AC1: 2 slots per World from its ladder, then open qualifiers up to the cap; one slot per crew", () => {
  server("arena_open_result", { event_id: EV, crew_id: CD.id, world_id: W2, place: 1, ref: "o1" });   // already a World slot
  server("arena_open_result", { event_id: EV, crew_id: CC.id, world_id: W1, place: 2, ref: "o2" });
  server("arena_open_result", { event_id: EV, crew_id: CE.id, world_id: W2, place: 3, ref: "o3" });
  server("arena_open_result", { event_id: EV, crew_id: CG.id, world_id: W1, place: 4, ref: "o4" });
  assert.throws(() => server("arena_open_result", { event_id: EV, crew_id: CG.id, world_id: W1, place: 1, ref: "o4" }), /Bad request/);
  fails("arena_open_result", CA.lead, { event_id: EV, crew_id: CA.id, world_id: W1, place: 1, ref: "o9" }, /Servers only/);
  assert.strictEqual(call("arena_qualify", ADMIN, { event_id: EV }).slots, 6);
  const slots = plain(sandbox.arenaRead(nk, EV)).slots;
  assert.deepStrictEqual(slots.map((s) => [s.crew, s.world, s.kind]), [[CA.id, W1, "world"], [CB.id, W1, "world"], [CD.id, W2, "world"],
    [CF.id, W2, "world"], [CC.id, W1, "open"], [CE.id, W2, "open"]]);
  assert.strictEqual(call("arena_qualify", ADMIN, { event_id: EV }).already, true);
  assert.throws(() => server("arena_open_result", { event_id: EV, crew_id: CG.id, world_id: W1, place: 1, ref: "o5" }), /Bad request/);   // closed
});

test("registration: qualified crews; adults with no bans and a character in the qualifying World", () => {
  fails("arena_register", CG.lead, { event_id: EV }, /hasn't qualified/);
  fails("arena_register", CA.members[1], { event_id: EV }, /crew leader/);
  // A banned player and a player with no character in Kalapur are left out; fewer than 3 eligible can't enter.
  nk.storageWrite([{ collection: "social", key: "bans", userId: CB.members[1], value: { items: [{ feature: "matchmaking", until: 0 }] } }]);
  fails("arena_register", CB.lead, { event_id: EV }, /at least 3 eligible/);
  delete store["social/" + CB.members[1] + "/bans"];
  const r = call("arena_register", CA.lead, { event_id: EV });
  assert.deepStrictEqual([r.world_id, r.roster], [W1, 4]);
  ["B", "C", "D", "E", "F"].forEach((k) => call("arena_register", crews[k].lead, { event_id: EV }));
});

test("AC2: rosters change until the deadline, with at most 2 substitutes; then they're locked", () => {
  const extra = [U[22], U[23]];
  extra.forEach((id) => { call("character_create", id, { world_id: W1 }); call("crew_join", id, { crew_id: CB.id }); });
  call("arena_roster_change", CB.lead, { event_id: EV, user: extra[0], action: "add", sub: true });
  call("arena_roster_change", CB.lead, { event_id: EV, user: extra[1], action: "add", sub: true });
  fails("arena_roster_change", CB.lead, { event_id: EV, user: CB.members[1], action: "add", sub: true }, /2 substitutes/);
  fails("arena_roster_change", CB.lead, { event_id: EV, user: CB.members[1], action: "remove" }, /at least 3/);
  fails("arena_roster_change", CB.lead, { event_id: EV, user: CA.members[1], action: "add" }, /can't play/);
  later(DAY);
  fails("arena_roster_change", CB.lead, { event_id: EV, user: extra[0], action: "remove" }, /deadline/);
  fails("arena_register", CG.lead, { event_id: EV }, /./);
});

test("AC5: pairs by rating across Worlds on the regional server with the best ping; players over the cap are flagged", () => {
  [CA, CB, CC].forEach((c) => c.members.forEach((id) => server("league_ping", { user_id: id, city: "mumbai", ping_ms: 30 })));
  [CD, CE, CF].forEach((c) => c.members.forEach((id) => { server("league_ping", { user_id: id, city: "mumbai", ping_ms: 70 }); server("league_ping", { user_id: id, city: "delhi", ping_ms: 25 }); }));
  server("league_ping", { user_id: CE.members[2], city: "mumbai", ping_ms: 400 });
  server("league_ping", { user_id: CE.members[2], city: "delhi", ping_ms: 400 });
  fails("arena_pairings", CA.lead, { event_id: EV }, /Servers only/);
  const p = server("arena_pairings", { event_id: EV });
  assert.strictEqual(p.pairs.length, 3);
  p.pairs.forEach((x) => {
    const worlds = [x.crew_a, x.crew_b].map((id) => Object.values(crews).find((c) => c.id === id).world);
    assert.notStrictEqual(worlds[0], worlds[1], "cross-World when possible");
  });
  const withE = p.pairs.find((x) => x.crew_a === CE.id || x.crew_b === CE.id);
  assert.strictEqual(withE.ping_ok, false);
  const ok = p.pairs.find((x) => x.ping_ok);
  assert.strictEqual(ok.region, "mumbai");                        // Kalapur's 30 ms and Sundar's 70 ms: worst is lowest there
  assert.ok(ok.worst_ping <= 120);
});

test("AC3 + AC4: results write badges only; a ban during the event removes that crew's results", () => {
  later(DAY);
  const before = snapshot();
  server("arena_result", { event_id: EV, match_id: "m1", winner_crew: CA.id });
  server("arena_result", { event_id: EV, match_id: "m2", winner_crew: CA.id });
  server("arena_result", { event_id: EV, match_id: "m3", winner_crew: CD.id });
  server("arena_result", { event_id: EV, match_id: "m1", winner_crew: CD.id });   // the same match once
  assert.throws(() => server("arena_result", { event_id: EV, match_id: "m4", winner_crew: CG.id }), /Bad request/);
  let s = call("arena_standings", CG.lead, { event_id: EV }).standings;
  assert.deepStrictEqual(s.slice(0, 2).map((x) => [x.crew_id, x.wins]), [[CA.id, 2], [CD.id, 1]]);
  nk.storageWrite([{ collection: "social", key: "bans", userId: CA.members[2], value: { items: [{ feature: "all", until: 0 }] } }]);
  s = call("arena_standings", CG.lead, { event_id: EV }).standings;
  assert.deepStrictEqual(s[0].crew_id, CD.id);
  assert.strictEqual(s.find((x) => x.crew_id === CA.id).removed, true);
  fails("arena_finish", ADMIN, { event_id: EV }, /isn't over/);
  later(2 * DAY);
  call("arena_finish", ADMIN, { event_id: EV });
  assert.strictEqual(call("arena_finish", ADMIN, { event_id: EV }).already, true);
  assert.ok(plain(sandbox.socRead(nk, CD.members[0], "badges")).earned.includes("arena_champion_" + EV));
  assert.ok(plain(sandbox.socRead(nk, CB.members[0], "badges")).earned.includes("arena_finalist_" + EV));
  assert.deepStrictEqual(plain(sandbox.socRead(nk, CA.members[0], "badges")).earned || [], []);   // removed: nothing
  delete store["social/" + CA.members[2] + "/bans"];
  assert.strictEqual(snapshot(), before);                          // no World money, items, turf or characters touched
});

console.log("ALL ARENA TESTS PASSED (" + passed + ")");
