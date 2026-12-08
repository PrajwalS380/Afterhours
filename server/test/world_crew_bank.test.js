// DR-018: crew banks. World money only, split rules applied on the server, rank limits and two-key withdrawals,
// clean/dirty separation, atomic upgrades, disband split, freezes, integers only, versioned writes (no overdraft).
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
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "crew" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F].forEach((id) => call("character_create", id, { world_id: W }));
const crew = call("crew_create", A, { name: "Tide Runners", join: "open" }).crew;
const CREW = crew.crew_id;
[B, C, D, E].forEach((id) => call("crew_join", id, { crew_id: CREW }));
call("crew_role", A, { user: B, role: "officer" });
call("crew_role", A, { user: C, role: "officer" });
const charOf = (id) => plain(nk.storageRead([{ collection: "world_chars", key: W, userId: id }])[0].value);
const money = (id) => charOf(id).money || 0;
const dirtyOf = (id) => charOf(id).dirty || 0;
const bank = (id) => call("crew_bank_get", id || A, { world_id: W });
let refN = 0;
const loot = (clean, dirty, extra) => server("crew_bank_loot", Object.assign({ world_id: W, crew_id: CREW, clean, dirty, ref: "job" + (++refN) }, extra || {}));
const totalMoney = () => [A, B, C, D, E].reduce((s, id) => s + money(id), 0);

test("AC1: World money only; no real-money deposit or cash-out exists", () => {
  assert.ok(!Object.keys(rpc).some((k) => /crew_bank_(deposit_real|cash|buy_coins|purchase)|bank_iap/.test(k)));
  fails("crew_bank_loot", A, { world_id: W, crew_id: CREW, clean: 100, dirty: 0, ref: "x" }, /Servers only/);
  fails("crew_bank_get", F, { world_id: W }, /not in a crew/);
});

test("AC2 / AC8: the split rule is applied on the server at payout and logged; integers, the remainder stays", () => {
  const before = [A, B, C, D, E].map(money);
  const r = loot(1001, 0);                          // equal, 20% to the bank: 200 kept, 801 / 5 = 160 each, 1 left
  assert.deepStrictEqual([A, B, C, D, E].map((id, i) => money(id) - before[i]), [160, 160, 160, 160, 160]);
  assert.strictEqual(bank().clean, 201);
  assert.strictEqual(loot(1001, 0, { ref: "job" + refN }).ok, true);
  assert.strictEqual(bank().clean, 201, "the same ref pays once");
  fails("crew_split_set", B, { world_id: W, rule: "role" }, /leader/);
  call("crew_split_set", A, { world_id: W, rule: "role", bank_pct: 0 });
  const b2 = [A, B, C, D, E].map(money);
  loot(900, 0);                                     // weights 3,2,2,1,1 → 300,200,200,100,100
  assert.deepStrictEqual([A, B, C, D, E].map((id, i) => money(id) - b2[i]), [300, 200, 200, 100, 100]);
  call("crew_split_set", A, { world_id: W, rule: "contribution", bank_pct: 10 });
  const b3 = [A, B, C, D, E].map(money);
  loot(1000, 0, { contrib: { [D]: 3, [E]: 1 } });   // 100 kept; 900 by 3:1 → D 675, E 225
  assert.deepStrictEqual([A, B, C, D, E].map((id, i) => money(id) - b3[i]), [0, 0, 0, 675, 225]);
  fails("crew_bank_loot", null, { world_id: W, crew_id: CREW, clean: 10.5, dirty: 0, ref: "f" }, /Bad request/);
  fails("crew_split_set", A, { world_id: W, rule: "equal", bank_pct: 12.5 }, /Bad request/);
  const led = bank().ledger;
  assert.ok(led.some((e) => e.kind === "loot") && led.some((e) => e.kind === "split") && led.some((e) => e.kind === "rule"));
  assert.ok(led.every((e) => Number.isInteger(e.clean) && Number.isInteger(e.dirty)));
});

