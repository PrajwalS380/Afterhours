// DR-005: identity records. consent_status (only changed papers), name_check / name_set (available, taken + 3
// suggestions, blocked, real-full-name warning), look-alike normalisation, atomic claims, D-100 limits, device locks.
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
const DAY = 24 * 60 * 60 * 1000;
call("username_set", A, { name: "mohit" });
call("username_set", B, { name: "nightowl" });

test("AC4: consent_status lists only the papers whose version changed; optional ticks default to false", () => {
  const now = call("consent_status", C);
  assert.deepStrictEqual([now.ready, now.need], [true, []]);
  const versions = plain(vm.runInContext("CONSENT_VERSIONS", sandbox));
  nk.storageWrite([{ collection: "account", key: "gate", userId: D, value: { adult: true, consent: {
    terms: { version: versions.terms, at: 5 }, privacy: { version: "2025-01-01", at: 4 }, guidelines: { version: versions.guidelines, at: 5 } } } }]);
  const r = call("consent_status", D);
  assert.deepStrictEqual([r.ready, r.need, r.accepted.privacy, r.optional], [false, ["privacy"], { version: "2025-01-01", at: 4 },
    { analytics: false, marketing: false }]);
  nk.storageWrite([{ collection: "account", key: "gate", userId: D, value: {} }]);
  assert.deepStrictEqual(call("consent_status", D).need, ["terms", "privacy", "guidelines"]);
});

test("AC5: a taken name gets 3 free, valid suggestions; checks are fast", () => {
  const t0 = Date.now();
  const r = call("name_check", C, { name: "mohit" });
  assert.ok(Date.now() - t0 < 300);
  assert.strictEqual(r.status, "taken");
  assert.strictEqual(r.suggestions.length, 3);
  r.suggestions.forEach((s) => assert.strictEqual(call("name_check", C, { name: s }).status, "available", s));
  assert.deepStrictEqual(call("name_check", C, { name: "mohit" }).suggestions, r.suggestions, "the same suggestions on a retry");
  assert.deepStrictEqual(call("name_check", A, { name: "mohit" }), { status: "available" }, "your own name");
  assert.deepStrictEqual(call("name_check", C, { name: "docklight" }), { status: "available" });
});

