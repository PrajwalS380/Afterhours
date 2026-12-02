// DR-060: courtroom trials. Timed, resumable state machine (AC1); jury from the opt-in pool without connections,
// crews, recent matches or blocks, anonymous (AC2); NPC judge fallback (AC3); juror fairness (AC4); one appeal with
// new evidence (AC5); text safety and no real-world accusations (AC6); jurors leaving; a judge ending a trial.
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
const MIN = 60 * 1000;
const DAY = 24 * HOUR;
const pool = [];
for (let i = 0; i < 10; i++) pool.push(u(400 + i));
[A, B, C, D, E, F, ...pool].forEach((id, i) => call("username_set", id, { name: "court" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, ...pool].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const setLife = (id, life) => { const v = plain(nk.storageRead([ck(id)])[0].value); v.lives = { active: life }; nk.storageWrite([{ ...ck(id), value: v }]); };
setLife(A, "police");
// Trust Level 2 for the pool: a week old, 10 matches, 3 vouchers.
const trusted = (id) => {
  const p = plain(nk.storageRead([{ collection: "social", key: "profile", userId: id }])[0].value);
  nk.storageWrite([{ collection: "social", key: "profile", userId: id, value: { ...p, joinedAt: sandbox.__now - 30 * DAY } },
    { collection: "social", key: "progress", userId: id, value: { matches: 12 } },
    { collection: "social", key: "vouches", userId: id, value: { by: { fun: [u(901), u(902), u(903)] } } }]);
};
pool.forEach(trusted);
pool.forEach((id) => { call("presence_update", id, { status: "online" }); call("jury_optin", id, { world_id: W, on: true }); });
let r = 0;
const caseFor = (suspect, n) => {
  let id;
  for (let i = 0; i < (n || 3); i++) id = server("evidence_collect", { world_id: W, detective: A, suspect, crime_ref: "c" + suspect.slice(-3), crime_at: sandbox.__now - 1000, type: "camera", quality: 100, ref: "e" + (++r) }).case_id;
  return id;
};
const state = (who, id) => call("trial_state", who, { world_id: W, trial_id: id });
const act = (who, id, body) => call("trial_action", who, Object.assign({ world_id: W, trial_id: id }, body));
const toPhase = (id, phase, who) => { while (state(who || A, id).phase !== phase) later(30 * 1000); };
let CASE, T;

test("AC2: jury selection excludes connections, crew, recent matches and blocks; only opted-in, trusted, online players", () => {
  CASE = caseFor(B);                                   // 3 × camera 100 = 90
  call("case_submit", A, { world_id: W, case_id: CASE });
  // pool[0]: B's connection; pool[1]: in B's crew; pool[2]: blocked B; pool[3]: opted out; pool[4]: offline.
  for (const [x, y] of [[pool[0], B], [B, pool[0]]]) nk.storageWrite([{ collection: "social", key: "connections", userId: x, value: { ids: [y] } }]);
  const crew = call("crew_create", B, { name: "Suspects", join: "open" }).crew.crew_id;
  call("crew_join", pool[1], { crew_id: crew });
  call("block_player", pool[2], { target: B });
  call("jury_optin", pool[3], { world_id: W, on: false });
  call("presence_update", pool[4], { status: "invisible" });
  fails("trial_create", C, { world_id: W, case_id: CASE }, /isn't yours/);
  T = call("trial_create", A, { world_id: W, case_id: CASE }).trial_id;
  const t = plain(sandbox.trialRead(nk, W, T));
  assert.strictEqual(t.jurors.length, 5);
  assert.ok(t.jurors.every((j) => pool.slice(5).includes(j)), "only the five eligible players");
  // Anonymity: nobody sees juror ids.
  for (const who of [A, B, E, t.jurors[0]]) {
    const s = state(who, T);
    assert.strictEqual(s.jurors, 5);
    assert.ok(!JSON.stringify(s).includes(t.jurors[1]));
  }
  assert.strictEqual(state(t.jurors[2], T).my_role, "juror 3");
});

test("AC3 / AC1: no judge online → the NPC judge; phases run on timers and resume after a restart", () => {
  const s = state(A, T);
  assert.deepStrictEqual([s.roles.judge, s.roles.prosecutor, s.roles.defence, s.phase], ["NPC judge", "court0", "court1", "opening"]);
  later(2 * MIN + 1000);
  assert.strictEqual(state(A, T).phase, "evidence");
  later(5 * MIN);
  assert.strictEqual(state(A, T).phase, "questions", "the state comes from the start time, nothing in memory");
});

test("AC6: talk goes through text safety; real-world accusations are refused; jurors speak only in questions", () => {
  const t = plain(sandbox.trialRead(nk, W, T));
  fails("trial_action", B, { world_id: W, trial_id: T, action: "say", text: "I'll file a police complaint against you irl" }, /use Report/);
  fails("trial_action", B, { world_id: W, trial_id: T, action: "say", text: "call me on 9876543210, i know where you live" }, /can't be said/);
  act(B, T, { action: "say", text: "I was at the tea stall all night." });
  act(t.jurors[0], T, { action: "say", text: "Which camera saw him?" });
  fails("trial_action", E, { world_id: W, trial_id: T, action: "say", text: "hi" }, /not part of this trial/);
  fails("trial_action", A, { world_id: W, trial_id: T, action: "mute", target: "defence" }, /Only a judge/);
  const chat = state(A, T).chat;
  assert.deepStrictEqual(chat.map((m) => m.role), ["defence", "juror 1"], "the suspect defends themselves unless they have a lawyer");
  later(3 * MIN);
  fails("trial_action", t.jurors[0], { world_id: W, trial_id: T, action: "say", text: "one more" }, /can't speak/);
});

test("Evidence can be presented only in the evidence phase", () => {
  // We are in closing now (the appeal test below presents evidence in its evidence phase).
  fails("trial_action", A, { world_id: W, trial_id: T, action: "present", item: "e1" }, /can't do that now/);
});

test("AC4 / verdict: jurors vote in the vote phase; majority decides; fairness moves with the evidence", () => {
  const t = plain(sandbox.trialRead(nk, W, T));
  fails("trial_vote", t.jurors[0], { world_id: W, trial_id: T, guilty: true }, /can't do that now/);
  later(2 * MIN);
  assert.strictEqual(state(A, T).phase, "vote");
  fails("trial_vote", E, { world_id: W, trial_id: T, guilty: true }, /not on this jury/);
  t.jurors.forEach((j, i) => call("trial_vote", j, { world_id: W, trial_id: T, guilty: i < 3 }));
  later(MIN + 1000);
  const s = state(E, T);
  assert.deepStrictEqual(s.verdict, { guilty: true, by: "jury" });
  // Score 90 (very strong): the two "not guilty" votes cost fairness; the others gain.
  const fair = t.jurors.map((j) => plain(sandbox.socRead(nk, j, "juror")).fairness);
  assert.deepStrictEqual(fair, [82, 82, 82, 70, 70]);
  assert.strictEqual(plain(sandbox.caseRead(nk, W, CASE)).status, "tried");
});

test("AC5: one appeal, within 3 days, only with new evidence", () => {
  fails("trial_appeal", A, { world_id: W, trial_id: T }, /Bad request/);
  fails("trial_appeal", B, { world_id: W, trial_id: T }, /needs new evidence/);
  later(HOUR);
  server("evidence_collect", { world_id: W, detective: A, suspect: B, crime_ref: "new", crime_at: sandbox.__now - 1000, type: "witness", quality: 70, ref: "new1" });
  const a = call("trial_appeal", B, { world_id: W, trial_id: T });
  assert.ok(a.trial_id && a.trial_id !== T);
  assert.strictEqual(state(B, a.trial_id).appeal, true);
  fails("trial_appeal", B, { world_id: W, trial_id: T }, /already been appealed/);
  // The defence sees evidence only once presented.
  later(2 * MIN + 1000);
  act(A, a.trial_id, { action: "present", item: "e1" });
  assert.deepStrictEqual(state(B, a.trial_id).evidence.map((x) => x.id), ["e1"]);
  assert.deepStrictEqual(call("police_case_get", B, { world_id: W, case_id: CASE }).items.map((x) => x.id), ["e1"]);
  // Nobody votes on the appeal: the NPC rule decides (score ≥ 70 → guilty).
  later(15 * MIN);
  server("world_tick", { world_id: W });
  assert.deepStrictEqual(plain(sandbox.trialRead(nk, W, a.trial_id)).verdict.by, "npc");
});

test("Edge cases: a juror who leaves is replaced; a judge player can mute and end a harassing trial", () => {
  const case2 = caseFor(C);
  call("case_submit", A, { world_id: W, case_id: case2 });
  call("judge_appoint", ADMIN, { world_id: W, user_id: D });
  call("presence_update", D, { status: "online" });
  pool.slice(0, 5).forEach((id) => call("jury_optin", id, { world_id: W, on: true }));
  pool.forEach((id) => call("presence_update", id, { status: "online" }));   // presence goes stale after a while
  const t2 = call("trial_create", A, { world_id: W, case_id: case2 }).trial_id;
  const before = plain(sandbox.trialRead(nk, W, t2));
  assert.strictEqual(state(C, t2).roles.judge, "court3");
  act(before.jurors[0], t2, { action: "leave" });
  const after = plain(sandbox.trialRead(nk, W, t2));
  assert.ok(!after.jurors.includes(before.jurors[0]) && after.jurors.length === before.jurors.length, "replaced from the pool");
  act(D, t2, { action: "mute", target: "prosecutor" });
  fails("trial_action", A, { world_id: W, trial_id: t2, action: "say", text: "objection" }, /can't speak/);
  act(D, t2, { action: "end" });
  assert.strictEqual(state(C, t2).status, "ended_by_judge");
  assert.ok(Object.values(store).some((o) => o.value && o.value.source === "trial" && o.value.trial_id === t2), "moderators review it");
});

console.log(`world court: ${passed} tests passed`);
