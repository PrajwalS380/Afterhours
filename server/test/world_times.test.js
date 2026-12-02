// DR-012: the Kalapur Times. Public events only (AC1), one edition a day (AC2), personal lines for the reader only
// (AC3), templates in 3 languages (AC4), wake-up push with consent, once a day, never in quiet hours (AC5), no guilt
// wording (AC6), built by the resumable maintenance (AC7), editions deleted after 30 days (AC8).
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
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
nk.accountDeleteId = () => {};
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "street" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);      // 8 PM IST: the Prime Night starts
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E].forEach((id) => call("character_create", id, { world_id: W }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: owls });
const rats = call("crew_create", C, { name: "Pier Rats", join: "open" }).crew.crew_id;
const report = (world) => server("match_result", { match_id: "tm" + (++mid), mode: "last_call", teams: 2, duration_s: 900,
  players: [P(A, 0), P(C, 1)], world: Object.assign({ world_id: W }, world) });
const append = (e) => sandbox.wldAppend(nk, W, [Object.assign({ at: sandbox.__now, by: "test" }, e)]);
const runAll = () => {
  let r = { step: "", cursor: "" };
  let calls = 0;
  do { r = call("maintenance_run", ADMIN, { step: r.step, cursor: r.cursor, pages: 5 }); calls++; } while (!r.done && calls < 200);
};
const times = (id, body) => call("times_get", id, Object.assign({ world_id: W }, body || {}));
const editions = () => Object.keys(store).filter((k) => k.startsWith("world_times/"));

// The evening's events.
later(10 * 60 * 1000);
report({ turf: [{ district: "docks", crew: owls, delta: 20 }], points: [{ point: "pier4_depot", crew: rats }] });
append({ type: "bounty_placed", visibility: "public", actors: [D], data: { bounty: "b1", amount: 700 } });
append({ type: "bounty_claimed", visibility: "public", actors: [E], data: { kind: "arrest" } });
append({ type: "player_heat", visibility: "private", actors: [A], data: { crime: "robbery", secret_note: "PRIVATE-HEAT" } });
append({ type: "clue", visibility: "crew", actors: [owls], data: { clue_id: "c9", crew: owls } });
nk.storageWrite([{ collection: "world_state", key: W + "_bounties", userId: SYS, value: { items: [{ id: "b1", target: D, placer: E, amount: 700, at: sandbox.__now, expires: sandbox.__now + 3 * DAY, status: "open" }] } }]);
sandbox.__now = Date.UTC(2026, 11, 5, 16, 31, 0);      // 10:01 PM IST: the Prime Night is over

test("AC7 / AC2: the nightly maintenance builds one edition per World per day; running it again changes nothing", () => {
  assert.strictEqual(times(A).headlines.length, 0, "not built yet");
  runAll();
  assert.deepStrictEqual(editions(), ["world_times/" + SYS + "/kalapur_2026-12-05"]);
  const v1 = store[editions()[0]].version;
  runAll();
  assert.strictEqual(store[editions()[0]].version, v1, "resumable: no second edition, no rewrite");
  fails("times_get", F, { world_id: W }, /character/, "only the World's players");
});

test("AC1: only public events; no chats, private Heat, crew clues or ids", () => {
  const t = times(B);
  const all = JSON.stringify(t);
  const pub = JSON.stringify(t.headlines) + t.tonight + JSON.stringify(store[editions()[0]].value);
  assert.ok(t.headlines.includes("Pier Rats took Pier 4 Depot."));
  assert.ok(t.headlines.includes("Dock Owls tightened their grip on docks."));
  assert.ok(t.headlines.includes("A bounty was put on street3."));
  assert.ok(t.headlines.includes("Police arrested street4."));
  assert.ok(!/PRIVATE-HEAT|robbery|clue/i.test(pub), "private and crew events stay out of the edition");
  assert.ok(t.mine.includes("Dock Owls secured a clue."), "a crew's own clue only in its members' personal lines");
  [A, B, C, D, E, owls, rats].forEach((id) => assert.ok(!all.includes(id), "no ids in what players get"));
});

test("AC3: personal highlights only for that reader", () => {
  const d = times(D);
  assert.ok(d.mine.includes("You made the Times tonight.") && d.mine.includes("There is a bounty of 700 on you."));
  const a = times(A);
  assert.ok(!a.mine.some((x) => /bounty|made the Times/.test(x)));
  assert.ok(a.mine.some((x) => /Dock Owls/.test(x)), "your crew's night");
  assert.ok(!times(C).mine.some((x) => /Dock Owls/.test(x)));
});

