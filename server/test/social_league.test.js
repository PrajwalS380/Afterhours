// DR-086: the League of Worlds. League results never touch World data (AC1); deterministic Elo (AC2); slots (AC3);
// college leagues need 18+ and a student check (AC4); roster locks; region from ping history; city tables.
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
const U = Array.from({ length: 30 }, (_, i) => u(i + 1));
U.forEach((id, i) => call("username_set", id, { name: "leaguer" + i }));
sandbox.__now = Date.UTC(2027, 0, 2, 0, 0, 0);
const W1 = "kalapur";
const W2 = "sundar";
call("world_create", ADMIN, { world_id: W1, name: "Kalapur" });
call("world_create", ADMIN, { world_id: W2, name: "Sundar" });
// Six crews of three: leaders U[0], U[3], U[6]...
const crews = [];
for (let c = 0; c < 7; c++) {
  const lead = U[c * 3];
  const id = call("crew_create", lead, { name: "League Crew " + "ABCDEFG"[c], join: "open" }).crew.crew_id;
  call("crew_join", U[c * 3 + 1], { crew_id: id }); call("crew_join", U[c * 3 + 2], { crew_id: id });
  crews.push({ id, lead, members: [lead, U[c * 3 + 1], U[c * 3 + 2]] });
}
const [CA, CB, CC, CD, CE, CF, CG] = crews;
const ping = (id, city, ms) => server("league_ping", { user_id: id, city, ping_ms: ms });
const result = (a, b, winner, m) => server("league_match_result", { match_id: m, crew_a: a.id, crew_b: b.id, winner });
const rating = (c) => call("league_rating", U[29], { crew_id: c.id }).rating;
const snapshot = () => JSON.stringify(Object.keys(store).filter((k) => !k.includes("league")).sort().map((k) => [k, store[k].value]));

test("register: leaders only, 3–8 players, every player an adult; region comes from ping history", () => {
  fails("league_register", CA.members[1], { division: "open" }, /crew leader/);
  CA.members.forEach((id) => { ping(id, "mumbai", 30); ping(id, "mumbai", 35); ping(id, "delhi", 120); });
  fails("league_ping", CA.lead, { user_id: CA.lead, city: "delhi", ping_ms: 1 }, /Servers only/);
  const r = call("league_register", CA.lead, { division: "open" });
  assert.strictEqual(r.city, "mumbai");
  fails("league_register", CA.lead, { division: "open" }, /already in this season/);
  const solo = call("crew_create", U[27], { name: "Too Small", join: "open" }).crew.crew_id;
  fails("league_register", U[27], { division: "open" }, /3 to 8 players/);
  assert.ok(solo);
  // A player who isn't a confirmed adult blocks the whole crew.
  nk.storageWrite([{ collection: "account", key: "gate", userId: CB.members[2], value: { adult: false, consent: {} } }]);
  fails("league_register", CB.lead, { division: "open" }, /verified for this league/);
  delete store["account/" + CB.members[2] + "/gate"];
  assert.strictEqual(call("league_register", CB.lead, { division: "open" }).city, "");   // no majority: no city league
  const s = call("league_season", CA.members[1]);
  assert.strictEqual(s.entry.division, "open");
  assert.strictEqual(s.entry.rating, 1500);
  assert.strictEqual(s.ends - s.starts, 91 * DAY);
});

test("AC4: college leagues need every player 18+ and student-verified (a staff check until a method is chosen)", () => {
  fails("league_register", CC.lead, { division: "college" }, /verified for this league/);
  CC.members.slice(0, 2).forEach((id) => call("league_student_verify", ADMIN, { user_id: id, on: true }));
  fails("league_register", CC.lead, { division: "college" }, /verified for this league/);
  nk.storageWrite([{ collection: "account", key: "gate", userId: CC.members[2], value: { adult: false, consent: {} } }]);
  fails("league_student_verify", ADMIN, { user_id: CC.members[2], on: true }, /Bad request/);   // never a minor
  delete store["account/" + CC.members[2] + "/gate"];
  call("league_student_verify", ADMIN, { user_id: CC.members[2], on: true });
  fails("league_student_verify", CC.lead, { user_id: CC.lead, on: true }, /./);
  assert.strictEqual(call("league_register", CC.lead, { division: "college" }).ok, true);
  assert.strictEqual(call("league_rating", U[29], { crew_id: CC.id }).division, "college");
});

test("edge case: roster lock: 2 changes in the first 14 days, then locked", () => {
  const extra = [U[21], U[22], U[23]];
  extra.forEach((id) => call("crew_join", id, { crew_id: CA.id }));
  call("league_roster_change", CA.lead, { user: extra[0], action: "add" });
  call("league_roster_change", CA.lead, { user: CA.members[1], action: "remove" });
  fails("league_roster_change", CA.lead, { user: extra[1], action: "add" }, /locked/);
  fails("league_roster_change", CB.lead, { user: U[29], action: "add" }, /verified/);   // not in the crew
  later(14 * DAY);
  fails("league_roster_change", CB.lead, { user: CB.members[1], action: "remove" }, /locked/);
});

