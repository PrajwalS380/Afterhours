// What a night brings is said by the server (LB-3): the game server's word counts in full, once; a phone's word counts half and only as far as a person can get.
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
sandbox.InitModule({ env: {}, node: "t" }, logger, {}, new Proxy({}, { get: (_t, name) => (name === "registerRpc" ? (id, fn) => { rpc[id] = fn; } : noop) }));
const fact = (name) => JSON.parse(JSON.stringify(vm.runInContext(name, sandbox)));

const SYS = "00000000-0000-0000-0000-000000000000";
const A = "aaaaaaaa-0000-0000-0000-000000000001", B = "aaaaaaaa-0000-0000-0000-000000000002";
const DAY = 86400000;
let store, wallets, ledger, ver = 0, busy = 0, dice = 1, meanwhile = null;
const key = (o) => o.collection + "/" + (o.userId || "") + "/" + o.key;
const copy = (x) => JSON.parse(JSON.stringify(x));
const nk = {
  storageRead: (keys) => keys.filter((k) => store[key(k)]).map((k) => ({ collection: k.collection, key: k.key, userId: k.userId, version: store[key(k)].version, value: copy(store[key(k)].value) })),
  storageWrite: () => { throw new Error("coins and things only ever change together"); },
  storageList: () => ({ objects: [] }),
  accountGetId: (id) => ({ user: { userId: id }, wallet: copy(wallets[id] || {}) }),
  uuidv4: () => { dice = (dice * 48271) % 2147483647; return ("0000000" + ((dice * 2) >>> 0).toString(16)).slice(-8) + "-0000-4000-8000-000000000000"; },
  // as in Nakama 3.42: five of them, all or nothing
  multiUpdate: (accounts, writes, deletes, purses, book) => {
    assert.ok(accounts === null && deletes === null && Array.isArray(purses) && book === true);
    if (meanwhile) { const m = meanwhile; meanwhile = null; m(); }
    if (busy > 0) { busy--; throw new Error("version check failed"); }
    for (const o of writes) {
      const old = store[key(o)];
      if (o.version === "*" ? old : !old || old.version !== o.version) throw new Error("version check failed");
      assert.ok(o.permissionRead === 0 && o.permissionWrite === 0);
    }
    const after = copy(wallets);
    for (const p of purses) {
      const w = after[p.userId] || (after[p.userId] = {});
      for (const k of Object.keys(p.changeset)) { w[k] = (w[k] || 0) + p.changeset[k]; if (w[k] < 0) throw new Error("negative"); }
    }
    wallets = after;
    for (const o of writes) store[key(o)] = { version: String(++ver), value: copy(o.value) };
    for (const p of purses) ledger.push(copy(p));
    return {};
  },
};
let now, test_;
sandbox.socNow = () => now;
const call = (id, who, body) => JSON.parse(rpc[id]({ env: { AH_ALLOW_DEVICE_AUTH: test_ ? "true" : "false" }, node: "t", userId: who }, logger, nk, JSON.stringify(body || {})));
sandbox.matchTicketUser = (ctx, n, ticket, token) => (token === "tok" && ticket.startsWith("t.") ? ticket.slice(2) : "");
const said = (name, of, extra) => JSON.parse(rpc.kv_night_said(Object.assign({ env: {}, node: "t" }, extra), logger, nk, JSON.stringify({ token: "tok", night: name, of: of }))).of;
const saw = (d, who, ago) => ({ ticket: "t." + (who || A), ago: ago || 0, night: Object.assign({ level: 1, seconds: 480 }, d) });
const P1 = "phone0001", P2 = "phone0002";
const start = (isTest) => { store = {}; wallets = {}; ledger = []; busy = 0; meanwhile = null; test_ = !!isTest; now = Date.UTC(2027, 0, 6, 12); };
const join = (who, purse) => call("kv_purse_take", who || A, { phone: P1, purse: purse });
const tell = (orders, who, phone, say) => call("kv_purse_tell", who || A, { phone: phone || P1, orders: orders, say: say });
const night = (nr, d) => ({ nr: nr, do: "night", night: Object.assign({ level: 1, seconds: 480, ended: now / 1000 }, d) });
const rich = (kauri, moti, who) => { wallets[who || A] = Object.assign({}, wallets[who || A], { kauri: kauri, moti: moti }); ledger = []; };
const bag = (who) => store["social/" + (who || A) + "/kv_purse"].value;
// The book and the purse say the same: for every coin, the sum of all changes is what is there.
const adds_up = (who) => {
  const sum = {};
  for (const l of ledger.filter((x) => x.userId === (who || A))) for (const k of Object.keys(l.changeset)) sum[k] = (sum[k] || 0) + l.changeset[k];
  for (const k of ["kauri", "moti", "mohar"]) assert.strictEqual((wallets[who || A] || {})[k] || 0, sum[k] || 0, k);
};
let passed = 0;
const test = (name, fn) => { fn(); passed++; console.log("ok   ", name); };

