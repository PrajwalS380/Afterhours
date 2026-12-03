// DR-065: Insiders. Offers 1/week and never to a crew of one or opted-out players (AC1); traces 15–40 % as crew World
// events with an evidence id (AC2); 3 leaks a week (AC3); marked plan variants with no marker (AC4); the wall from
// dating, Slow Reveal, partners and private chats (AC5); the audit trail (AC6); trust scores.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "crewman" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const X = call("crew_create", A, { name: "Night Owls", join: "open" }).crew.crew_id;
[B, C, D].forEach((id) => call("crew_join", id, { crew_id: X }));
const SOLO = call("crew_create", E, { name: "Lone Wolf", join: "open" }).crew.crew_id;
const offer = (user, task, extra) => server("insider_offer", Object.assign({ world_id: W, user_id: user, handler: "police", task: task || "copy_plan", pay: 5000 }, extra || {}));
const audit = (user) => call("insider_audit", ADMIN, { world_id: W, user_id: user || "" }).items;
const crewEvents = () => plain(sandbox.wldReadEvents(nk, W, 1, plain(sandbox.wldRecord(nk, W)).seq));
const plan = (time) => call("info_create", A, { world_id: W, kind: "plan", target: "jewel_store", details: { entry: "roof", time: time || 120, exit: "drain" } }).item_id;

test("AC1: one offer a week; never to a crew of one, players with no crew, or players who opted out", () => {
  fails("insider_offer", B, { world_id: W, user_id: B, handler: "police", task: "copy_plan" }, /Servers only/);
  assert.strictEqual(offer(E).reason, "not_eligible");          // crew of one
  assert.strictEqual(offer(F).ok === true, false);
  call("insider_optout", C, { on: true });
  assert.strictEqual(offer(C).reason, "not_eligible");
  const o = offer(B);
  assert.ok(o.ok && o.offer_id);
  assert.strictEqual(offer(B, "plant_tracker").ok, false);       // second in the same week
  later(7 * DAY);
  assert.strictEqual(offer(B, "plant_tracker").ok, true);
  const mine = call("insider_offers", B).offers;
  assert.strictEqual(mine.length, 1);                            // a week-old offer has expired
  assert.strictEqual(mine[0].task, "plant_tracker");
  assert.strictEqual(call("insider_offers", A).offers.length, 0);   // only the target sees it
  assert.throws(() => offer(D, "copy_plan", { handler: "aliens" }), /Bad request/);
});

