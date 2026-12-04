// DR-055 (D-1091): a crew books its heist on a game server; the server fetches the layout; the signed report pays.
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).map((key) => ({ value: clone(store[key].value), version: store[key].version })) }),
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
const MIN = 60 * 1000, HOUR = 60 * MIN, DAY = 24 * HOUR;
// Start on a day boundary: 20:00 IST = 14:30 UTC.
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
const W = () => plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
const state = () => call("night_state", A, { world_id: "kalapur" });
const srv = (name, body) => call(name, "", body);   // the game server (no user)
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, st) => JSON.parse(rpc.server_heartbeat(SERVER_CTX, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: st || "idle", players: 0, cert: CERT })));
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: "kalapur" }));
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
[B, C].forEach((id) => call("crew_join", id, { crew_id: owls }));
const bank = () => plain(sandbox.bankRead(nk, "kalapur", owls)) || {};
const play = (uid, target, extra) => call("heist_play", uid, Object.assign({ world_id: "kalapur", target: target || "museum" }, extra || {}));
const hsReport = (token, who, success, path) => server("match_result", { match_id: "hs-" + token.substring(0, 8), token, mode: "heist",
  duration_s: 600, players: who.map((id) => ({ user_id: id, team: 0, alive_s: 600 })), heist: { success, path: path || "quiet" } });
const targets = () => call("heist_targets", A, { world_id: "kalapur" }).targets;

let token = "";
test("a heist is a crew job: no crew, no booking; no free server, queued", () => {
  fails("heist_play", D, { world_id: "kalapur", target: "museum" }, /Join a crew/);
  fails("heist_play", A, { world_id: "kalapur", target: "nowhere" }, /Bad request/);
  assert.strictEqual(play(A).queued, true);
});

test("the crew's members all get the same game server; it runs in heist mode for that target", () => {
  hb("gs-1");
  const m = play(A).match;
  assert.strictEqual(m.mode, "heist");
  token = m.token;
  assert.ok(m.ticket && m.host === "dev.example");
  assert.strictEqual(play(B).match.token, token, "a crew mate joins the same server");
  assert.strictEqual(play(C).match.token, token);
  const beat = hb("gs-1");
  assert.strictEqual(beat.mode, "heist");
  assert.strictEqual(beat.humans, 3);
  assert.strictEqual(beat.case_id, "museum", "the server learns the target");
});

test("only the game server gets the layout (guards, keycards, twists)", () => {
  fails("heist_server", A, { token }, /Servers only/);
  const sv = srv("heist_server", { token });
  assert.strictEqual(sv.target, "museum");
  assert.strictEqual(sv.layout.template, "museum");
  assert.ok(sv.layout.guards.length >= 1 && sv.layout.twists.length >= 1);
  assert.throws(() => srv("heist_server", { token: "nope-not-a-token" }), /No such heist/);
});

test("the signed report pays the crew bank from the crew's own humans; the target cools down", () => {
  const dirty0 = Number(bank().dirty || 0);
  hsReport(token, [A, B, C, D], true, "quiet");
  assert.ok(Number(bank().dirty || 0) > dirty0, "dirty money in the crew bank");
  const t = targets().find((x) => x.target === "museum");
  assert.strictEqual(t.ready, false);
  assert.strictEqual(t.security, 1);
  fails("heist_play", A, { world_id: "kalapur", target: "museum" }, /cooling down/);
  assert.throws(() => srv("heist_server", { token }), /No such heist/, "the booking ends with the report");
  const dirty1 = Number(bank().dirty || 0);
  hsReport(token, [A, B, C], true, "quiet");
  assert.strictEqual(Number(bank().dirty || 0), dirty1, "the same report twice pays once");
});

test("fewer than 3 of the crew's humans: nothing is paid and the target stays ready", () => {
  hb("gs-1", "ended"); later(31000); hb("gs-1");
  const m = play(A, "cargo_ship").match;
  const dirty0 = Number(bank().dirty || 0);
  hsReport(m.token, [A, B, D], true, "loud");   // D is not in the crew
  assert.strictEqual(Number(bank().dirty || 0), dirty0);
  assert.strictEqual(targets().find((x) => x.target === "cargo_ship").ready, true);
});

test("AC8: what the crew left behind becomes a crime scene for the police; a clean job leaves none", () => {
  hb("gs-1", "ended"); later(31000); hb("gs-1");
  const m = play(A, "jewellery_exchange").match;
  const ev = (by, kind, at, room) => ({ type: "heist_evidence", by, kind, at, room });
  server("match_result", { match_id: "hs-" + m.token.substring(0, 8), token: m.token, mode: "heist", duration_s: 600,
    players: [A, B, C].map((id) => ({ user_id: id, team: 0, alive_s: 600 })), heist: { success: true, path: "loud" },
    events: [ev(A, "casing", 100, 3), ev(B, "camera", 40, 1), ev(C, "print", 120, 6), ev(A, "nonsense", 1, 1), ev(D, "camera", 5, 1)] });
  const scenes = plain(sandbox.heistCrimeScenes(nk, "kalapur"));
  const sc = scenes.find((x) => x.target === "jewellery_exchange");
  assert.ok(sc, "a crime scene is kept");
  assert.strictEqual(sc.crime, "heist");
  assert.strictEqual(sc.crew, owls);
  assert.deepStrictEqual(sc.items.map((i) => [i.type, i.suspect]), [["casing", A], ["camera", B], ["print", C]],
    "only known kinds, only the crew's own players");
  assert.ok(sc.items.every((i) => i.quality > 0 && i.at <= sandbox.__now && i.at >= sc.at));
  assert.strictEqual(sc.items[1].quality, 90, "a camera clip is the best evidence");
  // A clean job (no evidence events): no scene.
  hb("gs-1", "ended"); later(31000); hb("gs-1");
  const before = plain(sandbox.heistCrimeScenes(nk, "kalapur")).length;
  const m2 = play(A, "syndicate_warehouse").match;
  hsReport(m2.token, [A, B, C], true, "quiet");
  assert.strictEqual(plain(sandbox.heistCrimeScenes(nk, "kalapur")).length, before, "Smooth: nothing for the police");
});

test("DR-057: every door panel a crew member hacked gives them hacker XP, once per report", () => {
  hb("gs-1", "ended"); later(31000 + 3 * 24 * 3600 * 1000); hb("gs-1");
  const charOf = (id) => plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: id }])[0].value);
  const xp = (id) => Number((((charOf(id).lives || {}).xp) || {}).hacker || 0);
  const m = play(A, "museum").match;
  const ranks = srv("heist_server", { token: m.token }).hackers;
  assert.deepStrictEqual(ranks, { [A]: 1, [B]: 1, [C]: 1 }, "AC6: the crew's hacker ranks go to the game server, nobody else's");
  const a0 = xp(A), b0 = xp(B);
  const hk = (by) => ({ type: "heist_hack", by, panel: "vault", security: 1, seconds: 31 });
  const rep = { match_id: "hs-" + m.token.substring(0, 8), token: m.token, mode: "heist", duration_s: 600,
    players: [A, B, C].map((id) => ({ user_id: id, team: 0, alive_s: 600 })), heist: { success: false, path: "loud" },
    events: [hk(A), hk(A), hk(D)] };
  server("match_result", rep);
  assert.strictEqual(xp(A), a0 + 180, "two panels, 90 XP each, even on a failed job");
  assert.strictEqual(xp(B), b0, "no hack, no XP");
  server("match_result", rep);
  assert.strictEqual(xp(A), a0 + 180, "a retried report pays nothing new");
});

console.log(passed + " passed");
