// SYS-W10: World economy. Per-day caps per source (remote config), frozen sources, shop prices × night phase within
// ±25 %, sinks, ledger rows with sources, daily totals for the monitor, and no path from coins or real money.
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "sleuth" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const DAY = 24 * 60 * 60 * 1000;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
call("character_create", A, { world_id: "kalapur" });
call("character_create", B, { world_id: "kalapur" });
const money = (uid) => call("character_get", uid, { world_id: "kalapur" }).character.money;
const report = (players, id) => server("match_result", { match_id: id || "ec" + (++mid), mode: "last_call", teams: 6, duration_s: 900, players, world: { world_id: "kalapur" } });

test("AC2: every source is capped per character per real day (remote config); a frozen source pays nothing", () => {
  report([P(A, 0, { world_char: { money: 3000 } })]);
  report([P(A, 0, { world_char: { money: 3000 } })]);
  assert.strictEqual(money(A), 4000, "match money capped at 4,000 a day");
  assert.strictEqual(sandbox.wldEarn(nk, A, "kalapur", 5000, "job", "j1"), 3000, "jobs capped at 3,000");
  assert.strictEqual(sandbox.wldEarn(nk, A, "kalapur", 100, "job", "j2"), 0);
  assert.strictEqual(sandbox.wldEarn(nk, A, "kalapur", 100, "gift_from_friend", "x"), 0, "unknown sources pay nothing");
  setConfig({ world_economy: { caps: { job: 500 }, frozen: ["heist"] } });
  later(DAY);
  assert.strictEqual(sandbox.wldEarn(nk, A, "kalapur", 900, "job", "j3"), 500, "config cap, new day");
  assert.strictEqual(sandbox.wldEarn(nk, A, "kalapur", 900, "heist", "h1"), 0, "frozen (an exploit)");
  setConfig({});
});

test("AC5: every change is a ledger row with its source", () => {
  const rows = call("character_ledger", A, { world_id: "kalapur" }).entries;
  assert.ok(rows.some((r) => r.reason === "match" && /^match:ec\d+$/.test(r.source)));
  assert.ok(rows.some((r) => r.reason === "job" && r.source === "job:j1"));
  assert.strictEqual(rows[0].balance, money(A));
});

test("shop: prices from the table × the night phase, never beyond ±25 %; buying is a sink; can't go below zero", () => {
  const shop = call("world_shop", A, { world_id: "kalapur" });
  const table = plain(sandbox.wldPriceTable()).items;
  for (const it of shop.items) {
    assert.ok(it.price >= Math.round(table[it.id].price * 0.75) && it.price <= Math.round(table[it.id].price * 1.25), it.id);
  }
  const before = money(A);
  const r = call("world_buy", A, { world_id: "kalapur", item_id: "medkit", qty: 3 });
  assert.strictEqual(money(A), before - r.paid);
  assert.strictEqual(call("character_get", A, { world_id: "kalapur" }).character.stock.medkit, 3);
  call("world_buy", A, { world_id: "kalapur", item_id: "pistol_kestrel" });
  assert.ok(call("character_get", A, { world_id: "kalapur" }).character.gear.includes("pistol_kestrel"));
  fails("world_buy", B, { world_id: "kalapur", item_id: "hq_radio" }, /Not enough money/);
  assert.strictEqual(money(B), 0);
  fails("world_buy", A, { world_id: "kalapur", item_id: "golden_gun" }, /Not found/);
  // A phase with a huge price factor is clamped to +25 %.
  call("night_config_set", ADMIN, { world_id: "kalapur", phases: [{ id: "dusk", from: "20:00", price: 4, police: 1, reward: 1, heat: 1 }] });
  later(3 * 60 * 60 * 1000);
  assert.strictEqual(call("world_shop", A, { world_id: "kalapur" }).items.find((x) => x.id === "medkit").price, Math.round(120 * 1.25));
});

test("AC3: the price table is versioned data and going live is logged", () => {
  assert.ok(plain(sandbox.wldPriceTable()).version >= 1);
  fails("world_prices_set", A, { world_id: "kalapur" }, /Not allowed/);
  call("world_prices_set", ADMIN, { world_id: "kalapur" });
  assert.ok(JSON.stringify(Object.values(store).filter((o) => o.collection === "mod_audit")).includes("world_prices_set"));
});

test("DR-072 groundwork: daily totals in and out per source and sink", () => {
  const all = Object.values(store).filter((o) => o.collection === "world_econ").map((o) => o.value);
  const ins = all.reduce((n, v) => n + Object.values(v.in || {}).reduce((a, b) => a + b, 0), 0);
  const outs = all.reduce((n, v) => n + Number((v.out || {}).shop || 0), 0);
  assert.ok(ins >= 7500 && outs > 0);
});

test("AC1: no path from real money or coins to World money or World power", () => {
  const coinsBefore = coins(A);
  call("world_buy", A, { world_id: "kalapur", item_id: "bandage" });
  assert.strictEqual(coins(A), coinsBefore, "World purchases never touch coins");
  for (const f of ["economy.ts", "character.ts", "world.ts", "prices.ts"]) {
    const code = fs.readFileSync(path.join(__dirname, "..", "src", "world", f), "utf8");
    assert.ok(!/socCoins|walletUpdate|after_coins/.test(code), f + " never touches the coin wallet");
  }
  const store_ts = fs.readFileSync(path.join(__dirname, "..", "src", "social", "economy.ts"), "utf8");
  assert.ok(!/WORLD_LEDGER|world_chars|wldEarn/.test(store_ts), "the coin store never touches World money");
});

console.log(`world economy: ${passed} tests passed`);
