// DR-068: event calendar, district states and rebuild rights. Deterministic calendar per World (AC1); versioned,
// logged district states (AC2); rights by claim rules (AC3); the pause switch (AC4); atomic outcomes (AC5);
// no overlaps except combos; announce windows; rights expiry and disbanded crews.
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
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "builder" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const seed = String(plain(sandbox.wldRecord(nk, W)).seed);
const year = plain(sandbox.calYear(seed, 2027));
const X = call("crew_create", A, { name: "Rebuilders", join: "open" }).crew.crew_id;
const Y = call("crew_create", C, { name: "Ash Crew", join: "open" }).crew.crew_id;
server("crew_bank_loot", { world_id: W, crew_id: X, clean: 100000, dirty: 0, ref: "lx" });
const states = () => call("district_states", B, { world_id: W }).districts;
const dist = (id) => states().find((d) => d.id === id);
let r = 0;
const rights = (district, crew) => server("rebuild_rights", { world_id: W, district, crew, at: sandbox.__now, ref: "r" + (++r) }).result;

test("AC1: one deterministic calendar per World and year; no overlaps except designed combos", () => {
  assert.deepStrictEqual(plain(sandbox.calYear(seed, 2027)), year);
  assert.notDeepStrictEqual(JSON.stringify(plain(sandbox.calYear("other", 2027))), JSON.stringify(year));
  const count = (k) => year.filter((e) => e.kind === k).length;
  assert.deepStrictEqual([count("lamps"), count("grand_run"), count("blackout"), count("purge")], [1, 1, 12, 4]);
  assert.strictEqual(count("flood") + count("fire"), 12, "about one disaster a month");
  for (let i = 0; i < year.length; i++) for (let j = i + 1; j < year.length; j++) {
    const a = year[i], b = year[j];
    const combo = [a.kind, b.kind].sort().join() === "blackout,grand_run";
    if (!combo) assert.ok(a.end <= b.start || b.end <= a.start, a.id + " overlaps " + b.id);
  }
  assert.ok(year.filter((e) => e.kind === "flood").some((e) => new Date(e.start).getUTCMonth() >= 5 && new Date(e.start).getUTCMonth() <= 8), "floods in the monsoon");
});

const firstDisaster = year.find((e) => (e.kind === "flood" || e.kind === "fire"));
test("Warnings: announced events show days ahead; a disaster only 5 minutes before", () => {
  const purge = year.find((e) => e.kind === "purge");
  sandbox.__now = purge.start - 8 * DAY;
  assert.ok(!call("calendar_get", B, { world_id: W, days: 60 }).events.some((e) => e.id === purge.id), "8 days before: not yet");
  sandbox.__now = purge.start - 6 * DAY;
  assert.ok(call("calendar_get", B, { world_id: W, days: 60 }).events.some((e) => e.id === purge.id && e.name === "The Purge"));
  sandbox.__now = firstDisaster.start - 10 * MIN;
  assert.ok(!call("calendar_get", B, { world_id: W, days: 60 }).events.some((e) => e.id === firstDisaster.id), "surprises stay hidden");
  sandbox.__now = firstDisaster.start - 4 * MIN;
  assert.ok(call("calendar_get", B, { world_id: W, days: 1 }).events.some((e) => e.id === firstDisaster.id), "5 minutes' warning");
});

test("AC2 / AC5: a disaster changes its districts with the outcome in one write, logged; at the end they're contested", () => {
  sandbox.__now = firstDisaster.start + MIN;
  server("world_tick", { world_id: W });
  const d0 = firstDisaster.districts[0];
  const s = dist(d0);
  assert.deepStrictEqual([s.state, s.shops_closed], [firstDisaster.kind === "flood" ? "flooded" : "burnt", true]);
  sandbox.__now = firstDisaster.end + MIN;
  server("world_tick", { world_id: W });
  assert.strictEqual(dist(d0).state, "contested");
  const log = Object.values(store).filter((o) => o.value && o.value.type === "district_state" && o.value.data.district === d0).map((o) => o.value.data.state);
  assert.deepStrictEqual(log.slice(0, 2), [firstDisaster.kind === "flood" ? "flooded" : "burnt", "contested"]);
});

test("AC3: rebuild rights by the claim rules: servers only, the first write wins; the crew pays and builds", () => {
  const d0 = firstDisaster.districts[0];
  fails("rebuild_rights", A, { world_id: W, district: d0, crew: X, ref: "z" }, /Servers only/);
  assert.strictEqual(rights("market" === d0 ? "rail" : "market", X), "not_contested");
  assert.strictEqual(rights(d0, X), "granted");
  assert.strictEqual(rights(d0, Y), "taken");
  fails("rebuild_start", C, { world_id: W, district: d0 }, /doesn't hold the rebuild rights/);
  const b0 = plain(sandbox.bankRead(nk, W, X)).clean;
  call("rebuild_start", A, { world_id: W, district: d0 });
  assert.strictEqual(plain(sandbox.bankRead(nk, W, X)).clean, b0 - 5000);
  assert.strictEqual(dist(d0).state, "rebuilding");
  sandbox.__now += 2 * DAY + MIN; server("world_tick", { world_id: W });
  assert.deepStrictEqual([dist(d0).state, dist(d0).rebuilt_by], ["rebuilt", "Rebuilders"]);
  sandbox.__now += 7 * DAY + MIN; server("world_tick", { world_id: W });
  assert.strictEqual(dist(d0).state, "normal");
});

test("Edge cases: unused rights expire after 7 days; a crew that disbands loses them; both go back to contest", () => {
  const next = year.find((e) => (e.kind === "flood" || e.kind === "fire") && e.start > sandbox.__now);
  sandbox.__now = next.start + MIN; server("world_tick", { world_id: W });
  sandbox.__now = next.end + MIN; server("world_tick", { world_id: W });
  const d = next.districts[0];
  assert.strictEqual(rights(d, Y), "granted");
  sandbox.__now += 7 * DAY + MIN; server("world_tick", { world_id: W });
  assert.ok(!dist(d).rights_crew, "expired: back to contest");
  assert.strictEqual(rights(d, Y), "granted");
  call("crew_leave", C, {});
  server("world_tick", { world_id: W });
  assert.ok(!dist(d).rights_crew, "the crew disbanded: back to contest");
});

test("AC4: the pause switch stops new disasters at once; other events still run", () => {
  const next = year.find((e) => (e.kind === "flood" || e.kind === "fire") && e.start > sandbox.__now);
  call("calendar_pause", ADMIN, { world_id: W, on: true, reason: "real-world floods this week" });
  fails("calendar_pause", A, { world_id: W, on: false, reason: "x" }, /./);
  sandbox.__now = next.start + MIN; server("world_tick", { world_id: W });
  assert.ok(next.districts.every((d) => dist(d).state !== "flooded" && dist(d).state !== "burnt"));
  assert.ok(!call("calendar_get", B, { world_id: W, days: 1 }).events.some((e) => e.id === next.id), "skipped, not postponed");
  const bo = year.find((e) => e.kind === "blackout" && e.start > sandbox.__now);
  sandbox.__now = bo.start + MIN; server("world_tick", { world_id: W });
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "calendar_event" && o.value.data.id === bo.id));
});

console.log(`world calendar: ${passed} tests passed`);
