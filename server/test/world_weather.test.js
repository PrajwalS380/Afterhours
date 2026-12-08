// SYS-C4: the weather engine. Same weather for everyone in a region (AC1); gameplay effects from one server table,
// whatever the phone (AC2); forecast accuracy 75–85 % in a sim (AC3); regions, persistence and storm easing.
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
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const DAY = 24 * 60 * 60 * 1000;
[A, B].forEach((id, i) => call("username_set", id, { name: "weather" + i }));
sandbox.__now = Date.UTC(2026, 11, 5, 14, 30, 0);
const W = "kalapur";
call("world_create", ADMIN, { world_id: W, name: "Kalapur" });
const seed = String(plain(sandbox.wldRecord(nk, W)).seed);
const at = (region, slot, ease) => sandbox.weatherAt(seed, region, slot, !!ease);

test("AC1: the same weather for everyone in a region at the same time; deterministic from the seed", () => {
  const a = call("weather_now", A, { world_id: W, region: "coast" });
  const b = call("weather_now", B, { world_id: W, region: "coast" });
  const s = server("weather_now", { world_id: W, region: "coast" });
  assert.deepStrictEqual(a, b);
  assert.deepStrictEqual(a, s, "match servers see the same");
  for (let slot = 0; slot < 500; slot++) assert.strictEqual(at("hills", slot), at("hills", slot));
  // Weather lasts: the average spell is longer than one in-game hour.
  let spells = 1;
  for (let slot = 1; slot < 5000; slot++) if (at("coast", slot) !== at("coast", slot - 1)) spells++;
  assert.ok(5000 / spells > 1.5, "average spell " + (5000 / spells).toFixed(2) + " hours");
  // Climate: the coast is mostly clear and never snows.
  const counts = {};
  for (let slot = 0; slot < 10000; slot++) { const t = at("coast", slot); counts[t] = (counts[t] || 0) + 1; }
  assert.ok(counts.clear > 4000 && !counts.snow && !counts.whiteout, JSON.stringify(counts));
});

test("AC2: gameplay effects are one server table: identical whatever the phone's quality tier", () => {
  const low = call("weather_now", A, { world_id: W, region: "coast", tier: "low" });
  const high = call("weather_now", A, { world_id: W, region: "coast", tier: "ultra" });
  assert.deepStrictEqual(low, high);
  assert.deepStrictEqual(Object.keys(low.effects).sort(), ["cold_per_min", "grip", "rope_sway", "visibility_m", "wind_ms"]);
  const table = plain(vm.runInContext("WEATHER_EFFECTS", sandbox));
  assert.ok(table.whiteout.visibility_m < 20 && table.fog.visibility_m < table.clear.visibility_m, "whiteouts cut visibility to metres");
  assert.strictEqual(low.changes_at > sandbox.__now, true);
  assert.strictEqual(low.next_type, at("coast", low.slot + 1));
});

test("AC3: forecasts are right 75–85 % of the time (sim over 20,000 in-game hours per region)", () => {
  for (const region of ["coast", "hills", "passes"]) {
    let right = 0;
    for (let slot = 0; slot < 20000; slot++) if (sandbox.weatherForecastAt(seed, region, slot, false) === at(region, slot)) right++;
    const pct = right / 200;
    assert.ok(pct >= 75 && pct <= 85, region + " accuracy " + pct + "%");
  }
  const short = call("weather_forecast", A, { world_id: W, region: "coast" });
  const long = call("weather_forecast", A, { world_id: W, region: "coast", kind: "long" });
  assert.deepStrictEqual([short.kind, short.slots.length, long.slots.length], ["short", 2, 16]);
  fails("weather_forecast", A, { world_id: W, region: "moon" }, /Bad request/);
});

test("Regions: the Himavat passes exist only after the Drift; a long Crossing eases the storms", () => {
  assert.deepStrictEqual(call("weather_regions", A, { world_id: W }).regions.map((r) => r.id), ["coast", "hills"]);
  fails("weather_now", A, { world_id: W, region: "passes" }, /Bad request/);
  const k = { collection: "worlds", key: W, userId: SYS };
  nk.storageWrite([{ ...k, value: { ...plain(nk.storageRead([k])[0].value), phase: "after_drift", crossingStartedAt: sandbox.__now } }]);
  assert.ok(call("weather_regions", A, { world_id: W }).regions.some((r) => r.id === "passes"));
  let whiteouts = 0;
  let eased = 0;
  for (let slot = 0; slot < 5000; slot++) { if (at("passes", slot) === "whiteout") { whiteouts++; if (at("passes", slot, true) === "snow") eased++; } }
  assert.ok(whiteouts > 0 && eased === whiteouts, "every whiteout becomes snow when eased");
  sandbox.__now += 6 * DAY;
  const now = call("weather_now", A, { world_id: W, region: "passes" });
  assert.notStrictEqual(now.type, "whiteout");
});

console.log(`world weather: ${passed} tests passed`);
