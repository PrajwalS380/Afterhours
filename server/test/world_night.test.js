// DR-050: the night clock (D-201): same city time everywhere, Prime Night at 8 PM IST, phase table as data from the
// next night, midnight events over 1,000 nights (no repeat in 5, never an HQ), Last Run keys and caps, contracts,
// a private dawn report, restart safety.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const MIN = 60 * 1000, HOUR = 60 * MIN, DAY = 24 * HOUR;
// Start on a day boundary: 20:00 IST = 14:30 UTC.
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
const W = () => plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
const state = () => call("night_state", A, { world_id: "kalapur" });

test("AC1 / D-201: 2-hour nights back to back; the night starting 8 PM IST is the Prime Night; city time 20:00 → 04:00", () => {
  let s = state();
  assert.deepStrictEqual([s.night, s.prime, s.city_time, s.phase.id], [0, true, "20:00", "dusk"]);
  assert.strictEqual(s.ends_at - s.starts_at, 2 * HOUR);
  later(HOUR);
  s = state();
  assert.deepStrictEqual([s.night, s.city_time, s.phase.id], [0, "00:00", "midnight"]);
  later(HOUR);
  s = state();
  assert.deepStrictEqual([s.night, s.prime, s.city_time], [1, false, "20:00"], "the next night starts at once");
  later(10 * HOUR);
  assert.deepStrictEqual([state().night, state().prime], [6, false]);
  later(12 * HOUR);
  assert.deepStrictEqual([state().night, state().prime], [12, true], "the next day's 8 PM IST night is Prime again");
  // Same answer from a "different server": the pure function on the stored record.
  const fresh = vm.createContext({});
  vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), fresh);
  const at = sandbox.__now + 37 * MIN;
  assert.strictEqual(fresh.nightAt(W(), at).night, sandbox.nightAt(W(), at).night);
  assert.strictEqual(fresh.nightCityTime(fresh.nightAt(W(), at), at).text, sandbox.nightCityTime(sandbox.nightAt(W(), at), at).text);
});

test("AC2: the phase table is checked data and a change applies from the next night", () => {
  const bad = [{ id: "dusk", from: "21:00", price: 1, police: 1, reward: 1, heat: 1 }];
  fails("night_config_set", ADMIN, { world_id: "kalapur", phases: bad }, /Bad phase table/);
  fails("night_config_set", ADMIN, { world_id: "kalapur", phases: [{ id: "dusk", from: "20:00", price: 9, police: 1, reward: 1, heat: 1 }] }, /out of range/);
  fails("night_config_set", A, { world_id: "kalapur", phases: [] }, /Not allowed/);
  const before = state();
  const r = call("night_config_set", ADMIN, { world_id: "kalapur", phases: [{ id: "dusk", from: "20:00", price: 2, police: 0.2, reward: 2, heat: 0.5 }] });
  assert.strictEqual(r.from_night, before.night + 1);
  assert.strictEqual(state().phase.price, before.phase.price, "this night unchanged");
  later(before.ends_at - sandbox.__now + 1000);
  assert.deepStrictEqual([state().phase.id, state().phase.price], ["dusk", 2], "from the next night");
});

test("AC3: midnight events over 1,000 nights: never the same type within 5 nights, never at an HQ; small variant when few players", () => {
  const w = W();
  const types = [];
  for (let n = 0; n < 1000; n++) {
    const e = plain(sandbox.nightMidnight(w, n));
    assert.ok(!["owls_hq", "rats_hq"].includes(e.location), "never inside an HQ");
    types.push(e.type);
    for (let k = 1; k <= 5 && n - k >= 0; k++) assert.notStrictEqual(types[n - k], e.type, `night ${n} repeats night ${n - k}`);
  }
  assert.ok(new Set(types).size >= 30, "30+ event types used");
  assert.strictEqual(plain(sandbox.nightMidnight(w, 3)).variant, "small", "population 0: the smaller variant");
});

test("midnight is announced 2 minutes ahead, its place 30 seconds ahead", () => {
  const s0 = state();
  const mid = s0.midnight.at;
  later(mid - sandbox.__now - 3 * MIN);
  assert.deepStrictEqual(Object.keys(state().midnight), ["at"]);
  later(90 * 1000);
  const m1 = state().midnight;
  assert.ok(m1.type && !m1.location, JSON.stringify(m1) + " now=" + sandbox.__now + " mid=" + mid);
  later(65 * 1000);
  assert.ok(state().midnight.location && state().midnight.district);
});

