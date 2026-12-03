// DR-066: crew accusations. Evidence (AC1), active voters (AC2), atomic outcomes and season marks (AC3), names and
// reports (AC4), the 7-day cooldown (AC5); statements, ties, the leader as the accused, the tick.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "member" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, F].forEach((id) => call("character_create", id, { world_id: W }));   // E never plays this World
const X = call("crew_create", A, { name: "Night Owls", join: "open" }).crew.crew_id;
[B, C, D, E].forEach((id) => call("crew_join", id, { crew_id: X }));
call("crew_role", A, { user: B, role: "officer" });
server("crew_bank_loot", { world_id: W, crew_id: X, clean: 50000, dirty: 0, ref: "l1" });
const crew = () => plain(sandbox.socCrew(nk, X));
const inCrew = (id) => crew().members.some((m) => m.id === id);
const events = () => plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq));
const money = (id) => plain(sandbox.wldChar(nk, id, W)).money;
// Evidence: one real leak (DR-065: an Insider copies a plan, the handler uses it) and traces in the crew's log.
const offer = server("insider_offer", { world_id: W, user_id: D, handler: "police", task: "copy_plan", pay: 1000 });
call("insider_answer", D, { world_id: W, offer_id: offer.offer_id, choice: "accept" });
const item = call("info_create", A, { world_id: W, kind: "plan", target: "bank", details: { time: 60 } }).item_id;
const leak = call("info_copy", D, { world_id: W, item_id: item }).leak_id;
server("leak_used", { world_id: W, crew: X, leak_id: leak });
const leakEv = events().find((e) => e.type === "insider_leak").data.ev;
let tn = 0;
const trace = () => { const id = "trace-" + (++tn); sandbox.insEdit(nk, W, X, (v) => { v.log.push({ at: sandbox.__now, kind: "trace", trace: id, user: D, item }); }); return id; };
const open = (by, who, ev) => call("accuse_open", by, { world_id: W, user: who, evidence: ev || [leakEv, trace()] });
const vote = (id, accId, guilty) => call("accuse_vote", id, { world_id: W, accusation_id: accId, guilty });

