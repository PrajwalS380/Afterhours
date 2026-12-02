// SYS-M7 (server part): Case Files case serving. Fresh seeds from a difficulty band, signed offline case without the
// answer, solo and duo groups, secured clues, 5 rewarded solves a day, Memory Book replays without rewards, personal bests.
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
const crypto = require("crypto");
const salt = () => sandbox.mysSalt(nk);
const sigOf = (body) => {
  const text = [body.case_id, body.template_id, body.issued_at, body.replay ? 1 : 0].join("|") + "|" +
    body.clues.map((x) => x.clueId + ":" + x.kind + ":" + x.spawnTag + ":" + x.text).join("|");
  return crypto.createHmac("sha256", salt()).update(text).digest("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
};
const SECRET_CF = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "answer", "missed"];

test("case_file_templates: the two Case Files plus The Mehra Ledger (Night zero)", () => {
  assert.deepStrictEqual(call("case_file_templates", A).templates.map((t) => t.id), ["pier4_breakin", "stopped_clock", "mehra_ledger"]);
});

let solo;
test("case_file_start: a fresh seed each run; the offline case has clue text but never the answer; signed", () => {
  solo = call("case_file_start", A, { template_id: "pier4_breakin" });
  const again = call("case_file_start", A, { template_id: "pier4_breakin" });
  assert.notStrictEqual(caseOf(solo.case_id).seed, caseOf(again.case_id).seed, "AC3 every run is a fresh seed");
  keysOf(solo).forEach((k) => assert.ok(!SECRET_CF.includes(k), "offline case leaks " + k));
  assert.ok(!JSON.stringify(solo).includes(String(caseOf(solo.case_id).seed)));
  assert.deepStrictEqual(solo.clues.map((x) => x.text), caseOf(solo.case_id).clues.map((x) => x.text.en));
  assert.strictEqual(solo.sig, sigOf(solo), "HMAC with the server's own secret");
  const forged = plain(solo);
  forged.clues[0].text = "It was Bosco.";
  assert.notStrictEqual(sigOf(forged), solo.sig, "an edited cache doesn't match");
  assert.strictEqual(solo.replay, false);
  assert.deepStrictEqual(call("case_file_get", A, { case_id: solo.case_id }), solo, "same case again");
  fails("case_file_get", B, { case_id: solo.case_id }, /not in a group/);
  fails("case_file_start", A, { template_id: "nope" }, /No such case/);
  assert.ok(logs.some((l) => l === "case file started template=pier4_breakin solo"));
});

test("difficulty comes from the template's band (no farming easy seeds)", () => {
  for (let i = 0; i < 6; i++) {
    const r = call("case_file_start", C, { template_id: "stopped_clock" });
    const c = caseOf(r.case_id);
    const v = plain(sandbox.mysCheckCase(sandbox.mysTemplateById("stopped_clock"), c));
    assert.ok(v.leftBefore >= 4 && v.leftBefore <= 7, "in band: " + v.leftBefore);
  }
  later(60 * 60 * 1000);
});

test("case_file_secure: the app reports what was secured; only the case's clues count", () => {
  const ids = solo.clues.map((x) => x.clueId);
  const r = call("case_file_secure", A, { case_id: solo.case_id, clue_ids: [ids[0], ids[1], "c99", ids[0]] });
  assert.deepStrictEqual(r.secured, [ids[0], ids[1]]);
  const s = call("mystery_status", A, { case_id: solo.case_id });
  assert.strictEqual(s.secured.length, 2);
  noSecrets("status", s);
});

test("solo solve: accused directly (offline answers are checked when back online), reward and a personal best", () => {
  const c = caseOf(solo.case_id);
  later(9 * 60 * 1000);
  const before = coins(A);
  const r = call("mystery_accuse", A, { case_id: solo.case_id, answer: c.truth });
  assert.deepStrictEqual([r.status, r.reward], ["solved", { xp: 100, coins: 20, reason: "" }]);
  assert.strictEqual(coins(A) - before, 20);
  assert.ok(r.personal_best.new_best && r.personal_best.ms >= 9 * 60 * 1000, "fastest solve recorded");
  call("mystery_memory_keep", A, { case_id: solo.case_id });
});

