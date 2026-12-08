// DR-066 (D-1122): the accusation vote. Evidence needed, active members vote, two-thirds to convict, outcomes once,
// marks until the season ends, an apology and a crew trust cost for a wrong accusation, 7-day cooldown per member.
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
[E, F].forEach((id) => call("character_create", id, { world_id: W }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
[B, C, D, E].forEach((id) => call("crew_join", id, { crew_id: owls }));
call("crew_role", A, { user: B, role: "officer" });
[A, B, C, D, E].forEach((id) => call("presence_update", id, { status: "online" }));
const pin = () => call("crew_plan_pin", A, { target: "job", start_at: sandbox.__now + 2 * HOUR,
  slots: [{ role: "scout" }, { role: "carrier" }] }).plan;
const rollTo = (want) => { for (let i = n + 1; ; i++) { if (parseInt(String(i).padStart(12, "0").slice(-8), 16) % 100 === want) { n = i - 1; return; } } };
const get = (id) => call("accuse_get", id, { world_id: W });
const open = (id, accused, evidence) => call("accuse_open", id, { world_id: W, accused, evidence }).accusation;
const vote = (id, v) => call("accuse_vote", id, { world_id: W, vote: v }).accusation;
const result = (id) => call("accuse_result", id, { world_id: W }).accusation;
const money = (id) => ch(id).money || 0;
const isMemberOf = (viewer, id) => call("crew_get", viewer, {}).crew.members.some((m) => (m.user_id || m.id) === id);
const isMember = (id) => call("crew_get", A, {}).crew.members.some((m) => (m.user_id || m.id) === id);

// C works for a handler: copies a plan (traced) and leaves plan-board visits behind.
const o = call("insider_offer", C, { world_id: W }).offer;
call("insider_answer", C, { world_id: W, offer_id: o.id, answer: "accept" });
pin();
call("plan_variant_get", C, { world_id: W });
rollTo(3);
call("info_copy", C, { world_id: W, kind: "plan" });
const intel = call("insider_board", B, { world_id: W });
const leakId = intel.leaks[0].id;
const viewId = "view:" + intel.views.find((v) => (v.user.user_id || v.user.id) === C).at;

test("AC1: an accusation needs two pieces of the crew's own evidence, and an officer", () => {
  fails("accuse_open", C, { world_id: W, accused: D, evidence: [leakId, viewId] }, /leaders and officers/);
  fails("accuse_open", B, { world_id: W, accused: C, evidence: [leakId] }, /at least 2/);
  fails("accuse_open", B, { world_id: W, accused: C, evidence: [leakId, leakId, "made-up"] }, /at least 2/);
  fails("accuse_open", B, { world_id: W, accused: F, evidence: [leakId, viewId] }, /in your crew/);
  fails("accuse_open", B, { world_id: W, accused: D, evidence: [leakId, viewId] }, /at least 2/, "views must be the accused's own");
});

test("AC2: members active in the last 7 days vote; the accused speaks once", () => {
  later(8 * DAY);                                    // E goes quiet
  [A, B, C, D].forEach((id) => call("presence_update", id, { status: "online" }));
  const a = open(B, C, [leakId, viewId]);
  assert.strictEqual(a.eligible, 3, "A, B, D (not C, not E)");
  fails("accuse_open", A, { world_id: W, accused: C, evidence: [leakId, viewId] }, /already has an accusation/);
  fails("accuse_vote", C, { world_id: W, vote: "not_guilty" }, /can't vote/);
  fails("accuse_vote", E, { world_id: W, vote: "guilty" }, /can't vote/);
  fails("accuse_statement", D, { world_id: W, text: "Not me" }, /Only the accused/);
  assert.strictEqual(call("accuse_statement", C, { world_id: W, text: "I was at the docks all night." }).accusation.statement, "I was at the docks all night.");
  fails("accuse_statement", C, { world_id: W, text: "again" }, /already said/);
  assert.strictEqual(get(C).accusation.i_am_accused, true);
});

test("AC3: guilty by two-thirds — kicked, a traitor mark, the handler drops them", () => {
  vote(A, "guilty");
  vote(B, "guilty");
  fails("accuse_result", A, { world_id: W }, /still open/);
  vote(D, "not_guilty");
  const r = result(D);
  assert.strictEqual(r.outcome, "guilty");
  assert.deepStrictEqual(r.tally, { guilty: 2, not_guilty: 1 });
  fails("accuse_result", A, { world_id: W }, /no open accusation/);
  assert.strictEqual(isMember(C), false);
  const mark = call("traitor_mark", A, { world_id: W, user: C });
  assert.strictEqual(mark.marked, true);
  assert.strictEqual(mark.crew, "Dock Owls");
  assert.ok(mark.until - sandbox.__now <= 30 * DAY + 1000);
  assert.strictEqual(call("insider_tasks", C, { world_id: W }).status, "none");
  later(31 * DAY);
  assert.strictEqual(call("traitor_mark", A, { world_id: W, user: C }).marked, false, "marks expire");
});

test("not guilty: an apology to the accused and a trust cost for the crew; a tie is not guilty", () => {
  [A, B, D, E].forEach((id) => call("presence_update", id, { status: "online" }));
  const before = call("trust_score", D, { world_id: W }).trust;
  const leak2 = intel.leaks[0].id;
  // Evidence against D: two of D's own plan-board visits.
  pin();
  call("plan_variant_get", D, { world_id: W });
  later(MIN);
  call("plan_variant_get", D, { world_id: W });
  const views = call("insider_board", A, { world_id: W }).views.filter((v) => v.user && (v.user.user_id || v.user.id) === D).map((v) => "view:" + v.at);
  const a = open(A, D, views.concat([leak2]));
  assert.strictEqual(a.eligible, 3, "A, B, E");
  vote(A, "guilty");
  vote(B, "not_guilty");
  later(25 * HOUR);
  fails("accuse_vote", E, { world_id: W, vote: "guilty" }, /vote is over/);
  const cash = money(D);
  const r = result(A);
  assert.strictEqual(r.outcome, "not_guilty", "1 of 3 isn't two-thirds");
  assert.strictEqual(money(D), cash + 1000, "the apology");
  assert.strictEqual(isMember(D), true);
  assert.strictEqual(call("trust_score", D, { world_id: W }).trust, before - 20, "the crew's trust drops 20");
  assert.strictEqual(call("traitor_mark", A, { world_id: W, user: D }).marked, false);
  // AC5: not the same person again within 7 days.
  fails("accuse_open", B, { world_id: W, accused: D, evidence: views }, /last 7 days/);
  later(7 * DAY);
  [A, B, D, E].forEach((id) => call("presence_update", id, { status: "online" }));
  assert.ok(open(B, D, views).id, "a week later it can be asked again");
});

test("AC4: 'traitor' can't be used in names", () => {
  fails("username_set", F, { name: "TheTraitor" }, /isn't available/);
  fails("crew_create", F, { name: "Traitor Club", join: "open" }, /isn't available/);
});

test("a leader found guilty hands the crew on", () => {
  later(25 * HOUR);
  result(A);                                         // close D's second accusation (no votes: not guilty)
  call("crew_role", A, { user: D, role: "officer" });
  call("presence_update", A, { status: "online" });
  const intelA = call("insider_board", B, { world_id: W });
  pin();
  call("plan_variant_get", A, { world_id: W });
  later(MIN);
  call("plan_variant_get", A, { world_id: W });
  const views = call("insider_board", B, { world_id: W }).views.filter((v) => v.user && (v.user.user_id || v.user.id) === A).map((v) => "view:" + v.at);
  [B, D, E].forEach((id) => call("presence_update", id, { status: "online" }));
  open(B, A, views);
  [B, D, E].forEach((id) => vote(id, "guilty"));
  assert.strictEqual(result(B).outcome, "guilty");
  const lead = call("crew_get", B, {}).crew.members.find((m) => m.role === "leader");
  assert.ok([B, D].includes(lead.user_id || lead.id), "an officer leads now");
  assert.strictEqual(isMemberOf(B, A), false);
  assert.ok(intelA);
});

console.log("world accuse: " + passed + " passed");
