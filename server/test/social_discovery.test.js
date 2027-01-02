// B-20: discovery modes (Just Play / Friends / Dating) and private, two-way dating preferences.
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
const nk = {
  accountGetId: () => ({ wallet: {} }),      // the export lists the purse too (LB-8)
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
};
const logs = [];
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
const logger = { info: (...a) => logs.push(a), warn: (...a) => logs.push(a), error: (...a) => logs.push(a) };
const u = (i) => "abababab-7777-7777-7777-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const report = (body) => JSON.parse(rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify(body)));
const later = (ms) => { sandbox.__now += ms; };
const progress = (uid) => call("progress_get", uid);
const mmr = (uid) => sandbox.socMmrOf(nk, uid).mmr;
const P = (id, team, placement, extra) => Object.assign({ user_id: id, team, placement }, extra || {});
let mid = 0;
const lc = (players, extra) => report(Object.assign({ match_id: "m" + (++mid), mode: "last_call", teams: 6, duration_s: 960, players }, extra || {}));

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const SYS = "00000000-0000-0000-0000-000000000000";
const [F, G, H] = [6, 7, 8].map(u);
const everyone = [A, B, C, D, E, F, G, H];
everyone.forEach((id, i) => call("username_set", id, { name: "disc" + i }));
// Beta-friendly Trust numbers so test players reach Level 2 at once (D-127).
nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {},
  values: { trust_levels: { 1: { days: 0, matches: 0, vouchers: 0 }, 2: { days: 0, matches: 0, vouchers: 0 } } } } }]);
const set = (uid, mode, prefs) => call("discovery_set", uid, { mode, prefs });
const browse = (uid, mode, cursor) => call("discovery_browse", uid, { mode, cursor });
const seen = (uid, mode) => browse(uid, mode).people.map((p) => p.username).sort();
const adult = (uid, dob) => {
  const versions = vm.runInContext("CONSENT_VERSIONS", sandbox);
  const consent = {};
  for (const d in versions) consent[d] = { version: versions[d], at: 1 };
  nk.storageWrite([{ collection: "account", key: "gate", userId: uid, value: { adult: true, dob, consent } }]);
};
const selfie = (uid) => nk.storageWrite([{ collection: "social", key: "verification", userId: uid, value: { selfie: true } }]);

test("Just Play is the default and is never listed", () => {
  assert.deepStrictEqual(call("discovery_get", A), { mode: "just_play", prefs: {} });
  assert.throws(() => browse(A, "friends"), /Turn on Open to meet/);
  assert.throws(() => set(A, "party"), /Pick Just Play/);
});

test("Friends: only people who are open to meet see each other; blocks hide both ways", () => {
  [A, B, C].forEach((id) => set(id, "friends"));
  assert.deepStrictEqual(seen(A, "friends"), ["disc1", "disc2"]);
  call("block_player", B, { target: C });
  assert.deepStrictEqual(seen(B, "friends"), ["disc0"]);
  assert.deepStrictEqual(seen(C, "friends"), ["disc0"]);
  const p = browse(A, "friends").people[0];
  assert.deepStrictEqual(Object.keys(p).sort(), ["avatar_id", "badges", "bio", "favorite_mode", "frame", "level", "rank", "rank_points", "rank_tier", "user_id", "username", "vibe"],
    "no photos, real names, ages, regions or genders");
  set(C, "just_play");
  assert.deepStrictEqual(seen(A, "friends"), ["disc1"], "back to Just Play: gone at once");
});

test("someone found in Friends can get a connection request even with 'people I played with'", () => {
  assert.strictEqual(call("privacy_get", B).connection_requests, "played_with");
  assert.strictEqual(call("connection_request", A, { target: B }).ok, true);
  assert.throws(() => call("connection_request", D, { target: B }), /can't send/i, "D isn't in Friends");
  set(D, "friends");
  call("privacy_set", B, { connection_requests: "nobody" });
  assert.throws(() => call("connection_request", D, { target: B }), /can't send/i, "'nobody' still means nobody");
  assert.ok(seen(D, "friends").indexOf("disc1") < 0, "and they're not listed");
  call("privacy_set", B, { connection_requests: "played_with" });
});

test("Trust Level, bans and the account gate filter Friends", () => {
  nk.storageWrite([{ collection: "social", key: "bans", userId: D, value: { items: [{ id: "b", feature: "connections", until: 0 }] } }]);
  assert.ok(seen(A, "friends").indexOf("disc3") < 0, "banned players aren't listed");
  assert.throws(() => browse(D, "friends"), /isn't available/);
  nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 2, flags: {}, values: {} } }]);
  assert.throws(() => set(E, "friends"), /Trust Level 2/, "default numbers: a new player must play first");
  nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 3, flags: {},
    values: { trust_levels: { 1: { days: 0, matches: 0, vouchers: 0 }, 2: { days: 0, matches: 0, vouchers: 0 } } } } }]);
});

