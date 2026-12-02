// SAF-016 (server side): game servers file cheat flags (signed tickets only), gathered per player and match with
// the match data for review, never an automatic ban; moderators confirm → permanent matchmaking ban + device ban.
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
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  const objects = all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"),
    version: store[x].version, value: clone(store[x].value) }));
  return { objects, cursor: from + limit < all.length ? String(from + limit) : "" };
};
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
const realFlag = rpc.cheat_flag;
const flag = (uid, matchId, flags, ticket) => JSON.parse(realFlag(SERVER_CTX, logger, nk, JSON.stringify({
  match_id: matchId, token: "tok-" + matchId, ticket: ticket || ticketFor(uid, "tok-" + matchId), flags })));
const report = (uid, matchId) => (store["reports/" + SYS + "/cheat_" + matchId + "_" + uid] || {}).value;
nk.accountGetId = (uid) => ({ wallet: "{}", devices: uid === B ? [{ id: "device-of-b-1" }, { id: "device-of-b-2" }] : [] });

test("game servers only; the player is named only by a valid signed ticket", () => {
  fails("cheat_flag", A, { match_id: "m1", flags: [{ kind: "movement" }] }, /Servers only/);
  assert.throws(() => flag(A, "m1", [{ kind: "movement", value: 30, limit: 12 }], "fake.ticket"), /Unknown player/);
  assert.throws(() => flag(A, "m1", [{ kind: "teleport_hack" }]), /Bad request/);
});

test("AC2 / AC3: flags for movement, fire rate and aim snaps go into ONE moderation item per player and match, with the match data", () => {
  flag(B, "m2", [{ kind: "movement", value: 31.5, limit: 12, ping_ms: 80, at_s: 120 }]);
  flag(B, "m2", [{ kind: "aim_snap", value: 178, limit: 120, ping_ms: 95, at_s: 300 }, { kind: "fire_rate", value: 22, limit: 12, ping_ms: 90, at_s: 301 }]);
  const r = report(B, "m2");
  assert.deepStrictEqual([r.category, r.target, r.source, r.status, r.priority], ["cheat", B, "game_server", "open", "high"]);
  assert.strictEqual(r.match_data.flags.length, 3);
  assert.strictEqual(r.match_data.max_ping_ms, 95, "ping is kept so lag can be judged");
  assert.strictEqual(r.note, "Automatic: game server flags aim_snap x1, fire_rate x1, movement x1");
  const listed = call("mod_reports_list", ADMIN, {}).reports.find((x) => x.id === r.id);
  assert.ok(listed && listed.match_data.flags.length === 3, "the review tool shows the match data");
  assert.strictEqual(sandbox.hasBan(nk, B, "matchmaking"), false, "never an automatic ban");
});

test("at most 50 flags per player and match are kept", () => {
  for (let i = 0; i < 4; i++) flag(C, "m3", Array.from({ length: 20 }, () => ({ kind: "movement", value: 20, limit: 12 })));
  assert.strictEqual(report(C, "m3").match_data.flags.length, 50);
  assert.strictEqual(report(C, "m3").priority, "normal", "one kind only");
});

test("AC4: a moderator confirms → permanent matchmaking ban + every device banned (keyed hash only), logged", () => {
  fails("mod_cheat_confirm", A, { report_id: "cheat_m2_" + B, reason: "x" }, /Not allowed/);
  fails("mod_cheat_confirm", ADMIN, { report_id: "cheat_m2_" + B, reason: "" }, /Bad request/);
  const r = call("mod_cheat_confirm", ADMIN, { report_id: "cheat_m2_" + B, reason: "aim snaps on review" });
  assert.deepStrictEqual(r, { ok: true, devices: 2 });
  assert.strictEqual(sandbox.hasBan(nk, B, "matchmaking"), true);
  assert.strictEqual(sandbox.socDeviceBanned(nk, "device-of-b-1"), true);
  assert.strictEqual(sandbox.socDeviceBanned(nk, "device-of-b-2"), true);
  assert.strictEqual(sandbox.socDeviceBanned(nk, "another-phone"), false);
  assert.ok(!Object.keys(store).some((k) => k.includes("device-of-b")), "no clear device ids stored");
  assert.strictEqual(report(B, "m2").status, "resolved");
  assert.ok(JSON.stringify(Object.values(store).filter((o) => o.collection === "mod_audit")).includes("cheat_confirm"));
  fails("mod_cheat_confirm", ADMIN, { report_id: "not-a-cheat-report", reason: "x" }, /Bad request/);
});

test("a false flag is closed with no action and no ban (review before ban)", () => {
  call("mod_report_resolve", ADMIN, { report_id: "cheat_m3_" + C, outcome: "no_action", note: "lag spike" });
  assert.strictEqual(report(C, "m3").status, "resolved");
  assert.strictEqual(sandbox.hasBan(nk, C, "matchmaking"), false);
});

console.log(`cheat flags: ${passed} tests passed`);
