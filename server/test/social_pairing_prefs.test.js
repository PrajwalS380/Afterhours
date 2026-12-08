// MM-001 / MM-002 / MM-008 in formDuos(): soft preferences for level, language, discovery mode, a newcomer pool and
// the dating Chemistry preference. They only choose among partners the MMR band already allows: never a longer wait.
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
const form = (entries, opts) => plain(sandbox.formDuos(entries, opts || {}));
const solo = (id, mmr, extra) => Object.assign({ id, members: [id], mmr, waited_s: 0, blocked: [] }, extra || {});
const pairOf = (r, id) => { const d = r.duos.find((x) => x.members.includes(id)); return d ? d.members.find((m) => m !== id) : null; };

test("a preference never leaves out someone who already waited 20 s", () => {
  const r = form([solo("a", 1000, { lang: "en" }), solo("b", 1010, { lang: "hi", waited_s: 25 }), solo("c", 1030, { lang: "en" })]);
  assert.ok(r.duos.some((d) => d.members.includes("b")), "b has waited 25 s: paired as without preferences");
});

test("MM-001: same language is preferred over a slightly closer rating", () => {
  const r = form([solo("a", 1000, { lang: "en" }), solo("b", 1010, { lang: "hi" }), solo("c", 1030, { lang: "en" })]);
  assert.strictEqual(pairOf(r, "a"), "c");
  assert.deepStrictEqual(r.waiting, ["b"]);
});

test("MM-001: a partner on a similar connection is preferred; ping stays soft (D-1133)", () => {
  const r = form([solo("a", 1000, { ping: 40 }), solo("b", 1005, { ping: 320 }), solo("c", 1030, { ping: 60 })]);
  assert.strictEqual(pairOf(r, "a"), "c", "40 ms pairs with 60 ms over a closer rating at 320 ms");
  const near = form([solo("a", 1000, { ping: 40 }), solo("b", 1005, { ping: 90 }), solo("c", 1030, { ping: 60 })]);
  assert.strictEqual(pairOf(near, "a"), "b", "50 ms apart counts as the same: the closer rating wins");
  const only = form([solo("a", 1000, { ping: 30 }), solo("b", 1100, { ping: 900 })]);
  assert.strictEqual(pairOf(only, "a"), "b", "never a longer wait for ping");
  assert.strictEqual(sandbox.socPingPenalty(0, 2000), 0.3, "capped");
  assert.strictEqual(sandbox.socCleanPing(-5), undefined);
  assert.strictEqual(sandbox.socCleanPing("80"), undefined, "numbers only");
  assert.strictEqual(sandbox.socCleanPing(80.4), 80);
});

test("never a longer wait: with only a different-language partner in the band, they are still paired", () => {
  const r = form([solo("a", 1000, { lang: "en", level: 1, discovery: "friends", newcomer: true }),
    solo("b", 1100, { lang: "hi", level: 60, discovery: "just_play", newcomer: false })]);
  assert.strictEqual(pairOf(r, "a"), "b");
  const out = form([solo("a", 1000, { lang: "en" }), solo("b", 1300, { lang: "en" })]);
  assert.deepStrictEqual(out.waiting.sort(), ["a", "b"], "the MMR band stays a hard limit");
});

test("MM-002: newcomers pair with newcomers first; after 30 s of waiting the closest partner wins", () => {
  const q = (w) => [solo("n1", 1000, { newcomer: true, waited_s: w }), solo("v", 1005, { newcomer: false, waited_s: w }),
    solo("n2", 1040, { newcomer: true, waited_s: w })];
  assert.strictEqual(pairOf(form(q(0)), "n1"), "n2");
  assert.strictEqual(pairOf(form(q(35)), "n1"), "v");
});

test("MM-001: a big level gap is avoided when there's a choice; discovery mode too", () => {
  assert.strictEqual(pairOf(form([solo("a", 1000, { level: 5 }), solo("b", 1005, { level: 40 }), solo("c", 1040, { level: 8 })]), "a"), "c");
  assert.strictEqual(pairOf(form([solo("a", 1000, { discovery: "friends" }), solo("b", 1003, { discovery: "just_play" }),
    solo("c", 1015, { discovery: "friends" })]), "a"), "c");
});

