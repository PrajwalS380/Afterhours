// B-1: profiles, usernames, privacy and online status, against an in-memory fake of Nakama.
// The fake supports conditional writes (version "*" = only if new; a version string = only if unchanged),
// like real Nakama storage, and a clock the test controls.
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sandbox = { __now: Date.UTC(2026, 11, 1, 10, 0, 0) };
vm.createContext(sandbox);
vm.runInContext("Date.now = function () { return __now; };", sandbox);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sandbox);
const rpc = {};
const hooks = {};
sandbox.InitModule({ env: {}, node: "t" }, { info() {}, warn() {}, error() {} }, {}, {
  registerRpc: (id, fn) => { rpc[id] = fn; },
  registerBeforeAuthenticateDevice: () => {},
  registerBeforeUpdateAccount: (fn) => { hooks.updateAccount = fn; }, registerBeforeDeleteAccount: () => {}, registerBeforeWriteStorageObjects: () => {}, registerBeforeDeleteStorageObjects: () => {}, registerBeforeAddFriends: () => {}, registerBeforeCreateGroup: () => {}, registerBeforeJoinGroup: () => {}, registerBeforeAddGroupUsers: () => {}, registerRtBefore: () => {}, registerBeforeAuthenticateGoogle: () => {},
});

// Like Nakama: a stored value reaches JavaScript as a wrapped Go object. Reading a field gives a copy and
// assigning one stores a copy, so editing a nested array in place (`v.items.push(x)`) is silently lost.
const clone = (x) => (x === undefined ? x : JSON.parse(JSON.stringify(x)));
const goValue = (stored) => new Proxy(clone(stored), {
  get: (t, key) => (typeof key === "string" && t[key] !== null && typeof t[key] === "object" ? clone(t[key]) : t[key]),
  set: (t, key, v) => { t[key] = clone(v); return true; },
});
const store = {};
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const accountNames = {};
const nk = {
  storageRead: (keys) => keys.filter((x) => store[k(x)]).map((x) => ({
    collection: x.collection, key: x.key, userId: x.userId, version: store[k(x)].version,
    value: goValue(store[k(x)].value),
  })),
  storageWrite: (objs) => {
    for (const o of objs) {   // check every version first, like one database transaction
      const cur = store[k(o)];
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => { store[k(o)] = { ...JSON.parse(JSON.stringify(o)), version: "v" + (++ver) }; });
  },
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: (id, username) => { accountNames[id] = username; },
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
const A = "11111111-1111-1111-1111-111111111111";
const B = "22222222-2222-2222-2222-222222222222";
const C = "33333333-3333-3333-3333-333333333333";
const D = "44444444-4444-4444-4444-444444444444";
const DAY = 24 * 60 * 60 * 1000;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

// ---------------------------------------------------------------- usernames

test("every social RPC needs sign-in", () => {
  for (const name of ["username_check", "username_set", "profile_get", "profile_update", "privacy_get", "privacy_set", "presence_update"]) {
    assert.throws(() => rpc[name]({ env: {}, node: "t" }, logger, nk, "{}"), /Sign in/, name);
  }
});

test("username rules: length and characters", () => {
  const bad = { ab: "length", abcdefghijklmnopq: "length", "ravi kumar": "characters", "ravi-k": "characters",
    "_ravi": "characters", "ravi.": "characters", "ra..vi": "characters", "12345": "characters", "rávi": "characters" };
  for (const name in bad) {
    const r = call("username_check", A, { name });
    assert.strictEqual(r.available, false, name);
    assert.strictEqual(r.reason, bad[name], name);
    assert.ok(r.message.length > 0);
  }
  for (const name of ["Ravi", "night_owl.99", "abc", "a1b2c3d4e5f6g7h8", "9lives"]) {
    assert.strictEqual(call("username_check", A, { name }).available, true, name);
  }
});

test("usernames with bad words, contact details or staff names are refused", () => {
  const refused = ["fuck_off", "xXfuckXx", "chutiya99", "f.u.c.k", "sh1t_head", "send_nudes", "s1ut",
    "a9876543210", "x98765.43210", "call9876543210", "admin", "Admin_Raj", "afterhours_hq", "the_moderator",
    "support.team", "bot", "you", "official_ravi"];
  for (const name of refused) {
    const r = call("username_check", A, { name });
    assert.strictEqual(r.available, false, name);
    assert.strictEqual(r.reason, "not_allowed", name);
  }
  // The message never says which word was the problem.
  assert.ok(!/fuck/i.test(call("username_check", A, { name: "fuck_off" }).message));
});

test("ordinary names that contain short bad words inside are fine", () => {
  for (const name of ["grape_juice", "scrape", "Dickens", "hello", "Pune_Raider", "assassin"]) {
    assert.strictEqual(call("username_check", A, { name }).available, true, name);
  }
});

test("username_set claims a unique name, case-insensitively", () => {
  const r = call("username_set", A, { name: "NightOwl" });
  assert.strictEqual(r.ok, true);
  assert.strictEqual(r.username, "NightOwl");
  assert.strictEqual(r.next_change_at, undefined, "the first pick doesn't count as a change");
  assert.strictEqual(accountNames[A], "NightOwl", "Nakama's own username kept in sync");
  assert.deepStrictEqual(call("username_check", B, { name: "nightowl" }), { available: false, reason: "taken", message: "Someone already has that name." });
  assert.throws(() => call("username_set", B, { name: "NIGHTOWL" }), /already has that name/);
  assert.strictEqual(call("username_check", A, { name: "nightowl" }).available, true, "your own name is available to you");
  assert.throws(() => call("username_set", B, { name: "bad_fuck" }), /isn't allowed/);
});

test("two players racing for the same name: only one gets it", () => {
  // Both read "free"; the conditional write lets only the first one through.
  const realRead = nk.storageRead;
  nk.storageRead = (keys) => keys[0].collection === "usernames" ? [] : realRead(keys);
  call("username_set", C, { name: "Racer" });
  assert.throws(() => call("username_set", D, { name: "racer" }), /already has that name/);
  nk.storageRead = realRead;
  assert.strictEqual(call("profile_get", D).has_username, false);
});

test("changing case only is free; one free change, then one per 30 days", () => {
  assert.strictEqual(call("username_set", A, { name: "nightowl" }).ok, true);
  assert.strictEqual(call("profile_get", A).next_name_change_at, undefined, "case change didn't count");
  const r = call("username_set", A, { name: "Owl_Two" });
  assert.strictEqual(r.next_change_at, sandbox.__now + 30 * DAY);
  assert.throws(() => call("username_set", A, { name: "Owl_Three" }), /again on 2026-12-31/);
  later(30 * DAY);
  assert.strictEqual(call("username_set", A, { name: "Owl_Three" }).ok, true);
});

test("an old name stays reserved for its owner for 30 days, then anyone may take it", () => {
  // A had "nightowl" (released when A changed to Owl_Two, 30 days ago) and "Owl_Two" (released just now).
  assert.strictEqual(call("username_check", B, { name: "owl_two" }).reason, "taken");
  later(29 * DAY);
  assert.strictEqual(call("username_check", B, { name: "owl_two" }).reason, "taken");
  later(1 * DAY);
  assert.strictEqual(call("username_set", B, { name: "Owl_Two" }).ok, true);
  assert.strictEqual(call("username_check", A, { name: "owl_two" }).reason, "taken");
});

test("username checks and tries are rate-limited", () => {
  for (let i = 0; i < 120; i++) call("username_check", D, { name: "probe" + i });
  assert.throws(() => call("username_check", D, { name: "probe" }), /Too many checks/);
  later(61 * 60 * 1000);
  assert.strictEqual(call("username_check", D, { name: "probe" }).available, true);
});

test("Nakama's own account API can't change username, display name, avatar URL or location", () => {
  const ctx = as(A);
  for (const field of ["username", "displayName", "avatarUrl", "location"]) {
    assert.throws(() => hooks.updateAccount(ctx, logger, nk, { [field]: "Real Name" }), /in the game/, field);
  }
  const ok = { langTag: "hi", timezone: "Asia/Kolkata" };
  assert.deepStrictEqual(hooks.updateAccount(ctx, logger, nk, ok), ok);
});

// ---------------------------------------------------------------- profiles

test("profile_update needs a username and only takes Stage 2-safe fields", () => {
  assert.throws(() => call("profile_update", D, { avatar_id: "mask_01" }), /username first/);
  for (const field of ["real_name", "photo", "age", "city", "phone", "level"]) {
    assert.throws(() => call("profile_update", A, { [field]: "x" }), /Unknown profile field/, field);
  }
  assert.throws(() => call("profile_update", A, { avatar_id: "https://x.com/me.jpg" }), /Unknown avatar/);
  assert.throws(() => call("profile_update", A, { vibe: ["chill", "tryhard", "talker", "night owl", "quiet", "medic"] }), /up to 5/);
  assert.throws(() => call("profile_update", A, { vibe: ["my insta is x"] }), /Unknown vibe/);
  assert.throws(() => call("profile_update", A, { favorite_mode: "dating" }), /Unknown mode/);
  const r = call("profile_update", A, { avatar_id: "mask_01", vibe: ["chill", "chill", "night owl"], favorite_mode: "last_call" });
  assert.deepStrictEqual(r.profile.vibe, ["chill", "night owl"]);
  assert.strictEqual(r.profile.avatar_id, "mask_01");
});

test("profile_get shows another player's public profile, never private data", () => {
  const p = call("profile_get", B, { user_id: A });
  assert.strictEqual(p.found, true);
  assert.strictEqual(p.username, "Owl_Three");
  assert.strictEqual(p.level, 1);
  assert.strictEqual(p.joined, "2026-12-01");
  assert.strictEqual(p.privacy, undefined, "someone else's privacy settings are private");
  for (const key of ["nameChanges", "lastNameChangeAt", "real_name", "photo", "age", "city"]) {
    assert.strictEqual(p[key], undefined, key);
  }
  assert.throws(() => call("profile_get", B, { user_id: "bob" }), /Unknown player/);
});

test("profile_get on yourself includes your privacy settings", () => {
  const me = call("profile_get", A);
  assert.strictEqual(me.found, true);
  assert.strictEqual(me.has_username, true);
  assert.deepStrictEqual(me.privacy, { online_status: "connections", crew: "everyone", match_history: "connections", connection_requests: "played_with", chat_filter: "standard", leaderboard: "show", show_world: "nobody", public_figure: "auto", stranger_limits: "auto" });
});

test("a player without a username, or who doesn't exist, isn't found", () => {
  assert.deepStrictEqual(call("profile_get", A, { user_id: D }), { found: false });
  assert.deepStrictEqual(call("profile_get", A, { user_id: "99999999-9999-9999-9999-999999999999" }), { found: false });
});

test("blocking either way makes the profile look exactly like a missing player", () => {
  call("block_player", A, { target: B });
  assert.deepStrictEqual(call("profile_get", B, { user_id: A }), { found: false });
  assert.deepStrictEqual(call("profile_get", A, { user_id: B }), { found: false });
  call("unblock_player", A, { target: B });
  assert.strictEqual(call("profile_get", B, { user_id: A }).found, true);
});

// ---------------------------------------------------------------- privacy

test("privacy_set validates and saves only known choices", () => {
  assert.throws(() => call("privacy_set", A, { show_phone: "everyone" }), /Unknown privacy setting/);
  assert.throws(() => call("privacy_set", A, { online_status: "friends" }), /Unknown choice/);
  assert.throws(() => call("privacy_set", A, { connection_requests: "connections" }), /Unknown choice/);
  const r = call("privacy_set", A, { online_status: "everyone" });
  assert.strictEqual(r.privacy.online_status, "everyone");
  assert.strictEqual(r.privacy.match_history, "connections", "other settings unchanged");
  assert.deepStrictEqual(call("privacy_get", A), r.privacy);
});

// ---------------------------------------------------------------- online status

test("online status: shown only as the owner's privacy allows", () => {
  call("presence_update", A, { status: "in_match" });
  assert.strictEqual(call("profile_get", B, { user_id: A }).status, "in_match", "A shows status to everyone");
  call("privacy_set", A, { online_status: "connections" });
  assert.strictEqual(call("profile_get", B, { user_id: A }).status, undefined, "B isn't a connection");
  // Connections come with B-2; this is the storage format it will write.
  nk.storageWrite([{ collection: "social", key: "connections", userId: A, value: { ids: [B] }, permissionRead: 0, permissionWrite: 0 },
    { collection: "social", key: "connections", userId: B, value: { ids: [A] }, permissionRead: 0, permissionWrite: 0 }]);   // always mutual
  assert.strictEqual(call("profile_get", B, { user_id: A }).status, "in_match");
  call("privacy_set", A, { online_status: "nobody" });
  const p = call("profile_get", B, { user_id: A });
  assert.strictEqual(p.status, undefined);
  assert.strictEqual(p.last_seen, undefined);
  assert.throws(() => call("presence_update", A, { status: "busy" }), /Unknown status/);
});

test("invisible looks like offline; offline after 3 quiet minutes; last seen rounded to the hour", () => {
  call("privacy_set", A, { online_status: "everyone" });
  call("presence_update", A, { status: "online" });
  const seenAt = sandbox.__now;
  later(20 * 60 * 1000);
  call("presence_update", A, { status: "invisible" });
  let p = call("profile_get", B, { user_id: A });
  assert.strictEqual(p.status, "offline");
  assert.strictEqual(p.last_seen, seenAt - (seenAt % (60 * 60 * 1000)), "last seen = before going invisible, rounded");
  call("presence_update", A, { status: "away" });
  assert.strictEqual(call("profile_get", B, { user_id: A }).status, "away");
  later(4 * 60 * 1000);
  assert.strictEqual(call("profile_get", B, { user_id: A }).status, "offline");
});

// ---------------------------------------------------------------- who can send connection requests

test("can_request follows the 'who can send me requests' setting and blocks", () => {
  assert.strictEqual(call("profile_get", C, { user_id: A }).can_request, false, "default: only people A played with");
  // Recently played comes with B-3; this is the storage format it will write.
  nk.storageWrite([{ collection: "social", key: "recent", userId: A, value: { items: [{ user: C, match: "m1", at: sandbox.__now }] }, permissionRead: 0, permissionWrite: 0 }]);
  assert.strictEqual(call("profile_get", C, { user_id: A }).can_request, true);
  call("privacy_set", A, { connection_requests: "nobody" });
  assert.strictEqual(call("profile_get", C, { user_id: A }).can_request, false);
  call("privacy_set", A, { connection_requests: "everyone" });
  assert.strictEqual(call("profile_get", D, { user_id: A }).can_request, true, "a stranger may ask");
  call("block_player", B, { target: A });
  assert.strictEqual(sandbox.socCanSendRequest(nk, B, A), false, "blocked either way");
  call("unblock_player", B, { target: A });
});

test("storage is server-only and nothing personal is logged", () => {
  for (const key in store) {
    if (key.indexOf("social/") === 0 || key.indexOf("usernames/") === 0) {
      assert.strictEqual(store[key].permissionRead, 0, key);
      assert.strictEqual(store[key].permissionWrite, 0, key);
    }
  }
  const text = JSON.stringify(logs);
  for (const name of ["NightOwl", "Owl_Two", "Owl_Three", "Racer"]) {
    assert.ok(text.indexOf(name) < 0, "name in logs: " + name);
  }
});

console.log(`SOCIAL PROFILE TESTS done (${passed})`);