test("AC5: the wall: tasks touching dating, Slow Reveal, partners or private chats are refused", () => {
  ["read_private_chat", "slow_reveal_peek", "partner_vault", "dating_profile", "dm_logs", "steal_phone_number", "anything"].forEach((t) =>
    assert.throws(() => offer(D, t), /isn't allowed/, t));
  assert.ok(audit().some((i) => i.kind === "offer_refused_by_wall"));
});

let leakItem = "";
test("AC4: marked plan variants: one detail differs per member and nothing marks the copy", () => {
  fails("info_create", B, { world_id: W, kind: "plan", target: "x" }, /leader and officers/);
  leakItem = plan(120);
  const views = [A, B, C, D].map((id) => call("plan_variant_get", id, { world_id: W, item_id: leakItem }));
  const times = views.map((v) => v.time);
  assert.strictEqual(new Set(times).size, 4, "every member sees a different time");
  views.forEach((v) => {
    assert.deepStrictEqual(Object.keys(v).filter((k) => !["item_id", "kind", "target", "entry", "time", "exit", "code"].includes(k)), []);
    assert.strictEqual(v.entry, "roof");
  });
  fails("plan_variant_get", E, { world_id: W, item_id: leakItem }, /isn't yours/);
});

test("trust score: time in the crew + shared heists; low trust sees fewer details", () => {
  assert.ok(call("trust_score", B, { world_id: W }).score < 30);
  assert.strictEqual(call("plan_variant_get", B, { world_id: W, item_id: leakItem }).exit, undefined);
  for (let i = 0; i < 4; i++) sandbox.wldAppend(nk, W, [{ type: "heist_done", at: sandbox.__now, by: "game", visibility: "crew", actors: [X], data: { crew: X, players: [B] } }]);
  later(12 * DAY);
  assert.ok(call("trust_score", B, { world_id: W }).score >= 30);
  assert.strictEqual(call("plan_variant_get", B, { world_id: W, item_id: leakItem }).exit, "drain");
  fails("trust_score", F, { world_id: W }, /not in a crew/);
});

test("answers: accept makes an Insider; tell_crew shows the approach to the crew (double agent)", () => {
  fails("info_copy", B, { world_id: W, item_id: leakItem }, /Bad request/);   // not an Insider yet
  const [o1] = call("insider_offers", B).offers;
  call("insider_answer", B, { world_id: W, offer_id: o1.offer_id, choice: "accept" });
  fails("insider_answer", B, { world_id: W, offer_id: o1.offer_id, choice: "accept" }, /Bad request/);
  later(8 * DAY);
  const o3 = offer(D);
  call("insider_answer", D, { world_id: W, offer_id: o3.offer_id, choice: "tell_crew" });
  const log = plain(sandbox.insRead(nk, W, X)).log;
  assert.ok(log.some((l) => l.kind === "approach_reported" && l.user === D));
});

test("AC3 + AC2: 3 leaks a week; traces 15–40 % (seeded), as crew World events with an evidence id", () => {
  const ids = [];
  let traced = 0;
  let copies = 0;
  for (let week = 0; week < 8; week++) {
    for (let i = 0; i < 3; i++) {
      const item = plan(100 + i);
      ids.push(call("info_copy", B, { world_id: W, item_id: item, careful: week % 2 === 0 }).leak_id);
      copies++;
    }
    fails("info_copy", B, { world_id: W, item_id: leakItem }, /enough from you this week/);
    later(7 * DAY);
  }
  const copiesAudit = audit(B).filter((i) => i.kind === "copy");
  assert.strictEqual(copiesAudit.length, copies);
  copiesAudit.forEach((c) => { assert.ok(c.chance >= 15 && c.chance <= 40, "chance " + c.chance); if (c.traced) traced++; });
  const traces = crewEvents().filter((e) => e.type === "insider_trace");
  assert.strictEqual(traces.length, traced);
  assert.ok(traced > 0 && traced < copies, "some copies leave traces, not all");
  traces.forEach((e) => { assert.strictEqual(e.visibility, "crew"); assert.ok(e.data.trace); assert.deepStrictEqual(e.actors, [X]); });
  // The Insider is never told whether they left a trace.
  assert.deepStrictEqual(Object.keys(call("info_copy", B, { world_id: W, item_id: leakItem })).sort(), ["leak_id", "ok"]);
});

test("the leak is used: the crew sees the detail and officers match it to the member's copy", () => {
  const leaks = plain(sandbox.insRead(nk, W, X)).leaks;
  const leakId = Object.keys(leaks).find((id) => leaks[id].item === leakItem);
  fails("leak_used", A, { world_id: W, crew: X, leak_id: leakId }, /Servers only/);
  fails("plan_variant_owner", A, { world_id: W, item_id: leakItem, detail: leaks[leakId].variant }, /Bad request/);   // not leaked yet
  assert.strictEqual(server("leak_used", { world_id: W, crew: X, leak_id: leakId }).used, true);
  assert.strictEqual(server("leak_used", { world_id: W, crew: X, leak_id: leakId }).used, false);
  assert.ok(crewEvents().some((e) => e.type === "insider_leak" && e.visibility === "crew"));
  fails("plan_variant_owner", C, { world_id: W, item_id: leakItem, detail: leaks[leakId].variant }, /leader and officers/);
  const who = call("plan_variant_owner", A, { world_id: W, item_id: leakItem, detail: leaks[leakId].variant });
  assert.strictEqual(who.user_id, B);
  assert.strictEqual(who.member, "crewman1");
  // Details that never leaked can't be used to probe members' copies.
  const other = call("plan_variant_get", C, { world_id: W, item_id: leakItem }).time;
  fails("plan_variant_owner", A, { world_id: W, item_id: leakItem, detail: other }, /Bad request/);
});

test("AC6: moderators audit every action; players can't", () => {
  const kinds = new Set(audit().map((i) => i.kind));
  ["offer", "answer", "copy", "leak_used", "offer_refused_by_wall"].forEach((kd) => assert.ok(kinds.has(kd), kd));
  fails("insider_audit", A, { world_id: W }, /./);
  assert.ok(audit(B).every((i) => i.user === B));
});

test("opting out clears open offers", () => {
  later(8 * DAY);
  call("insider_optout", D, { on: false });
  assert.ok(offer(D).ok);
  call("insider_optout", D, { on: true });
  assert.strictEqual(call("insider_offers", D).offers.length, 0);
});

console.log("ALL INSIDER TESTS PASSED (" + passed + ")");
