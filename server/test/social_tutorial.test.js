// DR-008: tutorial progress. Idempotent checkpoints in order, one-time rewards with ledger reasons, the Memory Book
// entry at dawn, Meera flags, the first-night case and container number, resume, replay, the per-device farm limit.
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
const cp = (uid, id, extra) => call("tutorial_checkpoint", uid, Object.assign({ id, device_id: "phone-" + uid }, extra || {}));
const owned = (uid) => sandbox.socRead(nk, uid, "cosmetics").owned || [];

test("AC6: the tutorial truth is a real first-night case from the install seed; the container number comes from it", () => {
  call("intro_bootstrap", A, { device: { gpu_tier: "mid" }, local_seed: "0000002a99999999" });
  const s = call("tutorial_state", A);
  assert.strictEqual(s.seed, 42, "from the install seed (DR-002)");
  assert.strictEqual(s.container, "3-" + (10 + 42 % 90));
  const c = caseOf(s.case_id);
  assert.deepStrictEqual([c.templateId, c.mode, c.seed], ["mehra_ledger", "first_night", 42]);
  assert.ok(plain(sandbox.mysCheckCase(sandbox.mysTemplateById("mehra_ledger"), c)).ok, "checked by SYS-M2");
  assert.strictEqual(call("tutorial_state", A).case_id, s.case_id, "stored once");
  // AC6 returns the seed to DR-009 (the story asks for it); the truth and rules still never leave the server.
  keysOf(s).forEach((k) => assert.ok(!["truth", "rules", "herring", "values", "op", "if", "answer"].includes(k), "leaks " + k));
  assert.deepStrictEqual(s.clues.map((x) => x.text), c.clues.map((x) => x.text.en), "clue texts for the app");
  // The first-night accusation works (SYS-M6, no cooldown).
  assert.strictEqual(call("mystery_accuse", A, { case_id: s.case_id, answer: wrongAnswer(c, 0) }).status, "open");
  assert.strictEqual(call("mystery_accuse", A, { case_id: s.case_id, answer: c.truth }).status, "solved");
});

test("AC1 / AC3: rewards once per account, in the ledger with a reason; repeating a checkpoint grants nothing", () => {
  const lane = cp(B, "lane_done", { data: { time_s: 50 } });
  assert.deepStrictEqual([lane.checkpoint, lane.rewards], ["lane_done", []]);
  const g = cp(B, "garage_done", { data: { time_s: 120, deaths: 0 } });
  assert.deepStrictEqual(g.rewards, [{ type: "item", id: "weapon_skin_starter_pistol" }]);
  assert.ok(owned(B).includes("weapon_skin_starter_pistol"));
  const again = cp(B, "garage_done", { data: { time_s: 120, deaths: 0 } });
  assert.deepStrictEqual([again.rewards, again.checkpoint], [[], "garage_done"], "idempotent");
  const before = coins(B);
  assert.deepStrictEqual(cp(B, "decoded").rewards, [{ type: "coins", coins: 50 }], "a forward jump: earlier checkpoints implied");
  assert.strictEqual(coins(B) - before, 50);
  assert.deepStrictEqual(ledger[B][0].metadata, { reason: "tutorial", source: "decoded" });
  assert.deepStrictEqual(cp(B, "decoded").rewards, []);
  assert.strictEqual(coins(B) - before, 50, "exactly once");
});

test("AC2: checkpoints in order; a later one implies earlier ones; an earlier one after a later is just 'done'", () => {
  const s = call("tutorial_state", B);
  assert.deepStrictEqual(s.done, ["lane_done", "garage_done", "meera_met", "clue_found", "clue_held", "decoded"]);
  const back = cp(B, "meera_met");
  assert.deepStrictEqual([back.checkpoint, back.rewards], ["decoded", []], "going back changes nothing");
  fails("tutorial_checkpoint", B, { id: "skip_to_the_end" }, /Bad request/);
});

test("AC4 / AC7: dawn creates the private Memory Book entry; the tutorial is then finished; resume returns the last checkpoint", () => {
  cp(C, "lane_done");
  cp(C, "garage_done");
  assert.strictEqual(call("tutorial_state", C).checkpoint, "garage_done", "AC7 resume point");
  const d = cp(C, "dawn");
  assert.deepStrictEqual(d.rewards, [{ type: "coins", coins: 50 }, { type: "coins", coins: 50 }, { type: "memory", id: "the_night_it_started" }],
    "decoded (implied) and dawn");
  assert.strictEqual(d.finished, true);
  const book = sandbox.socRead(nk, C, "mystery_book").items;
  assert.deepStrictEqual([book[0].type, book[0].title, book[0].shared], ["first_night", "The night it started", false]);
  cp(C, "dawn");
  assert.strictEqual(sandbox.socRead(nk, C, "mystery_book").items.filter((x) => x.type === "first_night").length, 1);
});

test("AC5: Meera's flags come from what happened, for her later lines; other players never see them", () => {
  cp(D, "lane_done", { data: { noticed_number: true } });
  cp(D, "garage_done", { data: { deaths: 0 } });
  const s = cp(D, "meera_met", { data: { revive_s: 6 } });
  assert.deepStrictEqual(s.meera.flags.sort(), ["clean_garage", "noticed_number", "revived_fast"]);
  assert.strictEqual(store["tutorial/" + D + "/state"].permissionRead, 0, "server-only");
  const slow = cp(E, "meera_met", { data: { revive_s: 30 } });
  assert.deepStrictEqual(slow.meera.flags, []);
});

test("AC8: a Night zero replay changes nothing and returns rewards: none", () => {
  const before = { c: coins(C), s: call("tutorial_state", C) };
  const r = cp(C, "decoded", { replay: true });
  assert.strictEqual(r.rewards, "none");
  assert.deepStrictEqual([coins(C), call("tutorial_state", C).done], [before.c, before.s.done]);
});

test("AC9: a second account on the same device within 24 h gets no tutorial items or coins (the memory still comes)", () => {
  const [G, H] = [u(60), u(61)];
  cp(G, "garage_done", { device_id: "shared-phone" });
  assert.ok(owned(G).includes("weapon_skin_starter_pistol"));
  const before = coins(H);
  const g = cp(H, "garage_done", { device_id: "shared-phone" });
  assert.deepStrictEqual([g.rewards, g.device_limited], [[], true]);
  const d = cp(H, "dawn", { device_id: "shared-phone" });
  assert.deepStrictEqual(d.rewards, [{ type: "memory", id: "the_night_it_started" }]);
  assert.strictEqual(coins(H), before);
  assert.ok(!Object.keys(store).some((k) => k.includes("shared-phone")), "the device id is only kept as a keyed hash");
  assert.ok(logs.some((l) => l.includes("device_limited")));
  later(25 * 60 * 60 * 1000);
  const I = u(62);
  assert.deepStrictEqual(cp(I, "garage_done", { device_id: "shared-phone" }).rewards, [{ type: "item", id: "weapon_skin_starter_pistol" }], "after 24 h");
});

test("telemetry: the checkpoint funnel with times, no ids", () => {
  assert.ok(logs.some((l) => l === "tutorial checkpoint=garage_done t=120"));
  assert.ok(!logs.some((l) => l.includes(B) && l.includes("tutorial")));
});

console.log(`tutorial: ${passed} tests passed`);