test("Dating needs selfie verification (Stage 3), so nobody can turn it on yet", () => {
  assert.throws(() => set(E, "dating", { gender: "woman", interested_in: ["men"] }), /selfie verification/);
});

test("dating preferences are checked and private", () => {
  [E, F, G, H].forEach(selfie);
  adult(E, "1998-05-01"); adult(F, "1995-02-01"); adult(G, "2004-01-01"); adult(H, "1990-01-01");
  assert.throws(() => set(E, "dating", { gender: "woman", interested_in: [] }), /interested/);
  assert.throws(() => set(E, "dating", { gender: "robot", interested_in: ["men"] }), /gender/);
  assert.throws(() => set(E, "dating", { gender: "woman", interested_in: ["men"], age_min: 40, age_max: 30 }), /age range/);
  assert.throws(() => set(E, "dating", { gender: "self_describe", gender_text: "", interested_in: ["men"] }), /Describe/);
  const r = set(E, "dating", { gender: "woman", interested_in: ["men"], age_min: 12, age_max: 35, region: "west" });
  assert.strictEqual(r.prefs.age_min, 18, "adults only");
  assert.deepStrictEqual(call("discovery_get", E).prefs.region, "west");
});

test("dating matches both ways: gender, age range, region", () => {
  set(F, "dating", { gender: "man", interested_in: ["women"], age_min: 25, age_max: 40, region: "any" });
  set(G, "dating", { gender: "man", interested_in: ["women"], region: "west" });           // 22: inside E's 18–35
  set(H, "dating", { gender: "man", interested_in: ["men"], region: "west" });             // not interested in women
  // E is 28: F wants 25–40 ✓, G (22) is in E's 18–35 ✓, H wants men ✗.
  assert.deepStrictEqual(seen(E, "dating"), ["disc5", "disc6"]);
  assert.deepStrictEqual(seen(F, "dating"), ["disc4"]);
  assert.deepStrictEqual(seen(H, "dating"), [], "two-way: nobody fits");
  set(F, "dating", { gender: "man", interested_in: ["women"], age_min: 30, age_max: 40, region: "any" });
  assert.deepStrictEqual(seen(E, "dating"), ["disc6"], "E (28) is outside F's new range");
  set(G, "dating", { gender: "man", interested_in: ["women"], region: "south" });
  assert.deepStrictEqual(seen(E, "dating"), [], "regions differ and neither chose 'any'");
  assert.throws(() => browse(E, "friends"), /Turn on Open to meet/, "the friends list is for people in Friends");
});

test("pages of 10, a stable order, and a rate limit on browsing", () => {
  const many = Array.from({ length: 25 }, (_, i) => u(200 + i));
  many.forEach((id, i) => { call("username_set", id, { name: "many" + i }); set(id, "friends"); });
  const p1 = browse(many[0], "friends");
  assert.strictEqual(p1.people.length, 10);
  const p2 = browse(many[0], "friends", p1.cursor);
  const p3 = browse(many[0], "friends", p2.cursor);
  const all = p1.people.concat(p2.people, p3.people).map((p) => p.username);
  assert.strictEqual(new Set(all).size, all.length, "no repeats");
  assert.ok(all.length >= 25 && p3.cursor === null);
  for (let i = 0; i < 17; i++) browse(many[0], "friends");
  assert.throws(() => browse(many[0], "friends"), /Take a break/);
});

test("discovery is in your data export; deleting the account leaves every list", () => {
  assert.strictEqual(call("account_export", E).discovery.mode, "dating");
  sandbox.socDeleteSocialData(nk, A);
  const ids = clone(store["discovery/" + SYS + "/friends"].value.ids);
  assert.ok(ids.indexOf(A) < 0);
});

console.log("SOCIAL DISCOVERY TESTS done (" + passed + ")");
