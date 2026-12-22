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
  test("Clue Hunt has its own queue; the match gets one case and every duo a group id (L-2, SYS-M6 hand-off)", () => {
    const findMode = (uid, mode) => JSON.parse(registered.rpc.find_match(player(uid), logger, nk, JSON.stringify({ mode: mode })));
    hb("gs-c", "idle");
    hb("gs-a", "idle");
    hb("gs-b", "idle");
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { delete store[k].token; store[k].state = "idle"; });
    assert.strictEqual(findMode(U.c1, "clue_hunt").queued, true, "waits in the Clue Hunt queue");
    assert.ok(store["matchmaking/" + SYSTEM + "/queue_clue_hunt"], "a separate queue object");
    const r = findMode(U.c2, "clue_hunt");
    assert.ok(r.host, "two solos are paired");
    assert.strictEqual(r.mode, "clue_hunt");
    assert.ok(/^[A-Za-z0-9_-]+$/.test(r.case_id) && r.case_id.length > 0, "the match has a case");
    assert.ok(r.group_id.indexOf("pair_") === 0, "a stranger duo gets a pair_ group id");
    const r1 = findMode(U.c1, "clue_hunt");
    assert.strictEqual(r1.case_id, r.case_id, "both partners get the same case");
    assert.strictEqual(r1.group_id, r.group_id, "…and the same group");
    const srv = Object.values(store).find((v) => v && v.token && v.mode === "clue_hunt");
    assert.ok(srv, "a server now runs a Clue Hunt match");
    const beat = JSON.parse(hb(srv.id, "lobby", 2));
    assert.strictEqual(beat.mode, "clue_hunt", "the game server learns the mode from its heartbeat");
    assert.strictEqual(beat.case_id, r.case_id, "…and the case");
    assert.strictEqual(JSON.stringify(r).indexOf("truth"), -1, "no answer ever reaches the phone");
  });
  test("LAST CALL players never join a Clue Hunt match, and unknown modes are refused", () => {
    const srv = Object.values(store).find((v) => v && v.token && v.mode === "clue_hunt");
    assert.throws(() => registered.rpc.find_match(player(U.a1), logger, nk, JSON.stringify({ mode: "casino" })), /Unknown mode/);
    find(U.a1);
    const r = find(U.a2);
    if (r.host) {
      assert.notStrictEqual(r.host, srv.host, "different match");
      assert.strictEqual(r.mode, "last_call");
      assert.strictEqual(r.case_id, "");
    }
    registered.rpc.mm_cancel(player(U.a1), logger, nk, "");
    registered.rpc.mm_cancel(player(U.a2), logger, nk, "");
  });
  test("the Glass Towers job: a solo goes straight in, the server waits only for that crew, nobody else joins (D-1052)", () => {
    const findMode = (uid, mode) => JSON.parse(registered.rpc.find_match(player(uid), logger, nk, JSON.stringify({ mode: mode })));
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { delete store[k].token; store[k].state = "idle"; });
    hb("gs-j", "idle");
    const r = findMode(U.b1, "job");
    assert.ok(r.host, "no waiting for strangers");
    assert.strictEqual(r.mode, "job");
    const srv = Object.values(store).find((v) => v && v.token && v.mode === "job");
    assert.strictEqual(srv.humansExpected, 1, "the server waits for this crew only");
    const other = findMode(U.b2, "job");
    if (other.host) {
      assert.notStrictEqual(other.host, r.host, "another crew never joins a running job");
    }
    registered.rpc.mm_cancel(player(U.b2), logger, nk, "");
  });
  test("HUB-002: mm_stats gives counts and a typical wait per mode, never who", () => {
    const stats = () => JSON.parse(registered.rpc.mm_stats(player(U.b1), logger, nk, ""));
    hb("gs-stats", "in_match", 3);
    let s = stats();
    assert.deepStrictEqual(Object.keys(s.modes).sort(), ["clue_hunt", "job", "last_call", "ranked"]);
    assert.ok(s.modes.last_call.playing >= 3, "players in running LAST CALL matches");
    assert.strictEqual(typeof s.modes.last_call.wait_s, "number");
    assert.ok(s.modes.last_call.wait_s >= 0 && s.modes.last_call.wait_s <= 20, "recent waits, or the bot-partner wait");
    assert.strictEqual(JSON.stringify(s).indexOf(U.a1), -1, "no player ids");
    find(U.b1);
    s = stats();
    assert.strictEqual(s.modes.last_call.searching, 1, "someone is searching");
    registered.rpc.mm_cancel(player(U.b1), logger, nk, "");
    assert.strictEqual(stats().modes.last_call.searching, 0);
    assert.throws(() => registered.rpc.mm_stats({ env: ENV, node: "t" }, logger, nk, ""), /Sign in/);
  });
  test("OPS-007 AC3: while a deploy drains, no new match is handed out; running ones are counted; it ends by itself", () => {
    const drain = (on) => JSON.parse(registered.rpc.server_drain(server(), logger, nk, JSON.stringify({ on: on })));
    assert.throws(() => registered.rpc.server_drain(player(U.b1), logger, nk, JSON.stringify({ on: true })), /Servers only/);
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { delete store[k].token; store[k].state = "idle"; });
    store["matchmaking/" + SYSTEM + "/queue"] = { groups: [], assigned: {} };
    registered.rpc.unblock_player(player(U.b1), logger, nk, JSON.stringify({ target: U.b2 }));
    hb("gs-busy", "in_match", 4);
    const on = drain(true);
    assert.strictEqual(on.on, true);
    assert.ok(on.busy >= 1, "the running match is counted, so the deploy waits for it");
    find(U.b1);
    assert.ok(!find(U.b2).host, "no new match while draining");
    assert.strictEqual(drain(false).on, false);
    find(U.b1);
    assert.ok(find(U.b2).host || find(U.b1).host, "matches resume once the deploy is done");
    registered.rpc.mm_cancel(player(U.b1), logger, nk, "");
    registered.rpc.mm_cancel(player(U.b2), logger, nk, "");
    drain(true);
    store["allocator/" + SYSTEM + "/drain"] = { until: Date.now() - 1 };   // a deploy that crashed mid-drain
    assert.ok(!sandbox.mmDraining(nk, Date.now()), "drain ends by itself");
    drain(false);
  });
  test("PHN-003: game servers check free team chat (D-111); team chat is off until the owner switches it on", () => {
    const check = (text) => JSON.parse(registered.rpc.team_chat_check(server(), logger, nk, JSON.stringify({ text: text })));
    assert.throws(() => registered.rpc.team_chat_check(player(U.b1), logger, nk, JSON.stringify({ text: "hi" })), /Servers only/);
    assert.deepStrictEqual(check("go left, I cover"), { allowed: true, text: "go left, I cover" });
    const phone = check("text me on 9876543210");
    assert.ok(phone.allowed && phone.text.indexOf("9876543210") < 0, "contact details are hidden");
    assert.strictEqual(check("x".repeat(121)).allowed, false, "too long");
    assert.strictEqual(check("").allowed, false);
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { store[k].token = "t"; });
    const beat = () => JSON.parse(hb("gs-chat", "lobby", 0));
    store["game_servers/" + SYSTEM + "/gs-chat"] = Object.assign(store["game_servers/" + SYSTEM + "/gs-chat"] || {}, { token: "t" });
    hb("gs-chat", "lobby", 0);
    const key = Object.keys(store).find((k) => k.startsWith("liveops/") && k.endsWith("/config"));
    assert.ok(!beat().team_chat, "off by default");
    assert.ok(!beat().squad_voice, "FUT-009: squad voice off by default");
    store[key || ("liveops/" + SYSTEM + "/config")] = { version: 1, values: { team_chat: true, squad_voice: true }, flags: {} };
    assert.strictEqual(beat().team_chat, true, "switched on in remote config");
    assert.strictEqual(beat().squad_voice, true, "FUT-009: switched on in remote config");
    store[key || ("liveops/" + SYSTEM + "/config")] = { version: 2, values: {}, flags: {} };
  });
  test("D-111: a game server files an in-match chat report with the partner's lines; tickets prove who both are", () => {
    const tok = "chat-match-1";
    const t = (who) => sandbox.matchTicket(server(), nk, who, tok);
    const send = (p) => JSON.parse(registered.rpc.team_chat_report(server(), logger, nk, JSON.stringify(p)));
    const p = { token: tok, reporter: t(U.a1), target: t(U.a2), category: "harassment", texts: ["first", "x".repeat(300)] };
    assert.throws(() => registered.rpc.team_chat_report(player(U.a1), logger, nk, JSON.stringify(p)), /Servers only/);
    assert.throws(() => send(Object.assign({}, p, { target: t(U.a2).replace(/.$/, "Z") })), /Not a player/, "forged ticket");
    assert.throws(() => send(Object.assign({}, p, { token: "another" })), /Not a player/, "another match's tickets");
    assert.throws(() => send(Object.assign({}, p, { target: p.reporter })), /Not a player/, "not yourself");
    assert.throws(() => send(Object.assign({}, p, { category: "cheating" })), /report reason/);
    assert.deepStrictEqual(send(p), { ok: true, duplicate: false });
    const rep = Object.values(store).find((v) => v && v.reporter === U.a1 && v.target === U.a2 && v.evidence && v.evidence.from === "game_server");
    assert.ok(rep, "stored as a normal report");
    assert.strictEqual(rep.category, "harassment");
    assert.strictEqual(rep.evidence.lines, 2);
    assert.ok(rep.evidence.text.startsWith("first\n") && rep.evidence.text.length <= 6 + 120, "each line cut to 120");
    assert.strictEqual(send(p).duplicate, true, "the same partner again counts once");
  });
  test("HUB-002: the typical wait is the median of recent waits", () => {
    assert.strictEqual(sandbox.mmTypicalWait([], 20), 20);
    assert.strictEqual(sandbox.mmTypicalWait([5, 40, 9], 20), 9);
  });
  test("bots get harder with the lobby's hidden MMR, and only a 0-1 skill reaches the game server (LC-012)", () => {
    assert.strictEqual(sandbox.mmBotSkill(1000), 0.4, "a new player's lobby: the old middle");
    assert.strictEqual(sandbox.mmBotSkill(1400), 0.6);
    assert.strictEqual(sandbox.mmBotSkill(5000), 0.75, "capped: never sharp");
    assert.strictEqual(sandbox.mmBotSkill(-3000), 0.15, "never helpless");
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { delete store[k].token; store[k].state = "idle"; });
    store["matchmaking/" + SYSTEM + "/queue"] = { groups: [], assigned: {} };
    store["social/" + U.b1 + "/progress"] = { mmr: 1500, mmrMatches: 30 };
    store["social/" + U.b2 + "/progress"] = { mmr: 1500, mmrMatches: 30 };
    registered.rpc.unblock_player(player(U.b1), logger, nk, JSON.stringify({ target: U.b2 }));
    find(U.b1);
    const r = find(U.b2);
    assert.ok(r.host, "paired");
    assert.strictEqual(JSON.stringify(r).indexOf("mmr"), -1, "the phone never sees MMR");
    const srv = Object.values(store).find((v) => v && v.token && v.host === r.host);
    const beat = JSON.parse(hb(srv.id, "lobby", 2));
    assert.strictEqual(beat.bot_skill, 0.65, "MMR 1500 lobby");
    assert.strictEqual(JSON.stringify(beat).indexOf("mmr"), -1, "nor does the game server");
    registered.rpc.mm_cancel(player(U.b1), logger, nk, "");
    delete store["social/" + U.b1 + "/progress"];
    delete store["social/" + U.b2 + "/progress"];
  });
  test("MM-006: regions come from remote config; the phone's pings pick the best region with a server", () => {
    assert.deepStrictEqual(sandbox.mmChooseRegion({ "in-west": 40, "in-south": 25 }, ["in-west", "in-south"], ["in-west", "in-south"]), "in-south");
    assert.strictEqual(sandbox.mmChooseRegion({ "in-west": 40, "in-south": 25 }, ["in-west"], ["in-west", "in-south"]), "in-west",
      "AC3: a region without servers is skipped");
    assert.strictEqual(sandbox.mmChooseRegion({}, [], ["in-west"]), "in-west");
    assert.strictEqual(JSON.stringify(sandbox.mmPings(JSON.stringify({ pings: { "in-west": 41.4, evil: 3, "in-south": -1 } }), ["in-west", "in-south"])), JSON.stringify({ "in-west": 41 }));
    const one = JSON.parse(registered.rpc.mm_regions(player(U.a1), logger, nk, ""));
    assert.strictEqual(one.regions.length, 1, "one region until Stage 4");
    assert.strictEqual(one.regions[0].id, "in-west");
    assert.ok(one.regions[0].servers >= 1);
    store["liveops/" + SYSTEM + "/config"] = { version: 1, values: { regions: [{ id: "in-west", name: "Mumbai", ping_url: "" },
      { id: "in-south", name: "Chennai", ping_url: "https://south.example/healthcheck" }, { id: "BAD ID" }] }, flags: {}, history: [] };
    const two = JSON.parse(registered.rpc.mm_regions(player(U.a1), logger, nk, ""));
    assert.deepStrictEqual(two.regions.map((r) => r.id), ["in-west", "in-south"]);
    assert.strictEqual(two.regions[1].servers, 0);
  });
  test("MM-001: pairs form inside a region first; a long wait pairs across regions", () => {
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { delete store[k].token; store[k].state = "idle"; });
    registered.rpc.server_heartbeat(server(), logger, nk, JSON.stringify({ id: "gs-south", host: "h-south", port: 7777, state: "idle", players: 0, region: "in-south" }));
    store["matchmaking/" + SYSTEM + "/queue"] = { groups: [], assigned: {} };
    const at = (uid, pings) => JSON.parse(registered.rpc.find_match(player(uid), logger, nk, JSON.stringify({ pings: pings })));
    const south = { "in-west": 60, "in-south": 20 };
    const west = { "in-west": 20, "in-south": 60 };
    assert.strictEqual(at(U.b1, west).queued, true);
    assert.strictEqual(at(U.a1, south).queued, true, "not paired with the far player at once");
    const r = at(U.a2, south);
    assert.strictEqual(r.host, "h-south", "two southern players play on the southern server");
    assert.strictEqual(at(U.a1, south).host, "h-south");
    const e = (id, waited) => ({ id: id, members: [id], mmr: 1000, waited_s: waited, blocked: [] });
    const groups = [{ id: "w", members: ["w"], region: "in-west" }, { id: "s", members: ["s"], region: "in-south" }];
    assert.strictEqual(sandbox.mmFormByRegion([e("w", 2), e("s", 2)], groups).duos.length, 0, "fresh: each waits in its region");
    const later = sandbox.mmFormByRegion([e("w", 30), e("s", 30)], groups);
    assert.strictEqual(later.duos.length, 1, "after a long wait they pair across regions");
    assert.strictEqual(later.waiting.length, 0);
    registered.rpc.mm_cancel(player(U.b1), logger, nk, "");
    registered.rpc.mm_cancel(player(U.a1), logger, nk, "");
    delete store["liveops/" + SYSTEM + "/config"];
  });
  test("SYS-C4: a match starts with its World's coast weather (the same as the phone's weather app)", () => {
    const ADMIN = "aaaaaaaa-0000-0000-0000-0000000000ad";
    nk.storageWrite([{ collection: "admin", key: "admins", userId: SYSTEM, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
    registered.rpc.world_create(player(ADMIN), logger, nk, JSON.stringify({ world_id: "kalapur-1", name: "Kalapur" }));
    Object.keys(store).filter((k) => k.startsWith("game_servers/")).forEach((k) => { delete store[k].token; delete store[k].weather; store[k].state = "idle"; });
    store["matchmaking/" + SYSTEM + "/queue"] = { groups: [], assigned: {} };
    const now = JSON.parse(registered.rpc.weather_now(player(U.a1), logger, nk, JSON.stringify({ world_id: "kalapur-1", region: "coast" }))).type;
    const at = (uid, body) => JSON.parse(registered.rpc.find_match(player(uid), logger, nk, JSON.stringify(body)));
    at(U.a1, { world_id: "kalapur-1" });
    const r = at(U.a2, { world_id: "kalapur-1" });
    assert.ok(r.host, "paired");
    const srv = Object.values(store).find((v) => v && v.token && v.host === r.host);
    assert.strictEqual(srv.weather, now);
    const beat = JSON.parse(hb(srv.id, "lobby", 2));
    assert.strictEqual(beat.weather, now, "the game server is told the weather");
    assert.strictEqual(sandbox.mmWorldOf(nk, JSON.stringify({ world_id: "no-such-world" })), "", "unknown Worlds are ignored");
    assert.strictEqual(sandbox.mmMatchWeather(nk, "", Date.now()), "", "no World: the default weather");
    registered.rpc.mm_cancel(player(U.a1), logger, nk, "");
    registered.rpc.mm_cancel(player(U.a2), logger, nk, "");
  });
  console.log(`MATCHMAKING TESTS: ${passed} passed`);
};
