// DR-036: mentorship. Eligibility now and later (AC1); matching never pairs blocked players, report history or the same
// phone (AC2); end / block / report in one call (AC3); rewards from mentee milestones only, capped, no alts (AC4);
// the contact shield always on between mentor and mentee (AC5); max mentees (AC6); women-only mentors.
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
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  return { objects: all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"), version: store[x].version, value: clone(store[x].value) })),
    cursor: from + limit < all.length ? String(from + limit) : "" };
};
const devices = {};
const _getId = nk.accountGetId;
nk.accountGetId = (id) => ({ ..._getId(id), user: { id }, devices: (devices[id] || []).map((d) => ({ id: d })) });
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const DAY = 24 * 60 * 60 * 1000;
const [M1, M2, M3, M4] = [u(21), u(22), u(23), u(24)];   // mentors
const [N1, N2, N3, N4, N5] = [u(31), u(32), u(33), u(34), u(35)];   // newcomers
[M1, M2, M3, M4, N1, N2, N3, N4, N5].forEach((id, i) => call("username_set", id, { name: "guide" + i }));
const put = (id, key, value) => nk.storageWrite([{ collection: "social", key, userId: id, value }]);
// Trust Level 3: 30+ days, 30+ matches, 10 different vouchers; 60 matches for the 50-match mentor rule.
const veteran = (id) => {
  const p = plain(nk.storageRead([{ collection: "social", key: "profile", userId: id }])[0].value);
  put(id, "profile", { ...p, joinedAt: sandbox.__now - 60 * DAY });
  put(id, "progress", { matches: 60 });
  put(id, "vouches", { by: { fun: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map((i) => u(800 + i)) } });
};
[M1, M2, M4].forEach(veteran);
put(M2, "discovery", { mode: "friends", prefs: { gender: "woman" } });
put(N1, "discovery", { mode: "friends", prefs: { gender: "woman" } });
const optin = (id, extra) => call("mentor_optin", id, Object.assign({ on: true, languages: ["hi", "en"], play_times: ["night"], lives: ["medic"] }, extra || {}));
const want = (id, extra) => call("mentee_optin", id, Object.assign({ on: true, languages: ["hi"], play_times: ["night"], lives: ["medic"] }, extra || {}));
const names = (id) => call("mentor_matches", id, {}).mentors.map((m) => m.username);

test("AC1: only Trust Level 3+, clean, experienced players can mentor; checked again later", () => {
  fails("mentor_optin", M3, { on: true }, /Trust Level 3/);
  optin(M1); optin(M2); optin(M4);
  [N1, N2, N3, N4, N5].forEach((id) => want(id));
  assert.deepStrictEqual(names(N3).sort(), ["guide0", "guide1", "guide3"]);
  // M4 gets an upheld report: no longer eligible, so no longer matched.
  put(M4, "trust_marks", { items: [{ at: sandbox.__now }] });
  assert.deepStrictEqual(names(N3).sort(), ["guide0", "guide1"]);
});

test("AC2: never a blocked pair, a pair with report history, or the same phone; women-only for women who chose it", () => {
  call("block_player", N2, { target: M2 });
  assert.deepStrictEqual(names(N2), ["guide0"]);
  call("report_player", N4, { target: M1, category: "harassment" });
  assert.deepStrictEqual(names(N4), ["guide1"], "report history either way");
  devices[M1] = ["p1"]; devices[N5] = ["p1"];
  assert.deepStrictEqual(names(N5), ["guide1"], "the same phone: an alt");
  want(N1, { women_only: true });
  assert.deepStrictEqual(names(N1), ["guide1"]);
  fails("mentee_optin", N3, { on: true, women_only: true }, /Bad request/, "the filter exists only for players who set it privately");
  const out = JSON.stringify(call("mentor_matches", N1, {}));
  assert.ok(!out.includes("woman") && !out.includes("gender"), "gender is never shown");
});

test("AC6 / AC3: request → accept (max 3 mentees); either side ends it any time and the mentor connection goes", () => {
  fails("mentor_request", N2, { mentor: M2 }, /isn't available/, "blocked");
  call("mentor_request", N3, { mentor: M1 });
  call("mentor_accept", M1, { mentee: N3 });
  assert.strictEqual(sandbox.socAreConnected(nk, M1, N3), true, "they can chat and party (with all safety rules)");
  fails("mentor_request", N3, { mentor: M2 }, /already have a mentor/);
  call("mentor_request", N2, { mentor: M1 }); call("mentor_accept", M1, { mentee: N2 });
  want(u(36)); call("username_set", u(36), { name: "guide9" });
  call("mentor_request", u(36), { mentor: M1 }); call("mentor_accept", M1, { mentee: u(36) });
  want(u(37)); call("username_set", u(37), { name: "guide10" });
  call("mentor_request", u(37), { mentor: M1 });
  fails("mentor_accept", M1, { mentee: u(37) }, /as many mentees/);
  call("mentorship_end", N2, { with: M1 });
  assert.strictEqual(sandbox.socAreConnected(nk, M1, N2), false);
  assert.deepStrictEqual(call("mentor_status", M1, {}).mentees.sort(), ["guide6", "guide9"]);
});

test("AC4: mentor rewards only from mentees' milestones, capped, never from an alt", () => {
  put(N3, "progress", { matches: 26 });                // 10 and 25 since the start (0)
  const r = call("mentor_status", M1, {}).rewards;
  assert.deepStrictEqual(r.points, 20);
  assert.strictEqual(call("mentor_status", M1, {}).rewards.points, 20, "each milestone once");
  // An alt on the same phone as the mentor earns nothing.
  devices[u(36)] = ["p1"];
  put(u(36), "progress", { matches: 60 });
  assert.strictEqual(call("mentor_status", M1, {}).rewards.points, 20);
  put(N3, "progress", { matches: 50 });
  assert.deepStrictEqual(call("mentor_status", M1, {}).rewards, { points: 30, titles: ["Guide"] });
  assert.ok(!Object.keys(rpc).some((k) => /mentor_(reward|claim|pay)/.test(k)), "no reward for time spent or any claim");
});

test("AC3: the mentee's one-tap report ends it, files a report, can block, and pauses the mentor", () => {
  call("mentor_request", N1, { mentor: M2 }); call("mentor_accept", M2, { mentee: N1 });
  const r = call("mentorship_report", N1, { block: true, note: "kept asking for my number" });
  assert.ok(r.report_id);
  assert.strictEqual(sandbox.isBlocked(nk, N1, M2), true);
  assert.strictEqual(call("mentor_status", N1, {}).mentor, "");
  assert.ok(Object.values(store).some((o) => o.value && o.value.source === "mentorship" && o.value.target === M2));
  want(N4);
  assert.ok(!names(N4).includes("guide1"), "paused until moderators decide");
  call("mentor_review", ADMIN, { mentor: M2, remove: false });
  assert.ok(names(N4).includes("guide1"));
  call("mentor_review", ADMIN, { mentor: M2, remove: true });
  assert.ok(!names(N4).includes("guide1"));
});

test("AC5: the contact shield stays on between mentor and mentee whatever their Trust Levels", () => {
  vm.runInContext("socNumbersShared = function () { return true; }; socTrustLevel = function () { return 5; };", sandbox);
  assert.strictEqual(sandbox.socContactsAllowed(nk, M1, N2), true, "not a mentor pair any more: the normal rule");
  assert.strictEqual(sandbox.socContactsAllowed(nk, M1, N3), false, "mentor and mentee: never");
});

console.log(`social mentors: ${passed} tests passed`);
