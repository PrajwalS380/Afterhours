// SYS-M6: accusations and answer checking. Attempts, cooldowns, feedback, idempotent rewards, the own-evidence rule
// (AC8), rate limit, groups and blocks, the match report hand-off (clue_secured, mystery_clue_drops, mysCaseForMatch),
// hot-fix refunds, and a payload scan proving the truth stays on the server until solved or closed.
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
const huntPlay = (players) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6, duration_s: 960, players });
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

// ---------------------------------------------------------------- hand-off: case per match, clue drops
const caseId = sandbox.mysCaseForMatch(nk, "match-0001.nakama", "pier4_breakin");
const hunt = caseOf(caseId);
test("mysCaseForMatch: one Clue Hunt case per match, same match → same case", () => {
  assert.ok(/^[0-9a-f-]{36}$/.test(caseId));
  assert.strictEqual(sandbox.mysCaseForMatch(nk, "match-0001.nakama", "pier4_breakin"), caseId, "idempotent");
  const other = sandbox.mysCaseForMatch(nk, "match-0002.nakama", "pier4_breakin");
  assert.notStrictEqual(other, caseId);
  assert.notStrictEqual(caseOf(other).seed, hunt.seed, "every match has its own seed");
  assert.strictEqual(hunt.mode, "clue_hunt");
  assert.throws(() => sandbox.mysCaseForMatch(nk, "bad id!", "pier4_breakin"), /bad match id/);
  assert.throws(() => sandbox.mysCaseForMatch(nk, "match-0003", "nope"), /flagged broken/);
  const salt = nk.storageRead([{ collection: "mystery_case_index", key: "salt", userId: SYS }])[0].value.salt;
  assert.ok(salt && !logs.some((l) => l.includes(salt)), "a server-only salt, never logged");
});

test("mystery_clue_drops: match servers only; ids, kinds and spawn tags, no text and no secrets", () => {
  fails("mystery_clue_drops", A, { case_id: caseId }, /Servers only/);
  const r = server("mystery_clue_drops", { case_id: caseId });
  assert.deepStrictEqual(r.drops.map((d) => Object.keys(d).join()), r.drops.map(() => "clueId,kind,spawnTag"));
  assert.deepStrictEqual(r.drops.map((d) => d.clueId), hunt.clues.map((c) => c.clueId), "herrings included, not marked");
  noSecrets("drops", r);
  assert.ok(!JSON.stringify(r).includes("text"));
  assert.throws(() => server("mystery_clue_drops", { case_id: "x" }), /No such case/);
});

// ---------------------------------------------------------------- the match report adds groups and secured clues
const AB = sandbox.mysPairGroupId(A, B);
const CD = sandbox.mysPairGroupId(C, D);
const real = hunt.clues.filter((c) => !c.herring).map((c) => c.clueId);
test("match report: groups from group_id, clues secured only by members of that group", () => {
  assert.strictEqual(sandbox.mysPairGroupId(B, A), AB, "same id whichever order");
  assert.ok(/^pair_[0-9a-f]{16}$/.test(AB));
  huntMatch(caseId, [P(A, 0, { group_id: AB }), P(B, 0, { group_id: AB }), P(C, 1, { group_id: CD }), P(D, 1, { group_id: CD }),
    P(E, 2, { group_id: sandbox.mysPairGroupId(E, F) })], [
    { type: "clue_secured", clue_id: real[0], group_id: AB, by: A },
    { type: "clue_secured", clue_id: real[1], group_id: AB, by: B },
    { type: "clue_secured", clue_id: real[2], group_id: AB, by: A },
    { type: "clue_secured", clue_id: real[2], group_id: AB, by: A },      // twice: counted once
    { type: "clue_secured", clue_id: real[3], group_id: CD, by: C },
    { type: "clue_secured", clue_id: real[3], group_id: AB, by: C },      // C is not in AB: ignored
    { type: "clue_secured", clue_id: "c99", group_id: CD, by: D },        // not a clue of this case: ignored
  ]);
  const ab = call("mystery_status", A, { case_id: caseId });
  assert.deepStrictEqual(ab.secured.map((x) => x.clueId).sort(), real.slice(0, 3).sort());
  assert.deepStrictEqual(Object.keys(ab.secured[0]), ["clueId", "kind", "text"]);
  assert.strictEqual(call("mystery_status", C, { case_id: caseId }).secured.length, 1);
  assert.strictEqual(ab.attempts_left, 3);
  noSecrets("status", ab);
  // E's pair id doesn't match a two-player group (F wasn't there): refused, so E has no group.
  fails("mystery_status", E, { case_id: caseId }, /not in a group/);
  assert.ok(logs.some((l) => l.includes("group does not match its players")));
  accFails(F, { case_id: caseId, answer: wrongAnswer(hunt, 0) }, /not in a group/);
});

