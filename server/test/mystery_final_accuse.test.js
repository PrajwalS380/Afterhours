// DR-023: the final accusation. Truth server-only (AC1), structured exact compare (AC2), weekly limit and cooldown
// (AC3), night-clock time-locks (AC4), escalating hints (AC5), the Drift date and admin control (AC6), World log
// (AC7), different truths per World (AC8), and two correct answers at once.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
const rats = call("crew_create", C, { name: "Pier Rats", join: "open" }).crew.crew_id;
const cats = call("crew_create", D, { name: "Alley Cats", join: "open" }).crew.crew_id;
const seasonOf = (w) => plain(nk.storageRead([{ collection: "mystery_seasons", key: w, userId: SYS }])[0].value);
const S0 = seasonOf(W);
const T = sandbox.mysSeasonTemplateById("tidewater");
const truth = S0.season.truth;
const wrongFinal = (k) => { const a = { ...truth }; const s = T.slots[k % T.slots.length]; a[s.id] = s.candidates.find((c) => c.id !== truth[s.id]).id; return a; };
const progress = (id) => call("mystery_progress", id, { world_id: W });
const accuse = (id, answer) => call("mystery_final_accuse", id, { world_id: W, answer });
const vault = (id) => server("mystery_vault_open", { world_id: W, user_id: id, ref: "v" + sandbox.__now });
const truthNames = () => T.slots.map((s) => s.candidates.find((c) => c.id === truth[s.id]).name.en);
const finals = S0.season.clues.filter((c) => c.tier === "final").sort((a, b) => a.unlock.day - b.unlock.day);
const firstFinalAt = sandbox.mysTimeLockAt(sandbox.wldRecord(nk, W), S0.opened + finals[0].unlock.day * DAY, "03:17");

test("AC4: the vault opens only once a final clue has unlocked on the night clock", () => {
  sandbox.__now = firstFinalAt - 60000;
  assert.deepStrictEqual(vault(A), { ok: false });
  fails("mystery_vault_open", A, { world_id: W, user_id: A, ref: "x" }, /Servers only/);
  sandbox.__now = firstFinalAt;
  assert.strictEqual(vault(A).ok, true);
  assert.ok(progress(E).hints.some((h) => /final vault is at/.test(h)), "the vault's place is public once a final clue is out");
});

test("AC2: accusations are structured and need the vault", () => {
  fails("mystery_final_accuse", A, { world_id: W, answer: "it was the butler" }, /Pick one answer/);
  fails("mystery_final_accuse", A, { world_id: W, answer: { WHO: truth.WHO } }, /Pick one answer/);
  fails("mystery_final_accuse", C, { world_id: W, answer: truth }, /Open the final vault first/);
  fails("mystery_final_accuse", E, { world_id: W, answer: truth }, /not in a crew/);
});

test("AC3 / AC7: a wrong accusation → Heat, a cooldown, a weekly limit, a true hint for rivals; all logged", () => {
  assert.deepStrictEqual(accuse(A, wrongFinal(0)), { correct: false });
  fails("mystery_final_accuse", B, { world_id: W, answer: wrongFinal(1) }, /wait before accusing again/);
  later(25 * HOUR);
  vault(A);
  assert.deepStrictEqual(accuse(B, wrongFinal(1)), { correct: false });
  later(25 * HOUR);
  vault(A);
  fails("mystery_final_accuse", A, { world_id: W, answer: truth }, /this week's accusations/);
  // Rivals get a true "it wasn't X"; the accusers don't.
  const wrongName = T.slots[0].candidates.find((c) => c.id === wrongFinal(0)[T.slots[0].id]).name.en;
  assert.ok(progress(C).hints.some((h) => h.includes("wasn't " + wrongName)));
  assert.ok(!progress(A).hints.some((h) => h.includes("wasn't " + wrongName)));
  const ev = call("world_events", E, { world_id: W }).events.filter((e) => e.type === "final_accusation");
  assert.strictEqual(ev.length, 2);
  assert.ok(ev.every((e) => /accusation, and it was wrong/.test(e.text)));
  const raw = Object.values(store).filter((o) => o.value && o.value.type === "final_accusation").map((o) => o.value);
  assert.ok(raw.every((e) => e.visibility === "public" && Object.keys(e.data).sort().join() === "correct,crew,first"), "no answer in the log");
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "heat" && o.value.data.crew === owls && o.value.data.delta === 15));
});

test("AC1: before the solve no player payload contains the truth", () => {
  for (const id of [A, C, E]) {
    const p = JSON.stringify(progress(id));
    keysOf(JSON.parse(p)).forEach((k) => assert.ok(!["truth", "rules", "season", "accusations", "rivalHints"].includes(k), k));
    truthNames().forEach((n) => assert.ok(!p.includes(n + "."), "names the truth: " + n));
  }
});

