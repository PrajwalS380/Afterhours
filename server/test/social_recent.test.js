// B-3: match_roster (game servers) and recently_played (players), against an in-memory Nakama fake.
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
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {},
  registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Like Nakama: a stored value reaches JavaScript as a wrapped Go object. Reading a field gives a copy and
// assigning one stores a copy, so editing a nested array in place (`v.items.push(x)`) is silently lost.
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
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version,
    value: goValue(store[k(x)].value),
  })),
  storageWrite: (objs) => {
    for (const o of objs) {
      const cur = store[k(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => { store[k(o)] = { ...JSON.parse(JSON.stringify(o)), version: "v" + (++ver) }; });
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
const u = (i) => "bbbbbbbb-2222-2222-2222-" + String(i).padStart(12, "0");
const [A, B, C, D] = [1, 2, 3, 4].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, this signs each one's ticket for the match token before sending.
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
const server = (body) => JSON.parse(rpc.match_roster(SERVER_CTX, logger, nk, JSON.stringify(withTickets(body))));
const later = (ms) => { sandbox.__now += ms; };
const recent = (uid) => call("recently_played", uid).players;
const who = (uid) => recent(uid).map((p) => p.user_id);
const lc = (matchId, players) => server({ match_id: matchId, mode: "last_call", players });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "recent" + i }));

