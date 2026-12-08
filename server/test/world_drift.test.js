// SYS-C1: the crash-safe Drift. Kill test at every write of a full run (AC1); reconnect state in one fast read (AC2);
// a logged dry run gates the live Drift (AC3); recap and "I was there" for players who missed it (AC4); pause.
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
[A, B, C].forEach((id, i) => call("username_set", id, { name: "drifter" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const T0 = Date.UTC(2026, 11, 12, 14, 30, 0);              // the Drift night (DR-023 date)
const makeWorld = (id) => {
  call("world_create", ADMIN, { world_id: id, name: id });
  const k = { collection: "mystery_seasons", key: id, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), state: "solved", drift: { at: T0, status: "scheduled" } } }]);
};
const state = (w, who) => call("drift_state", who || A, { world_id: w });
const tickTo = (w, t) => { sandbox.__now = t; return server("drift_tick", { world_id: w }); };
const steps = plain(vm.runInContext("DRIFT_SCRIPT", sandbox));
const END = T0 + steps[steps.length - 1].at * 1000;
const finalState = (w) => {
  const d = plain(nk.storageRead([{ collection: "world_state", key: w + "_drift", userId: SYS }])[0].value);
  const ev = Object.values(store).filter((o) => o.collection === "world_events" && o.value.worldId === w && o.value.type === "drift_step").map((o) => o.value.data.step).sort((a, b) => a - b);
  return JSON.stringify({ status: d.status, step: d.step, collapsed: d.collapsed, phase: d.phase, lastCallAt: d.lastCallAt, events: ev,
    world: plain(sandbox.wldRecord(nk, w)).phase, season: plain(nk.storageRead([{ collection: "mystery_seasons", key: w, userId: SYS }])[0].value).state });
};

test("AC3: no live Drift without a passing dry run of this script; the dry run is logged", () => {
  makeWorld("kalapur");
  tickTo("kalapur", T0 + 1000);
  assert.deepStrictEqual([state("kalapur").status, state("kalapur").reason], ["waiting", "dry_run_needed"]);
  fails("drift_dry_run", A, {}, /./);
  const r = call("drift_dry_run", ADMIN, {});
  assert.deepStrictEqual([r.ok, r.problems], [true, []]);
  assert.ok(Object.values(store).some((o) => o.value && o.value.action === "drift_dry_run" && o.value.details.ok === true));
  tickTo("kalapur", T0 + 2000);
  assert.strictEqual(state("kalapur").status, "running");
});

test("AC2: a player reconnecting mid-Drift gets the current step and state in one fast read", () => {
  tickTo("kalapur", T0 + 1210 * 1000);                 // between collapse_docks (1200) and collapse_old_port (1230)
  const t0 = Date.now();
  const s = state("kalapur", B);
  assert.ok(Date.now() - t0 < 5000);
  assert.deepStrictEqual([s.step_id, s.kind, s.collapsed, s.phase], ["collapse_docks", "collapse", ["docks"], "collapse"]);
  assert.strictEqual(s.last_call_at, T0 + 180 * 1000, "every district's match server starts the final LAST CALL at the same time");
  assert.strictEqual(s.next_at, T0 + 1230 * 1000);
  fails("drift_tick", A, { world_id: "kalapur" }, /Servers only/);
});

test("AC4 / DR-022: presence during the cataclysm → 'I was there'; the rest get the recap and the arrival scene", () => {
  server("drift_presence", { world_id: "kalapur", user_id: A, x: 120, y: -40 });
  fails("drift_presence", A, { world_id: "kalapur", user_id: A, x: 1, y: 1 }, /Servers only/);
  tickTo("kalapur", END + 1000);
  const s = state("kalapur");
  assert.deepStrictEqual([s.status, s.phase], ["done", "after"]);
  assert.strictEqual(plain(sandbox.wldRecord(nk, "kalapur")).phase, "after_drift", "the World switches to its after-the-Drift state");
  const a = call("drift_recap", A, { world_id: "kalapur" });
  assert.deepStrictEqual([a.i_was_there, a.where.x, a.arrival_scene], [true, 120, false]);
  const b = call("drift_recap", B, { world_id: "kalapur" });
  assert.deepStrictEqual([b.i_was_there, b.arrival_scene, b.steps.length], [false, true, steps.length]);
  assert.strictEqual(call("drift_recap", B, { world_id: "kalapur" }).arrival_scene, false, "the arrival scene plays once");
  // Every step is in the World log once, in order (intent before apply).
  const ev = Object.values(store).filter((o) => o.collection === "world_events" && o.value.type === "drift_step" && o.value.worldId === "kalapur").map((o) => o.value.data.step);
  assert.deepStrictEqual(ev.sort((x, y) => x - y), steps.map((_, i) => i));
});

test("AC1: kill test — the orchestrator dies at every write of a full run, restarts, and ends in the same state", () => {
  makeWorld("clean");
  const realWrite = nk.storageWrite;
  let writes = 0;
  nk.storageWrite = (objs) => { writes++; return realWrite(objs); };
  sandbox.__now = T0;
  for (let t = T0; t <= END + 60000; t += 30000) tickTo("clean", t);
  nk.storageWrite = realWrite;
  const clean = finalState("clean").replace(/clean/g, "W");
  assert.ok(writes > 20, "a real run: " + writes + " writes");
  let killed = 0;
  for (let k = 1; k <= writes; k++) {
    const w = "kill" + k;
    makeWorld(w);
    let count = 0;
    let dead = false;
    // From the k-th write on, the process is dead: every write fails until it restarts (the next tick).
    nk.storageWrite = (objs) => { if (dead || ++count === k) { dead = true; throw new Error("killed"); } return realWrite(objs); };
    for (let t = T0; t <= END + 60000; t += 30000) {
      sandbox.__now = t;
      try { sandbox.driftAdvance(nk, w, t); } catch (e) { killed++; }    // the orchestrator dies…
      dead = false;                                                      // … and comes back
    }
    nk.storageWrite = realWrite;
    sandbox.driftAdvance(nk, w, END + 120000);       // … and restarts
    assert.strictEqual(finalState(w).replace(new RegExp(w, "g"), "W"), clean, "killed at write " + k);
  }
  assert.ok(killed >= writes * 0.9, "the kill really happened in (almost) every run: " + killed);
});

test("Edge case: admins can pause; the rest of the script moves later", () => {
  makeWorld("paused");
  tickTo("paused", T0 + 61 * 1000);
  assert.strictEqual(state("paused").step_id, "tremor_1");
  call("drift_pause", ADMIN, { world_id: "paused", on: true, reason: "real-world emergency" });
  tickTo("paused", T0 + 600 * 1000);
  assert.deepStrictEqual([state("paused").status, state("paused").step_id], ["paused", "tremor_1"]);
  call("drift_pause", ADMIN, { world_id: "paused", on: false, reason: "resume" });
  tickTo("paused", T0 + 600 * 1000 + 58 * 1000);
  assert.strictEqual(state("paused").step_id, "tremor_1", "tremor_2 (120 s) moved later by the pause (539 s): due at 659 s");
  tickTo("paused", T0 + 600 * 1000 + 59 * 1000);
  assert.strictEqual(state("paused").step_id, "tremor_2");
});

console.log(`world drift: ${passed} tests passed`);