test("MM-008: two Open to Dating players who match both ways are slightly preferred; one-way or Just Play is not", () => {
  const q = (aDating, bDating, bMode) => [solo("d1", 1000, { discovery: "dating", dating: aDating }),
    solo("x", 1001, { discovery: "dating", dating: [] }), solo("d2", 1030, { discovery: bMode, dating: bDating })];
  assert.strictEqual(pairOf(form(q(["d2"], ["d1"], "dating")), "d1"), "d2", "a match both ways");
  assert.strictEqual(pairOf(form(q(["d2"], [], "dating")), "d1"), "x", "one way only: no preference");
  assert.strictEqual(pairOf(form(q(["d2"], ["d1"], "just_play")), "d1"), "x", "switched to Just Play: no preference");
  // A guarantee? No: outside the band it never happens.
  assert.strictEqual(pairOf(form([solo("d1", 1000, { discovery: "dating", dating: ["d2"] }), solo("d2", 1400, { discovery: "dating", dating: ["d1"] })]), "d1"), null);
});

test("blocked players are never paired, whatever the preferences (MM-001 AC2, MM-008 AC4)", () => {
  const r = form([solo("d1", 1000, { discovery: "dating", dating: ["d2"], blocked: ["d2"] }), solo("d2", 1010, { discovery: "dating", dating: ["d1"] })]);
  assert.strictEqual(pairOf(r, "d1"), null);
});

test("over random queues, soft preferences never pair fewer players than plain MMR pairing", () => {
  const rng = sandbox.mysRng(7);
  for (let round = 0; round < 60; round++) {
    const entries = [];
    const n = 20 + Math.floor(rng() * 180);
    for (let i = 0; i < n; i++) {
      entries.push(solo("p" + i, 700 + Math.floor(rng() * 700), { waited_s: Math.floor(rng() * 120), lang: ["en", "hi", "hinglish"][Math.floor(rng() * 3)],
        level: 1 + Math.floor(rng() * 60), newcomer: rng() < 0.3, discovery: ["just_play", "friends"][Math.floor(rng() * 2)] }));
    }
    const plainEntries = entries.map((e) => ({ id: e.id, members: e.members, mmr: e.mmr, waited_s: e.waited_s, blocked: e.blocked }));
    const withPrefs = form(entries).duos.length;
    const without = form(plainEntries).duos.length;
    assert.ok(withPrefs >= without, `round ${round}: ${withPrefs} duos with preferences vs ${without} without`);
    const waitingPlain = form(plainEntries).waiting;
    form(entries).waiting.forEach((id) => assert.ok(waitingPlain.includes(id) || entries.find((e) => e.id === id).waited_s < 20,
      "nobody who already waited 20 s is left out by a preference"));
  }
});

test("socDuoEntries fills level, language, newcomer and discovery from storage; parties weighted to the stronger player", () => {
  call("language_set", B, { lang: "hi" });
  const e = plain(sandbox.socDuoEntries(nk, [{ id: A, members: [A] }, { id: B, members: [B] }]));
  assert.deepStrictEqual([e[0].lang, e[1].lang, e[0].newcomer, e[0].discovery, e[0].level], ["en", "hi", true, "just_play", 1]);
});

test("MM-002 edge case: a fast MMR rise moves a smurf out of the newcomer pool", () => {
  const before = plain(sandbox.socDuoEntries(nk, [{ id: C, members: [C] }]))[0];
  assert.strictEqual(before.newcomer, true, "a new player is a newcomer");
  sandbox.socWrite(nk, C, "progress", { matches: 3, mmr: 1000 + sandbox.NEWCOMER_MMR_EXIT + 10, xp: 0 });
  const after = plain(sandbox.socDuoEntries(nk, [{ id: C, members: [C] }]))[0];
  assert.strictEqual(after.newcomer, false, "3 matches but already far above the start");
});

console.log(`pairing preferences: ${passed} tests passed`);
