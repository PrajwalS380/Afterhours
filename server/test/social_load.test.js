// B-39: a simulated evening peak (500 players) — per-RPC time and storage operations, and objects that keep growing.
// With AH_SCALING_WRITE=1 it writes docs/team/scaling-numbers.json for the scaling report. In-memory storage: times are our own code's CPU,
// the storage-operation counts are what a real database would pay for.
// player with every other one) fails CI instead of slowing the server. The in-memory fake is faster than a real
// database, so these budgets catch algorithmic mistakes, not database speed.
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

// A plain (fast) fake: the speed of our own code is what's measured here.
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
const store = new Map();
const k = (o) => o.collection + "/" + o.userId + "/" + o.key;
let n = 0;
let ver = 0;
const nk = {
  storageRead: (keys) => keys.filter((x) => store.has(k(x))).map((x) => {
    const o = store.get(k(x));
    return { collection: x.collection, key: x.key, userId: x.userId, version: o.version, value: JSON.parse(o.json) };
  }),
  storageWrite: (objs) => {
    for (const o of objs) {
      const cur = store.get(k(o));
      if (o.version === "*" && cur) throw new Error("version check failed");
      if (o.version && o.version !== "*" && (!cur || cur.version !== o.version)) throw new Error("version check failed");
    }
    objs.forEach((o) => store.set(k(o), { json: JSON.stringify(o.value), version: "v" + (++ver), permissionRead: o.permissionRead }));
  },
  storageList: () => ({ objects: [] }),
  storageDelete: (keys) => keys.forEach((x) => store.delete(k(x))),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  walletUpdate: () => ({}),
  walletLedgerList: () => ({ items: [] }),
  accountGetId: () => ({ wallet: "{}" }),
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
const USERS = 500;
const u = (i) => "f6f6f6f6-1919-1919-1919-" + String(i).padStart(12, "0");
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const time = (fn) => { const t = process.hrtime.bigint(); fn(); return Number(process.hrtime.bigint() - t) / 1e6; };

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
nk.uuidv4 = () => require("crypto").randomUUID();
// Count storage operations per call.
let ops = { reads: 0, writes: 0, objs: 0 };
for (const fnName of ["storageRead", "storageWrite"]) {
  const real = nk[fnName];
  nk[fnName] = (arr) => { ops[fnName === "storageRead" ? "reads" : "writes"]++; ops.objs += arr.length; return real(arr); };
}
nk.accountGetId = (id) => ({ user: { id }, devices: [], wallet: "{}" });
nk.walletUpdate = () => ({});
nk.walletLedgerList = () => ({ items: [] });
const P = Array.from({ length: USERS }, (_, i) => u(i));
const stats = {};
const run = (name, fn) => {
  const before = { ...ops };
  const t = process.hrtime.bigint();
  let ok = true;
  try { fn(); } catch (e) { ok = false; }
  const ms = Number(process.hrtime.bigint() - t) / 1e6;
  const s = stats[name] || (stats[name] = { calls: 0, ms: [], reads: 0, writes: 0, objs: 0, refused: 0 });
  s.calls++; s.ms.push(ms); s.reads += ops.reads - before.reads; s.writes += ops.writes - before.writes; s.objs += ops.objs - before.objs;
  if (!ok) s.refused++;
};
const pct = (arr, p) => { const a = arr.slice().sort((x, y) => x - y); return a[Math.min(a.length - 1, Math.floor(a.length * p))]; };

test("setup: 500 players with usernames, connections in small circles", () => {
  P.forEach((id, i) => call("username_set", id, { name: "peak" + i }));
  for (let i = 0; i < USERS; i++) {
    const friends = [1, 2, 3, 4, 5].map((d) => P[(i + d) % USERS]);
    nk.storageWrite([{ collection: "social", key: "connections", userId: P[i], value: { ids: friends.concat([1, 2, 3, 4, 5].map((d) => P[(i - d + USERS) % USERS])) } }]);
  }
});

test("an evening peak: 20,000 mixed requests from 500 players", () => {
  let seed = 7;
  const rnd = (n) => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed % n; };
  for (let step = 0; step < 20000; step++) {
    const i = rnd(USERS);
    const me = P[i];
    const friend = P[(i + 1 + rnd(5)) % USERS];
    sandbox.__now += 150;                          // ~50 minutes of evening in total
    const roll = rnd(100);
    if (roll < 30) run("chat_send", () => call("chat_send", me, { to: friend, text: "hey " + rnd(1000) + " want to play?" }));
    else if (roll < 45) run("chat_history", () => call("chat_history", me, { with: friend }));
    else if (roll < 60) run("notifications_list", () => call("notifications_list", me));
    else if (roll < 72) run("profile_get (someone else)", () => call("profile_get", me, { user_id: friend }));
    else if (roll < 80) run("connection_list", () => call("connection_list", me));
    else if (roll < 86) run("chat_threads", () => call("chat_threads", me));
    else if (roll < 91) run("challenges_get", () => call("challenges_get", me));
    else if (roll < 95) run("find_match (poll)", () => call("find_match", me));
    else if (roll < 97) run("leaderboard_get", () => call("leaderboard_get", me));
    else run("progress_get", () => call("progress_get", me));
  }
});