// ---------------------------------------------------------------- attempts, feedback, cooldown (Clue Hunt)
test("wrong answer: only how many are right (AC3); Clue Hunt waits for the next match", () => {
  accFails(A, { case_id: caseId, answer: { WHO: "farhan" } }, /one answer for every question/);
  accFails(A, { case_id: caseId, answer: Object.assign(wrongAnswer(hunt, 0), { WHO: "nobody" }) }, /one answer for every question/);
  const r = acc(A, { case_id: caseId, answer: wrongAnswer(hunt, 2) });
  assert.deepStrictEqual([r.status, r.right, r.of, r.attempts_left, r.wait_for_match], ["open", 2, 4, 2, true]);
  noSecrets("wrong answer", r);
  assert.ok(!("reward" in r));
  accFails(B, { case_id: caseId, answer: wrongAnswer(hunt, 1) }, /Someone in your group just answered/);
  later(10000);
  accFails(B, { case_id: caseId, answer: wrongAnswer(hunt, 1) }, /Play another match/);
  lastCall([P(B, 0), P(E, 1)]);
  accFails(B, { case_id: caseId, answer: wrongAnswer(hunt, 1) }, /Play another match/, "a LAST CALL match doesn't count (Round 11)");
  assert.strictEqual(call("mystery_status", B, { case_id: caseId }).wait_for_match, true);
  huntPlay([P(B, 0), P(E, 1)]);
  assert.strictEqual(call("mystery_status", B, { case_id: caseId }).wait_for_match, false, "B played another match");
  const r2 = acc(B, { case_id: caseId, answer: wrongAnswer(hunt, 3) });
  assert.deepStrictEqual([r2.right, r2.attempts_left], [3, 1]);
});

test("right answer: solved once, answer shown, rewards once (AC4), Memory Book offered", () => {
  later(10000);
  huntPlay([P(A, 0), P(E, 1)]);
  const before = { a: coins(A), b: coins(B), ax: xp(A), bx: xp(B) };
  const r = acc(A, { case_id: caseId, answer: hunt.truth });
  assert.strictEqual(r.status, "solved");
  assert.ok(!("right" in r));
  assert.deepStrictEqual(Object.keys(r.answer), ["WHO", "WHERE", "WHEN", "HOW"]);
  assert.strictEqual(r.answer.WHO.id, hunt.truth.WHO);
  assert.deepStrictEqual(r.reward, { xp: 200, coins: 40, reason: "" });
  assert.strictEqual(r.memory_offer, true);
  assert.deepStrictEqual([coins(A) - before.a, coins(B) - before.b, xp(A) - before.ax, xp(B) - before.bx], [40, 40, 200, 200], "both members paid");
  // Retried RPC, and the partner answering after it's solved: same result, no second payment.
  const again = acc(A, { case_id: caseId, answer: hunt.truth });
  assert.deepStrictEqual([again.status, again.already], ["solved", true]);
  later(10000);
  const partner = acc(B, { case_id: caseId, answer: wrongAnswer(hunt, 0) });
  assert.deepStrictEqual([partner.status, partner.already, partner.attempts_left], ["solved", true, 0]);
  assert.deepStrictEqual([coins(A) - before.a, coins(B) - before.b, xp(A) - before.ax], [40, 40, 200], "paid exactly once");
  assert.strictEqual(nk.storageRead([{ collection: "mystery_attempts", key: caseId + "_" + AB, userId: SYS }])[0].value.used, 3);
  assert.ok(logs.some((l) => /mystery solved template=pier4_breakin mode=clue_hunt attempts=3 seconds=\d+/.test(l)), "telemetry");
  assert.ok(!logs.some((l) => l.includes(caseId) || l.includes(A)), "no ids in logs");
  // Memory Book: private entry for solvers only.
  assert.deepStrictEqual(call("mystery_memory_keep", A, { case_id: caseId }), { ok: true });
  const book = sandbox.socRead(nk, A, "mystery_book").items;
  assert.deepStrictEqual([book.length, book[0].shared, book[0].template_id], [1, false, "pier4_breakin"]);
  call("mystery_memory_keep", A, { case_id: caseId });
  assert.strictEqual(sandbox.socRead(nk, A, "mystery_book").items.length, 1, "kept once");
});

