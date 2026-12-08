// DR-029: the land rush. Versioned ownership, no double owners, ties (AC1); holding days (AC2); upkeep from the crew
// bank (AC3); crew and alliance limits (AC4); waves on schedule, announced (AC5); wild zones (AC6); every change
// logged (AC7); rebels; disbanded crews.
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
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const G = u(7);
const H = u(8);
[A, B, C, D, E, F, G, H].forEach((id, i) => call("username_set", id, { name: "settler" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const X = call("crew_create", A, { name: "Sand Hawks", join: "open" }).crew.crew_id;
[B, C, D].forEach((id) => call("crew_join", id, { crew_id: X }));          // 4 members
const Y = call("crew_create", E, { name: "Dune Rats", join: "open" }).crew.crew_id;   // 1 member: rebels against X
const Z = call("crew_create", F, { name: "Glass Kings", join: "open" }).crew.crew_id;
call("crew_join", G, { crew_id: Z });
const loot = (crew, n) => server("crew_bank_loot", { world_id: W, crew_id: crew, clean: n, dirty: 0, ref: "l" + (++mid) });
[X, Y, Z].forEach((c) => loot(c, 100000));
let r = 0;
const plant = (point, crew, at) => server("claim_plant", { world_id: W, point, crew, at: at || sandbox.__now, ref: "p" + (++r) });
const status = () => call("claim_status", H, { world_id: W });
const pt = (id) => status().points.find((p) => p.id === id);
const tick = () => server("world_tick", { world_id: W });
const events = (type) => Object.values(store).filter((o) => o.collection === "world_events" && o.value.type === type).map((o) => o.value.data);

test("Al Sahra opens after the Drift; before that nothing can be claimed", () => {
  assert.strictEqual(plant("souk_gate", X).result, "closed");
  fails("alsahra_open", null, { world_id: W }, /Bad request/);
  const k = { collection: "worlds", key: W, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), phase: "after_drift" } }]);
  fails("alsahra_open", A, { world_id: W }, /./);
  server("alsahra_open", { world_id: W });
});

test("AC5 / AC6: waves open on schedule and are announced; wild districts are never claimable", () => {
  const s = status();
  assert.deepStrictEqual(s.waves.map((w) => w.open), [true, false, false, false]);
  assert.deepStrictEqual(s.wild, ["deep_dunes", "salt_flats"]);
  assert.ok(!s.points.some((p) => p.district === "deep_dunes"));
  assert.strictEqual(plant("crane_row", X).result, "closed", "wave 2 isn't open yet");
  fails("claim_plant", null, { world_id: W, point: "deep_dunes", crew: X, ref: "w" }, /Bad request/);
  later(3 * DAY + 1000); tick();
  assert.deepStrictEqual(events("claim_wave").map((d) => d.wave), [1, 2]);
  assert.strictEqual(plant("crane_row", X).result, "claimed");
});

test("AC1: one owner per point, decided by the versioned write; a tie in the same second keeps the first", () => {
  fails("claim_plant", A, { world_id: W, point: "souk_gate", crew: X, ref: "q" }, /Servers only/);
  const at = sandbox.__now;
  assert.strictEqual(plant("souk_gate", X, at).result, "claimed");
  assert.strictEqual(plant("souk_gate", Z, at + 200).result, "tie");
  assert.strictEqual(pt("souk_gate").crew, "Sand Hawks");
  assert.strictEqual(plant("spice_court", X).result, "claimed");
  // Z, protected for 10 minutes after the tie, can't lose a point either; nobody can double-own.
  const realWrite = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.key === W + "_claims")) {
      raced = true;
      const cur = plain(nk.storageRead([{ collection: "world_state", key: W + "_claims", userId: SYS }])[0].value);
      cur.points.tower_atrium = { crew: Z, since: sandbox.__now - 5000, status: "claimed", held: 0, needs: 3, missed: 0, lastCount: "x" };
      realWrite([{ collection: "world_state", key: W + "_claims", userId: SYS, value: cur }]);
    }
    return realWrite(objs);
  };
  later(2000);
  const res = plant("tower_atrium", Y).result;
  nk.storageWrite = realWrite;
  assert.strictEqual(res, "protected", "the retry saw Z's claim (and Z's protection window)");
  assert.strictEqual(pt("tower_atrium").crew, "Glass Kings");
});

test("AC4: crew and alliance limits at claim time", () => {
  setConfig({ world_claims: { crew_max: 3, alliance_max: 3 } });
  assert.strictEqual(plant("sky_bridge", X).result, "limit", "X holds 3");
  // An open war where Y fights alongside Z: their claims count together.
  nk.storageWrite([{ collection: "world_state", key: W + "_wars", userId: SYS, value: { open: ["w1"], recent: [], pairs: {}, protection: {} } },
    { collection: "world_state", key: W + "_war_w1", userId: SYS, value: { id: "w1", state: "active", attacker: Z, defender: X, allies: { attacker: [Y], defender: [] } } }]);
  later(11 * 60 * 1000);
  assert.strictEqual(plant("sky_bridge", Y).result, "claimed");
  later(1000);
  assert.strictEqual(plant("north_fort", Z).result, "claimed");
  later(1000);
  assert.strictEqual(plant("well_fort", Y).result, "limit", "the alliance (Z + Y) holds 3: tower_atrium, sky_bridge, north_fort");
  setConfig({});
});

test("AC2 / step 4: held days count per real day; permanent after 3; rebels need one day less; a capture resets", () => {
  // Y (1 member) takes X's spice_court: rebels need 2 days, not 3.
  later(1000);
  assert.strictEqual(plant("spice_court", Y).result, "claimed");
  assert.strictEqual(pt("spice_court").needs, 2);
  later(DAY); tick();
  later(DAY); tick();
  assert.deepStrictEqual([pt("spice_court").status, pt("souk_gate").status], ["permanent", "claimed"]);
  assert.strictEqual(plant("spice_court", X).result, "permanent", "permanent points aren't planted over");
  later(DAY); tick();
  assert.strictEqual(pt("souk_gate").status, "permanent");
  assert.ok(events("claim_permanent").length >= 2);
});

test("AC3: upkeep from the crew bank each day; one missed day weakens, two expire (logged)", () => {
  const k = { collection: "world_state", key: W + "_bank_" + Z, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), clean: 0 } }]);
  later(DAY); tick();
  assert.ok(events("claim_weakened").some((d) => d.point === "tower_atrium"));
  later(DAY); tick();
  assert.strictEqual(pt("tower_atrium").crew, "");
  assert.ok(events("claim_lost").some((d) => d.point === "tower_atrium" && d.reason === "upkeep"));
});

test("Edge case: a disbanded crew's points go free after one city night; AC7 everything is logged", () => {
  assert.strictEqual(pt("spice_court").crew, "Dune Rats");
  call("crew_leave", E, {});
  later(HOUR); tick();
  later(3 * HOUR); tick();
  assert.strictEqual(pt("spice_court").crew, "");
  assert.ok(events("claim_lost").some((d) => d.reason === "disbanded"));
  assert.ok(events("claim_taken").length >= 6);
});

console.log(`world claims: ${passed} tests passed`);