const story = () => call("kv_purse_get", A, { phone: P1 }).story;

test("the same numbers as the phone's own sums", () => {
  const e = (d, share) => sandbox.kvEmbers(Object.assign({ level: 1, people: 12, before: 0, lasted: 0, up: false, won: false, beaten: 0 }, d), share === undefined ? 1 : share);
  assert.deepStrictEqual([e({}), e({ lasted: 1, before: 11, up: true, won: true, beaten: 9 }), e({ lasted: 0.5, before: 5.5 }), e({ level: 6, lasted: 0.1 }), e({ level: 6, lasted: 0.1, before: 4 })], [0, 135, 25, -9, 10]);
  assert.strictEqual(e({ lasted: 1, before: 11, up: true, won: true, beaten: 9 }, 0.5), 15 + 10 + 20 + 10 + 13);
  assert.deepStrictEqual([0, 119, 120, 359, 360, 9359, 9360, 11499, 11500].map((x) => sandbox.kvHour(x)), [0, 0, 1, 1, 2, 11, 12, 12, 13]);
  assert.deepStrictEqual([1, 2, 5, 6].map((l) => sandbox.kvNeeds(l)), [150, 200, 200, 300]);
});

test("only a game server may say it, and only for a real ticket", () => {
  start();
  join();
  assert.throws(() => said("night-0001", [saw({})], { userId: A }), /Servers only/);
  assert.throws(() => said("x", [saw({})]), /Which night/);
  assert.deepStrictEqual(said("night-0001", [{ ticket: A }, {}, null, saw({}, B)]).map((x) => x.why), ["ticket", "ticket", "ticket", "hello"]);
  assert.strictEqual(ledger.length, 0);
});

test("a shared night counts in full: coins, Embers, takedowns, level", () => {
  start();
  join();
  const a = said("night-0001", [saw({ beaten: 4, helped: 2, before: 11, up: true, won: true, arms: { kestrel: 4 } })])[0];
  assert.deepStrictEqual([a.ok, a.kauri, a.embers, a.level, a.ring, a.rose], [true, 280, 130, 1, 130, false]);
  const b = said("night-0002", [saw({ seconds: 300, before: 6 })])[0];
  assert.strictEqual(b.why, "time", "nobody is in two places");
  now += 480000;
  const c = said("night-0002", [saw({ seconds: 300, before: 6 })])[0];
  assert.deepStrictEqual([c.embers, c.level, c.ring, c.rose], [30, 2, 10, true], "survived once, and full");
  assert.deepStrictEqual([story().tide_embers, story().trail, bag().sure.beaten, bag().n.nights], [160, [], 4, 2]);
  assert.strictEqual(call("kv_purse_get", A, { phone: P2 }).last.kauri, c.kauri);
  adds_up();
});

