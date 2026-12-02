// DR-072: the economy monitor. Hourly tick math, idempotent per hour (AC1); an admin dashboard of aggregates (AC2);
// audited dials (AC3); market events bounded to ±20 % a week (AC4); rollback to the last good tick (AC5); alerts on
// supply spikes and freezing a source.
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
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
[A, B, C, D].forEach((id, i) => call("username_set", id, { name: "econ" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
patch(A, { money: 10000 }); patch(B, { money: 5000, dirty: 2000 }); patch(C, { money: 0 });
const owls = call("crew_create", A, { name: "Dock Owls", join: "open" }).crew.crew_id;
server("crew_bank_loot", { world_id: W, crew_id: owls, clean: 10000, dirty: 0, ref: "l1" });   // 2,000 stays in the bank, 8,000 to A
const tick = () => sandbox.wldEconTick(nk, W, sandbox.__now);
const dash = () => call("econ_dashboard", ADMIN, { world_id: W });
const earn = (id, amount, src) => sandbox.wldEarn(nk, id, W, amount, src || "job", "r" + Math.random());

test("AC1: the hourly tick measures supply, flows, velocity and inflation; once per hour", () => {
  assert.strictEqual(tick(), true);
  assert.strictEqual(tick(), false, "the same hour again does nothing");
  let t = dash().ticks.pop();
  assert.deepStrictEqual([t.supply, t.dirty, t.players], [18000 + 5000 + 2000, 2000, 3]);
  sandbox.__now += HOUR;
  earn(C, 1000);
  sandbox.wldSpend(nk, B, W, 500, "shop", "x");
  assert.strictEqual(tick(), true);
  t = dash().ticks.pop();
  assert.deepStrictEqual([t.sources, t.sinks, t.supply], [1000, 500, 25500]);
  assert.strictEqual(t.velocity, Math.round(100 * 1500 / 25500) / 100);
  assert.ok(t.inflation >= 75 && t.inflation <= 125, "prices near the base table: " + t.inflation);
});

test("AC2: the dashboard is for admins and holds aggregates only", () => {
  fails("econ_dashboard", A, { world_id: W }, /./);
  const s = JSON.stringify(dash());
  [A, B, C, owls].forEach((id) => assert.ok(!s.includes(id)));
});

test("AC3: dials are data, audited: source multipliers, frozen sources, minimum pay, heist cap", () => {
  fails("econ_dials_set", ADMIN, { world_id: W, dials: { source_mult: { job: 0.5 } } }, /Bad request/, "a reason is required");
  call("econ_dials_set", ADMIN, { world_id: W, dials: { source_mult: { job: 0.5, match: 9 }, min_pay: { cashier: 260 }, heist_cap: 7000 }, reason: "too much job money" });
  const d = dash().dials;
  assert.deepStrictEqual([d.source_mult.job, d.source_mult.match, d.min_pay.cashier, d.heist_cap], [0.5, 2, 260, 7000]);
  assert.strictEqual(earn(C, 1000), 500);
  assert.strictEqual(sandbox.bizMinPay(nk, W, "cashier"), 260);
  call("econ_dials_set", ADMIN, { world_id: W, dials: { frozen: ["job"] }, reason: "exploit found" });
  assert.strictEqual(earn(C, 1000), 0, "a frozen source pays nothing");
  call("econ_dials_set", ADMIN, { world_id: W, dials: { frozen: [], source_mult: { job: 1 } }, reason: "fixed" });
  assert.strictEqual(earn(C, 100), 100);
  const audits = Object.values(store).filter((o) => o.value && o.value.action === "econ_dials_set");
  assert.strictEqual(audits.length, 3);
  assert.ok(audits.every((a) => a.value.details.reason && a.value.details.before !== undefined));
});

test("AC4: market events move prices, bounded to ±20% over any 7 days", () => {
  const w = sandbox.wldRecord(nk, W);
  const item = Object.keys(plain(sandbox.wldPriceTable()).items)[0];
  const base = sandbox.wldPriceNow(nk, w, item);
  assert.strictEqual(call("econ_event", ADMIN, { world_id: W, kind: "shortage", item, percent: 15, reason: "dock strike" }).percent, 15);
  assert.ok(Math.abs(sandbox.wldPriceNow(nk, w, item) - Math.round(base * 1.15)) <= 1);
  assert.strictEqual(call("econ_event", ADMIN, { world_id: W, kind: "boom", item, percent: 15 }).percent, 4, "trimmed to stay within +20%");
  fails("econ_event", ADMIN, { world_id: W, kind: "boom", item, percent: 5 }, /weekly limit/);
  fails("econ_event", ADMIN, { world_id: W, kind: "crash", item, percent: 10 }, /Bad request/, "a crash goes down");
  fails("econ_event", A, { world_id: W, kind: "crash", item, percent: -10 }, /./);
  assert.ok(server("econ_event", { world_id: W, kind: "crash", item: "all", percent: -10 }).ok, "servers (wars, disasters, Drifts) can call it");
  sandbox.__now += 7 * 24 * HOUR + 1000;
  assert.strictEqual(plain(sandbox.econEventFactor(nk, W, item, sandbox.__now)), 1, "events end after a week");
});

test("Alerts: a supply spike above the dial raises an alert", () => {
  tick();
  patch(C, { money: 50000 });                          // an exploit floods money
  sandbox.__now += HOUR;
  tick();
  const a = dash().alerts.pop();
  assert.strictEqual(a.kind, "supply_spike");
  assert.ok(a.pct > 20);
});

test("AC5: rollback restores the balances, dials and events of a recent tick; announced; limited window", () => {
  const good = dash().ticks[dash().ticks.length - 2].hour;     // the tick before the spike
  fails("econ_rollback", ADMIN, { world_id: W, hour: good }, /can't be rolled back/, "a reason is needed");
  const r = call("econ_rollback", ADMIN, { world_id: W, hour: good, reason: "exploit" });
  assert.ok(r.characters >= 1);
  assert.strictEqual(ch(C).money, plain(nk.storageRead([{ collection: "world_state", key: W + "_econ_snap_" + (good % 6), userId: SYS }])[0].value).chars[C][0]);
  assert.ok(ch(C).money < 50000);
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "econ_rollback" && o.value.visibility === "public"));
  const rows = plain(nk.storageRead([{ collection: "world_ledger", key: W, userId: C }])[0].value).entries;
  assert.ok(rows.some((e) => e.reason === "economy rollback"));
  sandbox.__now += 10 * HOUR;
  fails("econ_rollback", ADMIN, { world_id: W, hour: good, reason: "too late" }, /can't be rolled back/);
});

console.log(`world econ monitor: ${passed} tests passed`);
