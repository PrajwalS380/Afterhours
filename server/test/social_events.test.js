// B-25: events and seasons from remote config: time-boxed event challenges with cosmetic rewards, season ids, soft reset.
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
const DAY = 24 * 60 * 60 * 1000;
[A, B, C].forEach((id, i) => call("username_set", id, { name: "evt" + i }));
const setConfig = (values) => nk.storageWrite([{ collection: "liveops", key: "config", userId: SYS, value: { version: 1, flags: {}, values } }]);
const now = () => sandbox.__now;
const match = (events) => lc([P(A, 0, 1, { extracted: true, alive_s: 900, revives: 2, cash: 300 }), P(B, 0, 1, { extracted: true, alive_s: 900 }),
  P(C, 1, 2, { alive_s: 300 })], events ? { events } : {});
const weekend = () => ({ id: "rain_weekend", name: "Rain Weekend", start: now() - 1000, end: now() + 2 * DAY, modifiers: ["rain_night", "BAD NAME"],
  challenges: [
    { id: "ext2", title: "Extract twice", stat: "extractions", target: 2, coins: 50, item: "emote_umbrella_twirl" },
    { id: "rev3", title: "Revive 3 times", stat: "revives", target: 3, coins: 500 },
    { id: "social", title: "Send requests", stat: "requests", target: 1, coins: 100 },
    { id: "boost", title: "Get a boost", stat: "matches", target: 1, item: "xp_boost_2x" },
  ] });

test("nothing configured: no season, no events", () => {
  assert.deepStrictEqual(call("events_get", A), { season: null, news: [], events: [] });
});

test("only valid events and challenges are used: store cosmetics only, never social stats, coins capped", () => {
  setConfig({ events: [weekend(), { id: "too_long", start: now(), end: now() + 90 * DAY }, { id: "Bad Id", start: now(), end: now() + DAY },
    { id: "later", name: "Next week", start: now() + 3 * DAY, end: now() + 4 * DAY, challenges: [{ id: "p", stat: "matches", target: 1, coins: 10 }] },
    { id: "far", start: now() + 20 * DAY, end: now() + 21 * DAY }] });
  const ev = call("events_get", A).events;
  assert.deepStrictEqual(ev.map((e) => [e.id, e.active]), [["rain_weekend", true], ["later", false]], "too long, bad id and far-future events are skipped");
  const w = ev[0];
  assert.deepStrictEqual(w.modifiers, ["rain_night"]);
  assert.deepStrictEqual(w.challenges.map((c) => c.id), ["ext2", "rev3"], "a social stat and a non-store item are dropped");
  assert.strictEqual(w.challenges[1].reward.coins, 200, "capped at 200");
  assert.strictEqual(ev[1].challenges[0].progress, 0, "an upcoming event shows no progress");
});

