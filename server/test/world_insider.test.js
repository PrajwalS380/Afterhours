// DR-065 (D-1121): handlers, information items, traces and marked plans. Offer rate and opt-out, the leak cap,
// traces in the crew log, per-member plan versions, canaries, trust, the wall from dating and private data, audit.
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
[B, C, D].forEach((id) => call("crew_join", id, { crew_id: owls }));
call("crew_role", A, { user: B, role: "officer" });
call("crew_create", E, { name: "Lone Wolf", join: "invite" });
const pin = () => call("crew_plan_pin", A, { target: "job", start_at: sandbox.__now + 2 * HOUR, note: "Back door at the docks",
  slots: [{ role: "scout", note: "watch the gate" }, { role: "carrier" }, { role: "driver" }] }).plan;
const offer = (id) => call("insider_offer", id, { world_id: W });
const answer = (id, o, a) => call("insider_answer", id, { world_id: W, offer_id: o, answer: a });
const tasks = (id) => call("insider_tasks", id, { world_id: W });
const view = (id) => call("plan_variant_get", id, { world_id: W });
const copy = (id, kind) => call("info_copy", id, { world_id: W, kind: kind || "plan" });
const board = (id) => call("insider_board", id, { world_id: W });
const events = (type) => Object.values(store).filter((o) => o.collection === "world_events").map((o) => plain(o.value)).filter((e) => e.type === type);
// uuidv4 here ends in a decimal counter read as hex; pick a counter whose hex value % 100 is the wanted roll.
const rollTo = (want) => { for (let i = n + 1; ; i++) { if (parseInt(String(i).padStart(12, "0").slice(-8), 16) % 100 === want) { n = i - 1; return; } } };

