// DR-014: crew offers and the trial job. Eligibility (played with / opted in), caps, blocks (also on every way into a
// crew: CRW-001 AC4), offers off, trial permissions, 72-hour expiry, the mutual decision with no record, pitch safety.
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
const [G, H, I] = [u(70), u(71), u(72)];
[G, H, I].forEach((id, i) => call("username_set", id, { name: "recruit" + i }));
const crew = call("crew_create", A, { name: "Night Owls", join: "open" }).crew;
call("crew_join", B, { crew_id: crew.crew_id });
call("crew_role", A, { user: B, role: "officer" });
later(1000);
lastCall([P(A, 0), P(C, 1), P(G, 2), P(I, 3)]);                  // A played with C, G and I
const offers = (uid) => call("crew_offers_list", uid).offers;
const send = (from, to, pitch) => call("crew_offer_send", from, { target: to, pitch: pitch || "Join the Owls, we run the docks at night" });
const crewOf = (uid) => sandbox.socRead(nk, uid, "crew").id || "";

test("AC1: offers only to players a member played with (14 days) or who opted in", () => {
  assert.deepStrictEqual(send(A, C), { ok: true });
  assert.strictEqual(offers(C)[0].crew.name, "Night Owls");
  fails("crew_offer_send", B, { target: E, pitch: "hi" }, /can't send this player an offer/);
  call("crew_offers_pref", E, { offers: "open" });
  assert.deepStrictEqual(send(B, E), { ok: true }, "opted in");
  fails("crew_offer_send", D, { target: C, pitch: "hi" }, /leader and officers/);
  later(15 * 24 * 60 * 60 * 1000);
  fails("crew_offer_send", A, { target: I, pitch: "hi" }, /can't send this player an offer/, "older than 14 days");
});

test("recruit list: played-with and opted-in players, never 'off', blocked or crewed ones", () => {
  later(1000);
  lastCall([P(B, 0), P(G, 1), P(H, 2)]);
  call("crew_offers_pref", H, { offers: "off" });
  const people = call("crew_recruit_list", A).people;
  const ids = people.map((p) => p.user_id);
  assert.ok(ids.includes(G) && ids.includes(E) && !ids.includes(H) && !ids.includes(A));
  assert.strictEqual(people.find((p) => p.user_id === E).why, "open");
  assert.strictEqual(people.find((p) => p.user_id === G).why, "played_with");
  assert.ok("level" in people[0]);
});

test("AC4: switching offers off removes every pending offer at once and stops new ones", () => {
  send(A, G);
  assert.strictEqual(offers(G).length, 1);
  call("crew_offers_pref", G, { offers: "off" });
  assert.deepStrictEqual(offers(G), []);
  fails("crew_offer_send", A, { target: G, pitch: "please" }, /can't send this player an offer/);
  call("crew_offers_pref", G, { offers: "played_with" });
  assert.deepStrictEqual(offers(G), [], "nothing comes back");
});

test("AC8: the pitch passes text safety", () => {
  send(A, G, "Call 9876543210 tonight");
  assert.ok(offers(G)[0].pitch.includes("[contact info hidden]"));
  fails("crew_offer_send", A, { target: G, pitch: "i know where you live" }, /can't be sent/);
  fails("crew_offer_send", A, { target: G, pitch: "x".repeat(81) }, /up to 80/);
  fails("crew_offer_send", A, { target: G, pitch: "  " }, /up to 80/);
});

test("AC2: daily caps per crew and per player (remote config)", () => {
  setConfig({ crew_offers: { crew_day: 1, player_day: 1 } });
  later(25 * 60 * 60 * 1000);
  lastCall([P(A, 0), P(G, 1), P(I, 2)]);
  send(A, G);
  fails("crew_offer_send", B, { target: I, pitch: "hey" }, /sent a lot of offers today/, "crew cap");
  const other = call("crew_create", D, { name: "Rain Cats", join: "request" }).crew;
  lastCall([P(D, 0), P(G, 1)]);
  fails("crew_offer_send", D, { target: G, pitch: "hey" }, /can't send this player an offer/, "player cap");
  assert.strictEqual(offers(G).length, 1);
  setConfig({});
  assert.ok(other.crew_id);
});

test("AC3: no offers across a block; a crew never takes someone blocked by or blocking a member (every way in)", () => {
  later(25 * 60 * 60 * 1000);
  lastCall([P(A, 0), P(I, 1)]);
  call("block_player", I, { target: B });       // I blocked an officer of the crew
  fails("crew_offer_send", A, { target: I, pitch: "hey" }, /can't send this player an offer/);
  fails("crew_join", I, { crew_id: crew.crew_id }, /isn't available/, "open crew, but a blocked member");
  fails("crew_join", H, { crew_id: "nope" }, /can't join/);
});

let trialOffer;
test("accepting starts a trial: one at a time; trial members can't use the vault or armoury and only read plans (AC5)", () => {
  assert.deepStrictEqual(offers(C), [], "offers run out after 7 days");
  later(1000);
  lastCall([P(A, 0), P(C, 1)]);
  send(A, C);
  trialOffer = offers(C)[0];
  const r = call("crew_offer_respond", C, { offer_id: trialOffer.offer_id, accept: true });
  assert.ok(r.trial && r.trial.crew_id === crew.crew_id && r.trial.expires === sandbox.__now + 72 * 60 * 60 * 1000);
  assert.strictEqual(call("crew_get", C).crew.my_role, "trial");
  assert.strictEqual(crewOf(C), "", "not a member");
  assert.deepStrictEqual(["vault", "armoury_withdraw", "plan_edit", "plan_read"].map((a) => sandbox.socCrewCan(nk, crew.crew_id, C, a)), [false, false, false, true]);
  assert.strictEqual(sandbox.socCrewCan(nk, crew.crew_id, A, "vault"), true, "members follow their role");
  const lead = call("crew_get", A).crew.trials;
  assert.deepStrictEqual(lead.map((t) => [t.user_id, t.job_done]), [[C, false]]);
  // Another crew's offer can't start a second trial.
  const rc = call("crew_create", F, { name: "Fog Line", join: "request" }).crew;
  lastCall([P(F, 0), P(C, 1)]);
  call("crew_offer_send", F, { target: C, pitch: "come with us" });
  const second = offers(C).find((o) => o.crew.crew_id === rc.crew_id);
  fails("crew_offer_respond", C, { offer_id: second.offer_id, accept: true }, /current trial first/);
  assert.ok(logs.some((l) => l === "crew offer accepted") && logs.some((l) => l === "crew offer sent"));
});

test("AC7: both decide after the job; both keep → member", () => {
  fails("crew_trial_decide", C, { keep: true }, /after the trial job/);
  sandbox.socCrewTrialJob(nk, crew.crew_id, C);
  assert.deepStrictEqual(call("crew_trial_decide", C, { keep: true }), { ok: true, result: "waiting" });
  assert.strictEqual(call("crew_get", A).crew.trials[0].crew_keep, null);
  assert.deepStrictEqual(call("crew_trial_decide", A, { keep: true, user: C }), { ok: true, result: "member" });
  assert.strictEqual(crewOf(C), crew.crew_id);
  assert.strictEqual(call("crew_get", C).crew.my_role, "member");
  assert.ok(logs.some((l) => l === "crew trial member"));
});

test("AC7: either side parting ends the trial with no penalty and no visible record", () => {
  later(25 * 60 * 60 * 1000);
  lastCall([P(A, 0), P(E, 1)]);
  call("crew_offers_pref", E, { offers: "played_with" });
  send(A, E);
  const o = offers(E).find((x) => x.crew.crew_id === crew.crew_id);
  call("crew_offer_respond", E, { offer_id: o.offer_id, accept: true });
  sandbox.socCrewTrialJob(nk, crew.crew_id, E);
  call("crew_trial_decide", A, { keep: true, user: E });
  assert.deepStrictEqual(call("crew_trial_decide", E, { keep: false }), { ok: true, result: "parted" });
  assert.strictEqual(crewOf(E), "");
  assert.deepStrictEqual(call("crew_get", A).crew.trials, []);
  const notes = call("notifications_list", A).notifications || call("notifications_list", A).items || [];
  assert.ok(!JSON.stringify(notes).includes("trial"), "nothing tells anyone");
  // E can start another trial right away (no penalty).
  assert.strictEqual(sandbox.socRead(nk, E, "crew_trial").crew, "");
});

test("AC6: a trial with no job ends after 72 hours", () => {
  later(25 * 60 * 60 * 1000);
  lastCall([P(A, 0), P(G, 1)]);
  send(A, G);
  const o = offers(G).find((x) => x.crew.crew_id === crew.crew_id);
  call("crew_offer_respond", G, { offer_id: o.offer_id, accept: true });
  later(73 * 60 * 60 * 1000);
  assert.deepStrictEqual(call("crew_get", A).crew.trials, []);
  assert.strictEqual(sandbox.socCrewCan(nk, crew.crew_id, G, "plan_read"), false);
  fails("crew_trial_decide", G, { keep: true }, /no trial to decide/);
});

console.log(`crew offers: ${passed} tests passed`);
