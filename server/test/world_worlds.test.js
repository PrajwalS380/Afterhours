// DR-011: choosing a World. Recommendation inputs (AC1), friends only with consent (AC2), never blocked players (AC3),
// capacity with versioned joins (AC4), one World + move rules (AC5), cached cards (AC6), Stage A shape (AC7), health
// counts only (AC8).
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
let lists = 0;
nk.storageList = (userId, collection, limit, cursor) => {
  lists++;
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
nk.accountDeleteId = () => {};
const G = u(7);
const H = u(8);
[A, B, C, D, E, F, G, H].forEach((id, i) => call("username_set", id, { name: "city" + i }));
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const DAY = 24 * 60 * 60 * 1000;
const MIN = 60 * 1000;
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const cards = (id) => call("world_cards", id, {}).cards;
const connect = (a, b) => {
  for (const [x, y] of [[a, b], [b, a]]) {
    const cur = sandbox.socRead(nk, x, "connections");
    nk.storageWrite([{ collection: "social", key: "connections", userId: x, value: { ids: [...(cur.ids || []), y] } }]);
  }
};
const pop = (w) => (plain(sandbox.wldPart(nk, w, "pop")).count || 0);
const setPop = (w, count) => nk.storageWrite([{ collection: "world_state", key: w + "_pop", userId: SYS, value: { count } }]);

test("AC7: Stage A has one World and the API already returns the card shape", () => {
  call("world_create", ADMIN, { world_id: "kalapur", name: "Kalapur", settings: { capacity: 20, languages: ["en", "hi"], chapter: 1 } });
  const c = cards(A);
  assert.deepStrictEqual(c.map((x) => [x.kind, x.world_id]), [["recommended", "kalapur"]]);
  assert.deepStrictEqual(Object.keys(c[0]).sort(), ["band", "chapter", "clues_found", "clues_total", "kind", "languages", "name", "world_id"]);
  assert.deepStrictEqual([c[0].band, c[0].clues_found, c[0].clues_total], ["quiet", 0, 24]);
});

test("AC1 / AC6: recommended uses headroom, language and a newcomer-friendly chapter; cards are cached a minute", () => {
  call("world_create", ADMIN, { world_id: "dhuan", name: "Dhuan", settings: { capacity: 20, languages: ["hi"], chapter: 6 } });
  call("world_create", ADMIN, { world_id: "west", name: "West Pier", settings: { capacity: 20, languages: ["en"], chapter: 1 } });
  assert.deepStrictEqual(cards(A).map((x) => x.world_id), ["kalapur"], "still the cached list for a minute");
  later(MIN + 1000);
  setPop("kalapur", 12);
  later(MIN + 1000);
  assert.strictEqual(cards(A)[0].world_id, "west", "English player: same language, more headroom");
  call("language_set", B, { lang: "hi" });
  assert.strictEqual(cards(B)[0].world_id, "kalapur", "Hindi: kalapur speaks it; Dhuan's chapter 6 is too far for a newcomer");
  assert.strictEqual(cards(B)[0].band, "busy");
  call("language_set", B, { lang: "en" });
  const before = lists;
  for (let i = 0; i < 5; i++) cards(C);
  assert.strictEqual(lists, before, "no listing inside the cache minute");
});

test("AC2 / AC3: the friends card shows only connections who allow it, never blocked ones", () => {
  connect(A, D); connect(A, E);
  call("world_join", D, { world_id: "dhuan" });
  call("world_join", E, { world_id: "dhuan" });
  assert.ok(!cards(A).some((c) => c.kind === "friends"), "show_world is off by default");
  call("privacy_set", D, { show_world: "connections" });
  const f = cards(A).find((c) => c.kind === "friends");
  assert.deepStrictEqual([f.world_id, f.friends.count, f.friends.names], ["dhuan", 1, ["city3"]]);
  call("privacy_set", E, { show_world: "everyone" });
  assert.strictEqual(cards(A).find((c) => c.kind === "friends").friends.count, 2);
  call("block_player", E, { target: A });
  assert.deepStrictEqual(cards(A).find((c) => c.kind === "friends").friends.names, ["city3"], "a block either way hides them");
  assert.ok(!cards(C).some((c) => c.kind === "friends"), "not C's connections");
});

test("AC4: joins are atomic with capacity; a full World answers with a code and alternatives", () => {
  setPop("west", 19);
  // Another join lands between our read and write: the retry sees 20 and refuses.
  const realWrite = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.key === "west_pop")) {
      raced = true;
      realWrite([{ collection: "world_state", key: "west_pop", userId: SYS, value: { count: 20 } }]);
    }
    return realWrite(objs);
  };
  const r = call("world_join", F, { world_id: "west" });
  nk.storageWrite = realWrite;
  assert.deepStrictEqual([r.ok, r.error, pop("west")], [false, "world_full", 20]);
  assert.ok(r.alternatives.includes("kalapur") && !r.alternatives.includes("west"));
  assert.strictEqual(sandbox.socRead(nk, F, "world_home").world, undefined);
  // Reserved friend slots: a connection of someone there gets in (5% extra).
  connect(F, G);
  nk.storageWrite([{ collection: "social", key: "world_home", userId: G, value: { world: "west", at: 1 } }]);
  call("privacy_set", G, { show_world: "connections" });
  assert.deepStrictEqual(call("world_join", F, { world_id: "west" }), { ok: true, world_id: "west" });
  assert.strictEqual(pop("west"), 21);
  assert.ok(sandbox.wldChar(nk, F, "west"), "the character is made on join");
});

