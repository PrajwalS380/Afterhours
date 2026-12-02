// SYS-W5: World characters. One per World per account, money and gear only from signed reports with a ledger row each,
// once per match, public card only, client writes limited, deletion and bans, no way to buy World money.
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
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
nk.accountDeleteId = () => {};
call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur" });
call("world_create", ADMIN, { world_id: "alsahra", name: "Al Sahra" });
const report = (players, matchId) => server("match_result", { match_id: matchId || "wc" + (++mid), mode: "last_call", teams: 6, duration_s: 960,
  players, world: { world_id: "kalapur" } });
const mine = (uid, w) => call("character_get", uid, { world_id: w || "kalapur" }).character;

test("AC1: one character per World per account (another World is fine)", () => {
  const c = call("character_create", A, { world_id: "kalapur" }).character;
  assert.deepStrictEqual([c.worldId, c.money, c.gear, c.accountId], ["kalapur", 0, [], A]);
  fails("character_create", A, { world_id: "kalapur" }, /already have a character/);
  assert.ok(call("character_create", A, { world_id: "alsahra" }).character);
  fails("character_create", A, { world_id: "nowhere" }, /No such World/);
  call("character_create", B, { world_id: "kalapur" });
});

test("AC2 / AC3: money and gear change only from the signed report, with a ledger row and source each; retries count once", () => {
  report([P(A, 0, { world_char: { money: 500, gear_add: ["pistol_kestrel", "medkit"], reputation: 5 } }), P(B, 1, { world_char: { money: -50 } })], "wc-1");
  report([P(A, 0, { world_char: { money: 500, gear_add: ["pistol_kestrel"] } })], "wc-1");     // the game server retried
  const a = mine(A);
  assert.deepStrictEqual([a.money, a.gear, a.reputation], [500, ["pistol_kestrel", "medkit"], 5]);
  assert.strictEqual(mine(B).money, 0, "never below zero");
  const rows = call("character_ledger", A, { world_id: "kalapur" }).entries;
  assert.deepStrictEqual(rows.map((r) => [r.reason, r.source]).reverse(), [["match", "match:wc-1"], ["gear_found", "match:wc-1"], ["gear_found", "match:wc-1"]]);
  assert.strictEqual(rows[rows.length - 1].balance, 500);
  report([P(A, 0, { world_char: { gear_remove: ["medkit"], money: -120 } })], "wc-2");
  assert.deepStrictEqual([mine(A).money, mine(A).gear], [380, ["pistol_kestrel"]]);
  // The client can't write money, gear or anything but the allowed settings.
  fails("character_settings_set", A, { world_id: "kalapur", settings: { money: 999999 } }, /Bad request/);
  assert.ok(!Object.keys(rpc).some((k) => /character_(money|gear|set$|update)/.test(k)), "no RPC writes money or gear");
});

test("a report for a missing character is ignored and logged", () => {
  report([P(C, 0, { world_char: { money: 100 } })]);
  assert.strictEqual(mine(C), null);
  assert.ok(logs.some((l) => l.includes("missing character ignored")));
});

test("other players see only a public card; reputation can be hidden; look copied from appearance", () => {
  const card = call("character_get", C, { world_id: "kalapur", user_id: A }).card;
  assert.deepStrictEqual(Object.keys(card).sort(), ["crew", "look", "name", "reputation"]);
  assert.strictEqual(card.name, "sleuth0");
  assert.ok(!JSON.stringify(card).includes("pistol") && !("money" in card));
  call("character_settings_set", A, { world_id: "kalapur", settings: { show_reputation: false } });
  assert.strictEqual(call("character_get", C, { world_id: "kalapur", user_id: A }).card.reputation, null);
  fails("character_look_set", D, { world_id: "kalapur" }, /Build your look first/);
  call("appearance_set", A, { record: { version: 1, face: {}, skin: { tone: 0.4, undertone: "warm", wrinkles: 0, freckles: 0, scars: [] },
    hair: { style: "hair_bun", color: "black", density: 0.6, facial: "none" }, body: { height: 0.5, fat: 0.4, muscle: 0.4, shoulders: 0.5 },
    outfit: { outfit: "outfit_basic_tee", accessory: "" }, marks: { tattoos: [], piercings: [] } } });
  call("character_look_set", A, { world_id: "kalapur" });
  assert.strictEqual(call("character_get", C, { world_id: "kalapur", user_id: A }).card.look.hair.style, "hair_bun");
});

test("AC4: a ban removes the character from public views; blocks hide it; deleting the account removes every character", () => {
  nk.storageWrite([{ collection: "social", key: "bans", userId: B, value: { items: [{ id: "b1", feature: "matchmaking", until: 0, at: sandbox.__now }] } }]);
  assert.deepStrictEqual(call("character_get", C, { world_id: "kalapur", user_id: B }), { found: false });
  call("block_player", C, { target: A });
  assert.deepStrictEqual(call("character_get", C, { world_id: "kalapur", user_id: A }), { found: false });
  call("account_delete", A, { confirm: "DELETE" });
  assert.ok(!Object.keys(store).some((k) => k.startsWith("world_chars/" + A) || k.startsWith("world_ledger/" + A)));
});

test("AC5: World money is never real money, coins or cash: no RPC sells or converts it", () => {
  const code = fs.readFileSync(path.join(__dirname, "..", "src", "world", "character.ts"), "utf8");
  assert.ok(!/socCoins|walletUpdate|after_coins|COIN\b/.test(code), "World money never touches the coin wallet");
  assert.ok(!Object.keys(rpc).some((k) => /world_money|buy_money|money_buy|cash/.test(k)));
});

console.log(`world characters: ${passed} tests passed`);
