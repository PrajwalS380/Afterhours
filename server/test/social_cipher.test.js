// DR-084: the seeded cipher language. Deterministic generator with a learnability sweep (AC2, AC5); answers never sent
// until earned (AC3); shapes and sounds, never colour (AC6); different per World; crew board and starter sheet.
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
[A, B, C].forEach((id, i) => call("username_set", id, { name: "reader" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
call("world_create", ADMIN, { world_id: "sundar", name: "Sundar" });
const X = call("crew_create", A, { name: "Night Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: X });
const cipher = (w) => plain(sandbox.cipherFor(nk, w).c);

test("AC2 + AC5: the generator is deterministic and every seed in the sweep is learnable before it's needed", () => {
  assert.deepStrictEqual(plain(sandbox.cipherBuild(42, 8)), plain(sandbox.cipherBuild(42, 8)));
  const r = plain(sandbox.cipherSweep(300));
  assert.deepStrictEqual(r.problems, []);
  assert.strictEqual(call("cipher_check", ADMIN, { seeds: 50 }).ok, true);
  fails("cipher_check", A, {}, /./);
  // The checker catches a cipher whose clue comes too late.
  const c = plain(sandbox.cipherBuild(42, 8));
  const p = c.puzzles[0];
  c.clues = c.clues.filter((cl) => !cl.meaning.words.some((w) => p.meaning.words.includes(w)) || cl.week >= p.week);
  assert.ok(plain(sandbox.cipherCheck(c)).some((x) => x.startsWith("puzzle p1 needs")));
});

test("edge case: each World has its own glyph table", () => {
  const a = cipher("kalapur"), b = cipher("sundar");
  assert.notDeepStrictEqual(a.words, b.words);
  assert.notDeepStrictEqual(a.glyphs.map((g) => g.shape), b.glyphs.map((g) => g.shape));
});

test("AC6: glyphs have a shape and a sound; nothing depends on colour", () => {
  const g = call("cipher_glyphs", A, { world_id: "kalapur" }).glyphs;
  assert.strictEqual(g.length, 17);
  assert.ok(g.every((x) => x.shape && x.sound && Object.keys(x).sort().join() === "id,shape,sound"));
  assert.strictEqual(new Set(g.map((x) => x.shape)).size, 17);
  assert.strictEqual(new Set(g.map((x) => x.sound)).size, 17);
});

test("AC3: puzzle answers and unfound clue meanings never reach clients; crews share found clues; solo starter sheet", () => {
  const c = cipher("kalapur");
  later(7 * DAY + MIN);                                            // week 2: the first puzzle is out
  let board = call("cipher_board", A, { world_id: "kalapur" });
  assert.strictEqual(board.week, 2);
  assert.deepStrictEqual(board.learned, []);                         // crew members get no starter sheet
  assert.strictEqual(board.puzzles.length, 1);
  assert.ok(!("meaning" in board.puzzles[0]));
  const answer = c.puzzles[0].meaning;
  assert.ok(!JSON.stringify(board).includes(JSON.stringify(answer.words)));
  const solo = call("cipher_board", C, { world_id: "kalapur" });
  assert.ok(solo.starter && solo.learned.length > 0 && solo.learned.every((l) => l.week === 1 && l.starter));
  // Found clues: servers only, only once their week has come; the whole crew sees them.
  const due = c.clues.filter((cl) => cl.week <= 2);
  const later_ = c.clues.filter((cl) => cl.week > 2)[0];
  fails("cipher_found", A, { world_id: "kalapur", user_id: A, clue: due[0].id }, /Servers only/);
  assert.throws(() => server("cipher_found", { world_id: "kalapur", user_id: A, clue: later_.id }), /Bad request/);
  due.forEach((cl) => server("cipher_found", { world_id: "kalapur", user_id: A, clue: cl.id }));
  board = call("cipher_board", B, { world_id: "kalapur" });
  assert.strictEqual(board.learned.length, due.length);
  assert.deepStrictEqual(board.learned[0].meaning, due[0].meaning);
  assert.deepStrictEqual(board.learned[0].glyphs, plain(sandbox.cipherRender(c, due[0].meaning)));
  // Solving: a wrong answer says only "no"; the right one marks it solved for the crew.
  assert.strictEqual(call("cipher_solve", B, { world_id: "kalapur", puzzle: "p1", answer: { words: answer.words.slice().reverse() } }).correct, false);
  assert.strictEqual(call("cipher_solve", B, { world_id: "kalapur", puzzle: "p1", answer: answer }).correct, true);
  assert.strictEqual(call("cipher_board", A, { world_id: "kalapur" }).puzzles[0].solved, true);
  fails("cipher_solve", A, { world_id: "kalapur", puzzle: "p2", answer: answer }, /Bad request/);   // not out yet
  for (let i = 0; i < 10; i++) { call("cipher_solve", C, { world_id: "kalapur", puzzle: "p1", answer: { words: ["x"] } }); }
  fails("cipher_solve", C, { world_id: "kalapur", puzzle: "p1", answer: answer }, /Too many guesses/);
});

console.log("ALL CIPHER TESTS PASSED (" + passed + ")");