test("Edge case: two correct accusations — the first write wins, the other is 'second'; the Drift is set", () => {
  vault(C); vault(D);
  const r1 = accuse(C, truth);
  assert.deepStrictEqual([r1.correct, r1.first], [true, true]);
  const d = new Date(r1.drift_at + 330 * 60000);
  assert.deepStrictEqual([d.getUTCDay(), d.getUTCHours(), d.getUTCMinutes()], [6, 20, 0], "a Saturday, 8 PM IST");
  assert.ok(r1.drift_at - sandbox.__now >= 3 * DAY, "announced days ahead");
  assert.deepStrictEqual(accuse(D, truth), { correct: true, first: false });
  fails("mystery_final_accuse", C, { world_id: W, answer: truth }, /already solved/);
  const p = progress(E);
  assert.deepStrictEqual([p.state, p.solved_by, p.drift.status], ["solved", "Pier Rats", "scheduled"]);
  const texts = call("world_events", E, { world_id: W }).events.map((e) => e.text);
  assert.ok(texts.includes("Pier Rats solved the Great Mystery!") && texts.includes("Alley Cats solved it too, just after.") && texts.includes("The Drift is coming. Watch the date."));
});

test("AC6: admins can postpone or cancel the Drift, with a reason, audited", () => {
  fails("mystery_drift_set", A, { world_id: W, at: sandbox.__now + 9 * DAY, reason: "x" }, /./);
  fails("mystery_drift_set", ADMIN, { world_id: W, at: sandbox.__now + 9 * DAY }, /Bad request/);
  const later9 = sandbox.__now + 9 * DAY;
  assert.strictEqual(call("mystery_drift_set", ADMIN, { world_id: W, at: later9, reason: "server move" }).drift.at, later9);
  assert.strictEqual(progress(E).drift.at, later9);
  assert.strictEqual(call("mystery_drift_set", ADMIN, { world_id: W, cancel: true, reason: "owner asked" }).drift.status, "cancelled");
  const audits = Object.values(store).filter((o) => o.value && o.value.action === "drift_set").map((o) => o.value.details);
  assert.deepStrictEqual(audits.map((d) => [d.status, d.reason]).sort(), [["cancelled", "owner asked"], ["scheduled", "server move"]]);
  assert.ok(call("world_events", ADMIN, { world_id: W }).events.some((e) => e.type === "drift_changed"));
});

test("AC8: different Worlds have different truths for the same template", () => {
  const truths = new Set();
  for (let i = 0; i < 6; i++) {
    call("world_create", ADMIN, { world_id: "shard" + i, name: "Shard " + i });
    const s = seasonOf("shard" + i);
    assert.strictEqual(s.season.templateId, "tidewater");
    truths.add(JSON.stringify(s.season.truth));
  }
  assert.ok(truths.size >= 5, "6 Worlds, " + truths.size + " truths");
});

test("AC5: a stuck World gets escalating hints on a schedule until the answer is public", () => {
  sandbox.__now = Date.UTC(2027, 0, 4, 14, 30, 0);
  call("world_create", ADMIN, { world_id: "quiet", name: "Quiet" });
  const S = seasonOf("quiet");
  const tick = () => server("world_tick", { world_id: "quiet" });
  const level = () => seasonOf("quiet").hintLevel || 0;
  for (let h = 0; h < 3 * 24; h++) { later(HOUR); if (h % 6 === 0) tick(); }
  assert.strictEqual(level(), 0, "3 quiet days: not stuck yet");
  for (let h = 0; h < 30; h++) { later(HOUR); if (h % 6 === 0) tick(); }
  assert.strictEqual(level(), 1, "4 days without progress");
  assert.strictEqual(seasonOf("quiet").hints[0].kind, "louder");
  tick();
  assert.strictEqual(level(), 1, "not again until 3 days pass");
  later(3 * DAY); tick();
  assert.strictEqual(level(), 2);
  const kinds = [];
  for (let i = 0; i < 40; i++) { later(3 * DAY); tick(); }
  seasonOf("quiet").hints.forEach((h) => kinds.push(h.kind));
  assert.deepStrictEqual(kinds.slice(0, 6), ["louder", "rumour", "rumour", "public_clue", "rumour", "public_clue"]);
  // The rumours alone now rule out every wrong answer: the season always ends.
  const rumours = seasonOf("quiet").hints.filter((h) => h.kind === "rumour");
  const wrongs = T.slots.reduce((n, s) => n + s.candidates.length - 1, 0);
  assert.strictEqual(new Set(rumours.map((r) => r.slot + ":" + r.id)).size, wrongs);
  assert.ok(rumours.every((r) => S.season.truth[r.slot] !== r.id), "rumours are true");
  const shown = call("mystery_progress", E, { world_id: "quiet" }).hints;
  assert.ok(shown.length >= wrongs && shown.every((x) => typeof x === "string" && x.length > 5));
});

console.log(`mystery final accusation: ${passed} tests passed`);