test("AC4: Last Run caches need a key, only from 3:00, at most 2 per crew, each once", () => {
  call("character_create", A, { world_id: "kalapur" });
  call("character_create", B, { world_id: "kalapur" });
  const crew = call("crew_create", A, { name: "Late Owls", join: "open" }).crew.crew_id;
  call("crew_join", B, { crew_id: crew });
  const s = state();
  const caches = plain(sandbox.nightCaches(W(), s.night));
  assert.ok(caches.length >= 6 && caches.length <= 10);
  fails("night_cache_open", A, { world_id: "kalapur", cache_id: caches[0].id }, /starts at 3:00|need a cache key/);
  later(s.starts_at + Math.floor((s.ends_at - s.starts_at) * 7.2 / 8) - sandbox.__now);   // city ~03:12
  fails("night_cache_open", A, { world_id: "kalapur", cache_id: caches[0].id }, /need a cache key/);
  const giveKey = (uid, k) => nk.storageWrite([{ collection: "world_chars", key: "kalapur", userId: uid, value: { ...plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: uid }])[0].value), gear: Array(k).fill("cache_key") } }]);
  giveKey(A, 2);
  giveKey(B, 1);
  assert.ok(call("night_cache_open", A, { world_id: "kalapur", cache_id: caches[0].id }).ok);
  fails("night_cache_open", B, { world_id: "kalapur", cache_id: caches[0].id }, /got there first/);
  assert.ok(call("night_cache_open", B, { world_id: "kalapur", cache_id: caches[1].id }).ok);
  fails("night_cache_open", A, { world_id: "kalapur", cache_id: caches[2].id }, /opened 2 caches/);
});

test("contracts: 3 per player per night, seeded; pay halves after 6 done in a real day", () => {
  const c = call("night_contracts", A, { world_id: "kalapur" });
  assert.strictEqual(c.contracts.filter((x) => !x.key).length, 3, "3 contracts (plus the 3 AM key contract when you have no key, D-1086)");
  assert.deepStrictEqual(call("night_contracts", A, { world_id: "kalapur" }).contracts, c.contracts, "the same all night");
  const full = c.contracts[0].pay;
  nk.storageWrite([{ collection: "social", key: "contracts_done", userId: A, value: { day: sandbox.socDay(sandbox.__now), count: { kalapur: 6 } } }]);
  assert.strictEqual(call("night_contracts", A, { world_id: "kalapur" }).contracts[0].pay, Math.floor(full / 2));
});

test("AC5: the dawn report has only the player's own and public events of that night; kept 7 days", () => {
  const s = state();
  const crew = call("crew_get", A).crew.crew_id;
  const rival = call("crew_create", C, { name: "Fog Rats", join: "open" }).crew.crew_id;
  server("match_result", { match_id: "n1", mode: "last_call", teams: 6, duration_s: 900, players: [P(A, 0, { world_char: { money: 300 } }), P(C, 1)],
    world: { world_id: "kalapur", turf: [{ district: "docks", crew: crew, delta: 10 }], heat: [{ crew: crew, delta: 5 }, { crew: rival, delta: 9 }] } });
  fails("night_report", A, { world_id: "kalapur", night: s.night }, /isn't over yet/);
  later(s.ends_at - sandbox.__now + 1000);
  const r = call("night_report", A, { world_id: "kalapur" });
  assert.strictEqual(r.night, s.night);
  assert.deepStrictEqual(r.items.map((x) => x.type).sort(), ["heat", "turf"], "own crew's Heat and public turf; never the rival's Heat");
  assert.strictEqual(r.money_change, 300);
  assert.deepStrictEqual(call("night_report", C, { world_id: "kalapur", night: s.night }).items.map((x) => x.type).sort(), ["heat", "turf"]);
  assert.ok(sandbox.socRead(nk, A, "night_reports")["kalapur_" + s.night]);
  later(8 * DAY);
  call("night_report", A, { world_id: "kalapur" });
  assert.ok(!sandbox.socRead(nk, A, "night_reports")["kalapur_" + s.night], "dropped after 7 days");
});

test("AC6: the clock survives restarts (nothing in memory) and stays fast after a long season", () => {
  const w = W();
  w.opened = sandbox.__now - 180 * DAY;
  const t0 = Date.now();
  const a = sandbox.nightAt(w, sandbox.__now);
  const start = sandbox.nightStartOf(w, a.night);
  assert.strictEqual(start, a.start);
  assert.ok(Date.now() - t0 < 200, "180 days of nights computed quickly");
});

console.log(`night clock: ${passed} tests passed`);