test("AC2: deterministic Elo; duplicates ignored; unregistered crews refused", () => {
  [CD, CE, CF, CG].forEach((c) => call("league_register", c.lead, { division: "open" }));
  assert.deepStrictEqual(plain(sandbox.leagueElo(1500, 1500, 1)), [1516, 1484]);
  assert.deepStrictEqual(plain(sandbox.leagueElo(1600, 1400, 1)), [1608, 1392]);
  assert.deepStrictEqual(plain(sandbox.leagueElo(1400, 1600, 0.5)), [1408, 1592]);
  assert.deepStrictEqual(result(CA, CB, "a", "m1").ratings, [1516, 1484]);
  assert.strictEqual(result(CA, CB, "a", "m1").duplicate, true);
  assert.strictEqual(rating(CA), 1516);
  result(CB, CA, "draw", "m2");
  assert.strictEqual(rating(CA), 1515);                                   // 1516 vs 1484 draw: −1
  assert.strictEqual(rating(CB), 1485);
  const solo = call("crew_create", U[24], { name: "Unregistered", join: "open" }).crew.crew_id;
  assert.throws(() => server("league_match_result", { match_id: "m3", crew_a: CA.id, crew_b: solo, winner: "a" }), /Bad request/);
  fails("league_match_result", CA.lead, { match_id: "m4", crew_a: CA.id, crew_b: CB.id, winner: "a" }, /Servers only/);
});

test("AC1: League results and ladders never touch World ranks, characters, banks or money", () => {
  [CA, CB].forEach((c) => c.members.forEach((id) => { try { call("character_create", id, { world_id: W1 }); } catch (e) { /* has one */ } }));
  const before = snapshot();
  result(CA, CB, "b", "m5");
  server("league_world_result", { world_id: W1, crew_id: CA.id, kind: "war_win", ref: "war1" });
  server("league_qualifier_result", { crew_id: CB.id, place: 3, ref: "q0" });
  ping(CA.lead, "mumbai", 20);
  assert.strictEqual(snapshot(), before);
});

test("World ladders: verified results only, each counted once", () => {
  fails("league_world_result", CA.lead, { world_id: W1, crew_id: CA.id, kind: "war_win", ref: "x" }, /Servers only/);
  assert.throws(() => server("league_world_result", { world_id: W1, crew_id: CA.id, kind: "bribe", ref: "x" }), /Bad request/);
  assert.strictEqual(server("league_world_result", { world_id: W1, crew_id: CA.id, kind: "war_win", ref: "war1" }).added, false);
  server("league_world_result", { world_id: W1, crew_id: CB.id, kind: "siege_win", ref: "s1" });
  server("league_world_result", { world_id: W1, crew_id: CB.id, kind: "heist", ref: "h1" });
  server("league_world_result", { world_id: W1, crew_id: CC.id, kind: "case_file", ref: "c1" });
  server("league_world_result", { world_id: W1, crew_id: CD.id, kind: "heist", ref: "h2" });
  server("league_world_result", { world_id: W2, crew_id: CE.id, kind: "heist", ref: "h3" });
  server("league_world_result", { world_id: W2, crew_id: CA.id, kind: "war_win", ref: "war2" });
  const l = call("league_ladder", U[29], { world_id: W1 }).ladder;
  assert.deepStrictEqual(l.map((x) => [x.crew_id, x.points]), [[CB.id, 35], [CA.id, 30], [CC.id, 15], [CD.id, 10]]);
});

test("AC3: slots: 2 per World from its ladder, then open qualifiers; one slot per crew; closed once at the cutoff", () => {
  fails("league_slots_close", ADMIN, {}, /qualifier cutoff/);
  server("league_qualifier_result", { crew_id: CA.id, place: 1, ref: "q1" });   // A takes a World slot: skipped here
  server("league_qualifier_result", { crew_id: CF.id, place: 2, ref: "q2" });
  server("league_qualifier_result", { crew_id: CG.id, place: 4, ref: "q3" });
  server("league_qualifier_result", { crew_id: CC.id, place: 5, ref: "q4" });
  assert.throws(() => server("league_qualifier_result", { crew_id: CG.id, place: 1, ref: "q3" }), /Bad request/);   // same ref
  later(47 * DAY);                                                           // day 61
  fails("league_register", U[24], { division: "open" }, /./);
  fails("league_slots_close", CA.lead, {}, /./);
  const r = call("league_slots_close", ADMIN, {});
  const slots = call("league_slots", U[29]).slots;
  assert.deepStrictEqual(slots.filter((x) => x.kind === "world").map((x) => [x.world_id, x.crew_id]),
    [[W1, CB.id], [W1, CA.id], [W2, CE.id]]);                               // W2's A is already in: E only
  assert.deepStrictEqual(slots.filter((x) => x.kind === "open").map((x) => x.crew_id), [CF.id, CG.id, CC.id]);   // by place; A and B already hold World slots
  assert.strictEqual(new Set(slots.map((x) => x.crew_id)).size, slots.length);
  assert.strictEqual(r.slots, 6);
  assert.strictEqual(call("league_slots_close", ADMIN, {}).already, true);
  assert.throws(() => server("league_qualifier_result", { crew_id: CD.id, place: 1, ref: "q9" }), /Bad request/);
});

test("city leagues: tables by city and division, from ping history", () => {
  CD.members.forEach((id) => ping(id, "delhi", 40));
  const t = call("league_city", U[29], { city: "mumbai" }).table;
  assert.deepStrictEqual(t.map((x) => x.crew_id), [CA.id]);
  assert.deepStrictEqual(call("league_city", U[29], { city: "delhi" }).table, []);   // D's city was fixed when it entered
  fails("league_city", U[29], { city: "atlantis" }, /Bad request/);
});

console.log("ALL LEAGUE TESTS PASSED (" + passed + ")");