test("a launch wave: 500 first launches in one minute (DR-002 AC3)", () => {
  for (let i = 0; i < 500; i++) {
    sandbox.__now += 120;
    run("intro_bootstrap", () => call("intro_bootstrap", u(5000 + i), { device: { gpu_tier: ["low", "mid", "high"][i % 3], ram_gb: 4, android: 12, phone_lang: "en-IN" } }));
  }
  const s = stats.intro_bootstrap;
  assert.strictEqual(s.refused, 0);
  assert.ok(pct(s.ms, 0.95) < 300, "AC3: p95 under 300 ms (in memory)");
});

test("Stage A play: Case Files started, clues secured, answers checked, achievements read", () => {
  nk.notificationSend = () => {};
  for (let i = 0; i < 200; i++) {
    const me = P[i];
    sandbox.__now += 2000;
    let caseId = "";
    run("case_file_start", () => { caseId = call("case_file_start", me, { template_id: i % 2 ? "pier4_breakin" : "stopped_clock" }).case_id; });
    if (caseId === "") continue;
    run("case_file_secure", () => call("case_file_secure", me, { case_id: caseId, clue_ids: ["c1", "c2", "c3"] }));
    run("board_get (solo)", () => call("board_get", me, { case_id: caseId }));
    run("mystery_accuse", () => call("mystery_accuse", me, { case_id: caseId, answer: JSON.parse(JSON.stringify(sandbox.mysCaseLoad(nk, caseId).truth)) }));
    run("achievements_get", () => call("achievements_get", me));
  }
  assert.strictEqual(stats.mystery_accuse.refused, 0);
});

test("report: slowest calls and storage work per call", () => {
  const rows = Object.keys(stats).map((name) => {
    const s = stats[name];
    return { rpc: name, calls: s.calls, avg_ms: +(s.ms.reduce((a, b) => a + b, 0) / s.calls).toFixed(3), p95_ms: +pct(s.ms, 0.95).toFixed(3),
      reads_per_call: +(s.reads / s.calls).toFixed(1), writes_per_call: +(s.writes / s.calls).toFixed(1), objects_per_call: +(s.objs / s.calls).toFixed(1), refused: s.refused };
  }).sort((a, b) => b.p95_ms - a.p95_ms);
  for (const r of rows) console.log("      " + JSON.stringify(r));
  // Biggest objects and shared objects everyone writes to.
  const sizes = [];
  for (const [key, v] of store.entries ? store.entries() : Object.entries(store)) sizes.push([key, JSON.stringify(v).length]);
  sizes.sort((a, b) => b[1] - a[1]);
  const shape = (key) => key.replace(/^usernames\/[^/]+\/.*/, "usernames/<name>").replace(/[0-9a-f]{8}-[0-9a-f-]{27}/g, "<user>").replace(/day_\d{4}-\d{2}-\d{2}/, "day_<date>").replace(/<user>_<user>/, "<pair>");
  const byShape = {};
  for (const [key, size] of sizes) { const s = shape(key); const b = byShape[s] || (byShape[s] = { count: 0, max_bytes: 0 }); b.count++; b.max_bytes = Math.max(b.max_bytes, size); }
  const objects = Object.keys(byShape).map((s) => ({ key: s, count: byShape[s].count, max_kb: +(byShape[s].max_bytes / 1024).toFixed(1) })).sort((a, b) => b.max_kb - a.max_kb).slice(0, 15);
  for (const o of objects) console.log("      " + JSON.stringify(o));
  // Only with AH_SCALING_WRITE=1, so a normal test run never changes files in the repo.
  if (process.env.AH_SCALING_WRITE === "1") {
    fs.writeFileSync(path.join(__dirname, "..", "..", "docs", "team", "scaling-numbers.json"), JSON.stringify({ players: USERS, requests: 20000, rpcs: rows, objects }, null, 1) + "\n");
  }
  assert.ok(rows.every((r) => r.p95_ms < 50), "every call under 50 ms (p95) in memory");
});

console.log("SOCIAL LOAD TESTS done (" + passed + ")");
