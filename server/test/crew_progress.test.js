// Crew XP, levels and weekly crew challenges (CRW-004, D-1184).
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = {};
vm.createContext(sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
const noop = () => {};
const logger = { info: noop, warn: noop, error: noop, debug: noop };
sandbox.InitModule({ env: {}, node: "t" }, logger, {}, new Proxy({}, {
  get: (_t, name) => (name === "registerRpc" ? (id, fn) => { rpc[id] = fn; } : noop) }));

const store = {};
let ver = 0;
const key = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
const nk = {
  storageRead: (keys) => keys.filter((k) => store[key(k)]).map((k) => ({ collection: k.collection, key: k.key, userId: k.userId,
    version: store[key(k)].version, value: JSON.parse(JSON.stringify(store[key(k)].value)) })),
  storageWrite: (objs) => { for (const o of objs) store[key(o)] = { version: String(++ver), value: JSON.parse(JSON.stringify(o.value)) }; return []; },
  storageList: () => ({ objects: [] }),
  accountGetId: (id) => ({ user: { userId: id, username: "u", metadata: {} } }),
  usersGetId: (list) => list.map((id) => ({ userId: id, username: "u", metadata: {} })),
};
const me = { env: {}, node: "t", userId: "aaaaaaaa-0000-0000-0000-000000000001" };
const other = { env: {}, node: "t", userId: "aaaaaaaa-0000-0000-0000-000000000002" };
const call = (ctx, id, body) => JSON.parse(rpc[id](ctx, logger, nk, JSON.stringify(body || {})));
let passed = 0;
const test = (name, fn) => { fn(); passed++; console.log("ok   ", name); };
const SYS = "00000000-0000-0000-0000-000000000000";
const put = (collection, userId, k, value) => { store[collection + "/" + userId + "/" + k] = { version: String(++ver), value: value }; };
const now = Date.now();
const c = "aaaaaaaa-0000-0000-0000-000000000003";
const joinedAt = now - 3 * 86400000;
put("crews", SYS, "crew1", { id: "crew1", name: "Night Owls", leader: me.userId, officers: [], members: [{ id: me.userId, at: joinedAt }, { id: c, at: joinedAt }], requests: [] });
put("social", me.userId, "crew", { id: "crew1" });
put("social", c, "crew", { id: "crew1" });
const match = (at, xp, extra) => Object.assign({ match_id: "m" + at, at: at, xp: xp, placement: 3, extracted: true, eliminations: 2, revives: 1, cash: 500 }, extra || {});
put("social", me.userId, "progress", { history: [
  match(joinedAt - 1000, 250),                       // before joining: not counted
  match(now - 60000, 250), match(now - 50000, 900),  // second one capped at 300 per match
  match(now - 40000, 250, { room: true }),           // private room: never counts
] });
put("social", c, "progress", { history: [match(now - 30000, 200, { placement: 1 })] });

test("crew XP from members' matches while in the crew, capped per match, rooms never (AC1)", () => {
  const p = call(me, "crew_progress_get");
  assert.strictEqual(p.crew_id, "crew1");
  assert.strictEqual(p.xp, 250 + 300 + 200);
  assert.strictEqual(p.level, 1);
  assert.strictEqual(p.next_level_xp, 1000);
});
test("counted once: opening the page again adds nothing", () => {
  assert.strictEqual(call(other, "crew_progress_get").crew_id, "", "not in a crew");
  assert.strictEqual(call(me, "crew_progress_get").xp, 750);
});
test("the daily cap per member and the level (AC2)", () => {
  const h = store["social/" + c.toString() + "/progress"].value.history;
  for (let i = 0; i < 6; i++) h.push(match(now - 20000 + i, 300));
  const p = call(me, "crew_progress_get");
  assert.strictEqual(p.xp, 750 + 400, "member c reaches 600 for the day");
  assert.strictEqual(p.level, 2);
});
test("3 weekly challenges from match stats only, cosmetic rewards, targets scaled by size (AC3, AC4)", () => {
  const p = call(me, "crew_progress_get");
  assert.strictEqual(p.challenges.length, 3);
  for (const ch of p.challenges) {
    assert.ok(["matches", "extractions", "wins", "eliminations", "revives", "cash"].indexOf(ch.stat) >= 0);
    assert.ok(/^banner_/.test(ch.reward));
    assert.ok(!/message|chat|date|request|connect|invite/i.test(ch.title));
    assert.ok(ch.progress <= ch.target);
  }
  const play = p.challenges.find((x) => x.stat === "matches");
  if (play) assert.strictEqual(play.target, 10, "5 per member × 2 members");
});
test("a member who leaves keeps what they gave", () => {
  const crew = store["crews/" + SYS + "/crew1"].value;
  crew.members = crew.members.filter((m) => m.id !== c);
  assert.strictEqual(call(me, "crew_progress_get").xp, 1150);
});
console.log(`crew_progress: ${passed} tests passed`);
