// S-29 (chapter 66): rooms of KAALVANSH — sizes, keys, helpers, rules, invitations, big rooms.
const assert = require("assert");
const { sandbox, rpc, store, nk, logger, k, clone, SYS, u, ENV, CERT, as, call, later, hb, next } = require("./rooms_kv_desk.js");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
let code = "";


const friends = (a, b) => { for (const [x, y] of [[a, b], [b, a]]) {
  const key = "social/" + x + "/connections"; const ids = store[key] ? store[key].value.ids : [];
  store[key] = { value: { ids: ids.concat([y]) }, version: next() }; } };
const give = (who, kind, order) => sandbox.roomGiveKey(nk, who, kind, order);
const room = (who) => call("room_get", who).room;

test("ten people without a key, fifty with one", () => {
  code = call("room_create", A).room.code;
  let r = call("room_set", A, { mode: "kv_survive", level: 7, team_size: 4 }).room;
  assert.deepStrictEqual([r.mode, r.max, r.team_size, r.teams, r.kv.level, r.kv.key], ["kv_survive", 10, 4, 13, 7, "none"]);
  for (let i = 2; i <= 10; i++) call("room_join", u(i), { code });
  assert.throws(() => call("room_join", u(11), { code }), /full/);
  assert.deepStrictEqual(room(A).members.map((m) => m.team), [0, 0, 0, 0, 1, 1, 1, 1, 2, 2]);
  assert.throws(() => call("room_use_key", A, { kind: "room", order: "order-0001" }), /no Room Key/);
  assert.strictEqual(give(A, "room", "shop-1"), true);
  assert.strictEqual(give(A, "room", "shop-1"), false, "the same order never twice");
  assert.throws(() => call("room_use_key", B, { kind: "room", order: "order-0001" }), /Only the room owner/);
  r = call("room_use_key", A, { kind: "room", order: "order-0001" }).room;
  assert.deepStrictEqual([r.max, r.kv.key, r.kv.key_until], [50, "room", 0], "its time hasn't begun");
  call("room_use_key", A, { kind: "room", order: "order-0001" });
  assert.deepStrictEqual(call("room_keys", A).keys, { room: 0, master: 0 }, "tapped twice: one key");
  for (let i = 11; i <= 50; i++) call("room_join", u(i), { code });
  assert.strictEqual(room(A).members.length, 50);
  assert.throws(() => call("room_join", u(51), { code }), /full/);
  assert.throws(() => call("room_set", A, { mode: "kv_ladder" }), /Too many people/);
  assert.strictEqual(room(A).mode, "kv_survive", "and nothing changed");
});

test("fifty phones that ask all the time don't write all the time", () => {
  for (let i = 1; i <= 50; i++) call("room_get", u(i));
  const v = store["rooms/" + SYS + "/r_" + room(A).id].version;
  for (let k = 0; k < 2; k++) for (let i = 1; i <= 50; i++) assert.strictEqual(room(u(i)).members.length, 50);
  assert.strictEqual(store["rooms/" + SYS + "/r_" + room(A).id].version, v, "only read");
  call("block_player", u(40), { target: u(30) });
  later(16000);
  call("room_get", u(5));
  assert.strictEqual(room(A).members.length, 49, "blocks are still found");
  assert.strictEqual(room(u(40)), null);
});

