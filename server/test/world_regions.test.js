// SYS-C10: multi-island Worlds. The capacity-plan gate (AC1); atomic travel (AC2); independent region ticks (AC3);
// one map snapshot with detail only for your region (AC4); travel finishes server-side; paused when servers are down.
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
const MIN = 60 * 1000;
const HOUR = 60 * MIN;
const DAY = 24 * HOUR;
nk.storageList = (userId, collection) => ({ objects: Object.keys(store)
  .filter((key) => key.startsWith(collection + "/" + (userId ? userId + "/" : "")))
  .map((key) => ({ collection, userId: key.split("/")[1], key: key.split("/")[2], value: goValue(store[key].value), version: store[key].version })) });
[A, B, C].forEach((id, i) => call("username_set", id, { name: "islander" + i }));
sandbox.__now = Date.UTC(2027, 0, 1, 0, 0, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
[A, B, C].forEach((id) => call("character_create", id, { world_id: W }));
const char = (u) => plain(sandbox.wldChar(nk, u, W));

test("AC1: a second region opens only after the priced capacity plan is approved", () => {
  fails("region_open", A, { world_id: W, region: "al_sahra" }, /./);
  fails("region_open", ADMIN, { world_id: W, region: "al_sahra" }, /capacity plan/);
  fails("region_travel", A, { world_id: W, to: "al_sahra" }, /Bad request/);
  setConfig({ regions: { capacity_approved: true } });
  call("region_open", ADMIN, { world_id: W, region: "al_sahra" });
  fails("region_open", ADMIN, { world_id: W, region: "atlantis" }, /Bad request/);
  assert.deepStrictEqual(call("region_map", A, { world_id: W }).regions.map((r) => r.id), ["kalapur", "al_sahra"]);
});

test("AC2: travel is one atomic write; a character is never in two regions; a second trip is refused", () => {
  const r = call("region_travel", A, { world_id: W, to: "al_sahra" });
  assert.deepStrictEqual([r.from, r.to, r.arrives_at], ["kalapur", "al_sahra", sandbox.__now + 20 * MIN]);
  assert.deepStrictEqual([char(A).region, char(A).travel.to], ["", "al_sahra"]);
  fails("region_travel", A, { world_id: W, to: "kalapur" }, /already travelling/);
  fails("region_travel", B, { world_id: W, to: "kalapur" }, /already there/);
  assert.deepStrictEqual(server("region_route", { world_id: W, user_id: A }), { in_transit: true });
  // Two taps at once: the second write sees the first trip and stops; the arrival is booked once.
  const real = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.collection === "world_chars" && o.userId === B)) {
      raced = true;
      sandbox.socUpdate(nk, [{ collection: "world_chars", userId: B, key: W, edit: (v) => { v.region = ""; v.travel = { from: "kalapur", to: "al_sahra", departs: 0, arrives: sandbox.__now + 20 * MIN }; } }]);
    }
    return real(objs);
  };
  assert.throws(() => call("region_travel", B, { world_id: W, to: "al_sahra" }), /already travelling/);
  nk.storageWrite = real;
});

test("edge cases: travel finishes on the server after a disconnect; a region with servers down pauses travel into it", () => {
  later(20 * MIN);
  assert.deepStrictEqual(server("region_route", { world_id: W, user_id: A }), { region: "al_sahra", pool: W + ":al_sahra" });   // due = landed
  assert.deepStrictEqual(server("region_tick", { world_id: W }).regions, { kalapur: "ok", al_sahra: "ok" });
  assert.deepStrictEqual([char(A).region, char(A).travel], ["al_sahra", undefined]);
  server("region_status_set", { world_id: W, region: "al_sahra", up: false });
  fails("region_travel", C, { world_id: W, to: "al_sahra" }, /paused while its servers are down/);
  call("region_travel", A, { world_id: W, to: "kalapur" });          // leaving a down region still works
  server("region_status_set", { world_id: W, region: "al_sahra", up: true });
});

test("AC3: each region's tick runs on its own; one failing doesn't stop the other", () => {
  later(20 * MIN);
  const real = sandbox.regionTickOne;
  sandbox.regionTickOne = (nk_, w, region, now) => { if (region === "al_sahra") { throw new Error("sahra server crashed"); } return real(nk_, w, region, now); };
  const r = server("region_tick", { world_id: W });
  sandbox.regionTickOne = real;
  assert.deepStrictEqual(r.regions, { kalapur: "ok", al_sahra: "error" });
  assert.deepStrictEqual([char(A).region, char(A).travel], ["kalapur", undefined]);   // Kalapur's arrivals still landed
  fails("region_tick", A, { world_id: W }, /Servers only/);
});

test("AC4: one snapshot shows both regions; district detail only for your own region", () => {
  call("region_travel", C, { world_id: W, to: "al_sahra" });
  later(20 * MIN);
  server("region_tick", { world_id: W });
  const a = call("region_map", A, { world_id: W });
  assert.strictEqual(a.my_region, "kalapur");
  const k = a.regions.filter((r) => r.id === "kalapur")[0];
  const s = a.regions.filter((r) => r.id === "al_sahra")[0];
  assert.ok(Array.isArray(k.districts) && k.districts.length === 6);
  assert.deepStrictEqual(Object.keys(s).sort(), ["id", "name", "population", "status"]);
  const c = call("region_map", C, { world_id: W });
  assert.strictEqual(c.regions.filter((r) => r.id === "al_sahra")[0].districts.length, 4);
  assert.strictEqual(c.regions.filter((r) => r.id === "kalapur")[0].districts, undefined);
  // One read for the whole map.
  const real = nk.storageRead;
  let reads = 0;
  nk.storageRead = (q) => { reads++; return real(q); };
  call("region_map", B, { world_id: W });
  nk.storageRead = real;
  assert.ok(reads <= 3, "reads: " + reads);   // the World record, the account gate, the snapshot
});

console.log("ALL REGION TESTS PASSED (" + passed + ")");
