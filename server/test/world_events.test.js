// SYS-W14: event log visibility (public, crew, private, staff), recap card / full sequence with translated texts,
// no personal data, 90-day retention with daily summaries, deletion scrubs ids.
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
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
nk.accountDeleteId = () => {};
const DAY = 24 * 60 * 60 * 1000;
const worldReport = (world, players) => server("match_result", { match_id: "wm" + (++mid), mode: "last_call", teams: 6, duration_s: 960,
  players: players || [P(A, 0), P(B, 1)], world });
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
const rats = call("crew_create", C, { name: "Pier Rats", join: "open" }).crew.crew_id;
const ev = (uid) => call("world_events", uid, { world_id: "kalapur" }).events;

test("AC2: each read shows only what the caller may see (public / crew / staff)", () => {
  call("world_recap", A, { world_id: "kalapur" });                       // A starts being "seen" now
  worldReport({ world_id: "kalapur", turf: [{ district: "docks", crew: owls, delta: 20 }], clues: [{ clue_id: "k1", crew: owls }], heat: [{ crew: owls, delta: 10 }] });
  server("world_tick", { world_id: "kalapur" });
  const a = ev(A).map((e) => e.type);
  const c = ev(C).map((e) => e.type);
  assert.deepStrictEqual(a, ["turf", "clue", "heat"], "A's crew sees its own clue and Heat; nobody sees the tick");
  assert.deepStrictEqual(c, ["turf"], "another crew sees only the public turf event");
  const staff = ev(ADMIN);
  assert.deepStrictEqual(staff.map((e) => e.type), ["turf", "clue", "heat", "tick"], "staff see everything");
  assert.ok(staff[0].data && staff[0].visibility === "public");
  assert.ok(!("data" in ev(A)[0]) && !("actors" in ev(A)[0]), "players never get raw data or ids");
  assert.strictEqual(ev(A)[0].text, "Dock Owls tightened their grip on docks.");
});

test("AC2: the visibility rule for every level, including private", () => {
  const v = (e, me, crew, admin) => sandbox.wldVisible(e, me, crew, admin);
  assert.deepStrictEqual([v({ visibility: "public" }, A, "", false), v({ visibility: "crew", actors: ["c1"] }, A, "c1", false),
    v({ visibility: "crew", actors: ["c1"] }, A, "c2", false), v({ visibility: "private", actors: [A] }, A, "", false),
    v({ visibility: "private", actors: [A] }, C, "", false), v({ visibility: "staff" }, A, "c1", false), v({ visibility: "staff" }, ADMIN, "", true),
    v({ visibility: "public", rolled_back: true }, A, "", false)], [true, true, false, true, false, false, true, false]);
});

test("AC1: no chat, private messages, dating data or personal data in events", () => {
  const all = Object.values(store).filter((o) => o.collection === "world_events" && o.value.seq).map((o) => JSON.stringify(o.value)).join(" ");
  for (const bad of ["text", "message", "chat", "date", "bio", "username", "phone", "first_name"]) {
    assert.ok(!all.includes('"' + bad + '"'), "event field " + bad);
  }
});

test("AC3: away 2+ days → a card of at most 6 items, own crew first; translated; fast", () => {
  sandbox.__now += 3 * DAY;
  for (let i = 0; i < 8; i++) worldReport({ world_id: "kalapur", turf: [{ district: "market" + i, crew: rats, delta: 5 }] });
  worldReport({ world_id: "kalapur", turf: [{ district: "harbour", crew: owls, delta: 30 }] });
  sandbox.__now += 3 * DAY;
  const t0 = Date.now();
  const r = call("world_recap", A, { world_id: "kalapur" });
  assert.ok(Date.now() - t0 < 300);
  assert.strictEqual(r.mode, "card");
  assert.strictEqual(r.items.length, 6);
  assert.strictEqual(r.items[0].text, "Dock Owls tightened their grip on harbour.", "own crew and the biggest change first");
  assert.deepStrictEqual(call("world_recap", A, { world_id: "kalapur" }).mode, "none", "now marked as back");
  call("language_set", C, { lang: "hi" });
  call("world_recap", C, { world_id: "kalapur" });
  sandbox.__now += 3 * DAY;
  worldReport({ world_id: "kalapur", turf: [{ district: "fort", crew: rats, delta: 9 }] });
  sandbox.__now += 3 * DAY;
  assert.strictEqual(call("world_recap", C, { world_id: "kalapur" }).items[0].text, "Pier Rats ने fort पर अपनी पकड़ मज़बूत की।");
});

test("AC3: away 14+ days → the full 'While you were gone' sequence, in order", () => {
  sandbox.__now += 15 * DAY;
  worldReport({ world_id: "kalapur", turf: [{ district: "temple", crew: owls, delta: 5 }] });
  worldReport({ world_id: "kalapur", turf: [{ district: "temple", crew: rats, delta: 2 }] });
  const r = call("world_recap", A, { world_id: "kalapur" });
  assert.strictEqual(r.mode, "full");
  assert.deepStrictEqual(r.items.slice(-2).map((x) => x.text), ["Dock Owls tightened their grip on temple.", "Pier Rats tightened their grip on temple."]);
});

test("rolled-back events disappear from players' logs, but staff still see them", () => {
  worldReport({ world_id: "kalapur", turf: [{ district: "canal", crew: rats, delta: 40 }] }, [P(E, 0), P(F, 1)]);
  call("world_rollback", ADMIN, { world_id: "kalapur", user_id: E, reason: "cheat" });
  assert.ok(!ev(C).some((e) => e.text.includes("canal")));
  assert.ok(ev(ADMIN).some((e) => e.rolled_back === true));
});

test("retention: detailed events 90 days, then a daily summary forever; deletion removes the player's id", () => {
  call("account_delete", B, { confirm: "DELETE" });
  const withB = Object.values(store).filter((o) => o.collection === "world_events" && JSON.stringify(o.value).includes(B));
  assert.strictEqual(withB.length, 0, "no event mentions B any more");
  const before = Object.values(store).filter((o) => o.collection === "world_events").length;
  sandbox.__now += 91 * DAY;
  let r = server("maintenance_run", { pages: 20 });
  while (!r.done) r = server("maintenance_run", { step: r.step, cursor: r.cursor, pages: 20 });
  const after = Object.values(store).filter((o) => o.collection === "world_events").length;
  assert.ok(before > 10 && after === 0, `${before} → ${after}`);
  const daily = Object.values(store).filter((o) => o.collection === "world_daily");
  const turf = daily.reduce((n, o) => n + Number(o.value.counts.turf || 0), 0);
  assert.ok(daily.length >= 2 && turf >= 10, "summaries kept");
});

console.log(`world events: ${passed} tests passed`);