test("AC1: only leaders/officers, never yourself, and at least 2 real evidence items from the crew's log", () => {
  fails("accuse_open", C, { world_id: W, user: D, evidence: [leakEv, trace()] }, /leader and officers/);
  fails("accuse_open", F, { world_id: W, user: D, evidence: [leakEv, trace()] }, /leader and officers/);
  fails("accuse_open", B, { world_id: W, user: D, evidence: [leakEv] }, /at least 2 pieces/);
  fails("accuse_open", B, { world_id: W, user: D, evidence: [leakEv, leakEv] }, /at least 2 pieces/);
  fails("accuse_open", B, { world_id: W, user: D, evidence: [leakEv, "made-up"] }, /at least 2 pieces/);
  fails("accuse_open", B, { world_id: W, user: B, evidence: [leakEv, trace()] }, /Bad request/);
  fails("accuse_open", B, { world_id: W, user: F, evidence: [leakEv, trace()] }, /Bad request/);
  call("block_player", D, { target: B });
  fails("accuse_open", B, { world_id: W, user: D, evidence: [leakEv, trace()] }, /isn't available/);
  call("unblock_player", D, { target: B });
});

let first = "";
test("AC2 + statement: active members vote; voting opens after the accused's filtered statement (or 2 h)", () => {
  const o = open(B, D);
  first = o.accusation_id;
  assert.strictEqual(o.voters, 3);                 // A, B, C: not D (accused), not E (no activity in this World)
  assert.strictEqual(o.needed, 2);
  fails("accuse_vote", E, { world_id: W, accusation_id: first, guilty: true }, /can't vote/);
  fails("accuse_vote", D, { world_id: W, accusation_id: first, guilty: false }, /can't vote/);
  fails("accuse_vote", A, { world_id: W, accusation_id: first, guilty: true }, /Voting opens after/);
  fails("accuse_statement", A, { world_id: W, accusation_id: first, text: "hi" }, /Bad request/);
  fails("accuse_statement", D, { world_id: W, accusation_id: first, text: "call me on 9876543210" }, /can't be posted/);
  assert.strictEqual(call("accuse_statement", D, { world_id: W, accusation_id: first, text: "I was framed" }).ok, true);
  fails("accuse_statement", D, { world_id: W, accusation_id: first, text: "again" }, /Bad request/);
  assert.strictEqual(vote(A, first, true).state, "open");
  fails("accuse_vote", A, { world_id: W, accusation_id: first, guilty: true }, /Bad request/);   // once
  const view = call("accuse_get", C, { world_id: W }).items[0];
  assert.strictEqual(view.statement, "I was framed");
  assert.strictEqual(view.votes_cast, 1);
  assert.strictEqual(view.guilty_votes, undefined);   // secret while open
  assert.ok(!JSON.stringify(view).includes(A + '":'), "no per-voter votes");
});

test("AC3: guilty → kicked and a traitor mark on the profile until the season ends; one atomic write", () => {
  assert.strictEqual(vote(B, first, true).state, "guilty");
  assert.ok(!inCrew(D));
  fails("accuse_get", D, { world_id: W }, /not in a crew/);
  const prof = call("profile_get", A, { user_id: D });
  assert.strictEqual(prof.traitor_mark.world_id, W);
  assert.ok(events().some((e) => e.type === "crew_accusation_result" && e.data.result === "guilty" && e.visibility === "crew"));
  // The World's season is running: the mark fades when it ends.
  const st = plain(sandbox.mysSeasonLoad(nk, W));
  const end = st.opened + plain(sandbox.mysSeasonTemplateById(st.season.templateId)).weeks * 7 * DAY;
  assert.strictEqual(prof.traitor_mark.fades, new Date(end).toISOString().substring(0, 10));
  const keep = sandbox.__now;
  sandbox.__now = end + MIN;
  assert.strictEqual(call("profile_get", A, { user_id: D }).traitor_mark, null);
  sandbox.__now = keep;
  later(DAY);
});

test("AC5: the same member can't be accused again within 7 days", () => {
  later(7 * DAY);
  call("crew_join", D, { crew_id: X });
  [A, B, C, D].forEach((id) => sandbox.socCharEdit(nk, id, W, (v) => { v.lastSeen = sandbox.__now; }));
  const a = open(B, D).accusation_id;
  call("accuse_statement", D, { world_id: W, accusation_id: a, text: "" });
  vote(A, a, false); vote(C, a, false);             // 2 of 3 say no: guilty is no longer possible
  assert.strictEqual(call("accuse_result", B, { world_id: W, accusation_id: a }).result, "not_guilty");
  later(6 * DAY);
  fails("accuse_open", A, { world_id: W, user: D, evidence: [leakEv, trace()] }, /last 7 days/);
  later(DAY + MIN);
  [A, B, C, D].forEach((id) => sandbox.socCharEdit(nk, id, W, (v) => { v.lastSeen = sandbox.__now; }));
  assert.ok(open(A, D).accusation_id);
});

test("not guilty → an apology from the crew bank and −20 crew trust; ties and the 24 h limit are not guilty", () => {
  const before = call("accuse_get", A, { world_id: W }).crew_trust;
  assert.strictEqual(before, 80);                   // the previous not-guilty already cost 20
  const a = open(B, C).accusation_id;               // voters A, B, D (3), need 2
  const m = money(C);
  later(2 * HOUR + MIN);                            // no statement: voting opens after 2 h
  vote(A, a, true);
  later(23 * HOUR);
  server("world_tick", { world_id: W });             // the tick settles it after 24 h with 1 of 2 needed
  const r = call("accuse_result", A, { world_id: W, accusation_id: a });
  assert.strictEqual(r.result, "not_guilty");
  assert.strictEqual(r.guilty_votes, 1);
  assert.strictEqual(money(C), m + 2000);
  assert.strictEqual(plain(sandbox.bankRead(nk, W, X)).ledger.slice(-1)[0].kind, "apology");
  // The tick also settled the unvoted accusation of D from the last test: two not-guilty results, −40.
  assert.strictEqual(call("accuse_get", A, { world_id: W }).crew_trust, 40);
  assert.strictEqual(call("accuse_get", A, { world_id: W }).items.filter((i) => i.state === "open").length, 0);
  assert.ok(inCrew(C));
  // A tie: 4 voters need 3; 2–2 is not guilty.
  [A, B, C, D, E].forEach((id) => { try { call("character_create", id, { world_id: W }); } catch (e) { /* has one */ } sandbox.socCharEdit(nk, id, W, (v) => { v.lastSeen = sandbox.__now; }); });
  const t = open(A, E);
  assert.strictEqual(t.voters, 4);
  assert.strictEqual(t.needed, 3);
  call("accuse_statement", E, { world_id: W, accusation_id: t.accusation_id, text: "no" });
  vote(A, t.accusation_id, true); vote(B, t.accusation_id, true); vote(C, t.accusation_id, false);
  assert.strictEqual(vote(D, t.accusation_id, false).state, "not_guilty");
  assert.ok(inCrew(E));
});

test("AC3: a crash in the outcome write leaves nothing half-done", () => {
  const a = open(A, B).accusation_id;               // voters A, C, D, E (4), need 3
  call("accuse_statement", B, { world_id: W, accusation_id: a, text: "ok" });
  vote(A, a, true); vote(C, a, true);
  const real = nk.storageWrite;
  nk.storageWrite = (objs) => { if (objs.length > 1) throw new Error("crash"); return real(objs); };
  assert.strictEqual(vote(D, a, true).state, "open");   // the vote is saved; the outcome write failed
  nk.storageWrite = real;
  assert.ok(inCrew(B));
  assert.ok(crew().officers.includes(B));
  const st = call("accuse_get", A, { world_id: W }).items.find((i) => i.accusation_id === a);
  assert.strictEqual(st.state, "open");
  assert.strictEqual(call("accuse_result", A, { world_id: W, accusation_id: a }).result, "guilty");   // D's vote was saved
  assert.ok(!inCrew(B) && !crew().officers.includes(B));
});

test("edge case: the leader can be accused by an officer; guilty passes leadership", () => {
  call("crew_role", A, { user: C, role: "officer" });
  [A, C, D, E].forEach((id) => sandbox.socCharEdit(nk, id, W, (v) => { v.lastSeen = sandbox.__now; }));
  const a = open(C, A).accusation_id;               // voters C, D, E
  call("accuse_statement", A, { world_id: W, accusation_id: a, text: "" });
  vote(C, a, true);
  assert.strictEqual(vote(D, a, true).state, "guilty");
  assert.strictEqual(crew().leader, C);
  assert.ok(!inCrew(A));
});

test("AC4: marks can't be used in names; harassment about them is reportable", () => {
  ["TheTraitor", "tra1tor_99", "gaddar", "Ghaddaar", "snitch.x"].forEach((n) =>
    fails("username_set", F, { name: n }, /isn't available/, n));
  assert.throws(() => call("crew_create", F, { name: "Gaddar Gang", join: "open" }), /isn't available/);
  assert.ok(call("username_set", F, { name: "pirate_ratan" }).ok);   // ordinary names still work
  const r = call("report_player", A, { target: F, category: "harassment", note: "mocking my mark" });
  assert.ok(r.ok && r.id);
});

console.log("ALL ACCUSE TESTS PASSED (" + passed + ")");
