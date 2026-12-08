// SYS-W1: World service (₹0 code, D-203). Reports → events → state, 50 conflicting reports lose nothing (AC2), no
// secrets in world_get (AC3), crash between logging and applying replays cleanly (AC4), tick, late reports, freeze and
// rollback (AC7).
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
const NIGHT = 2 * 60 * 60 * 1000;
const worldReport = (world, players) => server("match_result", { match_id: "wm" + (++mid), mode: "last_call", teams: 6, duration_s: 960,
  players: players || [P(A, 0), P(B, 1)], world });
const state = (part) => plain((nk.storageRead([{ collection: "world_state", key: "kalapur_" + part, userId: SYS }])[0] || { value: {} }).value);
const get = (uid) => call("world_get", uid || A, { world_id: "kalapur" });

test("admins create a World; players read a snapshot", () => {
  fails("world_create", A, { world_id: "kalapur", name: "Kalapur" }, /Not allowed/);
  assert.deepStrictEqual(call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" }), { ok: true });
  fails("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" }, /already exists/);
  const w = get();
  assert.deepStrictEqual([w.world.name, w.world.phase, w.districts, w.my_crew], ["Kalapur", "open", [], null]);
  fails("world_get", A, { world_id: "nowhere" }, /No such World/);
});

test("a match report's world block becomes events, then state", () => {
  const crew = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
  worldReport({ world_id: "kalapur", turf: [{ district: "docks", crew: crew, delta: 20 }], clues: [{ clue_id: "ledger_page", crew: crew }],
    heat: [{ crew: crew, delta: 15 }] });
  const w = get();
  assert.deepStrictEqual(w.districts, [{ district: "docks", owner: crew, control: 20 }]);
  assert.deepStrictEqual(w.clues_held, { [crew]: 1 });
  assert.deepStrictEqual(w.my_crew, { crew_id: crew, heat: 15, bank: 0 });
  assert.strictEqual(state("districts").lastSeq, 3);
});

test("AC2: 50 match reports writing at the same moment lose no update; a retried report counts once", () => {
  const real = nk.storageWrite;
  let armed = false;
  nk.storageWrite = (objs) => {
    if (armed && objs.some((o) => o.collection === "worlds")) {
      armed = false;                                // another report lands between this one's read and write
      worldReport({ world_id: "kalapur", turf: [{ district: "market", crew: "crew_rival", delta: 1 }] });
    }
    return real(objs);
  };
  for (let k = 0; k < 25; k++) {
    armed = true;
    worldReport({ world_id: "kalapur", turf: [{ district: "market", crew: "crew_rival", delta: 1 }] });
  }
  nk.storageWrite = real;
  assert.strictEqual(get().districts.find((d) => d.district === "market").control, 50, "50 reports × +1, none lost");
  // The game server retries the same report: it counts once.
  server("match_result", { match_id: "wm" + mid, mode: "last_call", teams: 6, duration_s: 960, players: [P(A, 0), P(B, 1)],
    world: { world_id: "kalapur", turf: [{ district: "market", crew: "crew_rival", delta: 1 }] } });
  assert.strictEqual(get().districts.find((d) => d.district === "market").control, 50, "a retried report counts once");
});

test("AC3: world_get never returns truths, hidden data or other crews' private numbers", () => {
  const w = get(C);
  const keys = [];
  const walk = (x) => { if (x && typeof x === "object") for (const [k, v] of Object.entries(x)) { keys.push(k); walk(v); } };
  walk(w);
  for (const bad of ["truth", "rules", "undo", "players", "by", "seed", "faction", "board", "settings"]) {
    assert.ok(!keys.includes(bad), "leaks " + bad);
  }
  assert.strictEqual(w.my_crew, null, "C has no crew: no crew's Heat or bank");
  assert.ok(!JSON.stringify(w).includes("ledger_page"), "which clue a crew holds is not shown, only how many");
});

test("AC4: a crash after the events are logged but before they're applied is replayed cleanly", () => {
  const real = nk.storageWrite;
  let crashes = 4;                               // more than the 4 retries: the request dies mid-apply
  nk.storageWrite = (objs) => {
    if (crashes > 0 && objs.some((o) => o.collection === "world_state")) { crashes--; throw new Error("killed"); }
    return real(objs);
  };
  worldReport({ world_id: "kalapur", turf: [{ district: "harbour", crew: "crew_rival", delta: 30 }] });
  nk.storageWrite = real;
  assert.ok(logs.some((l) => l.includes("world part failed")), "the apply step died");
  assert.strictEqual((state("districts").districts || {}).harbour, undefined, "state not changed yet, but the events are logged");
  const w = get();                                  // the next read replays the logged events
  assert.deepStrictEqual(w.districts.find((d) => d.district === "harbour"), { district: "harbour", owner: "crew_rival", control: 30 });
  get();
  assert.strictEqual(get().districts.find((d) => d.district === "harbour").control, 30, "replaying twice changes nothing");
});

