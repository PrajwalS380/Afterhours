// DR-032: elections. Eligibility at nomination and count (AC1); secret ballot (AC2); alt votes voided (AC3); bounded
// powers (AC4); public log (AC5); recall (AC6); results at the next night's start (AC7); campaign text safety (AC8)
// and no real-world politics (AC9); ties → runoff; deputies.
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
const devices = {};
const _getId = nk.accountGetId;
nk.accountGetId = (id) => ({ ..._getId(id), user: { id }, devices: (devices[id] || []).map((d) => ({ id: d })) });
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const [M1, M2, M3] = [u(21), u(22), u(23)];
const V = [1, 2, 3, 4, 5, 6, 7].map((i) => u(40 + i));
[M1, M2, M3, A, ...V].forEach((id, i) => call("username_set", id, { name: "citizen" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[M1, M2, M3, A, ...V].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
const put = (id, key, value) => nk.storageWrite([{ collection: "social", key, userId: id, value }]);
const veteran = (id) => {
  const p = plain(nk.storageRead([{ collection: "social", key: "profile", userId: id }])[0].value);
  put(id, "profile", { ...p, joinedAt: sandbox.__now - 60 * DAY });
  put(id, "progress", { matches: 40 });
  put(id, "vouches", { by: { fun: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map((i) => u(800 + i)) } });
  patch(id, { reputation: 60 });
};
[M1, M2, M3].forEach(veteran);
const st = () => call("election_status", A, { world_id: W, island: "kalapur" });
const active = () => [M1, M2, M3].forEach((id) => patch(id, { lastSeen: sandbox.__now }));   // officials who play
const tick = () => server("world_tick", { world_id: W });
const T0 = sandbox.__now;
st();                                                    // the first cycle starts now

test("AC1: only Trust Level 3+, reputation 50+, clean players on the island can stand", () => {
  assert.strictEqual(st().phase, "nominations");
  fails("election_nominate", A, { world_id: W, island: "kalapur", office: "mayor" }, /Trust Level 3/);
  call("election_nominate", M1, { world_id: W, island: "kalapur", office: "mayor" });
  call("election_nominate", M2, { world_id: W, island: "kalapur", office: "mayor" });
  call("election_nominate", M3, { world_id: W, island: "kalapur", office: "commissioner" });
  fails("election_nominate", M1, { world_id: W, island: "al_sahra", office: "mayor" }, /Trust Level 3/, "not on that island");
  assert.deepStrictEqual(st().candidates.map((c) => c.office + ":" + c.name).sort(), ["commissioner:citizen2", "mayor:citizen0", "mayor:citizen1"]);
});

test("AC8 / AC9: campaign text goes through safety; real-world politics, religions and castes are blocked; reports remove items", () => {
  fails("campaign_post", M1, { world_id: W, island: "kalapur", kind: "poster", text: "Vote like Modi would" }, /no real-world politics/);
  fails("campaign_post", M1, { world_id: W, island: "kalapur", kind: "poster", text: "The only Hindu candidate" }, /no real-world politics/);
  fails("campaign_post", M1, { world_id: W, island: "kalapur", kind: "poster", text: "call 9876543210 for favours" }, /can't be posted/);
  fails("campaign_post", A, { world_id: W, island: "kalapur", kind: "poster", text: "Hello" }, /Only candidates/);
  const item = call("campaign_post", M1, { world_id: W, island: "kalapur", kind: "poster", text: "Lights on every lane by monsoon" }).item_id;
  call("campaign_post", M2, { world_id: W, island: "kalapur", kind: "speech", text: "Fix the docks, open the night market late." });
  for (const v of V.slice(0, 2)) call("campaign_report", v, { world_id: W, island: "kalapur", candidate: M1, item });
  assert.strictEqual(call("campaign_report", V[2], { world_id: W, island: "kalapur", candidate: M1, item }).removed, true);
  assert.deepStrictEqual(st().candidates.find((c) => c.name === "citizen0").items, []);
  assert.ok(Object.values(store).some((o) => o.value && o.value.source === "campaign" && o.value.target === M1));
});

test("AC2 / AC3: one secret vote per office; only counts are public; votes from a shared phone count once", () => {
  fails("vote_cast", V[0], { world_id: W, island: "kalapur", office: "mayor", candidate: M1 }, /Voting isn't open/);
  sandbox.__now = T0 + 14 * DAY + HOUR;
  call("vote_cast", V[0], { world_id: W, island: "kalapur", office: "mayor", candidate: M1 });
  call("vote_cast", V[1], { world_id: W, island: "kalapur", office: "mayor", candidate: M1 });
  call("vote_cast", V[2], { world_id: W, island: "kalapur", office: "mayor", candidate: M2 });
  call("vote_cast", V[3], { world_id: W, island: "kalapur", office: "mayor", candidate: M2 });
  devices[V[4]] = ["p1"]; devices[V[1]] = ["p1"];     // V4 is an alt of V1
  call("vote_cast", V[4], { world_id: W, island: "kalapur", office: "mayor", candidate: M1 });
  fails("vote_cast", V[0], { world_id: W, island: "kalapur", office: "mayor", candidate: M2 }, /already voted/);
  [V[0], V[1], V[2], V[5]].forEach((v) => call("vote_cast", v, { world_id: W, island: "kalapur", office: "commissioner", candidate: M3 }));
  const s = JSON.stringify(st());
  V.forEach((v) => assert.ok(!s.includes(v), "no voter id is ever public"));
  assert.ok(Object.values(store).some((o) => o.collection === "ballots"), "ballots live in a server-only record");
});

test("Ties go to a runoff the next night; AC7: results apply atomically at the next night's start", () => {
  sandbox.__now = T0 + 15 * DAY + 1000;
  tick();
  let s = st();
  assert.deepStrictEqual(s.results.mayor.map((r) => r.votes).sort(), [2, 2], "the alt's vote was voided: 2 against 2");
  assert.deepStrictEqual(Object.keys(s.runoff), ["mayor"]);
  assert.strictEqual(s.officials.commissioner, "", "not yet: results wait for the next night's start");
  const w = sandbox.wldRecord(nk, W);
  const nextNight = sandbox.nightStartOf(w, plain(sandbox.nightAt(w, sandbox.__now)).night + 1);
  sandbox.__now = nextNight + 1000;
  active();
  tick();
  s = st();
  assert.deepStrictEqual([s.officials.commissioner, s.officials.mayor, s.phase], ["citizen2", "", "runoff"]);
  call("vote_cast", V[0], { world_id: W, island: "kalapur", office: "mayor", candidate: M2 });
  call("vote_cast", V[2], { world_id: W, island: "kalapur", office: "mayor", candidate: M2 });
  call("vote_cast", V[1], { world_id: W, island: "kalapur", office: "mayor", candidate: M1 });
  sandbox.__now = nextNight + DAY + 1000;
  tick();
  const w2 = sandbox.wldRecord(nk, W);
  sandbox.__now = sandbox.nightStartOf(w2, plain(sandbox.nightAt(w2, sandbox.__now)).night + 1) + 1000;
  active();
  tick();
  assert.strictEqual(st().officials.mayor, "citizen1");
});

test("AC4 / AC5: officials have a fixed menu of bounded powers; every action is in the public log", () => {
  fails("official_action", M1, { world_id: W, island: "kalapur", action: "toll", value: 5 }, /isn't one of your powers/);
  fails("official_action", M2, { world_id: W, island: "kalapur", action: "toll", value: 40 }, /outside the allowed range/);
  call("official_action", M2, { world_id: W, island: "kalapur", action: "toll", value: 12 });
  assert.strictEqual(plain(nk.storageRead([{ collection: "world_state", key: W + "_treasury", userId: SYS }])[0].value).tax_rate, 12, "the caravan pass tax follows the Mayor (DR-030)");
  call("official_action", M2, { world_id: W, island: "kalapur", action: "curfew", value: { district: "docks", on: true } });
  call("official_action", M3, { world_id: W, island: "kalapur", action: "bounty_budget", value: 5000 });
  fails("official_action", M3, { world_id: W, island: "kalapur", action: "crew_tax", value: 3 }, /isn't one of your powers/);
  ["ban_player", "mute_player", "read_chats", "see_location"].forEach((a) => fails("official_action", M2, { world_id: W, island: "kalapur", action: a, value: A }, /isn't one of your powers/));
  assert.deepStrictEqual(st().settings, { toll: 12, curfews: ["docks"], bounty_budget: 5000 });
  const log = Object.values(store).filter((o) => o.value && o.value.type === "official_action").map((o) => o.value);
  assert.ok(log.length >= 3 && log.every((e) => e.visibility === "public"));
});

test("AC6: a recall petition by 20 % of voters starts a recall vote; a majority removes the official; the deputy takes over", () => {
  call("recall_petition", V[0], { world_id: W, island: "kalapur", office: "mayor" });
  assert.ok(st().recall.mayor.vote_until > 0, "1 of 3 voters ≥ 20 %");
  call("recall_vote", V[0], { world_id: W, island: "kalapur", office: "mayor", remove: true });
  call("recall_vote", V[2], { world_id: W, island: "kalapur", office: "mayor", remove: true });
  call("recall_vote", V[3], { world_id: W, island: "kalapur", office: "mayor", remove: false });
  later(DAY + 1000); active(); tick();
  assert.strictEqual(st().officials.mayor, "citizen0", "the deputy (runner-up) takes over");
});

test("Deputies: an official not seen for 7 days is replaced by the runner-up (when there is one)", () => {
  const k = { collection: "world_state", key: W + "_election_kalapur", userId: SYS };
  const e = plain(nk.storageRead([k])[0].value);
  e.officials.commissioner = { user: M3, deputy: M2, since: sandbox.__now };
  nk.storageWrite([{ ...k, value: e }]);
  patch(M3, { lastSeen: sandbox.__now - 8 * DAY });
  tick();
  assert.strictEqual(st().officials.commissioner, "citizen1");
});

console.log(`world elections: ${passed} tests passed`);
