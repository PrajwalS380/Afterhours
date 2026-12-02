// B-19: Afterparty room: opt-in, real players of the match only, fixed emotes, blocks both ways, short-lived.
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
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms) unless a test stores a different gate.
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
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const u = (i) => "abababab-7777-7777-7777-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const report = (body) => JSON.parse(rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify(body)));
const later = (ms) => { sandbox.__now += ms; };
const progress = (uid) => call("progress_get", uid);
const mmr = (uid) => sandbox.socMmrOf(nk, uid).mmr;
const P = (id, team, placement, extra) => Object.assign({ user_id: id, team, placement }, extra || {});
let mid = 0;
const lc = (players, extra) => report(Object.assign({ match_id: "m" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players }, extra || {}));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const MIN = 60 * 1000;
const [F, G] = [6, 7].map(u);
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "party" + i }));
const roster = (id, ids) => report({ match_id: id, mode: "last_call", players: ids.map((x, i) => ({ user_id: x, team: Math.floor(i / 2) })) });
const join = (uid, id) => call("afterparty_join", uid, { match_id: id });
const get = (uid, id) => call("afterparty_get", uid, { match_id: id });
const react = (uid, id, emote, to) => { later(1600); return call("afterparty_react", uid, { match_id: id, emote, to }); };   // CON-002: 1.5 s between reactions
const names = (room) => room.members.map((m) => m.username).sort();

test("a room opens with the match report, only for its real players, and only if they join", () => {
  roster("ap1", [A, B, C, D]);
  assert.throws(() => join(E, "ap1"), /Room not found/, "not in this match");
  assert.throws(() => join(A, "nope"), /Room not found/);
  assert.throws(() => get(A, "ap1"), /Room not found/, "you see the room only after joining");
  const r = join(A, "ap1");
  assert.strictEqual(r.open, true);
  assert.strictEqual(r.closes_at, sandbox.__now + 3 * MIN);
  assert.deepStrictEqual(names(r), ["party0"], "people who didn't join aren't shown");
  join(B, "ap1");
  assert.deepStrictEqual(names(get(A, "ap1")), ["party0", "party1"]);
  assert.deepStrictEqual(Object.keys(get(A, "ap1").members[0]).sort(), ["avatar_id", "user_id", "username"], "no other details");
});

test("one player alone gets no room; a retried report keeps the first room", () => {
  roster("ap-solo", [A]);
  assert.throws(() => join(A, "ap-solo"), /Room not found/);
  roster("ap1", [A, B, C, D]);
  assert.deepStrictEqual(names(get(A, "ap1")), ["party0", "party1"]);
});

test("reactions are fixed emotes only, optionally to someone in the room", () => {
  react(A, "ap1", "gg");
  react(B, "ap1", "thanks", A);
  assert.throws(() => react(A, "ap1", "you are great"), /Pick one of the emotes/);
  assert.throws(() => react(A, "ap1", "wave", C), /isn't here/, "C didn't join");
  assert.throws(() => react(A, "ap1", "wave", A), /isn't here/);
  assert.throws(() => react(C, "ap1", "gg"), /Room not found/, "join first");
  const r = get(B, "ap1");
  assert.deepStrictEqual(r.reactions.map((x) => [x.from === A ? "A" : "B", x.emote, x.to === A ? "A" : x.to]), [["A", "gg", undefined], ["B", "thanks", "A"]]);
  assert.ok(r.emotes.indexOf("gg") >= 0);
});

test("blocks work both ways; muted people's reactions are hidden", () => {
  join(C, "ap1");
  react(C, "ap1", "clap");
  call("block_player", A, { target: C });
  assert.deepStrictEqual(names(get(A, "ap1")), ["party0", "party1"], "A no longer sees C");
  assert.deepStrictEqual(names(get(C, "ap1")), ["party1", "party2"], "C no longer sees A");
  assert.ok(get(C, "ap1").reactions.every((x) => x.from !== A && x.to !== A));
  assert.throws(() => react(C, "ap1", "wave", A), /isn't here/);
  call("mute_player", B, { target: C });
  assert.ok(get(B, "ap1").reactions.every((x) => x.from !== C), "muted");
  assert.ok(get(B, "ap1").members.some((m) => m.username === "party2"), "muting doesn't hide the person");
});

test("rate limit per player and room; leaving takes your reactions with you", () => {
  for (let i = 0; i < 29; i++) react(B, "ap1", "fire");
  assert.throws(() => react(B, "ap1", "fire"), /enough reactions/);
  call("afterparty_leave", B, { match_id: "ap1" });
  assert.throws(() => get(B, "ap1"), /Room not found/);
  assert.ok(get(A, "ap1").reactions.every((x) => x.from !== B));
});

test("the room closes after 3 minutes and is deleted a little later", () => {
  later(3 * MIN);
  assert.strictEqual(get(A, "ap1").open, false);
  assert.throws(() => react(A, "ap1", "gg"), /has ended/);
  assert.throws(() => join(D, "ap1"), /has ended/);
  later(11 * MIN);
  roster("ap2", [E, F]);                          // the next room cleans up old ones
  assert.throws(() => get(A, "ap1"), /Room not found/);
  assert.ok(!store["afterparty/00000000-0000-0000-0000-000000000000/ap1"]);
});

test("at most 12 people; the account gate and social restrictions keep people out", () => {
  const many = Array.from({ length: 14 }, (_, i) => u(100 + i));
  roster("ap3", many);
  many.slice(0, 12).forEach((id) => join(id, "ap3"));
  assert.throws(() => join(many[12], "ap3"), /full/);
  roster("ap4", [E, F]);
  nk.storageWrite([{ collection: "social", key: "bans", userId: F, value: { items: [{ id: "b", feature: "connections", until: 0 }] } }]);
  assert.throws(() => join(F, "ap4"), /account restriction/);
  nk.storageWrite([{ collection: "account", key: "gate", userId: E, value: { adult: false } }]);
  assert.throws(() => join(E, "ap4"), /Confirm your age/);
});

console.log("SOCIAL AFTERPARTY TESTS done (" + passed + ")");
