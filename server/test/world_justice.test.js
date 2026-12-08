// DR-062: sentences, fines, bail and redemption. Data-driven math capped at 60 minutes (AC1); release times that run
// offline (AC2); fines and bail as World-money sinks with ledger rows (AC3); automatic bail refunds (AC4); redemption
// reset by new crimes (AC5); escapes within the cap (AC6); prison work at most 30 % off.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "jail" + i }));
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

test("AC1: minutes = 5 × severity × repeat, capped at 60; the fine follows the same data", () => {
  crime(B, "heist");                                   // severity 4
  verdict(B, true);
  let s = sentence(B);
  assert.deepStrictEqual([s.in_jail, s.minutes, s.fine_to_skip], [true, 20, 3000], "20 min; fine 2,000 → 3,000 to skip");
  patch(B, { jail: null });
  verdict(B, true);                                    // a second conviction: ×1.5
  assert.deepStrictEqual([sentence(B).minutes, sentence(B).fine_to_skip], [30, 4500]);
  patch(B, { jail: null, convictions: 9 });
  verdict(B, true);
  assert.strictEqual(sentence(B).minutes, 60, "never above 60");
  setConfig({ world_justice: { minutes_per_severity: 30, cap_minutes: 999 } });
  patch(B, { jail: null, convictions: 0 });
  verdict(B, true);
  assert.strictEqual(sentence(B).minutes, 60, "the cap can't be raised above 60");
  setConfig({});
  patch(C, {});
  verdict(C, true);
  assert.strictEqual(sentence(C).minutes, 10, "no recent crime: severity 2");
});

test("AC2: time runs while offline; release happens on the next read; no bounties while inside", () => {
  assert.ok(ch(C).safe_until > sandbox.__now, "safe status (DR-017)");
  later(9 * MIN);
  assert.ok(sentence(C).in_jail);
  later(MIN + 1000);
  assert.deepStrictEqual(sentence(C), { in_jail: false }, "released with no action from the player");
  assert.strictEqual(ch(C).jail, null);
});

test("AC3: paying the fine skips the time; World money with a ledger row; can't pay → serve the time", () => {
  patch(B, { jail: null, convictions: 0, money: 1000 });
  verdict(B, true);
  fails("fine_pay", B, { world_id: W }, /Not enough money/);
  assert.ok(sentence(B).in_jail);
  patch(B, { money: 10000 });
  const due = sentence(B).fine_to_skip;
  assert.deepStrictEqual(call("fine_pay", B, { world_id: W }), { ok: true, paid: due });
  assert.deepStrictEqual(sentence(B), { in_jail: false });
  assert.strictEqual(ch(B).money, 10000 - due);
  assert.ok(wledger(B).some((e) => e.reason === "fine" && e.change === -due));
  fails("fine_pay", B, { world_id: W }, /not serving/);
});

test("Prison work takes time off, at most 30%", () => {
  patch(D, { money: 0 });
  verdict(D, true);                                    // 10 min
  fails("jail_work_report", D, { world_id: W, user_id: D, minutes: 5, ref: "w1" }, /Servers only/);
  assert.strictEqual(server("jail_work_report", { world_id: W, user_id: D, minutes: 2, ref: "w1" }).minutes_off, 2);
  assert.strictEqual(server("jail_work_report", { world_id: W, user_id: D, minutes: 2, ref: "w1" }).minutes_off, 0, "same ref");
  assert.strictEqual(server("jail_work_report", { world_id: W, user_id: D, minutes: 5, ref: "w2" }).minutes_off, 1, "3 of 10 at most");
  assert.strictEqual(sentence(D).work_off_left_min, 0);
});

test("AC6: a failed escape adds 10 minutes within the 60-minute cap; a successful one frees you and is a crime", () => {
  const until = sentence(D).until;
  assert.strictEqual(server("escape_report", { world_id: W, user_id: D, success: false, ref: "x1" }).result, "caught");
  assert.strictEqual(sentence(D).until, until + 10 * MIN);
  for (let i = 0; i < 8; i++) server("escape_report", { world_id: W, user_id: D, success: false, ref: "x" + (i + 2) });
  assert.strictEqual(sentence(D).until, ch(D).jail.from + 60 * MIN, "never past 60 minutes in total");
  assert.strictEqual(server("escape_report", { world_id: W, user_id: D, success: true, ref: "x20" }).result, "escaped");
  assert.deepStrictEqual(sentence(D), { in_jail: false });
  assert.ok(ch(D).heat_p.recent.some((x) => x.reason === "escape"));
});