test("AC8: the red herring doesn't count as evidence (rule clues only, Round 11)", () => {
  const id = sandbox.mysCaseForMatch(nk, "match-herring", "pier4_breakin");
  const c = caseOf(id);
  const herring = c.clues.find((x) => x.herring) || null;
  const realOnes = c.clues.filter((x) => !x.herring).map((x) => x.clueId);
  const g = sandbox.mysPairGroupId(E, F);
  const secured = herring ? [realOnes[0], realOnes[1], herring.clueId] : [realOnes[0], realOnes[1]];
  huntMatch(id, [P(E, 0, { group_id: g }), P(F, 0, { group_id: g })], secured.map((x) => ({ type: "clue_secured", clue_id: x, group_id: g, by: E })));
  later(10000);
  const r = acc(E, { case_id: id, answer: c.truth });
  assert.deepStrictEqual([r.status, r.reward.reason], ["solved", "not_enough_evidence"], "2 rule clues + the herring is not 3");
});

test("AC8: a group that secured fewer than minClues clues solves but earns nothing (answers passed on in chat)", () => {
  const before = { c: coins(C), x: xp(C) };
  const r = acc(C, { case_id: caseId, answer: hunt.truth });
  assert.strictEqual(r.status, "solved");
  assert.deepStrictEqual(r.reward, { xp: 0, coins: 0, reason: "not_enough_evidence" });
  assert.deepStrictEqual([coins(C) - before.c, xp(C) - before.x], [0, 0]);
});

// ---------------------------------------------------------------- out of attempts
test("out of attempts: closed, answer and the missed clues shown, no reward", () => {
  const id = sandbox.mysCaseForMatch(nk, "match-0100", "stopped_clock");
  const c = caseOf(id);
  const g = sandbox.mysPairGroupId(E, F);
  huntMatch(id, [P(E, 0, { group_id: g }), P(F, 0, { group_id: g })], [{ type: "clue_secured", clue_id: c.clues[0].clueId, group_id: g, by: E }]);
  for (let i = 0; i < 3; i++) {
    later(10000);
    if (i > 0) huntPlay([P(E, 0), P(A, 1)]);
    const r = acc(E, { case_id: id, answer: wrongAnswer(c, i) });
    if (i < 2) noSecrets("wrong " + i, r);
    if (i === 2) {
      assert.deepStrictEqual([r.status, r.right, r.attempts_left], ["closed", 2, 0]);
      assert.strictEqual(r.answer.HOW.id, c.truth.HOW);
      assert.deepStrictEqual(r.missed.map((x) => x.clueId), c.clues.slice(1).map((x) => x.clueId), "what they never secured");
      assert.ok(!("reward" in r));
      assert.strictEqual(r.memory_offer, false);
    }
  }
  later(10000);
  const after = acc(F, { case_id: id, answer: c.truth });
  assert.deepStrictEqual([after.status, after.already], ["closed", true], "a closed case can't be solved later");
  fails("mystery_memory_keep", E, { case_id: id }, /Only a case your group solved/);
});

// ---------------------------------------------------------------- Case Files: 2-minute cooldown, daily cap
const solo = (mode, n, template) => {
  const made = sandbox.mysCaseCreate(nk, null, "cases", n, template || "mehra_ledger", "s", mode);
  const c = caseOf(made.caseId);
  sandbox.mysGroupJoin(nk, c, "solo_" + n, [A], "", sandbox.__now);
  return c;
};
test("Case File: 2-minute cooldown after a wrong answer", () => {
  const c = solo("case_file", 1);
  later(10000);
  const r = call("mystery_accuse", A, { case_id: c.caseId, answer: wrongAnswer(c, 1) });
  assert.strictEqual(r.cooldown_until, sandbox.__now + 120000);
  assert.strictEqual(r.wait_for_match, false);
  later(10000);
  fails("mystery_accuse", A, { case_id: c.caseId, answer: c.truth }, /Try again in 110 seconds/);
  later(110000);
  const ok = call("mystery_accuse", A, { case_id: c.caseId, answer: c.truth });
  assert.deepStrictEqual([ok.status, ok.reward], ["solved", { xp: 100, coins: 20, reason: "" }]);
});