test("AC1: one offer a week, and none at all once switched off or without a real crew", () => {
  assert.strictEqual(offer(E).reason, "no_crew", "a crew of one has no Insider");
  const o = offer(C).offer;
  assert.ok(o && o.handler && o.ask && o.pay > 0 && o.risk.includes("trace"));
  assert.strictEqual(offer(C).offer.id, o.id, "the same offer all week");
  answer(C, o.id, "refuse");
  assert.strictEqual(offer(C).offer, null, "refused: nothing more this week");
  fails("insider_answer", C, { world_id: W, offer_id: o.id, answer: "accept" }, /isn't open/);
  later(7 * DAY);
  assert.ok(offer(C).offer.id !== o.id, "a new week, a new offer");
  assert.deepStrictEqual(call("insider_prefs", D, { offers: false }), { offers: false });
  assert.strictEqual(offer(D).reason, "off");
  call("insider_prefs", D, { offers: true });
});

test("the Insider's tasks come from real crew activity, and every one passes the wall", () => {
  const o = offer(C).offer;
  assert.strictEqual(answer(C, o.id, "accept").status, "insider");
  assert.deepStrictEqual(tasks(C).tasks, []);
  const plan = pin();
  const t = tasks(C);
  assert.deepStrictEqual(t.tasks.map((x) => x.kind), ["plan", "plant_tracker", "open_door"]);
  assert.strictEqual(t.leaks_left_week, 3);
  assert.ok(t.tasks.every((x) => !/phone|number|instagram|name|date|partner/i.test(x.text)), "AC7: never real-world info");
  assert.ok(plan.id);
});

test("AC5: the wall — dating, partners, matches and private chats are never part of the spy game", () => {
  for (const kind of ["date", "partner", "slow_reveal", "private_chat", "matches", "phone_number", "real_name", "photo", "dm"]) {
    fails("info_copy", C, { world_id: W, kind }, /never part of the spy game/);
  }
  fails("info_copy", C, { world_id: W, kind: "vault" }, /Bad request/);
  assert.throws(() => server("insider_report", { world_id: W, user_id: C, task: "partner_vault", match_id: "m1" }), /never part/);
});

test("AC4: a marked plan shows each member a different meeting point, with nothing marking it", () => {
  const seen = [A, B, C, D].map((id) => view(id));
  const meets = seen.map((x) => x.meet.place + "|" + x.meet.minutes_before);
  assert.strictEqual(new Set(meets).size, 4, "one version per member");
  assert.deepStrictEqual(Object.keys(seen[0].meet).sort(), ["minutes_before", "place"]);
  assert.deepStrictEqual(Object.keys(seen[2].plan).sort(), Object.keys(seen[0].plan).sort(), "the same shape for everyone");
  // Uniqueness holds for a full crew of 30 too.
  const ids = Array.from({ length: 30 }, (_, i) => u(200 + i));
  const all = ids.map((id) => JSON.stringify(sandbox.insiderMeet("plan-x", ids, id, false)));
  assert.strictEqual(new Set(all).size, 30);
});

test("copying needs the planning table; a trace names the Insider in the crew's log", () => {
  later(11 * MIN);
  fails("info_copy", C, { world_id: W, kind: "plan" }, /Open the planning table/);
  view(C);
  rollTo(5);                                       // under the 40 % chance of a new Insider
  const r = copy(C);
  assert.deepStrictEqual([r.traced, r.paid > 0, r.leaks_left_week], [true, true, 2]);
  fails("info_copy", C, { world_id: W, kind: "plan" }, /already passed/);
  const tr = events("insider_trace");
  assert.strictEqual(tr.length, 1);
  assert.strictEqual(tr[0].visibility, "crew");
  assert.ok(tr[0].actors.includes(owls) && tr[0].data.user === C, "AC2: evidence the crew can use");
  const b = board(B);
  assert.strictEqual(b.leaks.length, 1);
  assert.strictEqual(b.leaks[0].how, "trace");
  assert.strictEqual(b.leaks[0].source.user_id || b.leaks[0].source.id, C);
  assert.ok(b.views.some((x) => (x.user.user_id || x.user.id) === C), "who opened the plan board, and when");
  fails("insider_board", D, { world_id: W }, /leaders and officers/);
});

test("an untraced copy of an unmarked plan shows only the detail; a marked one names its viewer", () => {
  call("crew_plan_cancel", A, {});
  const p2 = pin();
  call("insider_mark_plan", B, { world_id: W });
  later(MIN);
  view(C);
  rollTo(90);
  const r = copy(C);
  assert.strictEqual(r.traced, false);
  const leak = board(A).leaks.slice(-1)[0];
  assert.strictEqual(leak.how, "marked_plan");
  assert.strictEqual(leak.source.user_id || leak.source.id, C, "the version leaked was shown to one member");
  assert.strictEqual(leak.meet.place, view(C).meet.place);
  assert.ok(p2.id);
});

test("AC3: three leaks a week", () => {
  // A war target to leak: the crew goes to war.
  const war = { id: "w1", world: W, attacker: owls, defender: "other", state: "active" };
  nk.storageWrite([{ collection: "world_state", key: W + "_war_w1", userId: SYS, value: war }, { collection: "world_state", key: W + "_wars", userId: SYS, value: { open: ["w1"], recent: [], pairs: {}, protection: {} } }]);
  assert.ok(tasks(C).tasks.some((x) => x.kind === "war_target"));
  rollTo(90);
  assert.strictEqual(copy(C, "war_target").leaks_left_week, 0);
  assert.throws(() => server("insider_report", { world_id: W, user_id: C, task: "open_door", match_id: "m9" }), /enough for this week/);
  later(7 * DAY + MIN);
  rollTo(90);
  assert.strictEqual(server("insider_report", { world_id: W, user_id: C, task: "open_door", match_id: "m9" }).ok, true, "a game server validates in-match tasks");
  fails("insider_report", C, { world_id: W, user_id: C, task: "open_door", match_id: "m10" }, /Servers only/);
});

test("canaries: a suspect sees a fake plan; counter-intel is limited and rate-limited", () => {
  pin();                                           // the last plan lapsed during the week that went by
  fails("insider_canary", C, { world_id: W, suspect: D }, /leaders and officers/);
  call("insider_canary", A, { world_id: W, suspect: C });
  const fake = view(C);
  const real = view(D);
  assert.notStrictEqual(fake.plan.target, real.plan.target, "the fake plan");
  assert.deepStrictEqual(Object.keys(fake.plan).sort(), Object.keys(real.plan).sort(), "it looks like any other");
  rollTo(90);
  copy(C);
  const leak = board(A).leaks.slice(-1)[0];
  assert.strictEqual(leak.how, "canary");
  assert.strictEqual(leak.source.user_id || leak.source.id, C);
  call("insider_canary", B, { world_id: W, suspect: D });
  fails("insider_canary", A, { world_id: W, suspect: B }, /2 times this week/);
  call("insider_mark_plan", A, { world_id: W });
  call("insider_mark_plan", A, { world_id: W });     // the same plan twice uses one
  for (let i = 0; i < 2; i++) {
    call("crew_plan_cancel", A, {});
    pin();
    call("insider_mark_plan", A, { world_id: W });
  }
  call("crew_plan_cancel", A, {});
  pin();
  fails("insider_mark_plan", A, { world_id: W }, /3 times this week/);
});

test("trust: new members see less of the plan", () => {
  call("crew_join", F, { crew_id: owls });
  const t = call("trust_score", F, { world_id: W });
  assert.strictEqual(t.limited, true);
  const v = view(F);
  assert.strictEqual(v.plan.limited, true);
  assert.strictEqual(v.plan.note, "");
  assert.ok(v.plan.slots.every((s) => s.note === ""));
  assert.strictEqual(view(A).plan.note, "Back door at the docks", "the leader sees everything");
  assert.ok(call("trust_score", A, { world_id: W }).trust > t.trust);
});

test("telling the crew: a double agent, and the crew hears about it", () => {
  later(7 * DAY);
  const o = offer(D).offer;
  assert.strictEqual(answer(D, o.id, "tell_crew").status, "double");
  const ev = events("insider_reported");
  assert.strictEqual(ev.length, 1);
  assert.ok(ev[0].actors.includes(owls));
  assert.strictEqual(call("insider_quit", D, { world_id: W }).status, "none");
});

test("AC6: moderators can audit every Insider action", () => {
  fails("insider_audit", A, { world_id: W }, /./);
  const items = call("insider_audit", ADMIN, { world_id: W }).items;
  const actions = items.map((x) => x.action);
  ["answer", "leak", "mark_plan", "canary", "quit"].forEach((a) => assert.ok(actions.includes(a), a));
  assert.ok(events("insider_action").every((e) => e.visibility === "staff"));
});

console.log("world insider: " + passed + " passed");
