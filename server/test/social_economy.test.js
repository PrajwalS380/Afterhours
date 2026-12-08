// B-15: wallet, free coins, cosmetic store (test mode), no-pay-to-win guard, no gifting or trading.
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
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const wallets = {};
const ledger = {};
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
  // Like Nakama: a change that would make a balance negative is refused; every change gets a ledger row.
  walletUpdate: (userId, changeset, metadata) => {
    const w = wallets[userId] || {};
    const next = { ...w };
    for (const c in changeset) {
      next[c] = (next[c] || 0) + changeset[c];
      if (next[c] < 0) throw new Error("wallet update rejected, negative value");
    }
    wallets[userId] = next;
    (ledger[userId] = ledger[userId] || []).unshift({ id: "l" + (++n), userId, createTime: Math.floor(sandbox.__now / 1000),
      updateTime: 0, changeset: clone(changeset), metadata: clone(metadata) });
    return { updated: clone(next), previous: clone(w) };
  },
  walletLedgerList: (userId, limit) => ({ items: (ledger[userId] || []).slice(0, limit || 100) }),
  accountGetId: (userId) => ({ wallet: JSON.stringify(wallets[userId] || {}) }),
};
// B-0: players have passed the account gate (adult + current terms) unless a test stores a different gate.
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
const logger = { info() {}, warn() {}, error() {} };
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "b2b2b2b2-1515-1515-1515-" + String(i).padStart(12, "0");
const [MOD, A, B] = [1, 2, 3].map(u);
const DAY = 24 * 60 * 60 * 1000;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
const balance = (uid) => call("wallet_get", uid).balance;
let mid = 0;
const play = (uid, placement, extracted) => rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({
  match_id: "e" + (++mid), teams: 6, duration_s: 960, players: [{ user_id: uid, team: 0, placement, extracted }] }));
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [MOD] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test("economy RPCs need sign-in; a new wallet is empty", () => {
  for (const name of ["wallet_get", "coins_claim_daily", "store_list", "store_buy"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
  assert.deepStrictEqual(call("wallet_get", A), { balance: 0, ledger: [] });
});

test("coins from matches: 10 to play, +15 extracted, +10 / +5 for 1st / 2nd; once per match", () => {
  play(A, 1, true);
  assert.strictEqual(balance(A), 35);
  play(B, 2, false);
  assert.strictEqual(balance(B), 15);
  rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "e1", teams: 6, duration_s: 960,
    players: [{ user_id: A, team: 0, placement: 1, extracted: true }] }));
  assert.strictEqual(balance(A), 35, "a retried report pays nothing");
  assert.deepStrictEqual(call("wallet_get", A).ledger, [{ at: sandbox.__now - (sandbox.__now % 1000), change: 35, reason: "match" }]);
});

test("at most 150 coins a day from matches", () => {
  for (let i = 0; i < 6; i++) play(A, 1, true);
  assert.strictEqual(balance(A), 150, "35 × 7 = 245, capped at 150");
  later(DAY);
  play(A, 1, true);
  assert.strictEqual(balance(A), 185, "a new day");
});

test("the daily match-coin cap comes from remote config, clamped; the app can see what's left (ECO-002, D-1131)", () => {
  const C = u(7);
  const caps = () => call("reward_caps", C).match_coins_day;
  assert.deepStrictEqual([caps().used, caps().cap], [0, 150], "nothing yet, the default cap");
  call("config_set", MOD, { values: { match_coins: { day: 50 } } });
  play(C, 1, true);
  play(C, 1, true);
  assert.deepStrictEqual([caps().used, caps().cap], [50, 50], "35 + 15 of 50");
  assert.ok(caps().resets_at > sandbox.__now && caps().resets_at - sandbox.__now <= DAY, "resets at the next UTC midnight");
  const before = balance(C);
  play(C, 1, true);
  assert.strictEqual(balance(C), before, "nothing past the cap");
  call("config_set", MOD, { values: { match_coins: { day: 99999 } } });
  assert.strictEqual(caps().cap, 1000, "clamped to 1000");
  call("config_set", MOD, { values: {} });
});