test("AC6: Case File rewards are capped per day (remote config), and only XP and soft coins", () => {
  setConfig({ mystery: { case_file_daily: 2, rewards: { case_file: { xp: 99999, coins: 99999 } } }, sp_caps: { xp_day: 5000, coins_week: 2000 } });
  const c2 = solo("case_file", 2);
  const r2 = call("mystery_accuse", A, { case_id: c2.caseId, answer: c2.truth });
  assert.deepStrictEqual(r2.reward, { xp: 1000, coins: 200, reason: "" }, "tuning is clamped");
  const c3 = solo("case_file", 3);
  const before = coins(A);
  const r3 = call("mystery_accuse", A, { case_id: c3.caseId, answer: c3.truth });
  assert.deepStrictEqual(r3.reward, { xp: 0, coins: 0, reason: "daily_cap" });
  assert.strictEqual(coins(A), before);
  assert.deepStrictEqual(call("mystery_accuse", A, { case_id: c3.caseId, answer: c3.truth }).reward.reason, "daily_cap", "stays capped on retry");
  assert.ok(ledger[A].every((e) => Object.keys(e.changeset).join() === "after_coins"), "only the soft-coin wallet");
  later(24 * 60 * 60 * 1000);
  const c4 = solo("case_file", 4);
  assert.strictEqual(call("mystery_accuse", A, { case_id: c4.caseId, answer: c4.truth }).reward.reason, "", "a new day");
  setConfig({});
});

test("first-night ledger: no cooldown; attempts can never exceed 3 (AC2)", () => {
  const c = solo("first_night", 5);
  sandbox.mysGroupJoin(nk, c, "solo_5", [B], "", sandbox.__now);
  for (let i = 0; i < 6; i++) {
    later(6000);
    try { acc(i % 2 ? B : A, { case_id: c.caseId, answer: wrongAnswer(c, 0) }); } catch (e) { /* refused */ }
  }
  const a = nk.storageRead([{ collection: "mystery_attempts", key: c.caseId + "_solo_5", userId: SYS }])[0].value;
  assert.deepStrictEqual([a.used, a.status], [3, "closed"]);
});

test("AC2: two members at the same moment: the first write wins, the second gets 'already answered'", () => {
  const c = solo("first_night", 6);
  sandbox.mysGroupJoin(nk, c, "solo_6", [B], "", sandbox.__now);
  later(6000);
  // B's attempt lands between A's read and A's write: A's versioned write fails, A re-reads and is refused.
  const realWrite = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.collection === "mystery_attempts")) {
      raced = true;
      nk.storageWrite = realWrite;
      acc(B, { case_id: c.caseId, answer: wrongAnswer(c, 1) });
    }
    return realWrite(objs);
  };
  accFails(A, { case_id: c.caseId, answer: c.truth }, /Someone in your group just answered/);
  nk.storageWrite = realWrite;
  const a = nk.storageRead([{ collection: "mystery_attempts", key: c.caseId + "_solo_6", userId: SYS }])[0].value;
  assert.deepStrictEqual([a.used, a.status, a.attempts[0].by], [1, "open", B]);
});

test("a group of two can't skip the board: mystery_accuse refuses until they agree", () => {
  const id = sandbox.mysCaseForMatch(nk, "match-0400", "mehra_ledger");
  sandbox.mysGroupJoin(nk, caseOf(id), "duo_x", [A, B], "", sandbox.__now);
  later(10000);
  fails("mystery_accuse", A, { case_id: id, answer: caseOf(id).truth }, /Agree on the answer on your board first/);
});

