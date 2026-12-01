// B-21: Memory Book: shared matches and milestones, only for the connected pair, gone when they unlink.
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
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "mem" + i }));
// A and B are teammates (team 0) against C and D.
const together = (extra) => lc([P(A, 0, 1, Object.assign({ extracted: true, alive_s: 900, revives: 1 }, extra || {})),
  P(B, 0, 1, { extracted: true, alive_s: 900 }), P(C, 1, 2, { alive_s: 400 }), P(D, 1, 2, { alive_s: 400 })]);
const book = (uid, other) => call("memory_book", uid, { with: other });
const connect = (a, b) => { call("connection_request", a, { target: b }); return call("connection_request", b, { target: a }); };

test("no book before connecting; only the pair can open it", () => {
  together();
  together();
  assert.throws(() => book(A, B), /Not found/);
  assert.strictEqual(connect(A, B).connected, true);
  assert.throws(() => book(C, B), /Not found/, "not C's book");
  assert.throws(() => book(A, A), /Not found/);
});

test("connecting starts the book with what they'd already played together", () => {
  const b = book(A, B);
  assert.strictEqual(b.with.username, "mem1");
  assert.ok(b.since > 0);
  assert.strictEqual(b.entries.length, 1);
  assert.deepStrictEqual([b.entries[0].type, clone(b.entries[0].data)], ["connected", { matches: 2, extractions: 2 }]);
  assert.strictEqual(b.chemistry.matches, 2);
});

test("shared matches come from both players' history, newest first", () => {
  later(60 * 1000);
  together({ extracted: false, cash: 0 });
  const b = book(B, A);
  assert.strictEqual(b.matches.length, 3);
  assert.deepStrictEqual(clone(b.matches[0].extracted), { me: true, them: false }, "B got out, A didn't");
  assert.deepStrictEqual(clone(b.matches[1].revives), { me: 0, them: 1 });
  assert.deepStrictEqual(book(A, B).matches.map((m) => m.match_id), b.matches.map((m) => m.match_id), "same list for both");
});

test("milestones are written once each: matches together, extractions, Chemistry", () => {
  for (let i = 0; i < 8; i++) together();
  const types = book(A, B).entries.map((e) => e.type + ":" + JSON.stringify(e.data));
  assert.ok(types.indexOf('matches_together:{"count":10}') >= 0, types.join(" "));
  assert.ok(types.indexOf('extractions_together:{"count":10}') >= 0, "10 extractions together");
  assert.ok(types.some((t) => t.indexOf("chemistry:") === 0), "a Chemistry step");
  assert.strictEqual(types.filter((t) => t === 'matches_together:{"count":10}').length, 1);
  for (let i = 0; i < 3; i++) together();
  assert.strictEqual(book(A, B).entries.filter((e) => e.type === "matches_together" && e.data.count === 10).length, 1, "never twice");
});

test("dates they agreed on are kept; the first one is marked", () => {
  sandbox.socMemoryDate(nk, A, B, "rooftop", sandbox.__now + 3600000);
  sandbox.socMemoryDate(nk, B, A, "rooftop", sandbox.__now + 7200000);
  const dates = book(A, B).entries.filter((e) => e.type === "date");
  assert.deepStrictEqual(dates.map((d) => d.data.first), [false, true], "newest first");
});

test("removing the connection deletes the book; reconnecting starts a new one", () => {
  call("connection_remove", A, { target: B });
  assert.throws(() => book(A, B), /Not found/);
  assert.ok(!Object.keys(store).some((key) => key.indexOf("memories/") === 0), "nothing kept");
  connect(A, B);
  assert.deepStrictEqual(book(A, B).entries.map((e) => e.type), ["connected"]);
});

test("blocking or deleting an account deletes it too", () => {
  call("block_player", B, { target: A });
  assert.ok(!Object.keys(store).some((key) => key.indexOf("memories/") === 0));
  call("unblock_player", B, { target: A });
  connect(C, D);
  assert.strictEqual(book(C, D).entries.length, 1);
  sandbox.socDeleteSocialData(nk, C);
  assert.ok(!Object.keys(store).some((key) => key.indexOf("memories/") === 0));
});

console.log("SOCIAL MEMORY TESTS done (" + passed + ")");
