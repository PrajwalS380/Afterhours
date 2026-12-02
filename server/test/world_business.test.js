// DR-071: businesses. Caps at purchase (AC1), escrowed shift pay (AC2), upkeep and closures with notices (AC3),
// atomic laundering within limits and threshold audits (AC4), no idle income (AC5), no casinos (AC6), no trading
// between players (AC7), a banned owner's staff paid from escrow, and two buyers at once.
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
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
[A, B, C, D, E, F].forEach((id, i) => call("username_set", id, { name: "owner" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C, D, E, F].forEach((id) => call("character_create", id, { world_id: W }));
const ck = (id) => ({ collection: "world_chars", key: W, userId: id });
const ch = (id) => plain(nk.storageRead([ck(id)])[0].value);
const patch = (id, p) => nk.storageWrite([{ ...ck(id), value: { ...ch(id), ...p } }]);
[A, B, C, D, E, F].forEach((id) => patch(id, { money: 100000 }));
const buy = (who, id) => call("property_buy", who, { world_id: W, property_id: id });
const props = () => call("property_list", F, { world_id: W }).properties;
const biz = (who, id) => call("business_get", who, { world_id: W, property_id: id });
const tick = () => server("world_tick", { world_id: W });

test("AC6 / AC7: fictional properties, no casinos, no player-to-player trading", () => {
  const p = props();
  assert.strictEqual(p.length, 8);
  assert.ok(p.every((x) => !/casino|bet|gambl/i.test(x.kind + x.name)));
  assert.ok(!Object.keys(rpc).some((k) => /property_(trade|transfer|gift)|business_(trade|sell_to)|casino/.test(k)));
});

test("AC1: 2 businesses per player, 6 per crew; a property has one owner", () => {
  buy(A, "docks_tea_stall");
  buy(A, "docks_garage");
  fails("property_buy", A, { world_id: W, property_id: "market_cloth" }, /as many businesses/);
  fails("property_buy", B, { world_id: W, property_id: "docks_tea_stall" }, /already owns/);
  assert.strictEqual(ch(A).money, 100000 - 8000 - 15000);
  const crew = call("crew_create", B, { name: "Shopkeepers", join: "open" }).crew.crew_id;
  [C, D].forEach((id) => call("crew_join", id, { crew_id: crew }));
  buy(B, "market_cloth"); buy(B, "market_courier"); buy(C, "oldport_cafe"); buy(C, "oldport_print"); buy(D, "harbour_nets"); buy(D, "harbour_cold");
  call("crew_join", E, { crew_id: crew });
  fails("property_buy", E, { world_id: W, property_id: "docks_tea_stall" }, /as many businesses/, "the crew has 6");
});

test("Edge case: two buyers at once — one wins, the other gets the money back", () => {
  call("property_sell", A, { world_id: W, property_id: "docks_garage" });
  const realWrite = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.key === W + "_props")) {
      raced = true;
      const cur = plain(nk.storageRead([{ collection: "world_state", key: W + "_props", userId: SYS }])[0].value);
      cur.props.docks_garage = { owner: F, boughtAt: sandbox.__now, value: 15000, staff: {}, offers: {}, shifts: {}, laundered: {}, volume: 0 };
      realWrite([{ collection: "world_state", key: W + "_props", userId: SYS, value: cur }]);
    }
    return realWrite(objs);
  };
  const m0 = ch(A).money;
  fails("property_buy", A, { world_id: W, property_id: "docks_garage" }, /already owns/);
  nk.storageWrite = realWrite;
  assert.strictEqual(ch(A).money, m0, "refunded");
  assert.strictEqual(props().find((p) => p.id === "docks_garage").owner, "owner5");
});

