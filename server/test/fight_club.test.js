// DR-019 part 3 (D-1116): fight nights on a game server: booking one open night per World, the server learning who each
// ticket is with their rating, and the signed report paying the purse share, fighter XP, Heat, titles and ratings once.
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
const srv = (name, body) => JSON.parse(rpc[name](SERVER_CTX, logger, nk, JSON.stringify(body || {})));
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, st) => JSON.parse(rpc.server_heartbeat(SERVER_CTX, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: st || "idle", players: 0, cert: CERT })));
const K = "kalapur";
call("world_create", ADMIN, { world_id: K, name: "Kalapur" });
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: K }));
// Players' calls carry the server's env like real Nakama does, so their tickets are signed.
const play = (uid, world) => JSON.parse(rpc.fight_night_play({ env: SERVER_CTX.env, node: "t", userId: uid }, logger, nk,
  JSON.stringify({ world_id: world || K })));
const char = (uid) => plain(sandbox.wldChar(nk, uid, K));

let token = "";
test("one open fight night per World; everyone with a character can go down", () => {
  assert.ok(play(A).queued, "no server yet");
  hb("gs1");
  const a = play(A);
  assert.strictEqual(a.match.mode, "fight_club");
  token = a.match.token;
  assert.ok(a.match.ticket.startsWith(A + "."));
  assert.strictEqual(play(B).match.token, token, "the second fighter joins the same night");
  assert.strictEqual(play(A).match.token, token, "asking again gives the same night");
  assert.throws(() => play(E), /character/);
  const beat = hb("gs1");
  assert.strictEqual(beat.mode, "fight_club");
  assert.strictEqual(beat.humans, 16, "the server waits for up to 16 fighters");
  // After the gathering window a newcomer gets a new night on another server.
  later(4 * MIN);
  hb("gs1", "in_match");
  hb("gs2");
  const c = play(C);
  assert.notStrictEqual(c.match.token, token);
  assert.strictEqual(play(A).match.token, token, "A is still in tonight's first bracket (a reconnect)");
});

test("the game server learns who each ticket is, with their rating", () => {
  const who = srv("fight_night_who", { token, tickets: [ticketFor(A, token), ticketFor(B, token), ticketFor(D, token), "junk"] });
  assert.deepStrictEqual(who.fighters, [{ user: A, rating: 1000 }, { user: B, rating: 1000 }, {}, {}], "D wasn't booked for this night");
  assert.throws(() => call("fight_night_who", A, { token, tickets: [] }), /Servers only/);
  assert.throws(() => srv("fight_night_who", { token: "nope0000", tickets: [] }), /No such fight night/);
});

const F_ = (placing, fought, won, extra) => Object.assign({ placing, fought, won, kos: 0, fouls: 0, won_h: 0, lost_h: 0, titles: [] }, extra || {});
const report = (tok, players, size) => server("match_result", { match_id: "fc-" + (++mid), mode: "fight_club", token: tok, duration_s: 600,
  players, fight_club: { size: size || 8, humans: players.length } });

test("the report pays the purse share, XP, Heat, titles and ratings once", () => {
  const before = { a: char(A).money || 0, b: char(B).money || 0 };
  report(token, [
    { user_id: A, team: 100, fight: F_(1, 3, 3, { kos: 2, won_h: 1, titles: ["Iron Jaw", "Bogus"] }) },
    { user_id: B, team: 101, fight: F_(2, 3, 2, { lost_h: 1 }) },
  ]);
  // 2 people of 8: the purse is 2,000 × 25 % = 500; the champion gets half, the runner-up a quarter.
  assert.strictEqual((char(A).money || 0) - before.a, 250);
  assert.strictEqual((char(B).money || 0) - before.b, 125);
  const fa = char(A).fight;
  assert.strictEqual(fa.rating, 1016, "a win against a person");
  assert.deepStrictEqual(fa.titles, ["Iron Jaw"], "unknown titles are dropped");
  assert.strictEqual(fa.nights, 1);
  assert.strictEqual(char(B).fight.rating, 988);
  assert.ok(Number(char(A).lives.xp.fighter) >= 3 * 100 + 3 * 30, "fight_won and fight_fought XP");
  assert.strictEqual(char(A).heat_p.points, 6, "+2 Heat a bout");
  // The same night again pays nothing (the booking is gone).
  report(token, [{ user_id: A, team: 100, fight: F_(1, 3, 3) }]);
  assert.strictEqual(char(A).fight.nights, 1);
  assert.deepStrictEqual(call("fight_profile", A, { world_id: K }), { rating: 1016, titles: ["Iron Jaw"], nights: 1, bouts: 3, wins: 3 });
});

test("impossible lines, strangers and fouls pay nothing", () => {
  const c = play(C);
  const t2 = c.match.token;
  const d = play(D);
  assert.strictEqual(d.match.token, t2);
  const before = char(C).money || 0;
  report(t2, [
    { user_id: C, team: 100, fight: F_(1, 2, 3) },                       // won more than fought
    { user_id: D, team: 101, fight: F_(2, 2, 1, { fouls: 1 }) },          // thrown out for a foul: Heat, no purse
    { user_id: A, team: 102, fight: F_(3, 1, 0) },                        // not booked for this night
  ]);
  assert.strictEqual((char(C).money || 0) - before, 0);
  assert.ok(!char(C).fight, "the bad line counts for nothing");
  assert.strictEqual(char(D).fight.rating, 975, "−25 for a foul");
  assert.strictEqual(char(D).heat_p.points, 2 * 2 + 10);
  assert.strictEqual(char(D).money || 0, 0);
  assert.strictEqual(char(A).fight.nights, 1, "A wasn't in that bracket");
});

test("nobody in jail goes to a fight", () => {
  sandbox.socCharEdit(nk, B, K, (v) => { v.jail = { until: sandbox.__now + HOUR }; });
  assert.throws(() => play(B), /jail/);
});

console.log(passed + " passed");