test("a daily claim, once a day", () => {
  assert.strictEqual(call("coins_claim_daily", A).added, 10);
  assert.throws(() => call("coins_claim_daily", A), /Already claimed/);
  later(DAY);
  assert.strictEqual(call("coins_claim_daily", A).balance, 205);
});

test("buying: exact item and price, never twice, never below zero", () => {
  const list = call("store_list", A);
  assert.strictEqual(list.test_mode, true);
  assert.strictEqual(list.items.length, 12);
  assert.strictEqual(list.featured.length, 3);
  assert.throws(() => call("store_buy", A, { item_id: "mystery_box" }), /isn't in the store/);
  assert.throws(() => call("store_buy", A, { item_id: "outfit_rain_jacket_pink" }), /Not enough coins/, "300 > 205");
  assert.strictEqual(balance(A), 205, "nothing taken");
  const r = call("store_buy", A, { item_id: "outfit_night_market_tee" });
  assert.deepStrictEqual([r.balance, r.owned], [85, ["outfit_night_market_tee"]]);
  call("store_buy", A, { item_id: "emote_slow_clap" });
  assert.throws(() => call("store_buy", A, { item_id: "emote_slow_clap" }), /already own/);
  assert.strictEqual(balance(A), 25);
  assert.deepStrictEqual(call("store_list", A).owned.slice().sort(), ["emote_slow_clap", "outfit_night_market_tee"]);
  assert.deepStrictEqual(call("wallet_get", A).ledger.slice(0, 2).map((x) => [x.change, x.reason]), [[-60, "buy"], [-120, "buy"]]);
});

test("if saving the item fails, the coins come back", () => {
  call("coins_claim_daily", B);
  play(B, 1, true);   // 15 + 10 + 35 = 60: just enough for the cheapest item
  const before = balance(B);
  const realWrite = nk.storageWrite;
  nk.storageWrite = (objs) => { if (objs.some((o) => o.key === "cosmetics")) throw new Error("db down"); return realWrite(objs); };
  assert.throws(() => call("store_buy", B, { item_id: "emote_slow_clap" }), /coins were returned/);
  nk.storageWrite = realWrite;
  assert.strictEqual(balance(B), before);
  assert.deepStrictEqual(call("wallet_get", B).ledger.slice(0, 2).map((x) => x.reason), ["refund", "buy"]);
});

test("no-pay-to-win guard: only cosmetic types and fields are ever sellable (ECO-006)", () => {
  const catalog = vm.runInContext("CATALOG", sandbox);
  for (const item of catalog) {
    assert.ok(sandbox.socItemIsCosmetic(item), item.id);
    assert.deepStrictEqual(Object.keys(item).sort(), ["id", "name", "price", "type"], item.id);
  }
  for (const bad of [
    { id: "x", type: "outfit", name: "Armor Hoodie", price: 100, damage_reduction: 0.1 },
    { id: "x", type: "boost", name: "XP Boost", price: 100 },
    { id: "x", type: "outfit", name: "VIP", price: 100, matchmaking_priority: 1 },
    { id: "x", type: "frame", name: "See who liked you", price: 100, visibility: "high" },
    { id: "x", type: "pass", name: "Skip reveal", price: 100, reveal_level: 5 },
    { id: "x", type: "emote", name: "Free", price: 0 },
  ]) {
    assert.strictEqual(sandbox.socItemIsCosmetic(bad), false, bad.name);
  }
  // Names are fictional: no real weapon makers or brands (D-16).
  assert.ok(catalog.every((i) => !/glock|ak-?47|m4a1|colt|beretta|nike|adidas|gucci/i.test(i.name)));
});

test("no gifting, trading or transfer endpoints exist (ECO-007)", () => {
  // beta_redeem (B-26) takes a closed-beta invite code; it never gives or moves coins or items.
  assert.deepStrictEqual(Object.keys(rpc).filter((id) => /gift|trade|transfer|send_coins|redeem|cash_out/.test(id) && id !== "beta_redeem"), []);
});

test("featured items can be set from remote config", () => {
  call("config_set", MOD, { values: { store_featured: ["frame_neon_border", "not_an_item"] } });
  assert.deepStrictEqual(call("store_list", A).featured, ["frame_neon_border"]);
});

console.log(`SOCIAL ECONOMY TESTS done (${passed})`);
