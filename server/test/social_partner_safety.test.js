// DR-078: partner safety. Instant end with no confirmation, an atomic logged split, one-tap block that covers every
// system built so far, location sharing off by default, controlling-behaviour reports to the priority queue.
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
const ADMIN = u(90);
nk.accountDeleteId = () => {};
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
const [lo, hi] = [A, B].sort();
makeEligible(A, B);
partnerUp(A, B);
coinsTo(A, 1000);
coinsTo(B, 1000);
nk.storageWrite([{ collection: "social", key: "cosmetics", userId: B, value: { owned: ["outfit_harbour_hoodie"] } }]);
call("partner_vault_deposit", A, { coins: 200 });
call("partner_vault_deposit", B, { coins: 101 });
call("partner_vault_deposit", B, { item_id: "outfit_harbour_hoodie" });
const mem = call("partner_memory_add", A, { title: "First extraction" }).memories[0];
call("partner_memory_keep", B, { memory_id: mem.memory_id, keep: true });

test("AC4: location sharing is off by default and changes at once", () => {
  assert.deepStrictEqual(call("partner_get", A).location, { mine: false, theirs: false });
  assert.strictEqual(sandbox.socPartnerSeesLocation(nk, B, A), false);
  call("partner_location", A, { on: true });
  assert.strictEqual(sandbox.socPartnerSeesLocation(nk, B, A), true);
  assert.strictEqual(sandbox.socPartnerSeesLocation(nk, C, A), false, "only the partner");
  call("partner_location", A, { on: false });
  assert.strictEqual(sandbox.socPartnerSeesLocation(nk, B, A), false, "immediately");
});

test("AC2: the split is all or nothing: if any part fails, nothing changes", () => {
  const real = nk.walletUpdate;
  nk.walletUpdate = () => { throw new Error("wallet down"); };
  assert.throws(() => call("partner_end", B, {}));
  nk.walletUpdate = real;
  assert.strictEqual(call("partner_get", A).partner.user_id, B, "still partners, vault untouched");
  assert.strictEqual(call("partner_get", A).vault.coins, 301);
});

test("AC1 / AC2: ending needs nobody's confirmation; items go to owners, coins 50/50, memories to both archives, logged", () => {
  const before = { lo: coins(lo), hi: coins(hi) };
  const r = call("partner_end", B, {});
  assert.strictEqual(r.ok, true);
  assert.deepStrictEqual(call("partner_get", A), { partner: null }, "over at once, for both");
  assert.deepStrictEqual([coins(lo) - before.lo, coins(hi) - before.hi], [151, 150], "301 coins: 151 / 150");
  assert.ok(sandbox.socRead(nk, B, "cosmetics").owned.includes("outfit_harbour_hoodie"), "the item back to its owner");
  [A, B].forEach((x) => assert.ok(sandbox.socRead(nk, x, "partner_book").items.some((m) => m.title === "First extraction" && m.shared)));
  const log = Object.values(store).filter((o) => o.collection === "partner_splits");
  assert.strictEqual(log.length, 1);
  assert.deepStrictEqual([log[0].value.by, log[0].value.items], [B, [{ id: "outfit_harbour_hoodie", owner: B }]]);
});

test("AC3: one-tap block after ending covers every system built so far", () => {
  partnerUp(A, B);
  call("partner_end", A, { block: true });
  assert.deepStrictEqual(call("profile_get", B, { user_id: A }).found === false || call("profile_get", B, { user_id: A }).status === undefined, true, "presence hidden");
  fails("connection_request", B, { target: A }, /can't send a request/);
  fails("chat_send", B, { to: A, text: "please talk to me" }, /./);
  fails("party_invite", B, { target: A }, /invite/);
  fails("partner_request", B, { target: A }, /can't ask this player/);
  const duos = plain(sandbox.formDuos(sandbox.socDuoEntries(nk, [{ id: A, members: [A], waited_s: 100 }, { id: B, members: [B], waited_s: 100 }]), { band_s: [[0, 100000]] }));
  assert.ok(!duos.duos.some((d) => d.members.includes(A) && d.members.includes(B)), "never matched together");
  const crew = call("crew_create", A, { name: "Ex Free Zone", join: "open" }).crew;
  fails("crew_join", B, { crew_id: crew.crew_id }, /isn't available|can't join/);
  const caseId = sandbox.mysCaseForMatch(nk, "ex-case", "mehra_ledger");
  sandbox.mysGroupJoin(nk, caseOf(caseId), "grp_ex", [A, B], "", sandbox.__now);
  assert.deepStrictEqual(plain(nk.storageRead([{ collection: "mystery_attempts", key: caseId + "_grp_ex", userId: SYS }])[0].value.members), [A], "no shared case group, so no accusations together");
  assert.strictEqual(sandbox.socPartnerSeesLocation(nk, B, A), false);
});

test("AC5: 'controlling behaviour' reports go to the moderators' priority queue", () => {
  makeEligible(C, E);
  partnerUp(C, E);
  assert.deepStrictEqual(call("partner_report", C, { note: "checks my phone, won't let me play with others" }), { ok: true });
  const reps = call("mod_reports_list", ADMIN, {}).reports;
  assert.strictEqual(reps[0].category, "controlling_behaviour");
  assert.strictEqual(reps[0].priority, "urgent");
});

test("edge cases: a banned partner's partnership ends with a neutral message; deleting an account splits cleanly", () => {
  nk.storageWrite([{ collection: "social", key: "bans", userId: E, value: { items: [{ id: "b1", feature: "dating", until: 0, at: sandbox.__now }] } }]);
  const r = call("partner_get", C);
  assert.deepStrictEqual([r.partner, r.ended], [null, true], "no reason shown");
  later(1000);
  makeEligible(D, F);
  partnerUp(D, F);
  coinsTo(F, 100);
  call("partner_vault_deposit", F, { coins: 100 });
  const before = coins(D);
  call("account_delete", F, { confirm: "DELETE" });
  assert.deepStrictEqual(call("partner_get", D), { partner: null });
  assert.strictEqual(coins(D) - before, 50, "the remaining partner gets their half");
});

console.log(`partner safety: ${passed} tests passed`);
