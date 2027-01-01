// Coins on the server (S-24, LB-1): nothing twice, nothing for a phone that lies, all or nothing.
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

test("who never said hello has nothing, and a real server gives nothing for free", () => {
  start(false);
  assert.deepStrictEqual(call("kv_purse_get", A, { phone: P1 }), { joined: false, take_over: false });
  assert.throws(() => tell([night(1)]), /hello/);
  const r = join(A, { id: "a".repeat(32), kauri: 50000, owned: ["kestrel/dusk"] });
  assert.deepStrictEqual([r.joined, r.took, r.kauri, r.moti, r.mohar, r.owned.length], [true, false, 0, 0, 0, 0]);
  for (const phone of [undefined, "x", "a b c d e f g h", "../../../etc"]) assert.throws(() => call("kv_purse_get", A, { phone: phone }), /couldn't be read/);
});

test("a night alone pays half of 280, 60, 0, and nothing after twelve in one day", () => {
  start();
  join();
  assert.deepStrictEqual([tell([night(1, { seconds: 0 })]).answers[1].kauri, tell([night(2, { seconds: 480, beaten: 4, helped: 2 })]).answers[2].kauri], [120, 140], "levels 1 to 5: in full");
  start();
  join();
  bag().level = 6;
  const six = (nr, d) => night(nr, Object.assign({ level: 6, seconds: fact("KV_LEVEL_MINUTES")[5] * 60 }, d));
  const a = tell([six(1, { beaten: 4, helped: 2 })]);
  assert.strictEqual(a.answers[1].kauri, 140);
  assert.strictEqual(tell([six(2, { seconds: 0 })]).answers[2].kauri, 30);
  assert.strictEqual(tell([six(3, { quit: true })]).answers[3].kauri, 0);
  for (let i = 4; i <= 12; i++) tell([six(i, { seconds: 0 })]);
  assert.strictEqual(tell([six(13, { seconds: 0 })]).answers[13].kauri, 0);
  now += DAY;
  assert.strictEqual(tell([six(14, { seconds: 0 })]).answers[14].kauri, 60);
  adds_up();
});

test("the answer was lost: the same order again is paid once and says the same", () => {
  start();
  join();
  const a = tell([night(1)]);
  for (let i = 0; i < 5; i++) assert.deepStrictEqual(tell([night(1, { beaten: 9 })]), a);
  rich(600, 0);
  const c = tell([{ nr: 2, do: "chest", kind: "bronze" }]);
  const d = tell([{ nr: 2, do: "chest", kind: "bronze" }]);
  assert.strictEqual(c.answers[2].got, d.answers[2].got);
  assert.deepStrictEqual([d.kauri, d.owned.length], [0, 1]);
  for (let i = 3; i < 100; i++) tell([{ nr: i, do: "chest", kind: "gold" }]);
  assert.deepStrictEqual(tell([{ nr: 2, do: "chest", kind: "bronze" }]).answers[2], { ok: false, why: "done" }, "long forgotten, and still not done again");
});

test("two phones at once: one chest for the last shells, and nights of both count", () => {
  start();
  join();
  rich(600, 0);
  let other;
  meanwhile = () => { other = tell([{ nr: 1, do: "chest", kind: "bronze" }], A, P2); };
  const mine = tell([{ nr: 1, do: "chest", kind: "bronze" }], A, P1);
  assert.strictEqual(other.answers[1].ok, true);
  assert.deepStrictEqual(mine.answers[1], { ok: false, why: "short" });
  assert.deepStrictEqual([mine.kauri, mine.owned.length], [0, 1]);
  meanwhile = () => tell([night(2)], A, P2);
  tell([night(2)], A, P1);
  assert.strictEqual(bag().n.nights, 2);
  busy = 99;
  assert.throws(() => tell([night(3)]), /Busy/);
  busy = 0;
  assert.strictEqual(bag().n.nights, 2, "nothing half done");
});

test("what a tester has is taken over once: not again, not by the other phone, not by another account", () => {
  start(true);
  const purse = { id: "b".repeat(32), kauri: 1234, moti: 56, mohar: 2404, owned: ["kestrel/cloudburst", "wear/oilskin", "kestrel/dusk", "nonsense/x"], fresh: ["kestrel/dusk"], gifts: ["wear/oilskin"],
    on: { kestrel: "cloudburst", vesper: "kite" }, used: { "kestrel/cloudburst": 5, "kestrel/dusk": 4 }, woken: { "kestrel/cloudburst": "flame,nest,flame,laser" }, dry: { bronze: 3 }, opened: { bronze: 8 },
    stones: ["tester", "tester_mohar", "nights_5", "gun:kestrel_5", "hack_1"], n: { nights: 7, beaten: 9 }, arms: { kestrel: 6 }, level: 4 };
  assert.deepStrictEqual(call("kv_purse_get", A, { phone: P1 }), { joined: false, take_over: true });
  const r = join(A, purse);
  assert.deepStrictEqual([r.took, r.kauri, r.moti, r.mohar], [true, 1234, 56, 2404], "and the test gift isn't given a second time");
  assert.deepStrictEqual(r.owned.sort(), ["kestrel/cloudburst", "kestrel/dusk", "wear/oilskin"]);
  assert.deepStrictEqual([r.on, r.used, r.woken], [{ kestrel: "cloudburst" }, { "kestrel/cloudburst": 5 }, { "kestrel/cloudburst": "flame,nest" }]);
  assert.ok(r.stones.indexOf("hack_1") < 0 && r.stones.indexOf("nights_5") >= 0);
  const again = join(A, purse);
  assert.deepStrictEqual([again.took, again.kauri], [false, 1234]);
  assert.strictEqual(call("kv_purse_take", A, { phone: P2, purse: Object.assign({}, purse, { id: "c".repeat(32) }) }).kauri, 1234);
  const b = join(B, purse);
  assert.deepStrictEqual([b.took, b.owned.length, b.kauri, b.moti, b.mohar], [false, 0, 8000, 400, 3000], "the purse was used up");
  assert.ok(!JSON.stringify(store["kv_taken/" + SYS + "/" + purse.id]).includes(A), "nobody can read whose it was");
  adds_up(A);
  adds_up(B);
  assert.strictEqual(tell([night(1)]).answers[1].stones.indexOf("nights_5"), -1, "a milestone that was paid on the phone isn't paid again");
});

test("taken over in the middle of a day and a week: no second first night, no second prize", () => {
  start(true);
  const day = Math.floor((now + 19800000) / DAY), week = Math.floor((now + 19800000 + 3 * DAY) / (7 * DAY));
  const r = join(A, { id: "f".repeat(32), day: day, day_nights: 2, week: week, week_paid: true, week_from: { nights: 3 }, n: { nights: 9 }, stones: ["tester", "tester_mohar"] });
  assert.deepStrictEqual([r.day_nights, r.week_paid], [2, true]);
  const a = tell([night(1, { seconds: 0 })]).answers[1];
  assert.deepStrictEqual([a.first, a.kauri, a.week], [false, 60, false]);
});

test("two phones take the same purse at the same moment", () => {
  start(true);
  const purse = { id: "d".repeat(32), kauri: 5000, stones: ["tester", "tester_mohar"] };
  meanwhile = () => join(B, purse);
  join(A, purse);
  assert.strictEqual(wallets[A].kauri + wallets[B].kauri, 5000 + 8000, "one got it, the other begins like everybody");
});

test("a purse with silly numbers is cut", () => {
  start(true);
  const r = join(A, { id: "e".repeat(32), kauri: 1e15, moti: -5, mohar: "many", owned: "all", on: [1], n: { beaten: 1e300 }, level: NaN, stones: ["tester", "tester_mohar"] });
  assert.deepStrictEqual([r.kauri, r.moti, r.mohar, r.owned.length], [60000, 0, 0, 0]);
});

test("a phone that lies: impossible nights, more nights than hours, strange words", () => {
  start();
  join();
  const r = tell([night(1, { beaten: 9999, shots: 3, shots_hit: 400, heads: 500, seconds: 1e9, arms: { kestrel: 500, "../x": 3 }, level_now: 700, won: true, kauri: 99999, ok: true })]);
  assert.strictEqual(r.answers[1].kauri, 2 * (60 + 80 * 0.9));
  const v = bag();
  assert.deepStrictEqual([v.n.beaten, v.n.shots, v.n.shots_hit, v.n.heads, v.n.seconds, v.n.won, v.arms.kestrel, v.arms["../x"], v.level], [11, 3, 3, 3, 720, 0, 11, undefined, 1], "no more people than the night had");
  let paid = 0, nr = 2;
  while (nr < 2000) {
    const all = [];
    for (let i = 0; i < 20; i++) all.push(night(nr++, { seconds: 480, up: true }));
    const a = tell(all).answers;
    paid += Object.keys(a).filter((k) => a[k].ok).length;
  }
  assert.ok(paid <= 24 * 60 / 8 + 1, paid + " nights of eight minutes don't fit into more than a day");
  assert.ok(tell([night(nr++)]).answers[nr - 1].why === "time");
  for (const o of [null, 7, "x", {}, { nr: -1 }, { nr: "9999" }, { nr: 1.0e12, do: "give" }, { nr: nr++, do: "give", kauri: 5 }, { nr: nr++, do: "chest", kind: "__proto__" }, { nr: nr++, do: "chest", kind: "constructor" },
    { nr: nr++, do: "wake", id: "kestrel/cloudburst", power: "flame" }, { nr: nr++, do: "night", night: "x" }]) tell([o]);
  adds_up();
});

test("a night told late counts for its own day, and not later than a week", () => {
  start();
  join();
  tell([night(1, { seconds: 0 })]);
  now += 3 * DAY;
  const r = tell([night(2, { seconds: 0, ended: (now - 2 * DAY) / 1000 }), night(3, { seconds: 0, ended: (now - 1 * DAY) / 1000 }), night(4, { seconds: 0, ended: (now - 2 * DAY) / 1000 }), night(5, { seconds: 0, ended: 9e12 })]);
  assert.deepStrictEqual([2, 3, 4, 5].map((k) => r.answers[k].first), [true, true, false, true], "a clock set back brings no second morning");
});

test("milestones once, for each gun too; level 3 gives 20 and the gift of level 2", () => {
  start();
  join();
  Object.assign(bag(), { level: 2, ring: 190 });
  const a = tell([night(1, { level: 2, seconds: 540, beaten: 5, arms: { kestrel: 5, bamboo: 9 }, up: true })]).answers[1];
  assert.deepStrictEqual(a.stones.sort(), ["beaten_5", "best_beaten_3", "best_beaten_5", "gun:kestrel_5", "level_3", "survived_1"]);
  assert.strictEqual(a.moti, 5 * 3 + 20);
  assert.strictEqual(a.gifts.length, 1);
  assert.ok(fact("KV_LOOKS")[2].indexOf(a.gifts[0]) >= 0, "Storied");
  const b = tell([night(2, { level: 2, seconds: 0 })]);
  assert.deepStrictEqual([b.answers[2].stones, b.answers[2].moti, b.answers[2].gifts], [[], 0, []]);
  adds_up();
});

test("four of seven tasks of a week", () => {
  start();
  join();
  bag().n.beaten = 500;
  bag().week = 0;
  const got = call("kv_purse_get", A, { phone: P1 });
  assert.strictEqual(got.tasks.length, 7);
  assert.ok(got.tasks.every((t) => t.got === 0), "what was before doesn't count");
  let weeks = 0;
  for (let i = 1; i <= 10; i++) {
    weeks += tell([night(i, { up: true, won: true, beaten: 3, heads: 3, shots: 50, shots_hit: 20, blows: 30, coats: 6 })]).answers[i].week ? 1 : 0;
  }
  assert.strictEqual(weeks, 1);
  now += 7 * DAY;
  assert.strictEqual(call("kv_purse_get", A, { phone: P1 }).week_paid, false);
});

test("chests: the lid tells the truth, the promise is kept, nothing twice until all is yours", () => {
  start();
  join();
  const grades = fact("KV_LOOKS");
  const grade = (id) => grades.findIndex((g) => g.indexOf(id) >= 0);
  const seen = [0, 0, 0, 0];
  let clothes = 0;
  for (let i = 1; i <= 3000; i++) {
    rich(600, 0);
    Object.assign(bag(), { owned: {}, dry: {}, gifts: [], fresh: {} });
    const id = tell([{ nr: i, do: "chest", kind: "bronze" }]).answers[i].got;
    seen[grade(id)]++;
    clothes += id.startsWith("wear/") ? 1 : 0;
  }
  [80, 18, 2, 0].forEach((want, g) => assert.ok(Math.abs(seen[g] / 30 - want) < 2.6, "grade " + g + ": " + seen[g] / 30));
  assert.ok(Math.abs(clothes / 30 - 30) < 3, "clothes " + clothes / 30);
  Object.assign(bag(), { owned: {}, dry: {}, gifts: [], fresh: {} });
  const all = grades[0].length + grades[1].length + grades[2].length;
  const dry = { bronze: 0, silver: 0, gold: 0 };
  for (let i = 0; i < all; i++) {
    rich(9999, 99);
    const kind = ["bronze", "bronze", "bronze", "silver", "gold"][i % 5];
    const least = fact("KV_CHESTS")[kind].least;
    const can = [0, 1, 2].some((g) => g >= least && grades[g].some((id) => !bag().owned[id]));
    const a = tell([{ nr: 4000 + i, do: "chest", kind: kind }]).answers[4000 + i];
    assert.ok(a.ok);
    dry[kind] = grade(a.got) >= least ? 0 : dry[kind] + 1;
    assert.ok(!can || dry[kind] < 5, kind + " keeps its promise");
  }
  assert.strictEqual(Object.keys(bag().owned).length, all);
  assert.ok(grades[3].every((id) => !bag().owned[id]), "no Living look lies in a chest");
  rich(9999, 99);
  const r = tell([{ nr: 9000, do: "chest", kind: "gold" }]);
  assert.deepStrictEqual([r.answers[9000], r.moti], [{ ok: false, why: "all" }, 99]);
});

test("a chest stays at the shore until it was seen; clothes only on what is yours", () => {
  start();
  join();
  rich(0, 60);
  const id = tell([{ nr: 1, do: "chest", kind: "gold" }]).answers[1].got;
  assert.deepStrictEqual(call("kv_purse_get", A, { phone: P2 }).gifts, [id]);
  const r = tell([], A, P2, { landed: [id], seen: [id], on: { kestrel: "cloudburst", [id.split("/")[0]]: id.split("/")[1] } });
  assert.deepStrictEqual([r.gifts, r.fresh], [[], []]);
  assert.strictEqual(r.on.kestrel === "cloudburst", false);
  assert.strictEqual(tell([], A, P1, { landed: [id], seen: [id] }).gifts.length, 0);
  assert.strictEqual(Object.keys(r.on).length, id.startsWith("wear/") ? 0 : 1);
});

test("worn is only what goes on a gun, a place on the body, or all over", () => {
  start();
  join();
  Object.assign(bag(), { owned: { "wear/oilskin": 1, "kestrel/dusk": 1, "set/rainkeeper": 1 } });
  const on = tell([], A, P1, { on: { wear: "oilskin", body: "oilskin", kestrel: "dusk", vesper: "dusk", set: "rainkeeper", "": "x", __proto__: { a: 1 }, head: 7 } }).on;
  assert.deepStrictEqual(on, { body: "oilskin", kestrel: "dusk", set: "rainkeeper" });
});

test("a Living gun wakes by nights or by Moti, the soul last, each power once", () => {
  start();
  join();
  rich(0, 45);
  const id = "kestrel/cloudburst";
  Object.assign(bag(), { owned: { [id]: 1, "kestrel/dusk": 1 }, used: { [id]: 2 } });
  const wake = (nr, power) => tell([{ nr: nr, do: "wake", id: id, power: power }]);
  const offers = () => call("kv_purse_get", A, { phone: P1 }).offers;
  const two = offers()[id];
  assert.deepStrictEqual([two.length, new Set(two).size, Object.keys(offers())], [2, 2, [id]], "two show themselves, for Living ones only");
  assert.deepStrictEqual(offers()[id], two, "the same two until one is chosen");
  for (const p of fact("KV_POWERS")) if (two.indexOf(p) < 0) assert.deepStrictEqual(wake(1, p).answers[1], { ok: false, why: "not" }, p + " wasn't offered");
  assert.deepStrictEqual([wake(2, two[0]).answers[2].ok, wallets[A].moti], [true, 45], "earned by nights");
  assert.strictEqual(wake(3, two[0]).answers[3].why, "not");
  const next = () => offers()[id][0];
  assert.deepStrictEqual([wake(4, next()).answers[4].ok, wake(5, next()).answers[5].ok, wake(6, next()).answers[6].why, wallets[A].moti], [true, true, "short", 5]);
  bag().used[id] = 40;
  for (let i = 0; i < 5; i++) assert.ok(wake(7 + i, next()).answers[7 + i].ok);
  assert.deepStrictEqual([offers()[id], bag().woken[id].split(",")[7]], [[], "soul"], "the soul last, then nothing");
  assert.strictEqual(bag().woken[id].split(",").length, 8);
  tell([night(20, { with: [id, id, "kestrel/dusk"] })]);
  assert.strictEqual(bag().used[id], 41, "one night with it, however often it is named");
});

test("cut lines, two phones, orders in every order: coins and book always agree", () => {
  start(true);
  join(A);
  const sent = { [P1]: [], [P2]: [] };
  let seed = 7;
  const rnd = (n) => { seed = (seed * 16807) % 2147483647; return seed % n; };
  const honest = { nights: 0, chests: 0 };
  for (let i = 0; i < 1500; i++) {
    const phone = rnd(2) ? P1 : P2;
    now += 60000 * rnd(60);
    if (rnd(3) > 0) sent[phone].push(Object.assign(rnd(2) ? night(0, { seconds: 60 + rnd(300), beaten: rnd(5) }) : { do: "chest", kind: ["bronze", "silver", "gold"][rnd(3)] }, { nr: sent[phone].length + 1 }));
    if (rnd(4) === 0) meanwhile = () => tell(sent[P2].slice(-3), A, P2);
    busy = rnd(5) === 0 ? 2 : 0;
    tell(sent[phone].slice(-1 - rnd(15)), A, phone);                  // a few old ones again: their answers were lost
    meanwhile = null;
  }
  tell(sent[P1].slice(-20), A, P1);
  tell(sent[P2].slice(-20), A, P2);
  const orders = ledger.filter((l) => l.metadata.reason === "kv_night" || l.metadata.reason === "kv_chest").map((l) => l.metadata.order);
  assert.strictEqual(new Set(orders).size, orders.length, "no order is in the book twice");
  assert.ok(orders.length > 300, orders.length + " orders");
  assert.strictEqual(Object.keys(bag().owned).length, ledger.filter((l) => l.metadata.reason === "kv_chest").length + bag().gifts.filter((g) => !ledger.some((l) => l.metadata.source.endsWith(":" + g))).length);
  adds_up();
  assert.ok(JSON.stringify(bag()).length < 60000, "small enough: " + JSON.stringify(bag()).length);
});

console.log(passed + " tests passed");