test("the same night said again, by a lost answer or at the same moment, is paid once", () => {
  start();
  join();
  meanwhile = () => assert.strictEqual(said("night-0001", [saw({ beaten: 4 })])[0].ok, true);
  assert.strictEqual(said("night-0001", [saw({ beaten: 4 })])[0].why, "again");
  for (let i = 0; i < 5; i++) assert.strictEqual(said("night-0001", [saw({ beaten: 4 })])[0].why, "again");
  assert.strictEqual(said("night-0001", [saw({}), saw({})]).filter((x) => x.ok).length, 0);
  assert.deepStrictEqual([bag().n.nights, ledger.filter((l) => l.metadata.reason === "kv_night").length], [1, 1]);
  busy = 99;
  now += DAY;
  assert.strictEqual(said("night-0002", [saw({})])[0].why, "busy");
  busy = 0;
  assert.strictEqual(said("night-0002", [saw({})])[0].ok, true, "later it goes through");
  adds_up();
});

test("alone: in full up to level 5, half of it after that, never above your own level, and a shelter only when there was time to reach it", () => {
  start();
  join();
  const full = tell([night(1, { level: 300, beaten: 11, before: 11, up: true, won: true })]).answers[1];
  assert.deepStrictEqual([full.embers, full.level, bag().n.beaten], [30 + 20 + 40 + 20 + 25, 1, 11]);
  start();
  join();
  bag().level = 6;
  const long = fact("KV_LEVEL_MINUTES")[5] * 60;
  const r = tell([night(1, { level: 300, seconds: long, beaten: 11, before: 49, up: true, won: true })]).answers[1];
  assert.deepStrictEqual([r.embers, r.level], [15 + 10 + 20 + 10 + 13, 6]);
  assert.strictEqual(tell([night(2, { level: 6, before: 49, seconds: long * 5 / 12, up: true, won: true })]).answers[2].embers, 6 + 10, "after five twelfths no door is open");
  assert.deepStrictEqual([bag().n.survived, bag().n.beaten, bag().sure], [1, 5, {}]);
  const conf = sandbox.socConfig;
  sandbox.socConfig = () => ({ values: { kv_night: { alone: 0.25 } } });
  assert.strictEqual(tell([night(3, { level: 6, seconds: long })]).answers[3].kauri, 27, "the share is a setting");
  sandbox.socConfig = () => ({ values: { kv_night: { alone_full_to: 6 } } });
  assert.strictEqual(tell([night(4, { level: 6, seconds: long })]).answers[4].kauri, 108, "and so is up to where it is full");
  sandbox.socConfig = conf;
});

test("whoever is above level 5 gets half alone, also for going back to level 1; the rise itself is still paid in full", () => {
  start();
  join();
  bag().level = 40;
  const back = tell([night(1, { level: 1, beaten: 11 })]).answers[1];
  assert.deepStrictEqual([back.kauri, bag().n.beaten], [132, 5], "half of 264, the first night of a day");
  start();
  join();
  Object.assign(bag(), { level: 5, ring: 199, in_once: true });
  const rise = tell([night(1, { level: 5, seconds: fact("KV_LEVEL_MINUTES")[4] * 60, beaten: 4, up: true })]).answers[1];
  assert.deepStrictEqual([rise.rose, rise.level, rise.kauri >= 252], [true, 6, true]);
});

