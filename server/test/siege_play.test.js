// DR-021 part 6b (D-1110): booking the week's siege server: only line-up crews, only while the slot is live, one
// server per World and week for both sides, the game server learns the line-up from its token and checks tickets.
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
[A, B, C, D, E].forEach((id) => call("character_create", id, { world_id: K }));
const holder = call("crew_create", A, { name: "Fort Keepers", join: "open" }).crew.crew_id;
call("crew_join", B, { crew_id: holder });
const ravens = call("crew_create", C, { name: "Ravens", join: "open" }).crew.crew_id;
call("crew_join", D, { crew_id: ravens });
// E has no crew. The Keepers already hold the Fort.
sandbox.siegeEdit(nk, K, (s) => { s.holder = holder; });
call("siege_signup", C, { world_id: K });
// Players' calls carry the server's env like real Nakama does, so their tickets are signed.
const play = (uid) => JSON.parse(rpc.siege_play({ env: SERVER_CTX.env, node: "t", userId: uid }, logger, nk, JSON.stringify({ world_id: K })));
const startsAt = call("siege_board", A, { world_id: K }).starts_at;

let token = "";
test("only line-up crews, and only while the slot is live", () => {
  fails("siege_play", E, { world_id: K }, /isn't in this week's siege/);
  fails("siege_play", A, { world_id: K }, /isn't on right now/);
  sandbox.__now = startsAt + MIN;
  assert.strictEqual(play(C).queued, true, "no free server yet");
});

test("both sides get the same one server; it runs in siege mode for the whole line-up", () => {
  hb("gs-1");
  hb("gs-2");
  const m = play(C).match;
  assert.strictEqual(m.mode, "siege");
  token = m.token;
  assert.ok(m.ticket.startsWith(C + "."));
  assert.strictEqual(play(A).match.token, token, "the defenders join the same server");
  assert.strictEqual(play(D).match.token, token);
  const beat = hb(m.host === "dev.example" && hb("gs-1").token === token ? "gs-1" : "gs-2");
  assert.strictEqual(beat.mode, "siege");
  assert.strictEqual(beat.humans, 4, "the whole line-up");
  assert.strictEqual(beat.case_id, K);
});

test("the game server reads the line-up by token and checks each ticket", () => {
  fails("siege_server", A, { token }, /Servers only/);
  assert.throws(() => srv("siege_server", { token: "nope0000" }), /No such siege/);
  const s = srv("siege_server", { token });
  assert.strictEqual(s.world_id, K);
  assert.strictEqual(s.state, "live");
  assert.deepStrictEqual(s.defend.map((x) => x.crew), [holder]);
  assert.deepStrictEqual(s.attack[0].members.sort(), [C, D].sort());
  const t = play(D).match.ticket;
  const who = srv("siege_who", { token, tickets: [t, C + ".forged", "", t.replace(D, A)] });
  assert.deepStrictEqual(who.users, [D, "", "", ""], "forged or swapped tickets give nobody");
});

test("a server that went away: the next player books a fresh one, which resumes from the checkpoint", () => {
  srv("siege_checkpoint", { world_id: K, week: startsAt, state: { phase: "courtyard", stage_time: 30, props: {}, tower_hold: {} } });
  sandbox.__now += 2 * MIN;
  hb("gs-3");   // only gs-3 keeps checking in; gs-1 and gs-2 go stale
  sandbox.__now += 20 * 1000;
  hb("gs-3");
  sandbox.__now += 20 * 1000;
  hb("gs-3");
  const m = play(A).match;
  assert.ok(m && m.token !== token, "a new server");
  assert.strictEqual(srv("siege_server", { token: m.token }).resume.phase, "courtyard");
});

test("after the result nobody books again", () => {
  srv("siege_result", { world_id: K, week: startsAt, winner_crew: "", phase: "tower", players: [{ user_id: A }] });
  fails("siege_play", A, { world_id: K }, /isn't on right now/);
});

console.log(passed + " passed");