test("match_roster is for game servers only and checks its input", () => {
  assert.throws(() => call("match_roster", A, { match_id: "m1", players: [] }), /Servers only/);
  assert.throws(() => server({ match_id: "m 1", players: [] }), /Bad match id/);
  assert.throws(() => server({ match_id: "x".repeat(65), players: [] }), /Bad match id/);
  assert.throws(() => server({ match_id: "m1", mode: "dating", players: [] }), /Unknown mode/);
  assert.throws(() => server({ match_id: "m1" }), /No valid players/);
  assert.throws(() => server({ match_id: "m1", players: new Array(101).fill({ user_id: A }) }), /Too many/);
  assert.throws(() => rpc.recently_played({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/);
});

test("players are identified only by signed tickets (T-35): bare ids, forged or other-match tickets are ignored", () => {
  const send = (body) => JSON.parse(rpc.match_roster(SERVER_CTX, logger, nk, JSON.stringify(body)));
  // A bare user_id is never trusted, even with a valid token.
  assert.throws(() => send({ match_id: "t1", token: "tok", players: [{ user_id: A, team: 0 }, { user_id: B, team: 1 }] }), /No valid players/);
  // A forged signature, a ticket for another match, or a swapped user are all dropped.
  const forged = A + ".not-a-real-signature";
  const otherMatch = ticketFor(B, "another-token");
  const swapped = C + ticketFor(A, "tok").slice(A.length);
  assert.throws(() => send({ match_id: "t1", token: "tok", players: [{ ticket: forged, team: 0 }, { ticket: otherMatch, team: 1 },
    { ticket: swapped, team: 2 }] }), /No valid players/);
  // Without the game-server secret, no ticket is valid.
  assert.throws(() => JSON.parse(rpc.match_roster({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "t1", token: "tok",
    players: [{ ticket: ticketFor(A, "tok"), team: 0 }] }))), /No valid players/);
  // Valid tickets count; a mixed report keeps only the valid players; events with unknown tickets are dropped.
  const r = send({ match_id: "t2", token: "tok2", players: [{ ticket: ticketFor(A, "tok2"), team: 0 }, { ticket: ticketFor(C, "tok2"), team: 0 },
    { ticket: forged, team: 1 }, { user_id: D, team: 1 }], events: [{ type: "revive", by: ticketFor(A, "tok2"), for: forged }] });
  assert.deepStrictEqual(r, { ok: true, stored: 2 });
  assert.deepStrictEqual(recent(A).map((p) => p.user_id), [C]);
  assert.deepStrictEqual(recent(D), [], "D was only named by a bare id");
  for (const key of Object.keys(store)) delete store[key];   // start the remaining tests clean
  [A, B, C, D].forEach((id, i) => call("username_set", id, { name: "recent" + i }));
});

test("each human remembers teammates and opponents; bots are never stored", () => {
  const r = lc("m1", [
    { user_id: A, team: 0, extracted: true }, { user_id: B, team: 0 }, { user_id: C, team: 1 },
    { user_id: "bot-Raven", team: 1 }, { team: 2 }, { user_id: D, team: 2, is_bot: true }, { user_id: A, team: 0 },
  ]);
  assert.deepStrictEqual(r, { ok: true, stored: 3 });
  const list = recent(A);
  assert.deepStrictEqual(list.map((p) => [p.user_id, p.role]).sort(), [[B, "teammate"], [C, "opponent"]]);
  assert.strictEqual(list[0].match_id, "m1");
  assert.strictEqual(list[0].mode, "last_call");
  assert.ok(list[0].username.indexOf("recent") === 0);
  assert.deepStrictEqual(who(C).sort(), [A, B].sort());
  assert.deepStrictEqual(recent(D), [], "a player sent as a bot is never stored");
  assert.strictEqual(store["social/" + D + "/recent"], undefined);
});

test("a match with fewer than 2 humans stores nothing", () => {
  assert.deepStrictEqual(lc("solo", [{ user_id: D, team: 0 }, { user_id: "bot", team: 1 }]), { ok: true, stored: 0 });
  assert.deepStrictEqual(recent(D), []);
});

test("sending the same match twice is harmless", () => {
  lc("m1", [{ user_id: A, team: 0 }, { user_id: B, team: 0 }, { user_id: C, team: 1 }]);
  assert.strictEqual(recent(A).length, 2);
  assert.strictEqual(store["social/" + A + "/recent"].value.matches.length, 1);
});

test("playing with someone lets them send requests ('people I played with'), and shows it", () => {
  const view = recent(A).filter((p) => p.user_id === C)[0];
  assert.strictEqual(view.can_request, true, "C's default privacy allows people C played with");
  assert.strictEqual(view.connected, false);
  assert.ok(call("connection_request", A, { target: C }).ok);
  assert.strictEqual(recent(A).filter((p) => p.user_id === C)[0].can_request, false, "request already sent");
  assert.throws(() => call("connection_request", A, { target: D }), /can't send a request/, "never played with D");
});

test("one entry per person (the latest match together), newest first", () => {
  later(HOUR);
  lc("m2", [{ user_id: A, team: 1 }, { user_id: C, team: 1 }, { user_id: D, team: 0 }]);
  const list = recent(A);
  assert.deepStrictEqual(list.map((p) => p.user_id).slice(0, 2).sort(), [C, D].sort(), "m2 players first");
  assert.strictEqual(list[list.length - 1].user_id, B);
  const c = list.filter((p) => p.user_id === C)[0];
  assert.strictEqual(c.match_id, "m2");
  assert.strictEqual(c.role, "teammate", "role from the latest match");
  assert.strictEqual(list.length, 3);
});

test("blocked players are hidden from the list", () => {
  call("block_player", D, { target: A });
  assert.deepStrictEqual(who(A).filter((x) => x === D), []);
  assert.deepStrictEqual(who(D).filter((x) => x === A), []);
  call("unblock_player", D, { target: A });
  assert.ok(who(A).indexOf(D) >= 0, "back after unblocking");
});

test("entries disappear after 7 days, and so does 'people I played with'", () => {
  later(6 * DAY);
  assert.strictEqual(recent(B).length, 2, "still there after 6 days");
  assert.strictEqual(call("profile_get", B, { user_id: C }).can_request, true);
  later(DAY - 30 * 60 * 1000);
  assert.deepStrictEqual(recent(B), [], "m1 was just over 7 days ago");
  assert.strictEqual(call("profile_get", B, { user_id: C }).can_request, false);
  assert.deepStrictEqual(who(A).sort(), [C, D].sort(), "m2 was an hour later, still fresh");
});

test("only the last 20 matches count", () => {
  later(8 * DAY);
  const mates = [];
  for (let m = 0; m < 21; m++) {
    const mate = u(100 + m);
    mates.push(mate);
    lc("old" + m, [{ user_id: A, team: 0 }, { user_id: mate, team: 0 }]);
    later(60 * 1000);
  }
  const list = who(A);
  assert.strictEqual(list.length, 20);
  assert.strictEqual(list.indexOf(mates[0]), -1, "the 21st-newest match is gone");
  assert.strictEqual(list[0], mates[20], "newest first");
});

test("at most 50 people are kept", () => {
  later(8 * DAY);
  for (let m = 0; m < 6; m++) {
    const players = [{ user_id: A, team: 0 }];
    for (let i = 0; i < 11; i++) players.push({ user_id: u(1000 + m * 20 + i), team: 1 + (i % 5) });
    lc("big" + m, players);
    later(60 * 1000);
  }
  const list = who(A);
  assert.strictEqual(list.length, 50);
  assert.strictEqual(list.indexOf(u(1000)), -1, "the oldest people go first");
  assert.ok(list.indexOf(u(1000 + 5 * 20)) >= 0);
});

test("storage is server-only; logs hold no player ids or names", () => {
  for (const key in store) {
    assert.strictEqual(store[key].permissionRead, 0, key);
  }
  const text = JSON.stringify(logs);
  assert.ok(text.indexOf("bbbbbbbb") < 0, "no ids in logs");
  assert.ok(text.indexOf("recent0") < 0, "no names in logs");
  assert.ok(logs.length > 0);
});

test("a Glass Towers job report fills Recently played with the crew and moves nobody's MMR (D-1052)", () => {
  const r = server({ match_id: "job-1-abc", mode: "job", players: [{ user_id: A, team: 0 }, { user_id: B, team: 0 }] });
  assert.strictEqual(r.ok, true);
  assert.ok(who(A).includes(B), "the crew played together");
  const prog = store[Object.keys(store).find((k) => k.indexOf("progress") >= 0 && k.indexOf(A) >= 0)] || {};
  assert.strictEqual(prog.mmr, undefined, "no placement, so no MMR change");
});

console.log(`SOCIAL RECENT TESTS done (${passed})`);
