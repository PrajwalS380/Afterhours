// PRG-004: achievements in four categories from verified stats only (match reports, secured clues, checked
// accusations, tutorial), a badge for each, no social actions, retroactive fill, moderator revoke.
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
nk.notificationSend = () => {};
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const ach = (uid) => Object.fromEntries(call("achievements_get", uid).achievements.map((a) => [a.id, a]));
const badges = (uid) => call("badges_list", uid).earned.map((b) => b.id);

test("AC1: achievements exist for combat, exploration, teamwork and single-player", () => {
  const cats = new Set(call("achievements_get", A).achievements.map((a) => a.category));
  assert.deepStrictEqual([...cats].sort(), ["combat", "exploration", "single_player", "teamwork"]);
});

test("AC2 / AC3: a signed match report unlocks them, each with an earned badge", () => {
  later(1000);
  lastCall([P(A, 0, { placement: 1, eliminations: 3, revives: 2, extracted: true }), P(B, 0, { placement: 1 }), P(C, 1, { placement: 2 })]);
  const a = ach(A);
  assert.deepStrictEqual([a.first_elimination.unlocked, a.first_extraction.unlocked, a.wins_10.progress, a.revives_25.progress], [true, true, 1, 2]);
  assert.ok(badges(A).includes("badge_ach_first_elimination") && badges(A).includes("badge_ach_first_extraction"));
  assert.ok(call("profile_update", A, { badges: ["badge_ach_first_elimination"] }).ok, "can be shown on the profile");
  // The same report again (a retry) counts nothing.
  server("match_result", { match_id: "lc" + mid, mode: "last_call", teams: 6, duration_s: 960,
    players: [P(A, 0, { placement: 1, eliminations: 3, revives: 2 })] });
  assert.strictEqual(ach(A).revives_25.progress, 2);
});

test("AC2: clues secured in a Clue Hunt, checked solves and the tutorial count; a client can't add stats", () => {
  const id = sandbox.mysCaseForMatch(nk, "ach-hunt", "pier4_breakin");
  const c = caseOf(id);
  const g = sandbox.mysPairGroupId(A, B);
  huntMatch(id, [P(A, 0, { group_id: g }), P(B, 0, { group_id: g })], c.clues.slice(0, 3).map((x) => ({ type: "clue_secured", clue_id: x.clueId, group_id: g, by: A })));
  assert.strictEqual(ach(A).clues_secured_10.progress, 3);
  sandbox.mysAccuse(nk, logger, A, sandbox.mysLoadForMember(nk, A, id), c.truth);
  assert.strictEqual(ach(A).cases_solved_5.progress, 1);
  assert.strictEqual(ach(B).cases_solved_5.progress, 1, "every solver");
  call("tutorial_checkpoint", D, { id: "dawn", device_id: "d-phone" });
  assert.strictEqual(ach(D).tutorial_done.unlocked, true);
  const r = call("case_file_start", D, { template_id: "pier4_breakin" });
  call("mystery_accuse", D, { case_id: r.case_id, answer: caseOf(r.case_id).truth });
  assert.strictEqual(ach(D).case_files_10.progress, 1);
  assert.ok(!("achievement_add" in rpc) && !Object.keys(rpc).some((k) => /achievement/.test(k) && k !== "achievements_get" && k !== "achievement_revoke"), "no client RPC adds stats");
});

test("AC4: no achievement counts social actions", () => {
  const code = fs.readFileSync(path.join(__dirname, "..", "src", "social", "achievements.ts"), "utf8");
  const statList = sandbox.ACH_STATS ? plain(sandbox.ACH_STATS) : plain(vm.runInContext("ACH_STATS", sandbox));
  for (const social of ["connection", "chat", "vouch", "date", "emote", "request", "message", "follow", "invite"]) {
    assert.ok(!statList.some((s) => s.includes(social)), social);
  }
  const before = JSON.stringify(ach(E).first_elimination);
  try { call("connection_request", E, { target: F }); } catch (e) { /* refused or not, it changes nothing */ }
  later(1000);
  lastCall([P(E, 0), P(F, 1)]);
  call("connection_request", E, { target: F });
  call("afterparty_join", E, { match_id: "lc" + mid });
  assert.strictEqual(JSON.stringify(ach(E).first_elimination), before, "a connection request and an Afterparty count nothing");
  assert.ok(code.includes("Never anything social"));
});

test("retroactive: on first read, counters are filled from existing progress", () => {
  nk.storageWrite([{ collection: "social", key: "progress", userId: F, value: { xp: 500, matches: 12, history: [
    { match_id: "old1", eliminations: 4, revives: 1, extracted: true, placement: 1 },
    { match_id: "old2", eliminations: 2, revives: 0, extracted: false, placement: 3 }] } }]);
  const a = ach(F);
  assert.deepStrictEqual([a.first_elimination.unlocked, a.first_extraction.unlocked, a.eliminations_100.progress, a.wins_10.progress], [true, true, 6, 1]);
  assert.ok(badges(F).includes("badge_ach_first_extraction"));
  assert.strictEqual(ach(F).eliminations_100.progress, 6, "only once");
});

test("exploit → moderators revoke it with a reason (logged); the badge goes too and it doesn't come back by itself", () => {
  fails("achievement_revoke", A, { user_id: F, id: "first_extraction", reason: "x" }, /Not allowed/);
  fails("achievement_revoke", ADMIN, { user_id: F, id: "nope", reason: "x" }, /Bad request/);
  call("profile_update", F, { badges: ["badge_ach_first_extraction"] });
  assert.deepStrictEqual(call("achievement_revoke", ADMIN, { user_id: F, id: "first_extraction", reason: "fake reports" }), { ok: true });
  assert.strictEqual(ach(F).first_extraction.unlocked, false);
  assert.ok(!badges(F).includes("badge_ach_first_extraction"));
  assert.deepStrictEqual(call("profile_get", F).badges || sandbox.socRead(nk, F, "profile").badges, []);
  later(1000);
  lastCall([P(F, 0, { extracted: true }), P(E, 1)]);
  assert.strictEqual(ach(F).first_extraction.unlocked, false, "revoked stays revoked");
  assert.ok(JSON.stringify(Object.values(store).filter((o) => o.collection === "mod_audit")).includes("fake reports"));
});

console.log(`achievements: ${passed} tests passed`);