test("AC4: bail is 2× the fine, held; refunded on acquittal or if present at trial; kept if convicted and absent", () => {
  // A's police case on B.
  const caseId = server("evidence_collect", { world_id: W, detective: A, suspect: B, crime_ref: "b1", crime_at: sandbox.__now - 1000, type: "camera", quality: 100, ref: "ev1" }).case_id;
  fails("bail_post", B, { world_id: W, case_id: caseId }, /Bail isn't available/, "not submitted yet");
  server("evidence_collect", { world_id: W, detective: A, suspect: B, crime_ref: "b1", crime_at: sandbox.__now - 1000, type: "camera", quality: 100, ref: "ev2" });
  server("evidence_collect", { world_id: W, detective: A, suspect: B, crime_ref: "b1", crime_at: sandbox.__now - 1000, type: "camera", quality: 100, ref: "ev3" });
  call("case_submit", A, { world_id: W, case_id: caseId });
  patch(B, { money: 20000, jail: null });
  const paid = call("bail_post", B, { world_id: W, case_id: caseId }).paid;
  assert.strictEqual(paid, 2 * 2000 * (1 + 0.5 * ch(B).convictions), "2× the fine (heist severity, repeat factor)");
  assert.strictEqual(ch(B).money, 20000 - paid);
  assert.ok(wledger(B).some((e) => e.reason === "bail" && e.change === -paid));
  fails("bail_post", B, { world_id: W, case_id: caseId }, /Bail isn't available/, "once");
  verdict(B, false, { caseId });
  assert.strictEqual(ch(B).money, 20000, "acquitted: refunded");
  // Convicted but present at trial: refunded too.
  patch(B, { bail: { case: caseId, amount: 500, at: 1 } });
  verdict(B, true, { caseId, present: [B] });
  assert.strictEqual(ch(B).money, 20500);
  // Convicted and absent: forfeited, with a ledger line.
  patch(B, { jail: null, bail: { case: caseId, amount: 700, at: 1 } });
  verdict(B, true, { caseId });
  assert.strictEqual(ch(B).money, 20500);
  assert.ok(wledger(B).some((e) => /bail forfeited \(700\)/.test(e.reason)));
});

test("AC5: 5 clean nights and 3 community jobs after release → reformed (Heat counts half) and the academy; a new crime resets", () => {
  patch(C, { jail: null, redemption: null });
  verdict(C, true);
  later(61 * MIN);
  sentence(C);                                         // released: redemption starts
  for (let i = 0; i < 3; i++) server("community_job_report", { world_id: W, user_id: C, ref: "cj" + i });
  let s = call("redemption_status", C, { world_id: W });
  assert.deepStrictEqual([s.community_jobs, s.reformed], [3, false], "jobs done, nights not yet");
  // A new crime resets the progress.
  crime(C, "robbery");
  s = call("redemption_status", C, { world_id: W });
  assert.deepStrictEqual([s.community_jobs, s.clean_nights], [0, 0]);
  for (let i = 0; i < 3; i++) server("community_job_report", { world_id: W, user_id: C, ref: "cj2" + i });
  const w = sandbox.wldRecord(nk, W);
  const n0 = plain(sandbox.nightAt(w, sandbox.__now)).night;
  while (plain(sandbox.nightAt(w, sandbox.__now)).night < n0 + 5) later(30 * MIN);
  s = call("redemption_status", C, { world_id: W });
  assert.deepStrictEqual([s.clean_nights >= 5, s.reformed, s.academy], [true, true, true]);
  const full = crime(B, "robbery").points;
  assert.strictEqual(crime(C, "robbery").points, Math.round(full / 2), "a reformed character's Heat counts half");
});

test("Through a real trial: the verdict sentences the suspect (DR-060 → DR-062)", () => {
  patch(D, { jail: null });
  const caseId = server("evidence_collect", { world_id: W, detective: A, suspect: D, crime_ref: "t1", crime_at: sandbox.__now - 1000, type: "camera", quality: 100, ref: "t1" }).case_id;
  server("evidence_collect", { world_id: W, detective: A, suspect: D, crime_ref: "t1", crime_at: sandbox.__now - 1000, type: "camera", quality: 100, ref: "t2" });
  server("evidence_collect", { world_id: W, detective: A, suspect: D, crime_ref: "t1", crime_at: sandbox.__now - 1000, type: "print", quality: 100, ref: "t3" });
  call("case_submit", A, { world_id: W, case_id: caseId });
  const t = call("trial_create", A, { world_id: W, case_id: caseId }).trial_id;
  later(14 * MIN);
  server("world_tick", { world_id: W });                // no jury: the NPC rule (score 85 ≥ 70) → guilty
  assert.ok(sentence(D).in_jail);
  assert.strictEqual(plain(sandbox.trialRead(nk, W, t)).verdict.by, "npc");
});

console.log(`world justice: ${passed} tests passed`);