test("AC4: templates render in en, hi and Hinglish; tonight's event is named", () => {
  call("language_set", B, { lang: "hi" });
  const hi = times(B);
  assert.ok(hi.headlines.includes("Pier Rats ने Pier 4 Depot पर कब्ज़ा किया।"));
  assert.ok(/^आज की प्राइम नाइट: /.test(hi.tonight));
  call("language_set", B, { lang: "hinglish" });
  assert.ok(times(B).headlines.includes("street3 par bounty rakhi gayi."));
  call("language_set", B, { lang: "en" });
  const texts = vm.runInContext("TIMES_TEXTS", sandbox);
  for (const k in texts) assert.ok(texts[k].en && texts[k].hi && texts[k].hinglish, k + " translated");
  assert.ok(/^Tonight's Prime Night: [a-z ]+ in [a-z_]+\.$/.test(times(A).tonight));
});

test("Edge cases: opt out of being named; blocked players are not named; quiet nights get rumours", () => {
  call("times_settings", D, { named: false });
  assert.ok(times(A).headlines.includes("A bounty was put on a crew member."));
  call("block_player", A, { target: E });
  assert.ok(times(A).headlines.includes("Police arrested a crew member."));
  assert.ok(times(B).headlines.includes("Police arrested street4."));
  sandbox.__now += DAY;                              // nothing happened the next evening
  runAll();
  const q = times(A);
  assert.strictEqual(q.headlines.length, 0);
  assert.strictEqual(q.rumours.length, 1);
  assert.ok(q.rumours[0].length > 10);
});

const pushes = [];
vm.runInContext("socPushSendText = function (nk, logger, env, to, throttle, title, silent) { __pushes.push({ to: to, title: title }); return 1; };", Object.assign(sandbox, { __pushes: pushes }));
const tick = () => server("world_tick", { world_id: W });

test("AC5 / AC6: one wake-up a day with consent, in the Prime Night's first hour, never in quiet hours; no guilt", () => {
  sandbox.__now = Date.UTC(2026, 11, 7, 14, 40, 0);   // 8:10 PM IST
  tick();
  assert.strictEqual(pushes.length, 0, "nobody opted in");
  fails("times_settings", F, { world_id: W, wake: true }, /character/);
  call("times_settings", A, { world_id: W, wake: true });
  call("times_settings", B, { world_id: W, wake: true });
  call("dnd_set", B, { dnd: true });
  tick();
  assert.deepStrictEqual(pushes.map((p) => p.to), [A], "B is in do-not-disturb");
  assert.ok(/^Kalapur is awake\. Tonight's Prime Night: /.test(pushes[0].title));
  later(20 * 60 * 1000);
  tick();
  assert.strictEqual(pushes.length, 1, "once a day");
  sandbox.__now = Date.UTC(2026, 11, 8, 16, 0, 0);    // the next day, 9:30 PM IST: not the first hour
  tick();
  assert.strictEqual(pushes.length, 1);
  sandbox.__now = Date.UTC(2026, 11, 9, 14, 31, 0);
  call("times_settings", A, { world_id: W, wake: false });
  tick();
  assert.strictEqual(pushes.length, 1, "consent withdrawn");
  const words = JSON.stringify(vm.runInContext("TIMES_TEXTS", sandbox)) + JSON.stringify(vm.runInContext("PUSH_TITLES", sandbox));
  assert.ok(!/streak|miss(ed|ing)? out|don't lose|last chance|hurry|come back/i.test(words), "no streak or guilt wording");
});

test("AC8: editions older than 30 days are deleted", () => {
  for (let i = 0; i < 33; i++) { sandbox.__now += DAY; runAll(); }
  const days = editions().map((k) => k.split("_").pop()).sort();
  assert.ok(days.length <= 31, "kept " + days.length);
  assert.ok(!days.includes("2026-12-05") && !days.includes("2026-12-06"));
});

test("Deletion: a player's id leaves every edition", () => {
  sandbox.__now += HOUR;
  append({ type: "bounty_placed", visibility: "public", actors: [C], data: { bounty: "b2", amount: 300 } });
  sandbox.__now += DAY;
  runAll();
  assert.ok(editions().some((k) => JSON.stringify(store[k].value).includes(C)));
  call("account_delete", C, { confirm: "DELETE" });
  assert.ok(!editions().some((k) => JSON.stringify(store[k].value).includes(C)));
});

console.log(`world times: ${passed} tests passed`);
