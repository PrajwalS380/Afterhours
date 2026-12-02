// Loads the compiled module the way Nakama does (one script, global functions) with fake Nakama objects.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const code = fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8");
const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(code, sandbox);

const logs = [];
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const registered = { rpc: {}, beforeDevice: null, before: {}, rt: {} };
const initializer = {
  registerRpc: (id, fn) => { registered.rpc[id] = fn; },
  registerBeforeAuthenticateDevice: (fn) => { registered.beforeDevice = fn; }, registerBeforeAuthenticateGoogle: (fn) => { registered.beforeGoogle = fn; },
  registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: (fn) => { registered.before.write = fn; },
  registerBeforeDeleteStorageObjects: (fn) => { registered.before.del = fn; }, registerBeforeAddFriends: (fn) => { registered.before.friends = fn; },
  registerBeforeCreateGroup: (fn) => { registered.before.group = fn; }, registerBeforeJoinGroup: (fn) => { registered.before.join = fn; },
  registerBeforeAddGroupUsers: (fn) => { registered.before.addUsers = fn; }, registerRtBefore: (id, fn) => { registered.rt[id] = fn; },
};
const env = { AH_ALLOW_DEVICE_AUTH: "true", GAME_SERVER_PUBLIC_HOST: "dev.example", GAME_SERVER_PORT: "7777", GAME_SERVER_TOKEN: "t0k" };
const ctx = (extra) => Object.assign({ env: env, node: "test" }, extra || {});

let passed = 0;

