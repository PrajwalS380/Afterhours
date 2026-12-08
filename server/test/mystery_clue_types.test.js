// DR-042: new clue types. Generators + checker rules per type (AC1); a non-audio alternative for music (AC2); art from
// pre-authored layers (AC3); tide clues on the World tide schedule (AC4); thousands of seeds checked (AC5); puzzle
// payloads only for crews that hold the clue (AC6).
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
const TYPES = ["art", "music", "genealogy", "tide"];
const make = (type, seed) => plain(sandbox.mysPuzzleMake(type, seed));
const check = (p, seed) => plain(sandbox.mysPuzzleCheck(p, seed));

test("AC1 + AC5: every type's generator passes its checker on 2,000 seeds each; no unsolvable or ambiguous case", () => {
  TYPES.forEach((type) => {
    const answers = new Set();
    for (let seed = 1; seed <= 2000; seed++) {
      const p = make(type, seed * 7919);
      assert.deepStrictEqual(check(p, seed), [], type + " seed " + seed);
      assert.deepStrictEqual(make(type, seed * 7919), p, "deterministic");
      answers.add(p.answer);
    }
    assert.ok(answers.size > 3, type + " answers vary with the seed");
  });
});

test("AC1: the checker catches broken puzzles of every type", () => {
  const art = make("art", 11);
  assert.ok(check(Object.assign({}, art, { answer: "unicorn" }), 1).length > 0);
  let obj = make("art", 1);
  for (let s = 2; obj.instance.ask !== "object"; s++) obj = make("art", s);
  assert.ok(check(Object.assign({}, obj, { instance: Object.assign({}, obj.instance, { options: obj.instance.options.concat(["red_anchor"]) }) }), 1).length > 0, "a colour-only variant");
  const music = make("music", 12);
  assert.ok(check(Object.assign({}, music, { instance: Object.assign({}, music.instance, { symbols: [] }) }), 1).some((x) => /symbol/.test(x)));
  assert.ok(check(Object.assign({}, music, { answer: "9999" }), 1).length > 0);
  const g = make("genealogy", 13);
  const twins = JSON.parse(JSON.stringify(g));
  const kids = twins.instance.documents.filter((d) => d.parent === twins.instance.root).map((d) => d.child);
  kids.forEach((k, i) => { twins.instance.documents = twins.instance.documents.filter((d) => d.parent !== k); twins.instance.documents.push({ parent: k, child: "Only" + i }); });
  assert.ok(check(twins, 1).length > 0, "two only-children are ambiguous");
  const tide = make("tide", 14);
  assert.ok(check(Object.assign({}, tide, { instance: { max_level: -1, digits: 4 } }), 1).some((x) => /legible/.test(x)));
  assert.deepStrictEqual(check({ type: "smell", instance: {}, answer: "x" }, 1), ["unknown type"]);
});

test("AC2: music clues always carry symbols and a legend; AC3: art is made of pre-authored layers only", () => {
  const M = plain(vm.runInContext("MYS_MUSIC", sandbox));
  const ART = plain(vm.runInContext("MYS_ART", sandbox));
  const known = new Set();
  ART.paintings.forEach((p) => ["object", "number", "face"].forEach((l) => (l === "object" ? ART.object.map((o) => o.id) : ART[l]).forEach((v) => known.add(sandbox.mysArtAsset(p, l, v)))));
  for (let s = 1; s <= 300; s++) {
    const m = make("music", s);
    assert.strictEqual(m.instance.symbols.length, m.instance.notes.length);
    assert.ok(m.instance.symbols.every((x) => M.symbols.includes(x)));
    assert.strictEqual(m.instance.legend.length, M.notes.length);
    const a = make("art", s);
    assert.ok(ART.paintings.includes(a.instance.painting));
    a.instance.assets.forEach((x) => assert.ok(known.has(x), "asset from the authored table"));
    assert.ok(a.instance.options.includes(a.answer));                     // the answer is named only as one option
  }
});

test("AC4: the World tide: two seeded highs a night, deterministic, with low windows", () => {
  for (let seed = 1; seed <= 50; seed++) {
    const highs = plain(sandbox.tideHighs(seed, 3));
    assert.ok(highs[0] >= 0.1 && highs[0] <= 0.3 && highs[1] >= 0.6 && highs[1] <= 0.8);
    assert.strictEqual(sandbox.tideLevelAt(seed, 3, highs[0]), 100);
    assert.strictEqual(sandbox.tideLevelAt(seed, 3, (highs[0] + highs[1]) / 2), 0);
  }
  assert.strictEqual(sandbox.tideLevelAt(5, 9, 0.42), sandbox.tideLevelAt(5, 9, 0.42));
});

// A Great Mystery template with all four puzzle types (the Port Verona season will list them the same way).
vm.runInContext("var __tpl = mysSeasonTemplates; mysSeasonTemplates = function () { return __tpl().map(function (t) { t.puzzles = ['art', 'music', 'genealogy', 'tide']; return t; }); };", sandbox);

