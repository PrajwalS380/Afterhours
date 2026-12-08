// SYS-D1: the World manager. Health scores; the cost before opening (AC3); merge dry-run report, then one
// maintenance-window apply (AC1); nothing owned is lost (AC2); 7 days of notice (AC4); edge cases.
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
const wallets = {};
const ledger = {};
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
  walletUpdate: (userId, changeset, metadata) => {
    const next = { ...(wallets[userId] || {}) };
    for (const c in changeset) {
      next[c] = (next[c] || 0) + changeset[c];
      if (next[c] < 0) throw new Error("wallet update rejected, negative value");
    }
    wallets[userId] = next;
    (ledger[userId] = ledger[userId] || []).unshift({ changeset: clone(changeset), metadata: clone(metadata) });
    return {};
  },
  accountGetId: (userId) => ({ wallet: JSON.stringify(wallets[userId] || {}) }),
};
const logs = [];
// B-0: players have passed the account gate (adult + current terms).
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
const logger = { info: (...a) => logs.push(a.join(" ")), warn: (...a) => logs.push(a.join(" ")), error: (...a) => logs.push(a.join(" ")) };
const u = (i) => "cdcdcdcd-6666-6666-6666-" + String(i).padStart(12, "0");
const [A, B, C, D, E, F] = [1, 2, 3, 4, 5, 6].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const fails = (name, uid, body, re) => assert.throws(() => call(name, uid, body), re);
// Groups of 2+ agree on the board first (SYS-M5); these tests drive the accusation itself (SYS-M6) directly.
const acc = (uid, body) => plain(sandbox.mysAccuse(nk, logger, uid, sandbox.mysLoadForMember(nk, uid, body.case_id),
  sandbox.mysCheckAnswer(sandbox.mysTemplateById(sandbox.mysCaseLoad(nk, body.case_id).templateId), body.answer)));
const accFails = (uid, body, re) => assert.throws(() => acc(uid, body), re);
const server = (name, body) => JSON.parse(rpc[name]({ env: {}, node: "t" }, logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const SYS = "00000000-0000-0000-0000-000000000000";
const plain = (x) => JSON.parse(JSON.stringify(x));
let mid = 0;
const P = (id, team, extra) => Object.assign({ user_id: id, team, placement: team + 1, extracted: true, alive_s: 600 }, extra || {});
const huntMatch = (caseId, players, events) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6,
  duration_s: 960, players, events: events || [], case_id: caseId });
const lastCall = (players) => server("match_result", { match_id: "lc" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players });

const caseOf = (id) => plain(sandbox.mysCaseLoad(nk, id));
const tpl = (c) => plain(sandbox.mysTemplateById(c.templateId));
const wrongAnswer = (c, right) => {   // an answer with exactly `right` slots correct
  const t = tpl(c);
  const out = {};
  t.slots.forEach((s, i) => { out[s.id] = i < right ? c.truth[s.id] : s.candidates.find((x) => x.id !== c.truth[s.id]).id; });
  return out;
};
const coins = (uid) => sandbox.socBalance(nk, uid);
const xp = (uid) => call("progress_get", uid).xp;
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);

// The truth must never appear before a group's case is solved or closed (AC1, SYS-M1 AC5).
const SECRET = ["truth", "rules", "seed", "subSeed", "herring", "values", "op", "if", "templateVersion", "answer", "missed"];
const keysOf = (x, out = []) => { if (x && typeof x === "object") for (const [k, v] of Object.entries(x)) { out.push(k); keysOf(v, out); } return out; };
const noSecrets = (label, payload) => keysOf(plain(payload)).forEach((k) => assert.ok(!SECRET.includes(k), label + " leaks " + k));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
nk.multiUpdate = (acc, objs) => { if (objs && objs.length) nk.storageWrite(objs); return {}; };
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const MIN = 60 * 1000;
const HOUR = 60 * MIN;
const DAY = 24 * HOUR;
nk.storageList = (userId, collection) => ({ objects: Object.keys(store)
  .filter((key) => key.startsWith(collection + "/" + (userId ? userId + "/" : "")))
  .map((key) => ({ collection, userId: key.split("/")[1], key: key.split("/")[2], value: goValue(store[key].value), version: store[key].version })) });
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "mover" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
["north", "south"].forEach((w) => call("world_create", ADMIN, { world_id: w, name: w }));
call("world_create", ADMIN, { world_id: "east", name: "east", settings: { season: "none" } });
call("character_create", A, { world_id: "north" });
call("character_create", B, { world_id: "north" });
call("character_create", B, { world_id: "south" });
call("character_create", C, { world_id: "south" });
call("character_create", C, { world_id: "east" });
const edit = (u, w, f) => sandbox.socCharEdit(nk, u, w, f);
edit(A, "north", (v) => { v.money = 4321; v.look = { hair: "long" }; v.lives = { xp: { police: 700 } }; v.gear = ["torch"]; v.lastSeen = 0; });
edit(B, "north", (v) => { v.money = 10; v.lastSeen = 0; });
edit(B, "south", (v) => { v.money = 999; });
nk.storageWrite([{ collection: "social", key: "world_home", userId: A, value: { world: "north" }, permissionRead: 0, permissionWrite: 0 }]);
const char = (u, w) => plain(sandbox.wldChar(nk, u, w));