test("helpers: as many as the key allows, they set rules and send away, never the host", () => {
  assert.throws(() => call("room_helper", B, { user_id: C, on: true }), /Only the room owner/);
  assert.ok(call("room_helper", A, { user_id: B, on: true }).room.members[1].helper);
  assert.throws(() => call("room_helper", A, { user_id: C, on: true }), /no more places/);
  assert.strictEqual(call("room_set", B, { level: 12 }).room.kv.level, 12);
  assert.throws(() => call("room_set", C, { level: 3 }), /Only the host/);
  assert.throws(() => call("room_kick", B, { user_id: A }), /isn't in your room/);
  assert.strictEqual(call("room_kick", B, { user_id: u(50) }).room.members.length, 48);
  assert.throws(() => call("room_kick", C, { user_id: u(49) }), /Only the room owner/);
});

test("rules: only what exists, the rest with a Master Key, changed ones are told", () => {
  let r = call("room_set", A, { rules: { view: "fpp", friendly_fire: true } }).room;
  assert.deepStrictEqual(r.kv.changed, ["view", "friendly_fire"]);
  assert.throws(() => call("room_set", A, { rules: { damage: 2 } }), /Master Key/);
  assert.throws(() => call("room_set", A, { rules: { gravity: 2 } }), /doesn't exist/);
  assert.throws(() => call("room_set", A, { rules: { constructor: 1 } }), /doesn't exist/);
  assert.throws(() => call("room_set", A, { rules: { view: "above" } }), /doesn't exist/);
  assert.throws(() => call("room_set", A, { level: 721 }), /1 to 720/);
  assert.throws(() => call("room_set", A, { level: 2.5 }), /1 to 720/);
  assert.throws(() => call("room_set", A, { team_size: 3 }), /teams of that size/);
  assert.strictEqual(call("room_set", A, { rules: { bots: "off" } }).room.bots, false);
  give(A, "master", "shop-2");
  r = call("room_use_key", A, { kind: "master", order: "order-0002" }).room;
  assert.strictEqual(call("room_set", A, { rules: { damage: 2 } }).room.kv.rules.damage, 2);
});

test("the start: all of it reaches the game server, and the key's time begins", () => {
  for (let i = 1; i <= 49; i++) call("room_get", u(i));
  hb("gs-9");
  const r = call("room_start", A).room;
  assert.ok(r.match.token && r.kv.key_until > sandbox.__now);
  const told = hb("gs-9");
  assert.deepStrictEqual([told.mode, told.humans, told.bots, told.kv.level, told.kv.team_size, told.kv.rules.damage, told.kv.rules.view], ["kv_survive", 48, false, 12, 4, 2, "fpp"]);
  assert.strictEqual(told.kv.seats.length, 48);
  assert.deepStrictEqual(told.kv.seats[0], { id: A, team: 0, name: room(A).members[0].username || "" }, "everybody has their seat, under their own name");
  const mine = room(B).match;
  mine.ticket = sandbox.matchTicket({ env: { GAME_SERVER_TOKEN: "s" } }, nk, B, mine.token);
  const who = (tickets, token) => JSON.parse(rpc.room_kv_who({ env: { GAME_SERVER_TOKEN: "s" } }, logger, nk, JSON.stringify({ token, tickets }))).users;
  assert.deepStrictEqual(who([mine.ticket, "x.y", B + ".wrong", 5], mine.token), [B, "", "", ""], "only a real ticket is somebody");
  assert.deepStrictEqual(who([mine.ticket], "another"), [""], "and only for this match");
  assert.throws(() => rpc.room_kv_who({ userId: A, env: {} }, logger, nk, "{}"), /Servers only/);
  const team = (i) => room(u(i)).match.duo;
  assert.ok(team(1) !== "" && team(1) === team(2) && team(1) !== team(5), "teams stay together");
});

test("the host goes: the oldest helper leads; a key that ended holds while many are here", () => {
  later(7 * 24 * 3600 * 1000 + 1000 - 0);
  // everybody still polls
  const key = "rooms/" + SYS + "/r_" + Object.keys(store).filter((x) => x.indexOf("rooms/" + SYS + "/r_") === 0)[0].split("r_")[1];
  store[key].value.members.forEach((m) => { m.seen = sandbox.__now; });
  assert.strictEqual(room(A).max, 50);
  call("room_leave", A);
  assert.strictEqual(room(B).mine, true);
  for (let i = 12; i <= 49; i++) if (i !== 40) call("room_leave", u(i));
  assert.strictEqual(room(B).members.length, 10);
  assert.strictEqual(room(B).max, 10, "now the key is over");
  later(-7 * 24 * 3600 * 1000 - 1000);
});

test("invitations: friends only, ten minutes, once, also when the room is for friends", () => {
  const [P, Q, R, S] = [61, 62, 63, 64].map(u);
  const c = call("room_create", P).room.code;
  call("room_set", P, { mode: "kv_deathmatch", rules: { entry: "friends" } });
  assert.throws(() => call("room_join", S, { code: c }), /host invites/);
  assert.throws(() => call("room_invite", P, { target: Q }), /friends, crew/);
  friends(P, Q);
  friends(P, R);
  call("room_invite", P, { target: Q });
  call("room_invite", P, { target: Q });
  const inv = call("room_invites", Q).invites;
  assert.deepStrictEqual([inv.length, inv[0].mode, inv[0].people, inv[0].max], [1, "kv_deathmatch", 1, 10], "asked twice, seen once");
  assert.throws(() => call("room_join", R, { invite: inv[0].id }), /expired/, "somebody else's");
  assert.strictEqual(call("room_join", Q, { invite: inv[0].id }).room.members[1].team, 1, "two teams, the emptier one");
  assert.deepStrictEqual(call("room_invites", Q).invites, []);
  assert.throws(() => call("room_invite", P, { target: Q }), /Already/);
  call("room_invite", P, { target: R });
  const late = call("room_invites", R).invites[0].id;
  later(10 * 60 * 1000 + 1);
  assert.throws(() => call("room_join", R, { invite: late }), /expired/);
  later(-10 * 60 * 1000 - 1);
  call("block_player", R, { target: P });
  assert.deepStrictEqual(call("room_invites", R).invites, [], "nobody you blocked");
  assert.throws(() => call("room_join", R, { invite: late }), /can't join/);
});

test("a duel: one against one, a third friend makes it two against two, a fifth finds no place", () => {
  const P = u(81);
  const c = call("room_create", P).room.code;
  call("room_set", P, { mode: "kv_duel" });
  call("room_join", u(82), { code: c });
  let r = room(P);
  assert.deepStrictEqual([r.team_size, r.max, r.members.map((m) => m.team)], [1, 4, [0, 1]]);
  call("room_join", u(83), { code: c });
  call("room_join", u(84), { code: c });
  r = room(P);
  assert.deepStrictEqual([r.team_size, r.teams, r.members.map((m) => m.team)], [2, 2, [0, 1, 0, 1]]);
  assert.throws(() => call("room_join", u(85), { code: c }), /full/i);
  call("room_set", P, { mode: "kv_snipers" });
  assert.deepStrictEqual(room(P).members.map((m) => m.team), [0, 1, 0, 1]);
});

test("the old modes are as before", () => {
  const P = u(71);
  const r = call("room_create", P).room;
  assert.deepStrictEqual([r.mode, r.max, r.teams, r.team_size, r.kv], ["last_call", 12, 6, 2, null]);
});

console.log("KV ROOM TESTS done (" + passed + ")");
