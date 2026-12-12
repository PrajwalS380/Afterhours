// MM-007 (D-1068): private rooms with a code — join, teams, bots switch, kick, new code, blocks, start, no MMR.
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
  storageList: (userId, collection) => ({ objects: Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).map((key) => ({ value: clone(store[key].value), version: store[key].version })) }),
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
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "abababab-7777-7777-7777-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const ENV = { GAME_SERVER_TOKEN: "s3cret", MATCH_HUMANS: "2" };
const as = (uid) => ({ env: ENV, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const CERT = "-----BEGIN CERTIFICATE-----\nMIIBfake\n-----END CERTIFICATE-----\n";
const hb = (id, state) => JSON.parse(rpc.server_heartbeat({ env: ENV, node: "t" }, logger, nk,
  JSON.stringify({ id: id, host: "dev.example", port: 7777, state: state || "idle", players: 0, cert: CERT })));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
let code = "";

test("create a room and share a code; friends join with it (AC1)", () => {
  const r = call("room_create", A).room;
  code = r.code;
  assert.ok(/^[A-HJ-KM-NP-Z2-9]{6}$/.test(code), "6 letters and digits that can't be mixed up: " + code);
  assert.deepStrictEqual([r.mine, r.bots, r.members.length, r.members[0].team, r.members[0].owner], [true, true, 1, 0, true]);
  const spaced = code.toLowerCase().substring(0, 3) + " " + code.substring(3).toLowerCase();
  const b = call("room_join", B, { code: spaced }).room;
  assert.deepStrictEqual([b.mine, b.members.length, b.members[1].team], [false, 2, 0], "B fills A's team");
  assert.strictEqual(call("room_join", C, { code }).room.members[2].team, 1, "C starts a new team");
  assert.throws(() => call("room_join", D, { code: "ZZZZZZ" }), /No room with that code/);
  assert.throws(() => call("room_join", D, { code: "AB" }), /6 letters/);
});

test("only the owner switches bots; everyone picks their own team (AC2)", () => {
  assert.throws(() => call("room_set", B, { bots: false }), /Only the room owner/);
  assert.strictEqual(call("room_set", A, { bots: false }).room.bots, false);
  assert.throws(() => call("room_set", C, { team: 0 }), /team is full/);
  assert.throws(() => call("room_set", C, { team: 9 }), /from 1 to 6/);
  assert.strictEqual(call("room_set", C, { team: 4 }).room.members[2].team, 4);
});

test("blocked players are never in the same room (AC4)", () => {
  call("block_player", D, { target: B });
  assert.throws(() => call("room_join", D, { code }), /You can't join this room/, "neutral: never says who blocked whom");
  call("unblock_player", D, { target: B });
  assert.strictEqual(call("room_join", D, { code }).room.members.length, 4);
  call("block_player", D, { target: C });   // blocked later: the one who joined later (D) is taken out
  assert.strictEqual(call("room_get", A).room.members.length, 3);
  assert.strictEqual(call("room_get", D).room, null);
});

test("a leaked code: the owner kicks and changes it", () => {
  const e = call("room_join", E, { code }).room;
  assert.strictEqual(e.members.length, 4);
  assert.throws(() => call("room_kick", B, { user_id: E }), /Only the room owner/);
  assert.strictEqual(call("room_kick", A, { user_id: E }).room.members.length, 3);
  assert.strictEqual(call("room_get", E).room, null);
  const fresh = call("room_new_code", A).room.code;
  assert.notStrictEqual(fresh, code);
  assert.throws(() => call("room_join", E, { code }), /No room with that code/, "the old code stops working");
  assert.throws(() => call("room_join", E, { code: fresh }), /can't join/, "kicked players can't come back");
  code = fresh;
});

test("the owner starts: everyone here goes to one fresh match, teams as duos, no strangers", () => {
  assert.throws(() => call("room_start", B), /Only the room owner/);
  assert.throws(() => call("room_start", A), /No game server is free/);
  hb("gs-1");
  const r = call("room_start", A).room;
  const mb = call("room_get", B).room.match;
  const mc = call("room_get", C).room.match;
  assert.ok(r.match && mb && mc && r.match.token === mb.token && mb.token === mc.token, "one match for the room");
  assert.ok(r.match.duo !== "" && r.match.duo === mb.duo, "A and B are one duo");
  assert.strictEqual(mc.duo, "", "C has no human partner: a partner bot");
  assert.ok(mb.ticket.indexOf(B + ".") === 0);
  const told = hb("gs-1");
  assert.deepStrictEqual([told.humans, told.bots, told.room, told.mode], [3, false, true, "last_call"]);
  later(61000);
  assert.strictEqual(call("room_get", A).room.match, null, "match details last 60 s");
  later(-61000);
});

test("room matches change no MMR, give limited XP and no coins (AC3)", () => {
  const token = hb("gs-1").token;
  const m = call("room_get", A).room;
  const tickets = {};
  for (const who of [A, B, C]) tickets[who] = sandbox.matchTicket(as(who), nk, who, token);
  const res = JSON.parse(rpc.match_result({ env: ENV, node: "t" }, logger, nk, JSON.stringify({
    match_id: "room-m1", token, mode: "last_call", teams: 2, duration_s: 900,
    players: [{ ticket: tickets[A], team: 0, placement: 1, extracted: true, eliminations: 3, cash: 4000, alive_s: 900 },
      { ticket: tickets[B], team: 0, placement: 1, extracted: true, cash: 3000, alive_s: 900 },
      { ticket: tickets[C], team: 1, placement: 2, alive_s: 500 }] })));
  assert.ok(res.ok && m.id);
  const pa = nk.storageRead([{ collection: "social", key: "progress", userId: A }])[0].value;
  assert.ok(pa.mmr === undefined && !pa.mmrMatches, "MMR untouched");
  assert.ok(pa.xp > 0 && pa.history[0].room === true && pa.history[0].xp === pa.xp, "some XP, marked as a room match");
  assert.strictEqual(nk.storageRead([{ collection: "social", key: "earned", userId: A }]).length, 0, "no free coins from rooms");
  assert.strictEqual(sandbox.roomXp({}, 400, Date.now()), 200, "half XP");
  const v = { room_xp_day: Math.floor(Date.now() / 86400000), room_xp: 550 };
  assert.strictEqual(sandbox.roomXp(v, 400, Date.now()), 50, "at most 600 a day");
});

test("the owner role passes on; an empty room closes after 5 minutes", () => {
  call("room_leave", A);
  assert.strictEqual(call("room_get", B).room.mine, true, "B owns it now");
  call("room_get", C);
  later(5 * 60 * 1000 + 1000);
  assert.strictEqual(call("room_get", B).room, null);
  assert.throws(() => call("room_join", A, { code }), /No room with that code/);
  assert.strictEqual(nk.storageRead([{ collection: "rooms", key: "c_" + code, userId: SYS }]).length, 0, "the code is freed");
});

test("TERRITORY ZERO rooms (FUT-007, D-1206): two teams of six, owner picks the mode, every team gets its key", () => {
  call("room_create", D);
  const c2 = call("room_get", D).room.code;
  assert.strictEqual(call("room_join", E, { code: c2 }).room.members[1].team, 0, "LAST CALL: E fills D's duo");
  assert.throws(() => call("room_set", E, { mode: "territory" }), /Only the room owner can change the mode/);
  assert.throws(() => call("room_set", D, { mode: "battle_royale" }), /LAST CALL, TERRITORY ZERO or LAST TRAIN/);
  const r = call("room_set", D, { mode: "territory" }).room;
  assert.deepStrictEqual([r.mode, r.teams, r.team_size], ["territory", 2, 6]);
  assert.deepStrictEqual(r.members.map((m) => m.team), [0, 1], "re-seated across the two big teams");
  assert.throws(() => call("room_set", E, { team: 2 }), /from 1 to 2/);
  assert.strictEqual(call("room_set", E, { team: 0 }).room.members[1].team, 0, "six seats a team");
  call("room_set", E, { team: 1 });
  hb("gs-2");
  const m = call("room_start", D).room.match;
  const me = call("room_get", E).room.match;
  assert.strictEqual(m.mode, "territory");
  assert.ok(m.duo !== "" && me.duo !== "" && m.duo !== me.duo, "one key per team, even a team of one");
  assert.strictEqual(hb("gs-2").mode, "territory", "the game server runs TERRITORY ZERO");
});

test("LAST TRAIN rooms (FUT-006, D-1207): three duos, a key for each", () => {
  const r = call("room_set", D, { mode: "last_train" }).room;
  assert.deepStrictEqual([r.mode, r.teams, r.team_size], ["last_train", 3, 2]);
  assert.throws(() => call("room_set", E, { team: 3 }), /from 1 to 3/);
  later(61000);   // the TERRITORY ZERO match details have expired
  call("room_set", E, { team: 2 });
  call("room_get", E);   // E is here
  hb("gs-3");
  const m = call("room_start", D).room.match;
  assert.strictEqual(m.mode, "last_train");
  assert.ok(m.duo !== "" && m.duo !== call("room_get", E).room.match.duo);
  assert.strictEqual(hb("gs-3").mode, "last_train");
});

console.log("ROOM TESTS done (" + passed + ")");