test("AC4: dirty and clean money are kept apart", () => {
  call("crew_split_set", A, { world_id: W, rule: "equal", bank_pct: 50 });
  const d0 = [A, B, C, D, E].map(dirtyOf);
  const m0 = totalMoney();
  loot(0, 1000);
  assert.deepStrictEqual([A, B, C, D, E].map((id, i) => dirtyOf(id) - d0[i]), [100, 100, 100, 100, 100]);
  assert.strictEqual(totalMoney(), m0, "dirty loot never becomes clean money");
  assert.deepStrictEqual([bank().clean, bank().dirty], [301, 500]);
});

test("AC3: rank limits per day; above the threshold a second officer must approve within 24 h", () => {
  loot(40000, 0);                                   // bank gets 20,000 clean
  assert.strictEqual(bank().clean, 20301);
  fails("crew_bank_withdraw", D, { world_id: W, amount: 1001 }, /daily limit/);
  call("crew_bank_withdraw", D, { world_id: W, amount: 600 });
  fails("crew_bank_withdraw", D, { world_id: W, amount: 401 }, /daily limit/, "600 + 401 > 1,000");
  const r = call("crew_bank_withdraw", A, { world_id: W, amount: 8000 });
  assert.ok(r.pending, "the leader too needs a second key above 5,000");
  fails("crew_bank_approve", A, { world_id: W, request_id: r.pending }, /second officer/);
  fails("crew_bank_approve", D, { world_id: W, request_id: r.pending }, /leader and officers/);
  const m = money(A);
  call("crew_bank_approve", B, { world_id: W, request_id: r.pending });
  assert.strictEqual(money(A), m + 8000);
  fails("crew_bank_approve", C, { world_id: W, request_id: r.pending }, /expired/, "approved once");
  const r2 = call("crew_bank_withdraw", B, { world_id: W, amount: 5000 });
  assert.ok(r2.ok && !r2.pending, "5,000 is not above the threshold");
  const r3 = call("crew_bank_withdraw", A, { world_id: W, amount: 6000 });
  later(DAY + 1000);
  fails("crew_bank_approve", C, { world_id: W, request_id: r3.pending }, /expired/, "24 h passed");
  assert.ok(!bank(B).pending.some((p) => p.id === r3.pending));
});

test("Concurrent withdrawals: versioned writes never overdraw the bank", () => {
  const bal = bank().clean;                         // 20301 − 600 − 8000 − 5000 = 6701
  assert.strictEqual(bal, 6701);
  // Another withdrawal lands between our read and our write: the retry sees the new balance.
  const realWrite = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.collection === "world_state" && o.key === W + "_bank_" + CREW)) {
      raced = true;
      const cur = nk.storageRead([{ collection: "world_state", key: W + "_bank_" + CREW, userId: SYS }])[0];
      realWrite([{ collection: "world_state", key: W + "_bank_" + CREW, userId: SYS, value: { ...plain(cur.value), clean: 500 } }]);
    }
    return realWrite(objs);
  };
  fails("crew_bank_withdraw", C, { world_id: W, amount: 4000 }, /doesn't have that much/);
  nk.storageWrite = realWrite;
  assert.strictEqual(bank().clean, 500, "never below zero");
});

