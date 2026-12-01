// Matchmaking queue tests (T-38), run from module.test.js with the compiled module already loaded.
const assert = require("assert");
const crypto = require("crypto");

module.exports = function (sandbox, registered, logger) {
  const U = {};
  ["a1", "a2", "b1", "b2", "c1", "c2", "p1", "p2"].forEach((n, i) => { U[n] = "aaaaaaaa-0000-0000-0000-" + String(i + 1).padStart(12, "0"); });
  const SYSTEM = "00000000-0000-0000-0000-000000000000";
  const store = {};
  let ids = 0;
  const sk = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
  const nk = {
    storageRead: (keys) => keys.filter((k) => store[sk(k)]).map((k) => ({ value: JSON.parse(JSON.stringify(store[sk(k)])) })),
    storageWrite: (objs) => { objs.forEach((o) => { store[sk(o)] = JSON.parse(JSON.stringify(o.value)); }); return []; },
    storageList: (_u, collection) => ({ objects: Object.keys(store).filter((k) => k.startsWith(collection + "/"))
      .map((k) => ({ value: JSON.parse(JSON.stringify(store[k])) })) }),
    storageDelete: (keys) => keys.forEach((k) => delete store[sk(k)]),
    uuidv4: () => crypto.randomUUID ? crypto.randomUUID() : "aaaaaaaa-bbbb-cccc-dddd-" + String(++ids).padStart(12, "0"),
    hmacSha256Hash: (input, key) => crypto.createHmac("sha256", key).update(input).digest(),
    base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
    usersGetId: (list) => list.map((id) => ({ userId: id, username: "user_" + id, metadata: {} })),
    accountGetId: (id) => ({ user: { userId: id, username: "user_" + id, metadata: {} } }),
    accountsGetId: (list) => list.map((id) => ({ user: { userId: id, username: "user_" + id, metadata: {} } })),
  };
  const ENV = { MATCH_HUMANS: "4", GAME_SERVER_TOKEN: "s3cret", MM_SOLO_WAIT_S: "20" };
  const server = () => ({ env: ENV, node: "t" });
  const player = (uid) => ({ env: ENV, node: "t", userId: uid });
  const find = (uid) => JSON.parse(registered.rpc.find_match(player(uid), logger, nk, ""));
  const hb = (id, state, players) => registered.rpc.server_heartbeat(server(), logger, nk,
    JSON.stringify({ id: id, host: "h-" + id, port: 7777, state: state, players: players || 0 }));
  const ready = (uid) => {
    registered.rpc.age_confirm(player(uid), logger, nk, JSON.stringify({ dob: "1999-04-02" }));
    registered.rpc.consent_set(player(uid), logger, nk, JSON.stringify({ terms: "2026-12-01", privacy: "2026-12-01", guidelines: "2026-12-01" }));
  };
  let passed = 0;
  const test = (name, fn) => { fn(); passed++; console.log("ok   ", name); };
  [U.a1, U.a2, U.b1, U.b2, U.c1, U.c2, U.p1, U.p2].forEach(ready);
  hb("gs-a", "idle");

  test("a player on a leaver cool-down is refused with when it ends (B-18, H-2)", () => {
    const key = "social/" + U.c1 + "/leaver";
    store[key] = { strikes: [{ at: Date.now() - 60000, kind: "left" }, { at: Date.now() - 60000, kind: "left" }] };
    assert.throws(() => find(U.c1), /queue again in 4 minutes/);
    store[key] = { strikes: [{ at: Date.now() - 60000, kind: "left" }] };
    assert.strictEqual(typeof find(U.c1), "object", "one strike is only a warning");
    registered.rpc.mm_cancel(player(U.c1), logger, nk, "");
    delete store[key];
  });

  test("a solo player waits in the queue while nobody fits", () => {
    const r = find(U.a1);
    assert.strictEqual(r.queued, true);
    assert.strictEqual(r.host, undefined);
  });
  let a2;
  test("the next similar player is paired with them: both get the same server and duo key", () => {
    a2 = find(U.a2);
    assert.strictEqual(a2.host, "h-gs-a");
    assert.ok(/^[0-9a-f]{12}$/.test(a2.duo), "duo key");
    const a1 = find(U.a1);
    assert.strictEqual(a1.token, a2.token);
    assert.strictEqual(a1.duo, a2.duo);
    assert.strictEqual(sandbox.matchTicketUser(server(), nk, a1.ticket, a1.token), U.a1, "each gets their own ticket");
  });
  test("players who blocked each other are never paired", () => {
    registered.rpc.block_player(player(U.b1), logger, nk, JSON.stringify({ target: U.b2 }));
    assert.strictEqual(find(U.b1).queued, true);
    assert.strictEqual(find(U.b2).queued, true, "b2 can't be b1's partner");
    registered.rpc.mm_cancel(player(U.b1), logger, nk, "");
    registered.rpc.mm_cancel(player(U.b2), logger, nk, "");
  });
  test("after the solo wait a lone player gets a bot partner (no duo key)", () => {
    const q = store["matchmaking/" + SYSTEM + "/queue"];
    assert.strictEqual(find(U.c1).queued, true);
    store["matchmaking/" + SYSTEM + "/queue"].groups.forEach((g) => { g.joined -= 21000; });
    const r = find(U.c1);
    assert.strictEqual(r.host, "h-gs-a", "same gathering server, it still has room");
    assert.strictEqual(r.duo, "");
    assert.ok(q !== undefined);
  });
  test("a server that is full (seats handed out) isn't given more players", () => {
    const s = store["game_servers/" + SYSTEM + "/gs-a"];
    assert.strictEqual(s.reserved, 3);
    store["matchmaking/" + SYSTEM + "/queue"].groups = [];
    find(U.c2);
    store["matchmaking/" + SYSTEM + "/queue"].groups.forEach((g) => { g.joined -= 21000; });
    assert.strictEqual(find(U.c2).host, "h-gs-a", "4th seat");
    assert.strictEqual(store["game_servers/" + SYSTEM + "/gs-a"].reserved, 4);
  });
  test("players who stop polling leave the queue", () => {
    hb("gs-b", "idle");
    find(U.b1);
    store["matchmaking/" + SYSTEM + "/queue"].groups.forEach((g) => { g.seen -= 16000; });
    assert.strictEqual(find(U.b2).queued, true, "b1 is gone, so b2 waits");
    registered.rpc.mm_cancel(player(U.b2), logger, nk, "");
    assert.strictEqual(store["matchmaking/" + SYSTEM + "/queue"].groups.length, 0, "cancel leaves the queue");
  });
  test("a party queues only when everyone is ready, and stays together", () => {
    store["parties/" + SYSTEM + "/pp"] = { id: "pp", leader: U.p1, members: [U.p1, U.p2], ready: { [U.p1]: true }, at: Date.now() };
    store["social/" + U.p1 + "/party"] = { id: "pp" };
    store["social/" + U.p2 + "/party"] = { id: "pp" };
    assert.throws(() => find(U.p1), /Ready/);
    store["parties/" + SYSTEM + "/pp"].ready[U.p2] = true;
    const r1 = find(U.p1);
    assert.strictEqual(r1.host, "h-gs-b", "a party is a full duo: no waiting");
    store["parties/" + SYSTEM + "/pp"].ready = {};   // p1's app resets Ready after getting the match
    const r2 = find(U.p2);
    assert.strictEqual(r2.duo, r1.duo);
    assert.notStrictEqual(r1.duo, "");
  });
  test("ops_status: admins only, and it counts servers, matches, players and the queue (OPS-014)", () => {
    assert.throws(() => registered.rpc.ops_status(player(U.a1), logger, nk, ""), /Not allowed/);
    const admin = { env: Object.assign({}, ENV, { AH_ADMIN_IDS: U.a1 }), node: "t", userId: U.a1 };
    hb("gs-a", "in_match", 4);
    const st = JSON.parse(registered.rpc.ops_status(admin, logger, nk, ""));
    assert.strictEqual(st.up, 2);
    assert.strictEqual(st.in_match, 1);
    assert.strictEqual(st.players, 4);
    assert.ok(st.servers.every((s) => !("token" in s) && !("cert" in s)), "no secrets");
    assert.strictEqual(JSON.stringify(st).indexOf(U.a1), -1, "no user ids");
  });
  test("with the closed-beta gate on, a tester without a code is told to enter one (B-26)", () => {
    store["liveops/" + SYSTEM + "/config"] = { version: 1, values: { beta_gate: true }, flags: {} };
    assert.throws(() => find(U.c1), /invite code/);
    delete store["liveops/" + SYSTEM + "/config"];
  });
  console.log(`MATCHMAKING TESTS: ${passed} passed`);
};