test("health scores per World (admins), with their parts", () => {
  fails("wm_health", A, {}, /./);
  const h = call("wm_health", ADMIN, {}).worlds;
  const by = Object.fromEntries(h.map((x) => [x.world_id, x]));
  assert.deepStrictEqual(Object.keys(by).sort(), ["east", "north", "south"]);
  assert.strictEqual(by.south.parts.active, 2);
  assert.strictEqual(by.north.parts.active, 0);
  assert.ok(by.south.score > by.north.score && by.south.score < 40);
});

test("AC3: a new World's cost is shown before it opens", () => {
  let p = call("wm_open_plan", ADMIN, { world_id: "west", name: "West" });
  assert.deepStrictEqual([p.cost.known, p.cost.monthly_inr], [false, null]);
  fails("wm_open", ADMIN, { world_id: "west", name: "West" }, /cost first/);
  fails("wm_open", ADMIN, { world_id: "west", name: "West", cost_seen: 0 }, /cost first/);
  setConfig({ world_costs: { per_world_monthly_inr: 0, basis: "same server" } });
  p = call("wm_open_plan", ADMIN, { world_id: "west", name: "West" });
  assert.deepStrictEqual([p.cost.known, p.cost.monthly_inr], [true, 0]);
  fails("wm_open", ADMIN, { world_id: "west", name: "West", cost_seen: "unknown" }, /cost first/);
  call("wm_open", ADMIN, { world_id: "west", name: "West", cost_seen: 0 });
  assert.ok(call("world_cards", D, {}).cards.length >= 1);
  fails("wm_open_plan", ADMIN, { world_id: "west", name: "West" }, /already exists/);
  setConfig({});
});

test("AC1: the merge dry run reports every conflict and changes nothing; refusals are explained", () => {
  const before = JSON.stringify(store);
  const r = call("wm_merge_plan", ADMIN, { a: "north", b: "south" });
  assert.strictEqual(r.dry_run, true);
  assert.deepStrictEqual(r.problems, []);
  const rep = r.report;
  assert.deepStrictEqual([rep.source, rep.target, rep.characters_moving, rep.accounts_in_both, rep.chain_point_ok, rep.low_health],
    ["north", "south", 1, 1, true, true]);
  assert.deepStrictEqual(rep.crew_name_clashes, []);
  assert.ok(![A, B, C].some((id) => JSON.stringify(r).includes(id)), "no player ids in the report");
  assert.strictEqual(JSON.stringify(store), before, "a dry run writes nothing");
  assert.ok(call("wm_merge_plan", ADMIN, { a: "north", b: "east" }).problems.includes("different_chain_point"));
  setConfig({ wm_health: { merge_below: 5 } });
  assert.deepStrictEqual(call("wm_merge_plan", ADMIN, { a: "north", b: "south", save: true }).problems, ["not_low_health"]);
  setConfig({});
});

test("AC4 + AC1 + AC2: 7 days' notice, a frozen maintenance window, then characters move with everything they own", () => {
  const r = call("wm_merge_plan", ADMIN, { a: "north", b: "south", save: true });
  assert.strictEqual(r.effective_at, sandbox.__now + 7 * DAY);
  fails("wm_merge_plan", ADMIN, { a: "north", b: "south", save: true }, /already planned/);
  assert.deepStrictEqual(call("wm_notices", A, {}).notices.map((n) => [n.kind, n.world_id, n.into, n.choose]), [["merge", "north", "south", false]]);
  const nb = call("wm_notices", B, {}).notices;
  assert.deepStrictEqual(nb.map((n) => n.kind).sort(), ["merge", "merge_in"]);
  assert.strictEqual(nb.filter((n) => n.kind === "merge")[0].choose, true);
  assert.deepStrictEqual(call("wm_notices", D, {}).notices, []);
  fails("wm_merge_choose", A, { source: "north", keep: "source" }, /Bad request/);   // only for players in both
  call("wm_merge_choose", B, { source: "north", keep: "source" });
  fails("wm_merge_apply", ADMIN, { source: "north" }, /7 days' notice/);
  later(7 * DAY);
  fails("wm_merge_apply", ADMIN, { source: "north" }, /Freeze both/);
  call("world_freeze", ADMIN, { world_id: "north", on: true });
  call("world_freeze", ADMIN, { world_id: "south", on: true });
  const aBefore = char(A, "north");
  const done = call("wm_merge_apply", ADMIN, { source: "north" });
  assert.deepStrictEqual([done.moved, done.accounts_in_both], [1, 1]);
  const aAfter = char(A, "south");
  assert.deepStrictEqual(aAfter, aBefore);                          // AC2: money, look, lives, gear unchanged
  assert.strictEqual(char(A, "north"), null);
  assert.strictEqual(plain(sandbox.socRead(nk, A, "world_home")).world, "south");
  // Edge case: B chose the northern character; the southern one is kept read-only.
  assert.strictEqual(char(B, "south").money, 10);
  assert.strictEqual(plain(goValue(store["merged/" + B + "/south"].value)).char.money, 999);
  assert.strictEqual(plain(sandbox.wldRecord(nk, "north")).merged_into, "south");
  assert.ok(!call("world_cards", D, {}).cards.some((c) => c.world_id === "north"));
  assert.throws(() => call("wm_merge_apply", ADMIN, { source: "north" }), /Bad request/);   // applied once
});

console.log("ALL WORLD MANAGER TESTS PASSED (" + passed + ")");
