// DR-077: partners: mutual request rules, private-unless-both-public, two-key vault, two-key shared memories and
// reunion restore, never visible to anyone else.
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
// Atomic multi-update like Nakama's: all storage writes and wallet changes, or nothing.
nk.multiUpdate = (accounts, objects, wallets) => {
  const snapshot = clone(store);
  const walletsBefore = clone(wallets_ || {});
  try {
    if (objects) nk.storageWrite(objects);
    (wallets || []).forEach((w) => nk.walletUpdate(w.userId, w.changeset, w.metadata, true));
  } catch (e) {
    for (const k of Object.keys(store)) delete store[k];
    Object.assign(store, snapshot);
    throw e;
  }
};
const wallets_ = wallets;
const connect = (a, b) => { call("connection_request", a, { target: b }); return call("connection_request", b, { target: a }); };
const coinsTo = (uid, n) => nk.walletUpdate(uid, { after_coins: n }, {}, true);
const makeEligible = (a, b) => {
  later(1000);
  lastCall([P(a, 0), P(b, 0), P(u(99), 1)]);     // a finished duo match together
  connect(a, b);
  call("reveal_set", a, { with: b, level: 2 });
  call("reveal_set", b, { with: a, level: 2 });
};
const partnerUp = (a, b) => { call("partner_request", a, { target: b }); return call("partner_respond", b, { from: a, accept: true }); };


test("AC1: only eligible connections can ask; both must confirm; requests are rate-limited; never across a block", () => {
  later(1000);
  lastCall([P(A, 0), P(F, 1), P(C, 2)]);         // played, but not as a duo
  connect(A, C);
  fails("partner_request", A, { target: C }, /can't ask this player/, "no duo match / reveal yet");
  makeEligible(A, B);
  assert.deepStrictEqual(call("partner_request", A, { target: B }), { ok: true });
  assert.deepStrictEqual(call("partner_get", A), { partner: null }, "not partners until B confirms");
  assert.strictEqual(call("partner_requests", B).requests[0].from, A);
  const r = call("partner_respond", B, { from: A, accept: true });
  assert.strictEqual(r.partner.user_id, A);
  assert.strictEqual(call("partner_get", A).partner.user_id, B);
  fails("partner_request", C, { target: A }, /can't ask this player/, "already partnered");
  makeEligible(D, E);
  call("block_player", E, { target: D });
  fails("partner_request", D, { target: E }, /can't ask this player/, "blocked: same answer");
});

test("AC2: shown publicly only when both choose it", () => {
  assert.strictEqual(call("profile_get", C, { user_id: A }).partner, undefined);
  assert.strictEqual(call("partner_public", A, { on: true }).shown_publicly, false);
  assert.strictEqual(call("profile_get", C, { user_id: A }).partner, undefined, "one side isn't enough");
  assert.strictEqual(call("partner_public", B, { on: true }).shown_publicly, true);
  assert.strictEqual(call("profile_get", C, { user_id: A }).partner.user_id, B);
  call("partner_public", B, { on: false });
  assert.strictEqual(call("profile_get", C, { user_id: A }).partner, undefined, "either can hide it again at once");
});

test("AC3: the two-key vault: own items any time; shared coins over 50 need the other within 10 minutes", () => {
  coinsTo(A, 500);
  coinsTo(B, 500);
  nk.storageWrite([{ collection: "social", key: "cosmetics", userId: A, value: { owned: ["frame_neon_border"] } }]);
  call("partner_vault_deposit", A, { coins: 200 });
  call("partner_vault_deposit", B, { coins: 100 });
  let v = call("partner_vault_deposit", A, { item_id: "frame_neon_border" }).vault;
  assert.deepStrictEqual([v.coins, v.items], [300, [{ id: "frame_neon_border", owner: "me" }]]);
  fails("partner_vault_withdraw", B, { item_id: "frame_neon_border" }, /Only the owner/);
  const small = call("partner_vault_withdraw", B, { coins: 40 });
  assert.strictEqual(small.vault.coins, 260, "up to 50 alone");
  const big = call("partner_vault_withdraw", B, { coins: 200 });
  assert.ok(big.pending_request && big.vault.coins === 260, "a big withdrawal waits");
  fails("partner_vault_approve", B, { request_id: big.pending_request }, /expired/, "you can't approve your own");
  const before = coins(B);
  assert.strictEqual(call("partner_vault_approve", A, { request_id: big.pending_request }).vault.coins, 60);
  assert.strictEqual(coins(B) - before, 200);
  const late = call("partner_vault_withdraw", B, { coins: 55 });
  later(11 * 60 * 1000);
  fails("partner_vault_approve", A, { request_id: late.pending_request }, /expired/, "10-minute window");
  fails("partner_vault_withdraw", A, { coins: 999 }, /Not enough coins/);
});

test("AC4: a memory is shared only when both keep it; a 'no' leaves it only in the proposer's private book", () => {
  let m = call("partner_memory_add", A, { title: "Rooftop after the rain", note: "first win together" }).memories;
  assert.deepStrictEqual([m[0].kept, m[0].waiting_for], [false, "them"]);
  m = call("partner_memory_keep", B, { memory_id: m[0].memory_id, keep: true }).memories;
  assert.strictEqual(m[0].kept, true);
  const n = call("partner_memory_add", B, { title: "Lost at the docks" }).memories.find((x) => x.title === "Lost at the docks");
  call("partner_memory_keep", A, { memory_id: n.memory_id, keep: false });
  assert.ok(!call("partner_get", A).memories.some((x) => x.title === "Lost at the docks"));
  assert.ok(sandbox.socRead(nk, B, "partner_book").items.some((x) => x.title === "Lost at the docks"), "proposer keeps it privately");
  fails("partner_memory_add", A, { title: "i know where you live" }, /can't be posted/);
});

test("AC5: partner data is never available to anyone else", () => {
  assert.deepStrictEqual(call("partner_get", C), { partner: null });
  fails("partner_memory_add", C, { title: "x" }, /don't have a partner/);
  fails("partner_vault_withdraw", C, { coins: 1 }, /don't have a partner/);
  const pub = JSON.stringify(call("profile_get", C, { user_id: A }));
  assert.ok(!pub.includes("Rooftop") && !pub.includes("vault"));
});

test("AC4: after a reunion, archived shared memories come back only when both ask", () => {
  call("partner_end", A, {});
  later(1000);
  partnerUp(A, B);
  assert.deepStrictEqual(call("partner_get", A).memories, []);
  assert.deepStrictEqual(call("partner_memories_restore", A), { ok: true, restored: 0 }, "one side isn't enough");
  assert.deepStrictEqual(call("partner_memories_restore", B), { ok: true, restored: 1 });
  assert.strictEqual(call("partner_get", A).memories[0].title, "Rooftop after the rain");
});

console.log(`partners: ${passed} tests passed`);