test("a changed phone that says the best night all day long gets no more than who plays twelve such nights", () => {
  const most = { beaten: 99, downs: 999, hits: 9999, blows: 9999, shots: 9999, shots_hit: 9999, heads: 9999, coats: 99, helped: 9, before: 99, up: true, won: true, arms: { kestrel: 99 }, level: 720, level_now: 720, trail: ["cape", "oilskin"],
    kauri: 1e9, moti: 1e9, embers: 1e9, ring: 1e9, tide_embers: 1e9, gifts: ["kestrel/cloudburst"], stones: ["won_100"], sure: true };
  const best = { beaten: 5, downs: 8, hits: 60, blows: 60, shots: 400, shots_hit: 60, heads: 5, coats: 3, helped: 2, before: 11, up: true, won: true, arms: { kestrel: 5 } };
  const play = (d, nights) => {
    start();
    join();
    for (let day = 0; day < 10; day++) {
      now = Date.UTC(2027, 0, 6 + day, 18, 30);                      // midnight in India
      const all = [];
      for (let i = 0; i < nights; i++) { now += 20 * 60000; all.push(night(day * 100 + i + 1, Object.assign({}, d, { level: d.level || bag().level, beaten: d.level || bag().level > 5 ? d.beaten : fact("KV_LEVEL_PEOPLE")[bag().level - 1] - 1, before: d.level ? 99 : fact("KV_LEVEL_PEOPLE")[bag().level - 1] - 1, seconds: d.level ? 1e9 : fact("KV_LEVEL_MINUTES")[bag().level - 1] * 60 }))); tell(all.slice(-1)); }
    }
    adds_up();
    const s = story();
    return { level: s.level, tide: s.tide_embers, kauri: wallets[A].kauri, moti: wallets[A].moti, trail: s.trail.length, beaten: bag().n.beaten, things: Object.keys(bag().owned).length, nights: bag().n.nights };
  };
  const honest = play(best, 12), liar = play(most, 60);
  console.log("      honest " + JSON.stringify(honest) + "\n      liar   " + JSON.stringify(liar));
  for (const k of ["level", "tide", "kauri", "moti", "trail", "things", "beaten"]) assert.ok(liar[k] <= honest[k], k);
});

test("a new season: the best hour stays, half of the Embers go along", () => {
  start();
  join();
  Object.assign(bag(), { tide_embers: 1001, tide_best: 4 });
  assert.strictEqual(story().tide, 1);
  now += 84 * DAY;
  assert.deepStrictEqual([story().tide, story().tide_embers, story().tide_best, story().past], [2, 500, 2, { 1: 4 }]);
  now += 2 * 84 * DAY;
  tell([night(1, { seconds: 0 })]);
  assert.deepStrictEqual([story().tide, story().tide_embers, story().past], [4, 0, { 1: 4 }], "who was away for a whole one begins again");
});

test("a tester's level and Embers come along once, and silly ones are cut", () => {
  start(true);
  const r = join(A, { id: "a".repeat(32), level: 4, ring: 120, in_once: true, tide: 1, tide_embers: 1500, tide_best: 9, past: { 0: 5, 9: 9, x: 1 }, trail: ["vest", "cape", "crown"], stones: ["tester", "tester_mohar"] });
  assert.deepStrictEqual(r.story, { level: 4, ring: 120, in_once: true, tide: 1, tide_embers: 1500, tide_best: 9, past: { 0: 5 }, trail: ["vest", "cape"] });
  start(true);
  const s = join(A, { id: "b".repeat(32), level: 1e9, ring: 1e9, tide: -1, tide_embers: "x", tide_best: 99, past: [1], trail: "all" }).story;
  assert.deepStrictEqual([s.level, s.tide, s.tide_embers, s.tide_best, s.trail], [720, 1, 0, 13, []]);
});

test("the trail gives a piece that a chest had brought before: Moti instead, once", () => {
  start();
  join();
  Object.assign(bag(), { tide_embers: 190, owned: { "wear/vest": 1 } });
  const a = said("night-0001", [saw({ seconds: 480 })])[0];
  assert.ok(story().trail.indexOf("vest") >= 0 && a.moti >= 10 && bag().stones.twice_vest === 1);
  now += DAY;
  assert.strictEqual(said("night-0002", [saw({ seconds: 0 })])[0].moti, 0);
  adds_up();
});

test("the game server names the gun, the purse knows what it wears", () => {
  start();
  join();
  Object.assign(bag(), { owned: { "kestrel/cloudburst": 1 }, on: { kestrel: "cloudburst" } });
  said("night-0001", [saw({ with: ["kestrel", "vesper"] })]);
  assert.deepStrictEqual(bag().used, { "kestrel/cloudburst": 1 });
});

console.log(passed + " passed");