test("AC6: slurs, staff, brand-like and famous names are blocked (look-alikes too)", () => {
  for (const n of ["chutiya99", "b1tch", "admin_raj", "moderator", "GoogleKing", "pubg_pro", "fr33fire", "ViratKohli", "srk", "M0di", "elon.musk"]) {
    const r = call("name_check", C, { name: n });
    assert.strictEqual(r.status, "blocked", n + " → " + JSON.stringify(r));
  }
  assert.strictEqual(call("name_check", C, { name: "x" }).status, "blocked", "too short");
  fails("name_set", C, { name: "ViratKohli" }, /isn't allowed/);
  fails("username_set", C, { name: "netflix_n" }, /isn't allowed/, "the old RPC uses the same rules");
  assert.ok(logs.some((l) => l === "name_check blocked"), "telemetry without the name");
});

test("AC7: a name that looks like a real first + last name gets a warning, never a block", () => {
  for (const n of ["Rahul.Sharma", "rahul_sharma", "RahulSharma", "priyaverma", "Asha_Iyer", "Kabir.Malhotra"]) {
    assert.strictEqual(call("name_check", C, { name: n }).status, "warning", n);
  }
  for (const n of ["sharma", "nightrider", "dock_owl", "rao"]) {
    assert.notStrictEqual(call("name_check", C, { name: n }).status, "warning", n);
  }
  const set = call("name_set", C, { name: "Rahul.Sharma" });
  assert.deepStrictEqual([set.ok, set.username, typeof set.warning], [true, "Rahul.Sharma", "string"]);
});

test("look-alikes: m0hit can't pose as mohit; names claimed before DR-005 are still protected", () => {
  assert.strictEqual(call("name_check", D, { name: "m0hit" }).status, "taken");
  assert.strictEqual(call("name_check", D, { name: "MOH1T" }).status, "taken");
  const r = call("name_set", D, { name: "m0hit" });
  assert.deepStrictEqual([r.ok, r.status, r.suggestions.length], [false, "taken", 3]);
  // An old entry under the plain lower-case key only:
  nk.storageWrite([{ collection: "usernames", key: "sh0tgun", userId: SYS, value: { userId: F } }]);
  assert.strictEqual(call("name_check", D, { name: "sh0tgun" }).status, "taken");
  // A new name with digits is held under both keys.
  call("name_set", E, { name: "r4ven" });
  assert.ok(store["usernames/" + SYS + "/r4ven"] && store["usernames/" + SYS + "/raven"]);
  assert.strictEqual(call("name_check", D, { name: "raven" }).status, "taken");
});

test("AC8: two players claiming the same name at the same moment: one wins, the other gets suggestions", () => {
  const real = nk.storageWrite;
  let raced = false;
  nk.storageWrite = (objs) => {
    if (!raced && objs.some((o) => o.collection === "usernames" && o.key === "harbourfox")) {
      raced = true;
      nk.storageWrite = real;
      call("name_set", F, { name: "harbourfox" });   // F's claim lands first
    }
    return real(objs);
  };
  const r = call("name_set", D, { name: "harbourfox" });
  nk.storageWrite = real;
  assert.deepStrictEqual([r.ok, r.status, r.suggestions.length], [false, "taken", 3]);
  assert.strictEqual(sandbox.socRead(nk, F, "profile").username, "harbourfox");
  assert.notStrictEqual(sandbox.socRead(nk, D, "profile").username, "harbourfox");
  assert.ok(logs.some((l) => l === "name_set collision"), "telemetry: collisions");
});

test("AC9: D-100 limits: one free change, then once per 30 days; the old name stays reserved for 30 days", () => {
  call("name_set", B, { name: "nightowl2" });               // the free change
  fails("name_set", B, { name: "nightowl3" }, /change your username again/);
  assert.strictEqual(call("name_check", C, { name: "nightowl" }).status, "taken", "old name held");
  later(31 * DAY);
  assert.strictEqual(call("name_check", C, { name: "nightowl" }).status, "available", "released after 30 days");
  assert.strictEqual(call("name_set", B, { name: "nightowl3" }).ok, true);
});

test("name_check is rate limited per minute", () => {
  later(61000);
  for (let i = 0; i < 30; i++) call("name_check", E, { name: "free" + i });
  fails("name_check", E, { name: "free99" }, /Too many checks/);
});

test("AC2 helpers: an under-18 device lock keeps only a keyed hash and an expiry, and survives a reinstall", () => {
  const now = sandbox.__now;
  const until = sandbox.socDeviceLockSet(nk, "android-device-123", now);
  assert.strictEqual(until, now + 30 * DAY);
  const rows = Object.keys(store).filter((x) => x.startsWith("device_locks/"));
  assert.strictEqual(rows.length, 1);
  assert.ok(!rows[0].includes("android-device-123") && !JSON.stringify(store[rows[0]]).includes("android-device-123"), "no clear device id");
  assert.deepStrictEqual(Object.keys(store[rows[0]].value), ["until"]);
  assert.strictEqual(sandbox.socDeviceLockUntil(nk, "android-device-123", now + DAY), until, "a new guest on the same phone is still locked");
  assert.strictEqual(sandbox.socDeviceLockUntil(nk, "another-phone", now), 0);
  assert.strictEqual(sandbox.socDeviceLockUntil(nk, "android-device-123", until + 1), 0, "expires");
  assert.strictEqual(sandbox.socDeviceLockSet(nk, "android-device-123", now - DAY), until, "a repeat attempt never shortens the lock");
});

console.log(`identity: ${passed} tests passed`);
