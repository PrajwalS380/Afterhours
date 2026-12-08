// DR-030: carry-over and caravans. Carry rules as data applied in one write (AC1); a per-character money cap with the
// rest kept at home (AC2); caravan capacity, speed and map visibility (AC3); pass taxes to the treasury and fort
// holder (AC4); server-computed, logged ambush drops (AC5); goods with origin tags (AC6).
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
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "trader" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const wk = { collection: "worlds", key: W, userId: SYS };
nk.storageWrite([{ ...wk, value: { ...plain(nk.storageRead([wk])[0].value), phase: "after_drift" } }]);
[A, B, C, D].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
const gear15 = Array.from({ length: 15 }, (_, i) => "g" + i);
patch(A, { money: 50000, gear: gear15, reputation: 40, lives: { xp: { driver: 900 } } });
const Z = call("crew_create", C, { name: "Fort Wardens", join: "open" }).crew.crew_id;
const R = call("crew_create", D, { name: "Road Jackals", join: "open" }).crew.crew_id;
let r = 0;
const arrive = (id, island) => server("island_arrive", { world_id: W, user_id: id, island, ref: "i" + (++r) });

test("AC1 / AC2: carry-over in one write: money up to the cap, the rest stays home; gear up to the limit", () => {
  fails("island_arrive", A, { world_id: W, user_id: A, island: "al_sahra", ref: "x" }, /Servers only/);
  const m = arrive(A, "al_sahra").moved;
  assert.deepStrictEqual([m.money, m.left_money, m.gear, m.left_gear], [20000, 30000, 12, 3]);
  const c = ch(A);
  assert.deepStrictEqual([c.island, c.reputation, c.lives.xp.driver, c.accounts.kalapur, c.stashes.kalapur], ["al_sahra", 40, 900, 30000, ["g12", "g13", "g14"]],
    "reputation and skills come along");
  assert.strictEqual(server("island_arrive", { world_id: W, user_id: A, island: "al_sahra", ref: "i" + r }).moved, null, "once");
  // Going home again picks up what waited there.
  arrive(A, "kalapur");
  assert.deepStrictEqual([ch(A).money, ch(A).gear.length], [50000, 15]);
  arrive(A, "al_sahra");
  setConfig({ world_carry: { money_cap: 5000 } });
  arrive(B, "al_sahra");
  setConfig({});
  assert.strictEqual(ch(B).island, "al_sahra");
});

let CV;
test("AC6 / AC3: goods carry their origin; caravans have capacity, speed and show on the map", () => {
  fails("goods_buy", A, { world_id: W, good: "spice", qty: 5 }, /other island/);
  call("goods_buy", A, { world_id: W, good: "dates", qty: 40 });
  call("goods_buy", A, { world_id: W, good: "glass", qty: 20 });
  assert.strictEqual(ch(A).money, 20000 - 40 * 35 - 20 * 60);
  fails("caravan_load", A, { world_id: W, vehicle: "cart", route: "high_pass", goods: { dates: 40, glass: 20 } }, /more than this vehicle/, "100 > 30");
  fails("caravan_load", A, { world_id: W, vehicle: "truck", route: "high_pass", goods: { dates: 60 } }, /don't have those goods/);
  const r1 = call("caravan_load", A, { world_id: W, vehicle: "truck", route: "high_pass", goods: { dates: 30, glass: 20 } });
  CV = r1.caravan_id;
  assert.strictEqual(r1.arrives_at, sandbox.__now + 90 * MIN);
  later(30 * MIN);
  const map = call("caravan_map", C, { world_id: W }).caravans;
  assert.deepStrictEqual([map[0].from, map[0].to, map[0].route], ["al_sahra", "kalapur", "high_pass"]);
  assert.ok(map[0].progress > 0.2 && map[0].progress < 0.35, "no escort: NPC drivers 20 % slower (" + map[0].progress + ")");
});

test("Escorts: anyone may join, but never next to someone they blocked", () => {
  call("block_player", B, { target: A });
  fails("caravan_escort", B, { world_id: W, caravan_id: CV }, /isn't available/);
  call("caravan_escort", C, { world_id: W, caravan_id: CV });
  assert.strictEqual(call("caravan_map", D, { world_id: W }).caravans[0].escorts, 1);
});

test("AC5: an ambush drops 30 % of each good to the attackers, computed by the server and logged", () => {
  fails("caravan_ambush", D, { world_id: W, caravan_id: CV, crew: R, ref: "a" }, /Servers only/);
  const d = server("caravan_ambush", { world_id: W, caravan_id: CV, crew: R, ref: "a1" }).drop;
  assert.deepStrictEqual(d, { dates: 9, glass: 6 });
  assert.deepStrictEqual(server("caravan_ambush", { world_id: W, caravan_id: CV, crew: R, ref: "a1" }).drop, {}, "once per ref");
  assert.deepStrictEqual(plain(nk.storageRead([{ collection: "world_state", key: W + "_crew_goods_" + R, userId: SYS }])[0].value).goods, { dates: 9, glass: 6 });
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "caravan_ambushed"));
});

test("AC4: at arrival the pass tax goes half to the treasury, half to the crew holding the pass fort", () => {
  fails("caravan_unload", A, { world_id: W, caravan_id: CV }, /still on the road/);
  later(70 * MIN);
  nk.storageWrite([{ collection: "world_state", key: W + "_claims", userId: SYS, value: { openedAt: 1, points: { north_fort: { crew: Z, status: "permanent" } } } }]);
  server("crew_bank_loot", { world_id: W, crew_id: Z, clean: 10, dirty: 0, ref: "z" });   // makes Z's bank exist
  const bank0 = plain(sandbox.bankRead(nk, W, Z)).clean;
  call("treasury_set", ADMIN, { world_id: W, tax_rate: 10 });
  const m0 = ch(A).money;
  const res = call("caravan_unload", A, { world_id: W, caravan_id: CV });
  const value = 21 * Math.round(35 * 1.5) + 14 * Math.round(60 * 1.5);       // what's left, priced in Kalapur
  assert.deepStrictEqual([res.tax, res.paid_in], [Math.round(value * 0.1), "money"]);
  assert.strictEqual(ch(A).money, m0 - res.tax);
  assert.strictEqual(plain(sandbox.bankRead(nk, W, Z)).clean, bank0 + Math.floor(res.tax / 2));
  assert.strictEqual(plain(nk.storageRead([{ collection: "world_state", key: W + "_treasury", userId: SYS }])[0].value).balance, res.tax - Math.floor(res.tax / 2));
  assert.deepStrictEqual(ch(A).goods.kalapur, { dates: 21, glass: 14 });
  fails("treasury_set", ADMIN, { world_id: W, tax_rate: 30 }, /Bad request/, "within bounds (0–15 %)");
});

test("AC6 / D-200: goods sell for 1.5× away from their origin, as played trade income, capped per day", () => {
  arrive(A, "kalapur");
  const m0 = ch(A).money;
  const r1 = call("goods_sell", A, { world_id: W, good: "dates", qty: 10 });
  assert.deepStrictEqual([r1.paid, r1.origin], [10 * Math.round(35 * 1.5), "al_sahra"]);
  assert.strictEqual(ch(A).money, m0 + r1.paid);
  fails("goods_sell", A, { world_id: W, good: "fuel", qty: 1 }, /don't have those goods/);
  const r2 = call("goods_sell", A, { world_id: W, good: "glass", qty: 14 });
  assert.ok(r1.paid + r2.paid <= 6000, "the daily trade cap");
});

console.log(`world caravans: ${passed} tests passed`);