test("event progress comes from match reports while the event runs; rewards are claimed once", () => {
  match();
  assert.throws(() => call("event_claim", A, { event_id: "rain_weekend", id: "ext2" }), /Not finished/);
  match();
  const c = call("events_get", A).events[0].challenges;
  assert.deepStrictEqual(c.map((x) => [x.id, x.progress, x.done]), [["ext2", 2, true], ["rev3", 3, true]]);
  const r = call("event_claim", A, { event_id: "rain_weekend", id: "ext2" });
  assert.deepStrictEqual([r.coins, r.item], [50, "emote_umbrella_twirl"]);
  assert.ok(call("store_list", A).owned.indexOf("emote_umbrella_twirl") >= 0, "the cosmetic is owned");
  assert.strictEqual(ledger[A][0].metadata.reason, "event");
  assert.throws(() => call("event_claim", A, { event_id: "rain_weekend", id: "ext2" }), /Already claimed/);
  assert.throws(() => call("event_claim", A, { event_id: "later", id: "p" }), /isn't running/);
  assert.throws(() => call("event_claim", A, { event_id: "nope", id: "x" }), /isn't running/);
});

test("after the event ends nothing counts or can be claimed; old progress is forgotten", () => {
  later(3 * DAY);
  assert.deepStrictEqual(call("events_get", A).events.map((e) => e.id), ["later"]);
  assert.throws(() => call("event_claim", A, { event_id: "rain_weekend", id: "rev3" }), /isn't running/);
  later(31 * DAY);
  setConfig({ events: [Object.assign(weekend(), { id: "next_one" })] });
  match();
  assert.ok(Object.keys(clone(store["social/" + A + "/events"].value)).indexOf("rain_weekend") < 0);
});

test("seasons: the id is stamped on matches; the hidden rating resets halfway at a new season", () => {
  setConfig({ season: { id: "s1", name: "Season 1", start: now() - 1000, end: now() + 90 * DAY } });
  assert.deepStrictEqual(clone(call("events_get", A).season).id, "s1");
  match();
  assert.strictEqual(call("match_history", A).matches[0].season, "s1");
  const before = sandbox.socMmrOf(nk, A).mmr;
  assert.deepStrictEqual([call("progress_get", A).season.id, call("progress_get", A).season.matches], ["s1", 1]);
  setConfig({ season: { id: "s2", name: "Season 2", start: now() - 1000, end: now() + 90 * DAY } });
  match();
  const p = clone(store["social/" + A + "/progress"].value);
  assert.strictEqual(p.season, "s2");
  assert.strictEqual(p.season_matches, 1);
  const expectedAfterReset = 1000 + (before - 1000) / 2;
  assert.ok(Math.abs(sandbox.socMmrOf(nk, A).mmr - expectedAfterReset) < 41, "reset halfway, then one match of change");
  assert.ok(call("progress_get", A).mmr === undefined, "the rating is still never shown");
});

test("a broken season is ignored", () => {
  setConfig({ season: { id: "s3", start: now() + DAY, end: now() } });
  assert.strictEqual(call("events_get", A).season, null);
  setConfig({ season: { id: "s3", start: now() - 1, end: now() + 400 * DAY } });
  assert.strictEqual(call("events_get", A).season, null, "longer than 180 days");
});

test("news board: server-driven posts, newest first, plain text only, inside their dates (HUB-006)", () => {
  setConfig({ news: [
    { id: "patch_12", title: "Patch 12 is live", body: "Rain nights are back.", start: now() - 2 * DAY },
    { id: "welcome", title: "Welcome to Kalapur", body: "Read the community rules first." },
    { id: "later", title: "Coming soon", body: "", start: now() + DAY },
    { id: "gone", title: "Old news", body: "", start: now() - 9 * DAY, end: now() - DAY },
    { id: "spam", title: "Free coins", body: "Visit http://example.com" },
    { id: "spam2", title: "Free coins at freecoins.gg", body: "" },
    { id: "Bad Id", title: "x", body: "" },
    { id: "long", title: "x".repeat(61), body: "" },
  ] });
  const news = call("events_get", A).news;
  assert.deepStrictEqual(news.map((x) => x.id), ["patch_12", "welcome"], "only valid, current posts; newest first");
  assert.strictEqual(news[0].body, "Rain nights are back.");
  setConfig({ news: Array.from({ length: 8 }, (_, i) => ({ id: "n" + i, title: "News " + i, body: "", start: now() - i })) });
  assert.strictEqual(call("events_get", A).news.length, 5, "at most 5");
  setConfig({});
});

test("news, events and seasons in the player's language when the owner wrote one (HUB-006 AC3, D-1130)", () => {
  setConfig({
    season: { id: "s1", name: "Monsoon", name_hi: "मानसून", start: now() - 1, end: now() + 30 * DAY },
    events: [{ id: "rain", name: "Rain Weekend", name_hi: "बारिश वीकेंड", start: now() - 1, end: now() + DAY, challenges: [] }],
    news: [
      { id: "p1", title: "Patch 12", title_hi: "पैच 12", body: "Rain is back.", body_hi: "बारिश लौट आई।" },
      { id: "p2", title: "Rules", title_hi: "see www.x.com", body: "Read them.", start: now() - DAY },
    ] });
  const hi = (uid) => JSON.parse(rpc.events_get(Object.assign(as(uid), { vars: { lang: "hi" } }), logger, nk, "{}"));
  const d = hi(A);
  assert.strictEqual(d.season.name, "मानसून");
  assert.strictEqual(d.events[0].name, "बारिश वीकेंड");
  const byId = (list, id) => list.find((n) => n.id === id);
  assert.deepStrictEqual([byId(d.news, "p1").title, byId(d.news, "p1").body], ["पैच 12", "बारिश लौट आई।"]);
  assert.strictEqual(byId(d.news, "p2").title, "Rules", "a translation with a link falls back to English");
  const en = call("events_get", A);
  assert.deepStrictEqual([en.season.name, en.events[0].name, en.news.find((n) => n.id === "p1").title], ["Monsoon", "Rain Weekend", "Patch 12"]);
  setConfig({});
});

console.log("SOCIAL EVENTS TESTS done (" + passed + ")");
