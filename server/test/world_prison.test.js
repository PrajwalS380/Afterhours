// DR-061 part 2 (Lead, D-1118): life inside, on the server. Jobs and lessons are timed by the server, the work cap is
// DR-062's 30 %, tokens only buy prison goods, yard respect is capped a day, contacts open with respect, a safe-cell
// request reaches the moderators, and walking out tells the crew once.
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
const st = (id) => call("prison_state", id, { world_id: W });
const reportsOf = (cat) => Object.values(store).filter((o) => o.collection === "reports").map((o) => plain(o.value)).filter((x) => x.category === cat);

test("nothing inside without a sentence", () => {
  fails("prison_job_start", B, { world_id: W, kind: "radio" }, /not serving/);
  assert.strictEqual(st(B).in_jail, false);
  crime(B, "heist");
  verdict(B, true);                                   // 20 minutes
  const s = st(B);
  assert.deepStrictEqual([s.in_jail, s.minutes, s.tokens, s.respect, s.work_off_left_min, s.lessons_left_week], [true, 20, 2, 0, 6, 2]);
});

test("AC3: a job counts only between 60 s and 190 s on the server's clock, and cuts at most 30 %", () => {
  fails("prison_job_start", B, { world_id: W, kind: "bombs" }, /Bad request/);
  let j = call("prison_job_start", B, { world_id: W, kind: "radio" }).job_id;
  later(20 * 1000);
  fails("prison_job_finish", B, { world_id: W, job_id: j }, /hasn't checked/);
  later(45 * 1000);
  const before = st(B).remaining_s;
  let r = call("prison_job_finish", B, { world_id: W, job_id: j });
  assert.deepStrictEqual([r.minutes_off, r.tokens, r.respect], [3, 5, 1]);
  assert.strictEqual(r.remaining_s, before - 180);
  fails("prison_job_finish", B, { world_id: W, job_id: j }, /isn't yours/);
  j = call("prison_job_start", B, { world_id: W, kind: "fan" }).job_id;
  later(200 * 1000);
  fails("prison_job_finish", B, { world_id: W, job_id: j }, /Too slow/);
  j = call("prison_job_start", B, { world_id: W, kind: "lock" }).job_id;
  later(70 * 1000);
  assert.strictEqual(call("prison_job_finish", B, { world_id: W, job_id: j }).minutes_off, 3);
  j = call("prison_job_start", B, { world_id: W, kind: "lock" }).job_id;
  later(70 * 1000);
  r = call("prison_job_finish", B, { world_id: W, job_id: j });
  assert.strictEqual(r.minutes_off, 0, "6 of 20 minutes already worked off");
  assert.strictEqual(r.tokens, 11, "the pay still comes");
  assert.strictEqual(ch(B).jail.workOff, 6);
});

test("AC5: lessons take reading time, teach a skill once and stop after two a week", () => {
  let l = call("prison_lesson_start", B, { world_id: W, lesson: "law_basics" }).lesson_id;
  later(10 * 1000);
  fails("prison_lesson_finish", B, { world_id: W, lesson_id: l }, /Read it properly/);
  later(40 * 1000);
  assert.deepStrictEqual(call("prison_lesson_finish", B, { world_id: W, lesson_id: l }), { skill: "law_basics", skills: ["law_basics"], lessons_left_week: 1 });
  l = call("prison_lesson_start", B, { world_id: W, lesson: "law_basics" }).lesson_id;
  later(45 * 1000);
  assert.strictEqual(call("prison_lesson_finish", B, { world_id: W, lesson_id: l }).lessons_left_week, 1, "known already: not counted");
  l = call("prison_lesson_start", B, { world_id: W, lesson: "first_aid" }).lesson_id;
  later(45 * 1000);
  call("prison_lesson_finish", B, { world_id: W, lesson_id: l });
  l = call("prison_lesson_start", B, { world_id: W, lesson: "lock_basics" }).lesson_id;
  later(45 * 1000);
  fails("prison_lesson_finish", B, { world_id: W, lesson_id: l }, /enough for this week/);
  assert.deepStrictEqual(ch(B).skills.map((s) => s.id), ["law_basics", "first_aid"]);
});

test("AC6: tokens buy prison goods; a guard who finds contraband takes it and adds 2 minutes", () => {
  fails("prison_buy", B, { world_id: W, item: "coins" }, /Bad request/);
  const t = st(B).tokens;
  assert.deepStrictEqual(call("prison_buy", B, { world_id: W, item: "shim" }), { tokens: t - 6, carrying: { shim: 1 } });
  call("prison_buy", B, { world_id: W, item: "tea" });
  const left = st(B).remaining_s;
  const r = call("prison_caught", B, { world_id: W });
  assert.deepStrictEqual(r.carrying, { tea: 1 }, "tea isn't contraband");
  assert.strictEqual(r.remaining_s, left + 120);
  assert.strictEqual(coins(B), 0, "no real or bought currency involved");
});

test("AC7: yard wins open contacts; at most three counted wins a day", () => {
  let r;
  for (let i = 0; i < 5; i++) r = call("prison_yard", B, { world_id: W, won: true });
  assert.strictEqual(r.respect, 3 + 30, "3 jobs' respect + 3 wins");
  assert.deepStrictEqual(r.contacts, ["bhola"]);
  r = call("prison_yard", B, { world_id: W, won: false });
  assert.strictEqual(r.respect, 30);
  later(DAY);
  patch(B, { jail: Object.assign(ch(B).jail, { until: sandbox.__now + 30 * MIN }) });
  r = call("prison_yard", B, { world_id: W, won: true });
  assert.deepStrictEqual(r.contacts, ["bhola", "tara"], "a new day counts again");
  for (let i = 0; i < 2; i++) r = call("prison_yard", B, { world_id: W, won: true });
  assert.deepStrictEqual([r.respect, r.contacts], [60, ["bhola", "tara", "ledger"]], "all three by 60");
});

test("AC8: a safe-cell request reaches the moderators and marks the stay protected", () => {
  assert.deepStrictEqual(call("prison_safe_cell", B, { world_id: W, note: "someone keeps cornering me" }), { ok: true });
  const reps = reportsOf("safe_cell");
  assert.strictEqual(reps.length, 1);
  assert.ok(reps[0].note.includes("cornering"));
  assert.strictEqual(st(B).safe_cell, true);
  call("prison_safe_cell", B, { world_id: W });
  call("prison_safe_cell", B, { world_id: W });
  fails("prison_safe_cell", B, { world_id: W }, /already with the guards/);
});

test("AC9: walking out tells the crew once; respect, contacts and skills stay, tokens go", () => {
  const crew = call("crew_create", B, { name: "Dock Owls", join: "open" }).crew.crew_id;
  call("crew_join", C, { crew_id: crew });
  fails("prison_leave", B, { world_id: W }, /isn't served/);
  later(2 * HOUR);
  assert.deepStrictEqual(call("prison_leave", B, { world_id: W }), { ok: true, first: true, contacts: ["bhola", "tara", "ledger"] });
  assert.strictEqual(call("prison_leave", B, { world_id: W }).first, false, "once");
  const notes = call("notifications_list", C).items.filter((x) => x.type === "crew_released");
  assert.strictEqual(notes.length, 1);
  assert.strictEqual(notes[0].from.user_id, B);
  const s = st(B);
  assert.deepStrictEqual([s.in_jail, s.tokens, s.respect, s.contacts, s.skills], [false, 0, 60, ["bhola", "tara", "ledger"], ["law_basics", "first_aid"]]);
  // A new sentence starts a new stay: fresh tokens and nothing carried, the same respect.
  verdict(B, true);
  const n = st(B);
  assert.deepStrictEqual([n.in_jail, n.tokens, n.carrying, n.respect], [true, 2, {}, 60]);
});

console.log("PRISON TESTS done (" + passed + ")");
