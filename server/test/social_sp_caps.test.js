// SP-005: single-player reward caps. A daily XP cap and a weekly coin cap for bot/offline modes (Case Files, the
// first-night ledger), enforced on the server, tunable in remote config, visible to the player; multiplayer unaffected.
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
nk.notificationSend = () => {};
const DAY = 24 * 60 * 60 * 1000;
const solveCaseFile = (uid) => {
  const r = call("case_file_start", uid, { template_id: "pier4_breakin" });
  return call("mystery_accuse", uid, { case_id: r.case_id, answer: caseOf(r.case_id).truth }).reward;
};

test("AC4: the player sees the caps, how much is used and when they reset (UTC day, Monday week)", () => {
  const r = call("reward_caps", A);
  const today = Math.floor(sandbox.__now / DAY);
  assert.deepStrictEqual(r.xp_day, { used: 0, cap: 600, resets_at: (today + 1) * DAY });
  assert.strictEqual(r.coins_week.cap, 300);
  assert.strictEqual(new Date(r.coins_week.resets_at).getUTCDay(), 1, "next Monday");
  assert.ok(r.coins_week.resets_at > sandbox.__now && r.coins_week.resets_at - sandbox.__now <= 7 * DAY);
});

test("AC1–AC3: the server cuts single-player XP at the daily cap and coins at the weekly cap", () => {
  setConfig({ sp_caps: { xp_day: 250, coins_week: 50 } });
  const before = { x: xp(A), c: coins(A) };
  const got = [solveCaseFile(A), solveCaseFile(A), solveCaseFile(A), solveCaseFile(A)];
  assert.deepStrictEqual(got, [{ xp: 100, coins: 20, reason: "" }, { xp: 100, coins: 20, reason: "" },
    { xp: 50, coins: 10, reason: "sp_cap" }, { xp: 0, coins: 0, reason: "sp_cap" }]);
  assert.deepStrictEqual([xp(A) - before.x, coins(A) - before.c], [250, 50]);
  const caps = call("reward_caps", A);
  assert.deepStrictEqual([caps.xp_day.used, caps.xp_day.cap, caps.coins_week.used, caps.coins_week.cap], [250, 250, 50, 50]);
  assert.ok(logs.some((l) => l === "sp cap hit mode=case_file"), "telemetry: cap hits");
});

test("the XP cap resets the next day; the coin cap only on Monday", () => {
  later(DAY);
  const r = solveCaseFile(A);
  assert.deepStrictEqual(r, { xp: 100, coins: 0, reason: "sp_cap" });
  const day = Math.floor(sandbox.__now / DAY);
  const toMonday = ((8 - ((day + 4) % 7)) % 7 || 7) * DAY;     // day 0 was a Thursday
  later(toMonday);
  assert.strictEqual(new Date(sandbox.__now).getUTCDay(), 1);
  assert.deepStrictEqual(solveCaseFile(A), { xp: 100, coins: 20, reason: "" });
});

test("multiplayer rewards (Clue Hunt) never count against the single-player caps", () => {
  setConfig({ sp_caps: { xp_day: 0, coins_week: 0 } });
  const id = sandbox.mysCaseForMatch(nk, "sp-hunt-1", "mehra_ledger");
  const c = caseOf(id);
  sandbox.mysGroupJoin(nk, c, "solo_hunt", [B], "", sandbox.__now);
  // Secure three clues for B's group directly, as a match report would.
  nk.storageWrite([{ ...nk.storageRead([{ collection: "mystery_attempts", key: id + "_solo_hunt", userId: SYS }])[0],
    value: { ...nk.storageRead([{ collection: "mystery_attempts", key: id + "_solo_hunt", userId: SYS }])[0].value, secured: c.clues.slice(0, 3).map((x) => x.clueId) } }]);
  later(10000);
  assert.deepStrictEqual(call("mystery_accuse", B, { case_id: id, answer: c.truth }).reward, { xp: 200, coins: 40, reason: "" });
  assert.deepStrictEqual(solveCaseFile(B), { xp: 0, coins: 0, reason: "sp_cap" }, "a cap of 0 stops single-player rewards");
});

test("caps come from remote config, clamped", () => {
  setConfig({ sp_caps: { xp_day: 999999, coins_week: -5 } });
  const r = call("reward_caps", C);
  assert.deepStrictEqual([r.xp_day.cap, r.coins_week.cap], [5000, 0]);
  setConfig({});
  assert.deepStrictEqual([call("reward_caps", C).xp_day.cap, call("reward_caps", C).coins_week.cap], [600, 300]);
});

console.log(`single-player caps: ${passed} tests passed`);