let shift;
test("AC2: staff contracts at minimum pay or more; shift pay is escrowed at the start and paid on completion", () => {
  fails("staff_hire", A, { world_id: W, property_id: "docks_tea_stall", worker: E, role: "cashier", pay: 150 }, /below the minimum/);
  call("block_player", E, { target: A });
  fails("staff_hire", A, { world_id: W, property_id: "docks_tea_stall", worker: E, role: "cashier", pay: 300 }, /isn't available/);
  call("staff_hire", A, { world_id: W, property_id: "docks_tea_stall", worker: F, role: "cashier", pay: 300 });
  call("staff_accept", F, { world_id: W, property_id: "docks_tea_stall" });
  const a0 = ch(A).money;
  shift = call("shift_start", F, { world_id: W, property_id: "docks_tea_stall" }).shift_id;
  assert.strictEqual(ch(A).money, a0 - 300, "held at the start");
  fails("shift_start", F, { world_id: W, property_id: "docks_tea_stall" }, /already on a shift/);
  fails("shift_report", A, { world_id: W, shift_id: shift, done: true, ref: "s" }, /Servers only/);
  const f0 = ch(F).money;
  assert.strictEqual(server("shift_report", { world_id: W, shift_id: shift, done: true, ref: "s1" }).paid, 300);
  assert.strictEqual(ch(F).money, f0 + 300);
  assert.strictEqual(server("shift_report", { world_id: W, shift_id: shift, done: true, ref: "s1" }).paid, 0, "once");
  // An unfinished shift returns the escrow to the owner.
  const s2 = call("shift_start", F, { world_id: W, property_id: "docks_tea_stall" }).shift_id;
  server("shift_report", { world_id: W, shift_id: s2, done: false, ref: "s2" });
  assert.strictEqual(ch(A).money, a0 - 300);
  // Ratings both ways after a paid shift; quitting any time.
  call("staff_rate", A, { world_id: W, property_id: "docks_tea_stall", user: F, stars: 5 });
  call("staff_rate", F, { world_id: W, property_id: "docks_tea_stall", user: A, stars: 4 });
  fails("staff_rate", A, { world_id: W, property_id: "docks_tea_stall", user: E, stars: 5 }, /Bad request/);
  patch(A, { money: 100 });
  fails("shift_start", F, { world_id: W, property_id: "docks_tea_stall" }, /can't pay this shift/, "no escrow, no shift: no unpaid work");
  patch(A, { money: 50000 });
});

test("AC5: no idle income — only reported, completed actions pay (capped)", () => {
  const m0 = ch(A).money;
  for (let i = 0; i < 48; i++) { later(HOUR); tick(); }
  assert.ok(ch(A).money <= m0, "two days of ticks: no money appears for owning");
  fails("business_income_report", A, { world_id: W, property_id: "docks_tea_stall", kind: "job", amount: 500, ref: "j" }, /Servers only/);
  const m1 = ch(A).money;
  assert.strictEqual(server("business_income_report", { world_id: W, property_id: "docks_tea_stall", kind: "delivery", amount: 800, ref: "d1" }).paid, 800);
  assert.strictEqual(server("business_income_report", { world_id: W, property_id: "docks_tea_stall", kind: "delivery", amount: 800, ref: "d1" }).paid, 0);
  for (let i = 0; i < 5; i++) server("business_income_report", { world_id: W, property_id: "docks_tea_stall", kind: "job", amount: 800, ref: "j" + i });
  assert.strictEqual(ch(A).money - m1, 2500, "the business source cap per real day (SYS-W10)");
});

test("AC4: laundering turns dirty into clean in one write, 20% a day per business; audits at shown thresholds", () => {
  patch(A, { dirty: 100000 });
  assert.strictEqual(biz(A, "docks_tea_stall").next_audit_at, 10000);
  const c0 = ch(A).money;
  assert.strictEqual(call("launder", A, { world_id: W, property_id: "docks_tea_stall", amount: 15000 }).laundered, 15000);
  assert.deepStrictEqual([ch(A).dirty, ch(A).money - c0], [85000, 15000]);
  const r = call("launder", A, { world_id: W, property_id: "docks_tea_stall", amount: 50000 });
  assert.strictEqual(r.laundered, 5000, "20% of 100,000 a day");
  assert.strictEqual(r.audits, 0, "15,000 → 20,000 crosses no threshold (the first launder crossed 10,000)");
  fails("launder", A, { world_id: W, property_id: "docks_tea_stall", amount: 1 }, /laundering limit/);
  later(DAY);
  call("launder", A, { world_id: W, property_id: "docks_tea_stall", amount: 16000 });
  const audits = plain(nk.storageRead([{ collection: "world_state", key: W + "_audits", userId: SYS }])[0].value).items;
  assert.deepStrictEqual(audits.map((x) => x.threshold), [10000, 25000]);
  assert.ok(ch(A).heat_p.recent.some((x) => x.reason === "laundering"), "an audit raises the owner's Heat");
  assert.strictEqual(biz(A, "docks_tea_stall").next_audit_at, 50000);
  fails("launder", F, { world_id: W, property_id: "docks_tea_stall", amount: 10 }, /isn't your business/);
});

test("AC3: weekly upkeep 5% of value; unpaid → notice, 3 days' grace, then closure", () => {
  patch(B, { money: 0 });
  const noticed = () => Object.values(store).some((o) => o.value && o.value.type === "business_notice" && o.value.actors[0] === B && o.value.data.reason === "upkeep_due");
  let days = 0;
  while (!noticed() && days < 10) { later(DAY); tick(); days++; }
  assert.ok(noticed(), "a notice when upkeep can't be paid");
  assert.ok(props().find((p) => p.id === "market_cloth").owner, "still open during the grace period");
  later(2 * DAY); tick();
  assert.ok(props().find((p) => p.id === "market_cloth").owner, "2 days: still in grace");
  later(DAY + HOUR); tick();
  assert.strictEqual(props().find((p) => p.id === "market_cloth").owner, "", "closed after 3 days");
  assert.ok(Object.values(store).some((o) => o.value && o.value.type === "business_closed" && o.value.data.reason === "upkeep unpaid"));
  assert.strictEqual(props().find((p) => p.id === "docks_tea_stall").owner, "owner0", "A paid upkeep and keeps it");
});

test("Edge case: a banned owner's business closes; workers on shift are paid from escrow", () => {
  const s = call("shift_start", F, { world_id: W, property_id: "docks_tea_stall" }).shift_id;
  const f0 = ch(F).money;
  nk.storageWrite([{ collection: "social", key: "bans", userId: A, value: { items: [{ id: "b", feature: "all", until: 0 }] } }]);
  later(HOUR); tick();
  assert.strictEqual(props().find((p) => p.id === "docks_tea_stall").owner, "");
  assert.strictEqual(ch(F).money, f0 + 300);
  assert.ok(s);
});

test("Step 5: an owner inactive for 30 days gets a notice; 7 days later the property returns to the market", () => {
  // D bought two properties at the start and never played a match since.
  let days = 0;
  const noticed = () => Object.values(store).some((o) => o.value && o.value.type === "business_notice" && o.value.actors[0] === D && o.value.data.reason === "inactive");
  while (!noticed() && days < 40) { later(DAY); tick(); days++; }
  assert.ok(noticed());
  assert.strictEqual(props().find((p) => p.id === "harbour_cold").owner, "owner3", "notice first");
  for (let d = 0; d < 7; d++) { later(DAY); tick(); }
  assert.strictEqual(props().find((p) => p.id === "harbour_cold").owner, "");
});

console.log(`world business: ${passed} tests passed`);
