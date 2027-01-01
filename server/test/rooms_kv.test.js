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

const MIN = 60 * 1000;
// Three friends, and a match that runs.
const three = (a, server) => {
  const [X, Y, Z] = [a, a + 1, a + 2].map(u);
  const c = call("room_create", X).room.code;
  call("room_set", X, { mode: "kv_survive" });
  call("room_join", Y, { code: c });
  call("room_join", Z, { code: c });
  later(11000);                               // the game servers of other tests are forgotten
  for (const w of [X, Y, Z]) room(w);
  hb(server);
  return { X, Y, Z, c, key: "rooms/" + SYS + "/r_" + room(X).id };
};

test("three in a room, the host's line breaks: another leads after 30 s, and gives it back", () => {
  const { X, Y, Z } = three(201, "gs-201");
  give(X, "room", "h-1");
  call("room_use_key", X, { kind: "room", order: "order-h001" });
  call("room_helper", X, { user_id: Z, on: true });
  later(20000);
  assert.strictEqual(room(Y).mine, false, "20 s are a tunnel");
  assert.strictEqual(room(Z).mine, false);
  later(12000);
  assert.strictEqual(room(Y).mine, false, "not who asked first");
  assert.strictEqual(room(Z).mine, true, "the helper");
  assert.strictEqual(room(Y).members.filter((m) => m.owner)[0].user_id, Z);
  call("room_set", Z, { level: 1 });
  assert.strictEqual(room(X).mine, true, "back: it's their room");
  assert.strictEqual(room(Z).mine, false);
  assert.strictEqual(room(X).kv.key, "room", "the key stayed");
  call("room_leave", X);
  assert.strictEqual(room(Z).mine, true);
  call("room_join", X, { code: room(Z).code });
  assert.strictEqual(room(X).mine, false, "who left on purpose has given it away");
  for (const w of [X, Y, Z]) call("room_leave", w);
});

test("a night is longer than five minutes, and the room is still there after it", () => {
  const { X, Y, Z, c, key } = three(211, "gs-211");
  const t = call("room_start", X).room.match.token;
  const back = room(Y).match.token;
  assert.strictEqual(back, t);
  for (let i = 0; i < 12 * 6; i++) { later(10000 - 1); hb("gs-211", "in_match"); }          // 12 minutes, nobody asks
  const z = room(Z);
  assert.ok(z, "who was knocked out first is back in the room");
  assert.strictEqual(z.match.token, t, "and who closed the game in the middle finds the way back in");
  assert.strictEqual(z.mine, false, "nobody takes the room from a host who plays");
  for (let i = 0; i < 6 * 6; i++) { later(10000 - 1); hb("gs-211", "in_match"); }
  hb("gs-211", "ended");
  later(20000);
  assert.strictEqual(room(X).mine, true);
  assert.strictEqual(room(X).match, null, "that match is over");
  assert.strictEqual(room(Y).code, c);
  hb("gs-211");
  later(31000);
  hb("gs-211");
  for (const w of [X, Y, Z]) room(w);
  assert.ok(call("room_start", X).room.match.token !== t, "once more, with everybody");
  hb("gs-211", "ended");
  later(5 * MIN + 1000);
  assert.strictEqual(room(X), null, "five minutes after the end nobody is there: closed");
  assert.strictEqual(store[key], undefined);
});

test("a game server that broke down doesn't keep the room, and its people come back to it", () => {
  const { X, Y, Z } = three(221, "gs-221");
  call("room_start", X);
  for (let i = 0; i < 40; i++) { later(10000 - 1); hb("gs-221", "in_match"); }
  hb("gs-221", "idle");                       // restarted, empty
  assert.ok(room(X));
  assert.strictEqual(room(Y).match, null);
  for (const w of [X, Y, Z]) call("room_leave", w);
});

test("Start tapped twice, and Start while friends still play", () => {
  const { X, Y, Z } = three(231, "gs-231");
  hb("gs-232");
  const one = call("room_start", X).room.match.token;
  assert.strictEqual(call("room_start", X).room.match.token, one, "one start");
  assert.strictEqual([1, 2].filter((i) => hb("gs-23" + i, "idle").token).length, 1, "one game server");
  const at = hb("gs-231", "in_match").token ? "gs-231" : "gs-232";
  const other = at === "gs-231" ? "gs-232" : "gs-231";
  for (let i = 0; i < 6; i++) { later(9000); hb(at, "in_match"); hb(other, "idle"); }
  assert.throws(() => call("room_start", X), /still playing/);
  room(Y); room(Z);
  assert.ok(call("room_start", X).room.match.token !== one, "all three are back: another one at once");
  for (const w of [X, Y, Z]) call("room_leave", w);
});

test("a code from a year ago opens nothing, is free again, and nobody is stuck in the old room", () => {
  const { X, Y, Z, c, key } = three(241, "gs-241");
  const Q = u(244);
  later(365 * 24 * 60 * MIN);
  assert.throws(() => call("room_join", Q, { code: c }), /No room with that code/);
  assert.strictEqual(store[key], undefined, "the room is gone");
  assert.strictEqual(store["rooms/" + SYS + "/c_" + c], undefined, "the code is free");
  for (const w of [X, Y, Z]) assert.strictEqual(room(w), null);
  const fresh = call("room_create", X).room.code;
  assert.strictEqual(call("room_join", Q, { code: fresh }).room.members.length, 2);
  later(-365 * 24 * 60 * MIN);
});

test("on the deck everybody wears their own: looks come from the purse, not from the phone", () => {
  const { X, Y, Z } = three(251, "gs-251");
  call("room_set", X, { dress: { who: "meera", wear: ["oilskin", "../x", 5, "A".repeat(99)], set: "rainkeeper" } });
  assert.deepStrictEqual(room(Y).members[0].dress, { who: "meera", wear: ["oilskin"], set: "" }, "what they say they own counts nothing");
  store["social/" + Y + "/kv_purse"] = { value: { on: { set: "rainkeeper", feet: "tyre_boots", ak: "ember" } }, version: next() };
  call("room_set", Y, { dress: { who: "p_dev", wear: [] } });
  assert.deepStrictEqual(room(X).members[1].dress, { who: "p_dev", wear: [], set: "rainkeeper,tyre_boots" });
  assert.strictEqual(room(X).members[2].dress, undefined);
  call("room_set", Z, { dress: "nonsense" });
  assert.deepStrictEqual(room(X).members[2].dress, { who: "", wear: [], set: "" });
  for (const w of [X, Y, Z]) call("room_leave", w);
});

test("the old modes are as before", () => {
  const P = u(71);
  const r = call("room_create", P).room;
  assert.deepStrictEqual([r.mode, r.max, r.teams, r.team_size, r.kv], ["last_call", 12, 6, 2, null]);
});

console.log("KV ROOM TESTS done (" + passed + ")");