test("AC5: upgrades take the money and record the upgrade in one write; officers need a second officer", () => {
  loot(40000, 0);                                   // +20,000 → 20,500
  const r = call("crew_upgrade_buy", B, { world_id: W, upgrade: "hq_garage" });
  assert.ok(r.pending);
  assert.deepStrictEqual(bank().upgrades, []);
  call("crew_bank_approve", C, { world_id: W, request_id: r.pending });
  assert.deepStrictEqual([bank().upgrades, bank().clean], [["hq_garage"], 14500]);
  call("crew_upgrade_buy", A, { world_id: W, upgrade: "hq_armory" });
  assert.deepStrictEqual([bank().upgrades, bank().clean], [["hq_garage", "hq_armory"], 4500]);
  fails("crew_upgrade_buy", A, { world_id: W, upgrade: "hq_safehouse" }, /doesn't have that much/);
  assert.deepStrictEqual(bank().upgrades, ["hq_garage", "hq_armory"], "no upgrade without the money");
  fails("crew_upgrade_buy", A, { world_id: W, upgrade: "hq_garage" }, /already has/);
  fails("crew_upgrade_buy", D, { world_id: W, upgrade: "hq_workshop" }, /leader and officers/);
});

test("AC7: withdrawals show in the ledger; officers freeze a member; members see only their own entries", () => {
  call("crew_bank_withdraw", E, { world_id: W, amount: 900 });
  assert.ok(bank(B).ledger.some((e) => e.kind === "out" && e.user === E && e.clean === -900));
  call("crew_bank_freeze", B, { world_id: W, user: E, frozen: true });
  later(DAY);
  fails("crew_bank_withdraw", E, { world_id: W, amount: 10 }, /frozen/);
  fails("crew_bank_freeze", B, { world_id: W, user: C, frozen: true }, /leader and officers/, "only the leader freezes officers");
  fails("crew_bank_freeze", B, { world_id: W, user: A, frozen: true }, /leader and officers/);
  fails("crew_bank_freeze", D, { world_id: W, user: E, frozen: true }, /leader and officers/);
  const own = bank(D);
  assert.ok(own.ledger.length > 0 && own.ledger.every((e) => e.user === D || e.by === D));
  assert.strictEqual(own.pending, undefined);
  call("crew_bank_freeze", B, { world_id: W, user: E, frozen: false });
  call("crew_bank_withdraw", E, { world_id: W, amount: 10 });
});

test("Edge case: a banned member's share is held, then released or forfeited by moderators", () => {
  nk.storageWrite([{ collection: "social", key: "bans", userId: E, value: { items: [{ feature: "world", until: 0 }] } }]);
  const m = money(E);
  const bal = bank().clean;
  call("crew_split_set", A, { world_id: W, rule: "equal", bank_pct: 0 });
  loot(500, 0);
  assert.strictEqual(money(E), m, "held");
  assert.strictEqual(bank(B).held, 1);
  fails("crew_bank_withdraw", E, { world_id: W, amount: 10 }, /restriction/);
  call("crew_bank_held", ADMIN, { world_id: W, crew_id: CREW, user: E, release: false });
  assert.strictEqual(bank().clean, bal + 100, "forfeited to the crew");
  loot(500, 0);
  nk.storageWrite([{ collection: "social", key: "bans", userId: E, value: { items: [] } }]);
  call("crew_bank_held", ADMIN, { world_id: W, crew_id: CREW, user: E, release: true });
  assert.strictEqual(money(E), m + 100, "released");
});

test("Edge case: officers can vote out a rogue leader (majority of officers, at least two)", () => {
  assert.strictEqual(call("crew_leader_vote", B, { candidate: C }).replaced, false);
  fails("crew_leader_vote", D, { candidate: C }, /leader and officers/);
  assert.strictEqual(call("crew_leader_vote", C, { candidate: C }).replaced, true);
  const c = call("crew_get", A, {}).crew;
  assert.strictEqual(c.members.find((x) => x.role === "leader").user_id, C);
});

test("Deletion: no player id stays in the crew bank", () => {
  nk.accountDeleteId = () => {};
  call("crew_bank_withdraw", D, { world_id: W, amount: 50 });
  call("account_delete", D, { confirm: "DELETE" });
  const raw = JSON.stringify(nk.storageRead([{ collection: "world_state", key: W + "_bank_" + CREW, userId: SYS }])[0].value);
  assert.ok(!raw.includes(D));
});

test("AC6: when the crew disbands the bank splits by the current rule, dirty as dirty", () => {
  call("crew_split_set", C, { world_id: W, rule: "equal", bank_pct: 30 });
  loot(0, 1000);                                    // 300 dirty stays
  [A, B, E].forEach((id) => call("crew_leave", id, {}));   // D deleted their account above
  const b = bank(C);
  const m = money(C);
  const d = dirtyOf(C);
  call("crew_leave", C, {});
  assert.strictEqual(money(C), m + b.clean, "the last member gets the whole clean balance");
  assert.strictEqual(dirtyOf(C), d + b.dirty, "and the dirty balance as dirty");
});

console.log(`world crew bank: ${passed} tests passed`);
