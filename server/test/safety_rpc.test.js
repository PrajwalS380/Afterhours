// Block / mute / report RPCs (SAF-001/002/003/013) against an in-memory fake of Nakama storage.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; }, registerBeforeAuthenticateDevice: () => {},
  registerBeforeUpdateAccount: () => {}, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

const store = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({ collection: x.collection, key: x.key, userId: x.userId,
    value: JSON.parse(JSON.stringify(store[k(x)].value)) })),
  storageWrite: (objs) => objs.forEach((o) => { store[k(o)] = JSON.parse(JSON.stringify(o)); }),
  storageList: () => ({ objects: [] }),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
};
const warnings = [];
const logger = { info() {}, warn: (...a) => warnings.push(a), error() {} };
const A = "11111111-1111-1111-1111-111111111111";
const B = "22222222-2222-2222-2222-222222222222";
const C = "33333333-3333-3333-3333-333333333333";
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("block needs sign-in and a real other player", () => {
  assert.throws(() => rpc.block_player({ env: {}, node: "t" }, logger, nk, JSON.stringify({ target: B })), /Sign in/);
  assert.throws(() => call("block_player", A, { target: "bob" }), /Unknown player/);
  assert.throws(() => call("block_player", A, { target: A }), /That's you/);
});
test("block works both ways for isBlocked and also mutes", () => {
  call("block_player", A, { target: B });
  assert.ok(sandbox.isBlocked(nk, A, B) && sandbox.isBlocked(nk, B, A));
  assert.ok(!sandbox.isBlocked(nk, A, C));
  assert.deepStrictEqual(call("list_blocks", A).ids, [B]);
  assert.deepStrictEqual(call("list_mutes", A).ids, [B]);
});
test("blocked users can't see who blocked them", () => {
  assert.deepStrictEqual(call("list_blocks", B).ids, [], "B's own list is empty");
  const obj = store["safety/" + A + "/blocks"];
  assert.strictEqual(obj.permissionRead, 0, "only the server can read block lists");
});
test("unblock, and blocking twice keeps one entry", () => {
  call("block_player", A, { target: C });
  call("block_player", A, { target: C });
  assert.deepStrictEqual(call("list_blocks", A).ids, [B, C]);
  call("unblock_player", A, { target: B });
  assert.deepStrictEqual(call("list_blocks", A).ids, [C]);
});
test("mute and unmute", () => {
  call("mute_player", B, { target: C });
  assert.deepStrictEqual(call("list_mutes", B).ids, [C]);
  call("unmute_player", B, { target: C });
  assert.deepStrictEqual(call("list_mutes", B).ids, []);
});

test("SAF-002: mute by username (in a match) and list_mutes gives names", () => {
  const SYSU = "00000000-0000-0000-0000-000000000000";
  for (const [name, id] of [["bob", B], ["cat", C]]) {
    store["usernames/" + SYSU + "/" + name] = { value: { userId: id } };
    store["social/" + id + "/profile"] = { value: { username: name } };
  }
  call("mute_player", B, { name: "cat" });
  const l = call("list_mutes", B);
  assert.deepStrictEqual(l.ids, [C]);
  assert.deepStrictEqual(l.names, ["cat"]);
  assert.throws(() => call("mute_player", B, { name: "nobody" }), /Unknown player/);
  assert.throws(() => call("mute_player", B, { name: "bob" }), /That's you/);
  call("unmute_player", B, { name: "cat" });
  assert.deepStrictEqual(call("list_mutes", B), { ids: [], names: [] });
});
test("reports need a known reason and land in the moderator queue", () => {
  assert.throws(() => call("report_player", A, { target: B, category: "rude" }), /reason/);
  const r = call("report_player", A, { target: B, category: "harassment", match_id: "m1", note: "x".repeat(900) });
  const saved = store["reports/00000000-0000-0000-0000-000000000000/" + r.id].value;
  assert.strictEqual(saved.status, "open");
  assert.strictEqual(saved.reporter, A);
  assert.strictEqual(saved.note.length, 500, "note capped");
});
test("the same target within an hour isn't counted twice", () => {
  const again = call("report_player", A, { target: B, category: "harassment" });
  assert.ok(again.duplicate);
});
test("underage reports are urgent (SAF-013)", () => {
  const r = call("report_player", C, { target: B, category: "underage" });
  assert.strictEqual(store["reports/00000000-0000-0000-0000-000000000000/" + r.id].value.priority, "urgent");
  assert.ok(warnings.some((w) => String(w[0]).indexOf("URGENT") >= 0));
});
test("a second player's underage report pauses social features at once, not gameplay (SAF-013, D-120)", () => {
  assert.strictEqual(sandbox.hasBan(nk, B, "chat"), false, "one report alone doesn't");
  call("report_player", "66666666-6666-6666-6666-666666666666", { target: B, category: "underage" });   // a different player
  assert.strictEqual(sandbox.hasBan(nk, B, "chat"), true);
  assert.strictEqual(sandbox.hasBan(nk, B, "matchmaking"), false);
});
test("report spam is limited per day", () => {
  const D = "44444444-4444-4444-4444-4444444444";
  for (let i = 0; i < 10; i++) {
    call("report_player", D + String(i).padStart(2, "0"), { target: A, category: "cheating" });
  }
  // one reporter, many targets
  const R = "55555555-5555-5555-5555-555555555555";
  for (let i = 0; i < 10; i++) {
    call("report_player", R, { target: "66666666-6666-6666-6666-6666666666" + String(i).padStart(2, "0"), category: "other" });
  }
  assert.throws(() => call("report_player", R, { target: C, category: "other" }), /a lot of reports/);
});

console.log(`SAFETY RPC TESTS done (${passed})`);
