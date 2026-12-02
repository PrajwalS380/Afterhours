// Round 11 follow-ups: DR-014 trial members use crew chat; DR-002 guest accounts deleted after 30 days; ECO-005 retire
// a store item and refund its owners once.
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
const ADMIN = u(90);
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);
nk.storageList = (userId, collection, limit, cursor) => {
  const all = Object.keys(store).filter((x) => x.startsWith(collection + "/") && (!userId || x.split("/")[1] === userId)).sort();
  const from = Number(cursor || 0);
  const objects = all.slice(from, from + limit).map((x) => ({ collection, userId: x.split("/")[1], key: x.split("/").slice(2).join("/"),
    version: store[x].version, value: clone(store[x].value) }));
  return { objects, cursor: from + limit < all.length ? String(from + limit) : "" };
};
const deleted = [];
nk.accountDeleteId = (uid) => deleted.push(uid);

test("DR-014: a trial member reads and writes crew chat; after parting, no more", () => {
  const crew = call("crew_create", A, { name: "Tide Runners", join: "request" }).crew;
  later(1000);
  lastCall([P(A, 0), P(C, 1)]);
  call("crew_offer_send", A, { target: C, pitch: "come run with us" });
  const o = call("crew_offers_list", C).offers[0];
  call("crew_offer_respond", C, { offer_id: o.offer_id, accept: true });
  assert.deepStrictEqual(call("crew_chat_send", C, { text: "hi crew, thanks for the trial" }), { ok: true });
  assert.ok(call("crew_chat_history", A).messages.some((m) => /thanks for the trial/.test(m.text)));
  assert.ok(call("crew_chat_history", C).messages.length >= 1);
  sandbox.socCrewTrialJob(nk, crew.crew_id, C);
  call("crew_trial_decide", C, { keep: false });
  fails("crew_chat_send", C, { text: "still here?" }, /not in a crew/);
});

test("DR-002: a guest who never upgraded loses the account itself after 30 days (not upgraded players)", () => {
  const G = u(60);
  nk.storageWrite([{ collection: "account", key: "gate", userId: G, value: {} }]);
  call("intro_bootstrap", G, { device: { gpu_tier: "mid" } });
  call("intro_bootstrap", D, { device: { gpu_tier: "mid" } });
  later(31 * 24 * 60 * 60 * 1000);
  let r = server("maintenance_run", { pages: 20 });
  while (!r.done) r = server("maintenance_run", { step: r.step, cursor: r.cursor, pages: 20 });
  assert.deepStrictEqual(deleted, [G], "only the guest");
});

test("ECO-005: retiring an item takes it out of the store and refunds every owner once (frame cleared)", () => {
  nk.storageWrite([{ collection: "social", key: "cosmetics", userId: E, value: { owned: ["frame_neon_border", "outfit_harbour_hoodie"] } }]);
  nk.storageWrite([{ collection: "social", key: "cosmetics", userId: F, value: { owned: ["frame_neon_border"] } }]);
  call("profile_update", E, { frame: "frame_neon_border" });
  const price = call("store_list", A).items.find((it) => it.id === "frame_neon_border").price;
  const before = { e: coins(E), f: coins(F) };
  fails("store_item_retire", A, { item_id: "frame_neon_border" }, /Not allowed/);
  let r = call("store_item_retire", ADMIN, { item_id: "frame_neon_border" });
  while (!r.done) r = call("store_item_retire", ADMIN, { item_id: "frame_neon_border", cursor: r.cursor });
  assert.deepStrictEqual([r.retired, r.price], ["frame_neon_border", price]);
  assert.deepStrictEqual([coins(E) - before.e, coins(F) - before.f], [price, price]);
  assert.ok(!call("store_list", A).items.some((it) => it.id === "frame_neon_border"), "out of the store");
  assert.ok(!sandbox.socRead(nk, E, "cosmetics").owned.includes("frame_neon_border"));
  assert.ok(sandbox.socRead(nk, E, "cosmetics").owned.includes("outfit_harbour_hoodie"), "other items stay");
  assert.strictEqual(call("profile_get", E).frame, "", "the frame is no longer shown");
  assert.deepStrictEqual(ledger[E][0].metadata, { reason: "refund", source: "frame_neon_border" });
  let again = call("store_item_retire", ADMIN, { item_id: "frame_neon_border" });
  while (!again.done) again = call("store_item_retire", ADMIN, { item_id: "frame_neon_border", cursor: again.cursor });
  assert.deepStrictEqual([again.refunded, coins(E) - before.e], [0, price], "refunded once");
  fails("store_item_retire", ADMIN, { item_id: "nope" }, /Unknown item/);
  assert.ok(JSON.stringify(Object.values(store).filter((o) => o.collection === "mod_audit")).includes("store_item_retire"));
});

console.log(`round 11 follow-ups: ${passed} tests passed`);