test("AC5: one World per player; moving waits 30 days, costs World money, not during a trial or job", () => {
  call("world_join", A, { world_id: "kalapur" });
  assert.deepStrictEqual(call("world_join", A, { world_id: "kalapur" }), { ok: true, world_id: "kalapur" }, "joining again is fine");
  fails("world_join", A, { world_id: "west" }, /already live in a World/);
  fails("world_move", A, { world_id: "dhuan" }, /once every 30 days/);
  later(31 * DAY);
  nk.storageWrite([{ collection: "social", key: "crew_trial", userId: A, value: { crew: "c1", expires: sandbox.__now + DAY } }]);
  fails("world_move", A, { world_id: "dhuan" }, /crew trial/);
  nk.storageWrite([{ collection: "social", key: "crew_trial", userId: A, value: {} }]);
  fails("world_move", A, { world_id: "dhuan" }, /Not enough money/);
  const k = { collection: "world_chars", key: "kalapur", userId: A };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), money: 6000 } }]);
  const p0 = [pop("kalapur"), pop("dhuan")];
  assert.deepStrictEqual(call("world_move", A, { world_id: "dhuan" }), { ok: true, world_id: "dhuan" });
  assert.deepStrictEqual([pop("kalapur"), pop("dhuan")], [p0[0] - 1, p0[1] + 1]);
  assert.strictEqual(plain(nk.storageRead([k])[0].value).money, 1000);
  assert.ok(sandbox.wldChar(nk, A, "kalapur"), "the old character stays");
  fails("world_move", A, { world_id: "kalapur" }, /once every 30 days/);
});

test("Edge case: every World full → queued and the admins are alerted", () => {
  ["kalapur", "dhuan", "west"].forEach((w) => setPop(w, 25));
  later(MIN + 1000);
  assert.deepStrictEqual(call("world_join", H, { world_id: "kalapur" }), { ok: false, error: "all_full", queued: true });
  const h = call("world_health", ADMIN, { world_id: "kalapur" });
  assert.strictEqual(h.alert.kind, "all_worlds_full");
  assert.strictEqual(h.queue, 1);
});

test("AC8: health stats are aggregated counts only", () => {
  fails("world_health", A, { world_id: "kalapur" }, /./);
  const h = call("world_health", ADMIN, { world_id: "dhuan" });
  assert.deepStrictEqual([h.characters, h.new_7d, h.veterans], [3, 1, 2], "D and E joined a month ago; A moved in this week");
  const s = JSON.stringify(h);
  [A, B, C, D, E, F, G, H].forEach((id) => assert.ok(!s.includes(id)));
});

test("AC6: card p95 under 300 ms with 20 Worlds and 150 connections", () => {
  for (let i = 0; i < 17; i++) call("world_create", ADMIN, { world_id: "w" + i, name: "W" + i, settings: { capacity: 50 } });
  const me = u(50);
  call("username_set", me, { name: "busyfriend" });
  for (let i = 0; i < 150; i++) {
    const f = u(100 + i);
    connect(me, f);
    nk.storageWrite([{ collection: "social", key: "world_home", userId: f, value: { world: "w" + (i % 17), at: 1 } }]);
    nk.storageWrite([{ collection: "social", key: "privacy", userId: f, value: { show_world: "connections" } }]);
  }
  later(MIN + 1000);
  const times = [];
  for (let i = 0; i < 40; i++) { const t0 = Date.now(); cards(me); times.push(Date.now() - t0); if (i % 10 === 0) later(MIN + 1000); }
  times.sort((a, b) => a - b);
  assert.ok(times[Math.floor(times.length * 0.95)] < 300, "p95 " + times[Math.floor(times.length * 0.95)] + " ms");
  assert.strictEqual(cards(me).length, 3);
});

test("Deletion frees the World slot", () => {
  const p = pop("west");
  call("account_delete", F, { confirm: "DELETE" });
  assert.strictEqual(pop("west"), p - 1);
});

console.log(`world worlds: ${passed} tests passed`);