test("AC5: at most 10 accusation calls a minute per player; abuse is logged", () => {
  const c = solo("first_night", 7);
  later(60000);
  for (let i = 0; i < 10; i++) {
    try { call("mystery_accuse", A, { case_id: c.caseId, answer: { WHO: "x" } }); } catch (e) { assert.ok(/one answer/.test(String(e))); }
  }
  fails("mystery_accuse", A, { case_id: c.caseId, answer: c.truth }, /Too many tries/);
  assert.ok(logs.some((l) => l.includes("mystery_accuse rate limited")));
  later(61000);
  assert.strictEqual(call("mystery_accuse", A, { case_id: c.caseId, answer: c.truth }).status, "solved");
});

test("Round 11b security: a party group id is accepted only if every reported player is in that party", () => {
  const id = sandbox.mysCaseForMatch(nk, "match-0150", "mehra_ledger");
  const c = caseOf(id);
  const party = "eeeeeeee-0000-0000-0000-00000000aaaa";
  nk.storageWrite([{ collection: "parties", key: party, userId: SYS, value: { id: party, leader: A, members: [A, B] } },
    { collection: "social", key: "party", userId: A, value: { id: party } }, { collection: "social", key: "party", userId: B, value: { id: party } }]);
  // The real party reports first: its board gets a clue.
  huntMatch(id, [P(A, 0, { group_id: party }), P(B, 0, { group_id: party })], [{ type: "clue_secured", clue_id: c.clues[0].clueId, group_id: party, by: A }]);
  const key = { collection: "mystery_attempts", key: id + "_" + party, userId: SYS };
  assert.deepStrictEqual(plain(nk.storageRead([key])[0].value.members).sort(), [A, B].sort());
  // C (not in the party) claims that party's id in a later report and tries to write onto its board.
  huntMatch(id, [P(C, 0, { group_id: party }), P(D, 0, { group_id: party })], [{ type: "clue_secured", clue_id: c.clues[1].clueId, group_id: party, by: C }]);
  const g = plain(nk.storageRead([key])[0].value);
  assert.deepStrictEqual(g.members.sort(), [A, B].sort(), "C and D never join");
  assert.deepStrictEqual(g.secured, [c.clues[0].clueId], "nothing written onto the party's board");
  // A mixed report (one real member + an outsider) is dropped as a whole.
  huntMatch(id, [P(A, 0, { group_id: party }), P(E, 0, { group_id: party })], [{ type: "clue_secured", clue_id: c.clues[2].clueId, group_id: party, by: A }]);
  assert.strictEqual(plain(nk.storageRead([key])[0].value).secured.length, 1);
  // solo_<user> only for that user with a bot partner.
  huntMatch(id, [P(E, 0, { group_id: "solo_" + F })], []);
  assert.strictEqual(nk.storageRead([{ collection: "mystery_attempts", key: id + "_solo_" + F, userId: SYS }]).length, 0);
  huntMatch(id, [P(F, 0, { group_id: "solo_" + F })], []);
  assert.strictEqual(nk.storageRead([{ collection: "mystery_attempts", key: id + "_solo_" + F, userId: SYS }]).length, 1);
});

test("Round 11b: clue drops for game servers — at most 5, known kinds only, fast; every Clue Hunt template fits", () => {
  const kinds = ["document", "phone", "key", "footage", "witness"];
  for (const t of sandbox.mysTemplateList()) {
    assert.ok(t.realClues + t.maxHerrings <= 5, t.id + " would need more than 5 drops");
    t.kinds.forEach((k) => assert.ok(kinds.includes(k.id), t.id + " kind " + k.id));
  }
  const t0 = Date.now();
  for (let i = 0; i < 60; i++) {
    const id = sandbox.mysCaseForMatch(nk, "drops-" + i, sandbox.mysTemplateList()[i % 3].id);
    const d = server("mystery_clue_drops", { case_id: id }).drops;
    assert.ok(d.length >= 4 && d.length <= 5 && d.every((x) => kinds.includes(x.kind)));
  }
  assert.ok((Date.now() - t0) / 60 < 1000, "well under 1 s each");
});