test("hourly tick: Heat decays; unheld districts drift to neutral; servers only", () => {
  fails("world_tick", A, { world_id: "kalapur" }, /Servers only/);
  const crew = get(A).my_crew.crew_id;
  worldReport({ world_id: "kalapur", turf: [{ district: "fort", crew: crew, delta: 4 }, { district: "fort", crew: "crew_rival", delta: 4 }] });
  assert.deepStrictEqual(get().districts.find((d) => d.district === "fort"), { district: "fort", owner: "", control: 0 });
  server("world_tick", { world_id: "kalapur" });
  assert.strictEqual(get().my_crew.heat, 10, "15 − 5");
  assert.ok(logs.some((l) => /^world tick ms=\d+$/.test(l)));
});

test("a late report counts for the night it belongs to", () => {
  const w0 = plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
  const at = sandbox.nightAt(w0, sandbox.__now).start - 1000;        // inside the previous night
  worldReport({ world_id: "kalapur", at, turf: [{ district: "temple", crew: "crew_rival", delta: 5 }] });
  const seq = nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value.seq;
  const e = nk.storageRead([{ collection: "world_events", key: "kalapur_" + String(seq).padStart(10, "0"), userId: SYS }])[0].value;
  const w = plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
  assert.strictEqual(e.night, sandbox.nightAt(w, at).night, "the night clock's number for that time");
  assert.strictEqual(e.night, sandbox.nightAt(w, sandbox.__now).night - 1, "the previous night, not the current one");
});

test("AC7: freeze holds changes in the log; unfreezing applies them; logged", () => {
  call("world_freeze", ADMIN, { world_id: "kalapur", on: true });
  worldReport({ world_id: "kalapur", turf: [{ district: "temple", crew: "crew_rival", delta: 5 }] });
  assert.strictEqual(get().districts.find((d) => d.district === "temple").control, 5, "not applied while frozen");
  assert.strictEqual(get().world.frozen, true);
  const r = call("world_freeze", ADMIN, { world_id: "kalapur", on: false });
  assert.ok(r.applied >= 1);
  assert.strictEqual(get().districts.find((d) => d.district === "temple").control, 10);
});

test("AC7: roll back the last events, or every event of one cheater (later honest changes stay)", () => {
  call("world_rollback", ADMIN, { world_id: "kalapur", last: 1, reason: "bug" });
  assert.strictEqual(get().districts.find((d) => d.district === "temple").control, 5);
  // A cheater (E) inflates the canal; then an honest match (A, B) adds to it.
  worldReport({ world_id: "kalapur", turf: [{ district: "canal", crew: "crew_cheat", delta: 40 }] }, [P(E, 0), P(F, 1)]);
  worldReport({ world_id: "kalapur", turf: [{ district: "canal", crew: "crew_honest", delta: 10 }] }, [P(A, 0), P(B, 1)]);
  assert.deepStrictEqual(get().districts.find((d) => d.district === "canal"), { district: "canal", owner: "crew_cheat", control: 30 });
  const r = call("world_rollback", ADMIN, { world_id: "kalapur", user_id: E, reason: "aimbot confirmed" });
  assert.strictEqual(r.rolled_back, 1);
  assert.deepStrictEqual(get().districts.find((d) => d.district === "canal"), { district: "canal", owner: "crew_honest", control: 10 },
    "the cheater's 40 is gone; the honest 10 recomputed");
  assert.ok(JSON.stringify(Object.values(store).filter((o) => o.collection === "mod_audit")).includes("aimbot confirmed"));
  fails("world_rollback", A, { world_id: "kalapur", last: 1 }, /Not allowed/);
});

test("speed: 200 match reports with world blocks stay fast (AC6 method, in memory)", () => {
  const t0 = Date.now();
  for (let i = 0; i < 200; i++) worldReport({ world_id: "kalapur", turf: [{ district: "d" + (i % 12), crew: "crew_" + (i % 6), delta: 3 }], heat: [{ crew: "crew_" + (i % 6), delta: 1 }] });
  const per = (Date.now() - t0) / 200;
  assert.ok(per < 50, per + " ms per report");
});

console.log(`world service: ${passed} tests passed`);