// Nakama resolves registered functions by reading InitModule's own body: every initializer.register…()
// call must be inside InitModule, not in a helper. (The real server refuses to start otherwise.)
(function registrationsInsideInitModule() {
  const start = code.indexOf("function InitModule(");
  let depth = 0, end = -1;
  for (let i = code.indexOf("{", start); i < code.length; i++) {
    if (code[i] === "{") depth++;
    else if (code[i] === "}") { depth--; if (depth === 0) { end = i; break; } }
  }
  const re = /initializer\.register\w*\(/g;
  let m;
  while ((m = re.exec(code)) !== null) {
    if (m.index < start || m.index > end) {
      throw new Error("initializer.register…() found outside InitModule at build/index.js offset " + m.index +
        " — move the registration into the AGENT B BLOCK in src/main.ts");
    }
  }
  console.log("ok    every registration is inside InitModule");
})();
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("InitModule is a global function", () => assert.strictEqual(typeof sandbox.InitModule, "function"));
sandbox.InitModule(ctx(), logger, {}, initializer);
test("registers healthcheck and dev_game_server", () => {
  assert.ok(registered.rpc.healthcheck && registered.rpc.dev_game_server && registered.beforeDevice);
});
test("healthcheck reports ok", () => {
  assert.strictEqual(JSON.parse(registered.rpc.healthcheck(ctx(), logger, {}, "")).ok, true);
});
test("dev_game_server requires sign-in", () => {
  assert.throws(() => registered.rpc.dev_game_server(ctx(), logger, {}, ""));
});
test("dev_game_server returns host/port/token", () => {
  const r = JSON.parse(registered.rpc.dev_game_server(ctx({ userId: "u1" }), logger, {}, ""));
  assert.deepStrictEqual(r, { host: "dev.example", port: 7777, token: "t0k" });
});
// A tiny in-memory Nakama for the sign-in hook (it checks device bans, SAF-016).
const memStore = {};
const memNk = {
  storageRead: (keys) => keys.filter((k) => memStore[k.collection + "/" + k.key]).map((k) => ({ key: k.key, value: memStore[k.collection + "/" + k.key] })),
  storageWrite: (objs) => objs.forEach((o) => { memStore[o.collection + "/" + o.key] = o.value; }),
  uuidv4: () => "salt-1",
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest("hex"),
  base64UrlEncode: (x) => Buffer.from(String(x)).toString("base64url"),
};
test("device sign-in allowed when AH_ALLOW_DEVICE_AUTH=true", () => {
  const data = { account: { id: "abc" } };
  assert.strictEqual(registered.beforeDevice(ctx(), logger, memNk, data), data);
});
test("SAF-016: a banned device can't sign in", () => {
  memStore["device_bans/" + Buffer.from(require("crypto").createHmac("sha256", "salt-1").update("ban|bad-phone").digest("hex")).toString("base64url")] = { at: 1 };
  assert.throws(() => registered.beforeDevice(ctx(), logger, memNk, { account: { id: "bad-phone" } }), /can't use AFTERHOURS/);
  assert.ok(registered.beforeDevice(ctx(), logger, memNk, { account: { id: "good-phone" } }));
});
test("device sign-in can't pick a username (D-100: only username_set)", () => {
  const out = registered.beforeDevice(ctx(), logger, memNk, { account: { id: "abc" }, username: "admin" });
  assert.strictEqual(out.username, undefined);
});
test("device sign-in rejected otherwise (D-27)", () => {
  assert.throws(() => registered.beforeDevice({ env: {}, node: "t" }, logger, {}, {}));
});
test("Nakama's own storage, friends, groups, channels, matchmaker, parties and status APIs are off (T-40)", () => {
  assert.deepStrictEqual(Object.keys(registered.before).sort(), ["addUsers", "del", "friends", "group", "join", "write"]);
  assert.deepStrictEqual(Object.keys(registered.rt).sort(),
    ["ChannelJoin", "ChannelMessageSend", "MatchCreate", "MatchmakerAdd", "PartyCreate", "StatusFollow"]);
  const all = Object.values(registered.before).concat(Object.values(registered.rt));
  for (const fn of all) {
    assert.throws(() => fn(ctx({ userId: "u1" }), logger, {}, { objects: [{ collection: "social", key: "verification" }] }), (e) => e.code === 12);
  }
});
console.log(`MODULE TESTS: ${passed} passed`);

// ---------------------------------------------------------------- allocator (OPS-008)
(function allocatorTests() {
  const store = {};
  const sk = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
  const nk = {
    storageRead: (keys) => keys.filter((k) => store[sk(k)]).map((k) => ({ value: JSON.parse(JSON.stringify(store[sk(k)])) })),
    storageWrite: (objs) => { objs.forEach((o) => { store[sk(o)] = JSON.parse(JSON.stringify(o.value)); }); return []; },
    storageList: (_u, collection) => ({ objects: Object.keys(store).filter((k) => k.startsWith(collection + "/"))
      .map((k) => ({ value: JSON.parse(JSON.stringify(store[k])) })) }),
    uuidv4: () => "11111111-2222-3333-4444-" + String(Object.keys(store).length).padStart(12, "0"),
    hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
    base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  };
  const ENV = { MATCH_HUMANS: "2", GAME_SERVER_TOKEN: "s3cret", MM_SOLO_WAIT_S: "0" };   // 0: solos are matched at once
  const server = (extra) => ({ env: ENV, node: "t" });
  const player = (uid) => ({ env: ENV, node: "t", userId: uid });
  const hb = (id, state, players) => JSON.parse(registered.rpc.server_heartbeat(server(), logger, nk,
    JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state, players: players || 0, cert: CERT })));
  const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";

  test("heartbeat registers a server with no match yet", () => assert.deepStrictEqual(hb("gs-1", "idle"), {}));
  test("players can't call the server heartbeat", () => {
    assert.throws(() => registered.rpc.server_heartbeat(player("u"), logger, nk, JSON.stringify({ id: "x" })));
  });
  test("bad heartbeat payloads get a clean error", () => {
    for (const bad of ["null", "[]", "{", "42", JSON.stringify({ id: 5 }), JSON.stringify({ id: ["gs-1"] })]) {
      assert.throws(() => registered.rpc.server_heartbeat(server(), logger, nk, bad), /Bad (request|server id)/, bad);
    }
  });
  // Players pass the account gate (18+ and consent, ACC-004/005) before matchmaking.
  const ready = (uid) => {
    registered.rpc.age_confirm(player(uid), logger, nk, JSON.stringify({ dob: "1999-04-02" }));
    const v = JSON.parse(registered.rpc.account_status(player(uid), logger, nk, "")).versions;
    registered.rpc.consent_set(player(uid), logger, nk, JSON.stringify({ terms: v.terms, privacy: v.privacy, guidelines: v.guidelines }));
  };
  test("find_match refuses players who haven't passed the age and consent gate", () => {
    assert.throws(() => registered.rpc.find_match(player("u0"), logger, nk, ""), /age/);
  });
  ["u1", "u2", "u3"].forEach(ready);
  test("find_match needs sign-in", () => assert.throws(() => registered.rpc.find_match(server(), logger, nk, "")));
  let first;
  test("find_match assigns an idle server a fresh match token", () => {
    first = JSON.parse(registered.rpc.find_match(player("u1"), logger, nk, ""));
    assert.strictEqual(first.host, "dev.example");
    assert.ok(first.token.length >= 16);
    assert.strictEqual(first.cert, CERT, "phones get the server's certificate to pin (DTLS, T-32)");
  });
  test("find_match gives a ticket that proves who the player is, for that match only (T-35)", () => {
    assert.strictEqual(sandbox.matchTicketUser(server(), nk, first.ticket, first.token), "u1");
    assert.strictEqual(sandbox.matchTicketUser(server(), nk, first.ticket, "another-match"), "", "not for another match");
    assert.strictEqual(sandbox.matchTicketUser(server(), nk, "u2" + first.ticket.slice(2), first.token), "", "can't swap the user");
    assert.strictEqual(sandbox.matchTicketUser(server(), nk, "u1.forged", first.token), "");
    assert.strictEqual(sandbox.matchTicketUser({ env: {}, node: "t" }, nk, first.ticket, first.token), "", "no secret → nothing valid");
  });
  test("junk instead of a certificate is dropped", () => {
    registered.rpc.server_heartbeat(server(), logger, nk, JSON.stringify({ id: "gs-9", host: "h", state: "in_match", cert: "<script>" }));
    assert.strictEqual(nk.storageRead([{ collection: "game_servers", key: "gs-9", userId: "00000000-0000-0000-0000-000000000000" }])[0].value.cert, "");
  });
  test("the server learns its token on the next heartbeat", () => {
    const r = hb("gs-1", "lobby", 1);
    assert.strictEqual(r.token, first.token);
    assert.strictEqual(r.humans, 2);
  });
  test("a second player joins the same lobby (strangers pair up)", () => {
    const second = JSON.parse(registered.rpc.find_match(player("u2"), logger, nk, ""));
    assert.strictEqual(second.token, first.token);
  });
  test("no free server → still queued, with a clear message", () => {
    hb("gs-1", "in_match", 2);
    const r = JSON.parse(registered.rpc.find_match(player("u3"), logger, nk, ""));
    assert.strictEqual(r.queued, true);
    assert.match(r.message, /No game server is free/);
    registered.rpc.mm_cancel(player("u3"), logger, nk, "");
  });
  console.log(`ALLOCATOR TESTS done`);
})();
require("./matchmaking_cases.js")(sandbox, registered, logger);
