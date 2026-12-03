// DR-048: Legend Worlds. A compact, create-only snapshot (AC1); read-only gameplay state (AC2); carry-over once, capped
// at 10 % of the average (AC3, DR-084); opt-in displays and deletion (AC4); anniversaries from data (AC5).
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
nk.accountDeleteId = () => {};
const U = Array.from({ length: 5 }, (_, i) => u(i + 1));
U.forEach((id, i) => call("username_set", id, { name: "legend" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
const NEW = "kalapur2";
const WS = vm.runInContext("WORLD_STATE", sandbox);
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
call("world_create", ADMIN, { world_id: NEW, name: "Kalapur II" });
U.forEach((id) => call("character_create", id, { world_id: W }));
const set = (id, f) => sandbox.socCharEdit(nk, id, W, f);
set(U[0], (v) => { v.money = 50000; v.reputation = 350; v.gear = ["rifle_x"]; v.lives = { xp: { police: 1600, reporter: 100 } }; v.look = { hair: "short" }; });
set(U[1], (v) => { v.money = 3000; v.reputation = -500; });
set(U[2], (v) => { v.money = 7000; });
set(U[3], (v) => { v.money = 0; });
set(U[4], (v) => { v.money = 0; });
// Average money = 60,000 / 5 = 12,000 → the carry-over cap is 1,200.
const sys = (key, value) => nk.storageWrite([{ collection: WS, key, userId: SYS, value, permissionRead: 0, permissionWrite: 0 }]);
sys(W + "_history", { chapters: [{ chapter: 1, season: 1, from: sandbox.__now - 90 * DAY, to: sandbox.__now - 30 * DAY,
  solver: { crew: "", then: "", emblem: "", members: [U[0], U[1]], street: { name: "", district: "", set: false } },
  fame: { police: [{ id: U[0], n: 4 }, { id: U[1], n: 2 }] }, couples: [], recap: { accusations: 3 } }] });
sandbox.wldAppend(nk, W, [{ type: "district_control", at: sandbox.__now, by: "game", data: {} }]);   // before: still writable
const ENDED = sandbox.__now;
const snapKey = () => store[WS + "/" + SYS + "/" + W + "_legend"];

test("AC1: archived only after the ending; one compact display-only snapshot, written once", () => {
  fails("legend_archive", U[0], { world_id: W }, /./);
  fails("legend_archive", ADMIN, { world_id: W }, /isn't decided/);
  sys(W + "_ending_result", { winner: "stop", shares: [{ option: "stop", percent: 60 }], scores: { stop: 70 }, top: [U[0], U[1], U[2]], at: ENDED,
    rules: { weights: {} }, voters: 5 });
  later(DAY);
  fails("legend_archive", ADMIN, { world_id: W }, /7 days' notice/);   // SYS-D1 AC4
  call("wm_archive_notice", ADMIN, { world_id: W });
  later(7 * DAY);
  const r = call("legend_archive", ADMIN, { world_id: W });
  assert.ok(r.ok && r.bytes > 0 && r.bytes < 8000, "compact: " + r.bytes);
  const snap = plain(goValue(snapKey().value));
  assert.strictEqual(snap.money_avg, 12000);
  assert.deepStrictEqual(Object.keys(snap).sort(), ["archived_at", "chapters", "characters", "ending", "map", "money_avg", "name", "world_id"]);
  const text = JSON.stringify(snap);
  ["rifle_x", "ledger", "seq", "ballot", "voters", "rules"].forEach((w) => assert.ok(!text.includes(w), "pruned: " + w));
  const version = snapKey().version;
  assert.strictEqual(call("legend_archive", ADMIN, { world_id: W }).already, true);
  assert.strictEqual(snapKey().version, version);
  assert.throws(() => nk.storageWrite([{ collection: WS, key: W + "_legend", userId: SYS, version: "*", value: {} }]));
});

test("AC2: a Legend World is read-only: no events, ticks, match money, new characters or character edits", () => {
  const before = JSON.stringify(plain(sandbox.wldChar(nk, U[0], W)));
  assert.throws(() => sandbox.wldAppend(nk, W, [{ type: "turf_take", at: sandbox.__now, by: "game", data: {} }]), /Legend World/);
  assert.strictEqual(server("world_tick", { world_id: W }).legend, true);
  assert.throws(() => sandbox.wldEarn(nk, U[0], W, 500, "match", "m1"), /Legend World/);
  server("match_result", { match_id: "m-legend", mode: "last_call", world: { world_id: W, events: [] },
    players: [{ user_id: U[0], world_char: { money: 900 } }] });
  fails("character_create", u(9), { world_id: W }, /Legend World/);
  fails("character_settings_set", U[0], { world_id: W, settings: { show_reputation: false } }, /Legend World/);
  assert.strictEqual(JSON.stringify(plain(sandbox.wldChar(nk, U[0], W))), before);
  assert.strictEqual(call("world_get", U[0], { world_id: W }).world.legend, true);
  // The new Chain's World is unaffected.
  call("character_create", U[0], { world_id: NEW });
  sandbox.wldAppend(nk, NEW, [{ type: "district_control", at: sandbox.__now, by: "game", data: {} }]);
});

test("AC3: carry-over once per character: look, titles, tier; money capped at 10 % of the average; no gear", () => {
  fails("chain_carry", U[0], { from_world: NEW, to_world: W }, /isn't a Legend World/);
  fails("chain_carry", U[1], { from_world: W, to_world: NEW }, /don't have a character/);   // no new character yet
  sandbox.socCharEdit(nk, U[0], NEW, (v) => { v.look = null; v.money = 100; });
  const r = call("chain_carry", U[0], { from_world: W, to_world: NEW });
  assert.deepStrictEqual([r.carried.money, r.carried.cap, r.carried.tier], [1200, 1200, "respected"]);
  assert.deepStrictEqual(r.carried.titles, ["police:Pro"]);            // reporter is still a Rookie
  const c = plain(sandbox.wldChar(nk, U[0], NEW));
  assert.strictEqual(c.money, 1300);
  assert.deepStrictEqual(c.gear, []);
  assert.deepStrictEqual(c.lives, {});                                 // no XP or unlocks
  assert.deepStrictEqual(c.look, { hair: "short" });
  assert.deepStrictEqual([c.legacy.from, c.legacy.tier], [W, "respected"]);
  const again = call("chain_carry", U[0], { from_world: W, to_world: NEW });
  assert.strictEqual(again.already, true);
  assert.strictEqual(plain(sandbox.wldChar(nk, U[0], NEW)).money, 1300);
  const ledger = plain(goValue(store["world_ledger/" + U[0] + "/" + NEW].value)).entries;
  assert.deepStrictEqual(ledger.map((e) => [e.change, e.balance, e.source]), [[1200, 1300, "carry:" + W]]);   // auditable
  // Below the cap the player keeps what they had; a crash on the write retries without doubling.
  call("character_create", U[1], { world_id: NEW });
  const real = nk.storageWrite;
  let fail = 1;
  nk.storageWrite = (objs) => { if (objs.length > 1 && fail-- > 0) { throw new Error("crash"); } return real(objs); };
  const r2 = call("chain_carry", U[1], { from_world: W, to_world: NEW });
  nk.storageWrite = real;
  assert.deepStrictEqual([r2.carried.money, r2.carried.tier], [1200, "notorious"]);   // 3,000 capped
  assert.strictEqual(plain(sandbox.wldChar(nk, U[1], NEW)).money, 1200);
  call("character_create", U[3], { world_id: NEW });
  assert.strictEqual(call("chain_carry", U[3], { from_world: W, to_world: NEW }).carried.money, 0);
  assert.strictEqual(call("legend_get", U[0], { world_id: W }).my_carry.money, 1200);
});

test("AC4: hall of fame and statues show opted-in players only; deletion removes them", () => {
  let g = call("legend_get", U[4], { world_id: W });
  assert.deepStrictEqual(g.ending.top, []);
  assert.strictEqual(g.ending.winner, "stop");
  assert.deepStrictEqual(g.chapters[0].fame.police.map((x) => x.name), ["legend0", "legend1"]);
  call("history_optin", U[0], { world_id: W, statue: true });
  call("history_optin", U[1], { world_id: W, statue: true });
  g = call("legend_get", U[4], { world_id: W });
  assert.deepStrictEqual(g.ending.top, ["legend0", "legend1"]);
  call("account_delete", U[1], { confirm: "DELETE" });
  g = call("legend_get", U[4], { world_id: W });
  assert.deepStrictEqual(g.ending.top, ["legend0"]);
  assert.deepStrictEqual(g.chapters[0].fame.police.map((x) => x.name), ["legend0"]);
  assert.ok(!Object.keys(store).some((k) => k.startsWith("legend/" + U[1] + "/")), "carry-over record removed");
});

test("AC5: anniversaries come from data (ending and chapters yearly by default; config changes them)", () => {
  let a = call("legend_get", U[0], { world_id: W }).anniversaries;
  const ending = a.filter((x) => x.kind === "ending")[0];
  assert.deepStrictEqual([ending.years, ending.starts, ending.active], [1, ENDED + 365 * DAY, false]);
  assert.strictEqual(a.filter((x) => x.kind === "chapter")[0].chapter, 1);
  later(365 * DAY - 8 * DAY + HOUR);                                       // a year after the ending, inside the 24 hours
  a = call("legend_get", U[0], { world_id: W }).anniversaries;
  assert.strictEqual(a.filter((x) => x.kind === "ending")[0].active, true);
  setConfig({ legend_anniversaries: [{ kind: "archive", every_days: 30, length_hours: 48 }, { kind: "bogus" }] });
  a = call("legend_get", U[0], { world_id: W }).anniversaries;
  assert.deepStrictEqual(a.map((x) => x.kind), ["archive"]);
  assert.strictEqual(a[0].years, 12);                              // archived 8 days after the ending; 12 × 30 days ahead
});

console.log("ALL LEGEND TESTS PASSED (" + passed + ")");