test("Round 11b / SYS-M4 AC7: a clue_hunt report pays the same XP and coins whatever the clue count", () => {
  const id = sandbox.mysCaseForMatch(nk, "ac7-a", "mehra_ledger");
  const c = caseOf(id);
  const g = sandbox.mysPairGroupId(A, B);
  const before = [xp(A), coins(A), xp(C), coins(C)];
  huntMatch(id, [P(A, 0, { group_id: g }), P(B, 0, { group_id: g })], c.clues.map((x) => ({ type: "clue_secured", clue_id: x.clueId, group_id: g, by: A })));
  const gotA = [xp(A) - before[0], coins(A) - before[1]];
  const id2 = sandbox.mysCaseForMatch(nk, "ac7-b", "mehra_ledger");
  const g2 = sandbox.mysPairGroupId(C, D);
  huntMatch(id2, [P(C, 0, { group_id: g2 }), P(D, 0, { group_id: g2 })], []);
  assert.deepStrictEqual([xp(C) - before[2], coins(C) - before[3]], gotA, "5 clues or none: same match pay");
});

// ---------------------------------------------------------------- groups: blocks and leavers (AC7)
test("AC7: blocked players are never in the same group; a removed member can't accuse", () => {
  call("block_player", D, { target: E });
  const id = sandbox.mysCaseForMatch(nk, "match-0200", "mehra_ledger");
  const c = caseOf(id);
  const party = "eeeeeeee-0000-0000-0000-000000000001";
  sandbox.mysGroupJoin(nk, c, party, [D, E, F], "", sandbox.__now);
  const g = nk.storageRead([{ collection: "mystery_attempts", key: id + "_" + party, userId: SYS }])[0].value;
  assert.deepStrictEqual(plain(g.members), [D, F], "E blocked by D: not added");
  fails("mystery_status", E, { case_id: id }, /not in a group/);
  // F leaves the party: attempts stay with the group, F can't act for it any more.
  later(10000);
  acc(D, { case_id: id, answer: wrongAnswer(c, 0) });
  sandbox.mysPartyLeft(nk, F, party);
  later(10000);
  accFails(F, { case_id: id, answer: c.truth }, /not in a group/);
  sandbox.mysGroupJoin(nk, c, party, [F], "", sandbox.__now);
  later(10000);
  accFails(F, { case_id: id, answer: c.truth }, /not in a group/, "a removed member never comes back");
  const left = nk.storageRead([{ collection: "mystery_attempts", key: id + "_" + party, userId: SYS }])[0].value;
  assert.deepStrictEqual([left.used, plain(left.removed)], [1, [F]], "attempts stay with the group");
  assert.ok(fs.readFileSync(path.join(__dirname, "..", "src", "social", "party.ts"), "utf8").includes("mysPartyLeft(nk, me, p.id)"), "leaving a party calls it");
});

// ---------------------------------------------------------------- hot-fix
test("a case hot-fixed while open: attempts used so far are refunded", () => {
  const c = solo("case_file", 8);
  later(10000);
  acc(A, { case_id: c.caseId, answer: wrongAnswer(c, 0) });
  const clues = plain(c.clues);
  sandbox.mysCaseFixClues(nk, null, c.caseId, clues);
  const r = call("mystery_status", A, { case_id: c.caseId });
  assert.deepStrictEqual([r.attempts_left, r.cooldown_until], [3, 0]);
});

test("payload scan: nothing a player or match server got before solving held the truth (AC1)", () => {
  const id = sandbox.mysCaseForMatch(nk, "match-0300", "mehra_ledger");
  const c = caseOf(id);
  const g = sandbox.mysPairGroupId(A, C);
  huntMatch(id, [P(A, 0, { group_id: g }), P(C, 0, { group_id: g })], c.clues.map((x) => ({ type: "clue_secured", clue_id: x.clueId, group_id: g, by: A })));
  const seen = [server("mystery_clue_drops", { case_id: id }), call("mystery_status", A, { case_id: id }), call("mystery_status", C, { case_id: id })];
  later(10000);
  seen.push(acc(C, { case_id: id, answer: wrongAnswer(c, 3) }));
  seen.forEach((p, i) => noSecrets("payload " + i, p));
  const json = JSON.stringify(seen);
  assert.ok(!json.includes(String(c.seed)), "no seed");
  // The texts of all secured clues are there, as they should be; the truth as a structure is not.
  assert.strictEqual(seen[1].secured.length, c.clues.length);
});

console.log(`mystery accuse: ${passed} tests passed`);
