// DR-051: the contracts board details, starting a contract once, server-only results, capped pay, the Last Run key.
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
const MIN = 60 * 1000, HOUR = 60 * MIN, DAY = 24 * HOUR;
// Start on a day boundary: 20:00 IST = 14:30 UTC.
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
const W = () => plain(nk.storageRead([{ collection: "worlds", key: "kalapur", userId: SYS }])[0].value);
const state = () => call("night_state", A, { world_id: "kalapur" });



const srv = (name, body) => call(name, "", body);   // the game server (no user)
call("character_create", A, { world_id: "kalapur" });
const board = () => call("night_contracts", A, { world_id: "kalapur" });
const money = () => plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: A }])[0].value).money || 0;
const gear = () => plain(nk.storageRead([{ collection: "world_chars", key: "kalapur", userId: A }])[0].value).gear || [];

test("AC1: each contract shows kind, time, risk, pay and which lives it suits; crew jobs pay more (AC3)", () => {
  const b = board();
  assert.strictEqual(b.contracts.length, 3);
  b.contracts.forEach((c) => {
    assert.ok(["delivery", "escort", "recon", "recover", "stakeout"].includes(c.kind));
    assert.ok(c.minutes >= 5 && c.minutes <= 15, "5–15 min");
    assert.ok(["low", "medium", "high"].includes(c.risk));
    assert.ok(Array.isArray(c.lives) && c.lives.length > 0);
    assert.ok(c.pay > 0);
  });
  assert.ok(b.crew_job_pay > Math.max(...b.contracts.map((c) => c.pay)));
});

test("start once per contract per night; only contracts on your own board", () => {
  const c = board().contracts[0];
  const s = call("night_contract_start", A, { world_id: "kalapur", contract_id: c.id });
  assert.ok(s.token.length > 10);
  assert.strictEqual(s.contract.id, c.id);
  fails("night_contract_start", A, { world_id: "kalapur", contract_id: "k_999_0" }, /isn't on your board/);
  fails("night_contract_start", B, { world_id: "kalapur", contract_id: c.id }, /don't have a character/);
});

test("AC4: only the game server reports results; success pays once, a key once per night", () => {
  const c = board().contracts[0];
  const s = call("night_contract_start", A, { world_id: "kalapur", contract_id: c.id });
  fails("night_contract_result", A, { world_id: "kalapur", user: A, token: s.token, ok: true }, /Servers only/);
  const m0 = money();
  const r = srv("night_contract_result", { world_id: "kalapur", user: A, token: s.token, ok: true });
  assert.deepStrictEqual([r.ok, r.paid, r.key], [true, c.pay, true]);
  assert.strictEqual(money(), m0 + c.pay);
  assert.ok(gear().includes("cache_key"), "a Last Run key");
  assert.throws(() => srv("night_contract_result", { world_id: "kalapur", user: A, token: s.token, ok: true }), /No such contract run/, "paid once");
  fails("night_contract_start", A, { world_id: "kalapur", contract_id: c.id }, /already finished/);
  const c2 = board().contracts[1];
  const s2 = call("night_contract_start", A, { world_id: "kalapur", contract_id: c2.id });
  const r2 = srv("night_contract_result", { world_id: "kalapur", user: A, token: s2.token, ok: true });
  assert.strictEqual(r2.key, false, "one key per night");
  assert.strictEqual(gear().filter((g) => g === "cache_key").length, 1);
});

test("a failed run pays nothing and can be tried again", () => {
  const c = board().contracts[2];
  const s = call("night_contract_start", A, { world_id: "kalapur", contract_id: c.id });
  assert.strictEqual(srv("night_contract_result", { world_id: "kalapur", user: A, token: s.token, ok: false }).paid, 0);
  assert.ok(call("night_contract_start", A, { world_id: "kalapur", contract_id: c.id }).token);
});

test("AC3: finished contracts count for today; from 6 the board's pay halves", () => {
  const done = plain(nk.storageRead([{ collection: "social", key: "contracts_done", userId: A }])[0].value);
  assert.strictEqual(done.count.kalapur, 2);
  const full = board().contracts[0].pay;
  nk.storageWrite([{ collection: "social", key: "contracts_done", userId: A, value: { day: done.day, count: { kalapur: 6 } } }]);
  assert.strictEqual(board().contracts[0].pay, Math.floor(full / 2));
});

test("pay is a capped economy source (3,000 a day)", () => {
  later(DAY);
  let paid = 0;
  for (let round = 0; round < 12; round++) {
    later(2 * HOUR);
    board().contracts.forEach((c) => {
      try {
        const s = call("night_contract_start", A, { world_id: "kalapur", contract_id: c.id });
        paid += srv("night_contract_result", { world_id: "kalapur", user: A, token: s.token, ok: true }).paid;
      } catch (e) { /* already done */ }
    });
  }
  assert.ok(paid <= 3000 * 2, "at most the cap per real day (two days crossed): " + paid);
});

console.log(`night contracts: ${passed} tests passed`);