test("AC3: a replay from the Memory Book is the same case but never rewarded", () => {
  fails("case_file_replay", A, { case_id: caseOf(solo.case_id).caseId.replace(/.$/, "0") }, /Memory Book/);
  fails("case_file_replay", B, { case_id: solo.case_id }, /Memory Book/);
  const rp = call("case_file_replay", A, { case_id: solo.case_id });
  assert.strictEqual(rp.replay, true);
  assert.notStrictEqual(rp.case_id, solo.case_id);
  assert.deepStrictEqual(caseOf(rp.case_id).truth, caseOf(solo.case_id).truth);
  assert.deepStrictEqual(rp.clues.map((x) => x.text), solo.clues.map((x) => x.text), "same clues");
  const before = { c: coins(A), x: xp(A) };
  const r = call("mystery_accuse", A, { case_id: rp.case_id, answer: caseOf(rp.case_id).truth });
  assert.deepStrictEqual([r.status, r.reward.reason, r.personal_best], ["solved", "replay", undefined]);
  assert.deepStrictEqual([coins(A) - before.c, xp(A) - before.x], [0, 0]);
});

test("duo: needs a party of two; both get the case; they agree on the board", () => {
  fails("case_file_start", D, { template_id: "stopped_clock", duo: true }, /party first/);
  sandbox.socFormParty(nk, D, E, sandbox.__now);
  const r = call("case_file_start", D, { template_id: "stopped_clock", duo: true });
  const c = caseOf(r.case_id);
  assert.deepStrictEqual(call("case_file_get", E, { case_id: r.case_id }), r, "the partner gets the same case");
  call("case_file_secure", E, { case_id: r.case_id, clue_ids: r.clues.map((x) => x.clueId) });
  fails("mystery_accuse", D, { case_id: r.case_id, answer: c.truth }, /board first/);
  const p = call("board_propose", D, { case_id: r.case_id, answer: c.truth });
  const v = call("board_vote", E, { case_id: r.case_id, proposal_id: p.proposal.id, yes: true });
  assert.deepStrictEqual([v.result.status, v.result.reward.coins], ["solved", 20]);
  assert.strictEqual(v.cards.length, r.clues.length);
});

test("duo partner quits: the other continues solo", () => {
  sandbox.socFormParty(nk, D, F, sandbox.__now);
  const r = call("case_file_start", D, { template_id: "pier4_breakin", duo: true });
  sandbox.socLeaveParty(nk, F);
  later(10000);
  const res = call("mystery_accuse", D, { case_id: r.case_id, answer: caseOf(r.case_id).truth });
  assert.strictEqual(res.status, "solved");
  fails("case_file_get", F, { case_id: r.case_id }, /not in a group/);
});

test("AC4: at most 5 rewarded solves a day", () => {
  later(24 * 60 * 60 * 1000);
  const reasons = [];
  for (let i = 0; i < 6; i++) {
    const r = call("case_file_start", B, { template_id: i % 2 ? "pier4_breakin" : "stopped_clock" });
    reasons.push(call("mystery_accuse", B, { case_id: r.case_id, answer: caseOf(r.case_id).truth }).reward.reason);
  }
  assert.deepStrictEqual(reasons, ["", "", "", "", "", "daily_cap"]);
});

test("starting cases is rate limited (20 an hour)", () => {
  later(2 * 60 * 60 * 1000);
  for (let i = 0; i < 20; i++) call("case_file_start", F, { template_id: "mehra_ledger" });
  fails("case_file_start", F, { template_id: "mehra_ledger" }, /started a lot of cases/);
});

console.log(`case files: ${passed} tests passed`);