test("the season builder locks real clues behind puzzles and still checks every season (200 seeds)", () => {
  assert.deepStrictEqual(plain(sandbox.mysSeasonTemplateProblems(sandbox.mysSeasonTemplateById("tidewater"))), []);
  for (let seed = 1; seed <= 200; seed++) {
    const r = plain(sandbox.mysBuildSeason("tidewater", seed * 104729));
    assert.ok(r.ok, "seed " + seed + ": " + r.problem);
    const locked = r.season.clues.filter((c) => c.puzzle);
    assert.deepStrictEqual(locked.map((c) => c.puzzle.type).sort(), ["art", "genealogy", "music", "tide"]);
    assert.ok(locked.every((c) => !c.herring && c.tier !== "final"));
  }
});

[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "verona";
call("world_create", ADMIN, { world_id: W, name: "Port Verona" });
const X = call("crew_create", A, { name: "Ink Hounds", join: "open" }).crew.crew_id;
const Y = call("crew_create", C, { name: "Quay Cats", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: X });
const S = plain(nk.storageRead([{ collection: "mystery_seasons", key: W, userId: SYS }])[0].value).season;
const hold = (clueId, crew) => { sandbox.wldAppend(nk, W, [{ type: "clue", at: sandbox.__now, by: "game", visibility: "crew", actors: [crew], data: { clue_id: clueId, crew } }]); sandbox.wldApplyPending(nk, W); };
const byType = (type) => S.clues.find((c) => c.puzzle && c.puzzle.type === type);

test("AC6: only a crew holding the clue sees its puzzle; the text unlocks when the crew solves it", () => {
  const music = byType("music");
  fails("mystery_puzzle_view", A, { world_id: W, clue_id: music.clueId }, /doesn't hold/);
  hold(music.clueId, X);
  const board = call("mystery_season_board", B, { world_id: W }).clues.find((c) => c.clue_id === music.clueId);
  assert.deepStrictEqual([board.text, board.puzzle, board.locked], ["", "music", true]);
  const v = call("mystery_puzzle_view", B, { world_id: W, clue_id: music.clueId });
  assert.ok(!JSON.stringify(v).includes('"answer"'));
  assert.strictEqual(v.solved, false);
  fails("mystery_puzzle_view", C, { world_id: W, clue_id: music.clueId }, /doesn't hold/);
  assert.strictEqual(call("mystery_puzzle_solve", A, { world_id: W, clue_id: music.clueId, answer: "0000" }).correct, false);
  const code = v.symbols.map((s) => String(v.legend.find((l) => l.symbol === s).digit)).join("");   // solved from symbols alone
  const r = call("mystery_puzzle_solve", A, { world_id: W, clue_id: music.clueId, answer: code });
  assert.ok(r.correct && r.text.length > 10);
  assert.strictEqual(call("mystery_season_board", B, { world_id: W }).clues.find((c) => c.clue_id === music.clueId).locked, false);
  // A crew that steals the clue must solve it again.
  hold(music.clueId, Y);
  assert.strictEqual(call("mystery_season_board", C, { world_id: W }).clues.find((c) => c.clue_id === music.clueId).locked, true);
});

test("guesses are limited; the genealogy answer comes from the documents shown", () => {
  const g = byType("genealogy");
  hold(g.clueId, X);
  for (let i = 0; i < 10; i++) call("mystery_puzzle_solve", A, { world_id: W, clue_id: g.clueId, answer: "nobody" + i });
  fails("mystery_puzzle_solve", A, { world_id: W, clue_id: g.clueId, answer: "x" }, /Too many guesses/);
  later(HOUR + MIN);
  const v = call("mystery_puzzle_view", A, { world_id: W, clue_id: g.clueId });
  const only = plain(sandbox.mysGenealogySolve(v));
  assert.strictEqual(call("mystery_puzzle_solve", A, { world_id: W, clue_id: g.clueId, answer: only[0] }).correct, true);
});

test("AC4: a tide carving is readable only while the World's tide is low", () => {
  const t = byType("tide");
  hold(t.clueId, X);
  const w = plain(sandbox.wldRecord(nk, W));
  let lowSeen = false;
  let highSeen = false;
  for (let i = 0; i < 48 && !(lowSeen && highSeen); i++) {
    const v = call("mystery_puzzle_view", A, { world_id: W, clue_id: t.clueId });
    assert.strictEqual(v.tide_level, plain(sandbox.wldTideLevel(w, sandbox.__now)).level);
    if (v.legible) { lowSeen = true; assert.strictEqual(v.carving.length, 4); } else { highSeen = true; assert.strictEqual(v.carving, null); }
    later(5 * MIN);
  }
  assert.ok(lowSeen && highSeen);
  assert.ok(call("tide_get", A, { world_id: W }).level >= 0);
});

console.log("ALL CLUE TYPE TESTS PASSED (" + passed + ")");
