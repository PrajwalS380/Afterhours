// B-29: vouch and Chemistry abuse checks: same-device accounts, closed rings, new accounts vouching each other.
// (conditional writes, wrapped stored values, a test clock).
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
const u = (i) => "cccccccc-3333-3333-3333-" + String(i).padStart(12, "0");
const [A, B, C, D, E] = [1, 2, 3, 4, 5].map(u);
const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
// Match reports identify players by signed tickets (T-35). Tests describe players by user id; like find_match and
// the game server, this signs each one's ticket for the match token before sending.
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
const server = (body) => JSON.parse(rpc.match_roster(SERVER_CTX, logger, nk, JSON.stringify(withTickets(body))));
const later = (ms) => { sandbox.__now += ms; };
const chem = (a, b) => call("chemistry_get", a, { with: b });

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const SYS = "00000000-0000-0000-0000-000000000000";
// Devices per account (Nakama keeps them; only the server can read them).
const devices = {};
nk.accountGetId = (id) => ({ user: { id }, devices: (devices[id] || []).map((d) => ({ id: d })), wallet: "{}" });
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [u(50)] }, permissionRead: 0, permissionWrite: 0 }]);
const ADMIN = u(50);
const vouch = (a, b, m) => call("vouch_give", a, { target: b, match_id: m, category: "great_teammate" });
const level = (id) => sandbox.socTrustLevel(nk, id);
const people = (id) => sandbox.socTrustFacts(nk, id).vouchers;
const flags = () => call("mod_trust_flags", ADMIN).flags;
const ids = Array.from({ length: 12 }, (_, i) => u(100 + i));
[A, B, C, D, E, ADMIN].concat(ids).forEach((id, i) => call("username_set", id, { name: "integ" + i }));
const duo = (m, a, b, others) => server({ match_id: m, players: [{ user_id: a, team: 0, extracted: true }, { user_id: b, team: 0, extracted: true }]
  .concat((others || []).map((o, i) => ({ user_id: o, team: 1 + Math.floor(i / 2) }))) });

test("a normal vouch between real players in a normal circle isn't flagged", () => {
  duo("n1", ids[0], ids[1], [ids[2], ids[3], ids[4], ids[5]]);
  vouch(ids[0], ids[1], "n1");
  vouch(ids[1], ids[0], "n1");             // even vouching back is fine: both played with 5 people
  assert.deepStrictEqual(flags(), []);
  assert.strictEqual(people(ids[1]), 1);
});

test("two accounts on the same phone: the vouch doesn't count, and they earn no Chemistry", () => {
  devices[A] = ["phone-1"]; devices[B] = ["phone-1", "phone-2"];
  duo("s1", A, B, [ids[6], ids[7]]);
  assert.strictEqual(chem(A, B).found, false, "no Chemistry for one phone");
  vouch(A, B, "s1");
  assert.strictEqual(people(B), 0, "not counted toward Trust Level");
  assert.strictEqual(call("vouch_summary", B, { user_id: B }).vouches.great_teammate, 1, "the badge is unchanged: nobody is told");
  const f = flags();
  assert.ok(f.some((x) => x.giver === A && x.receiver === B && x.reasons.indexOf("same_device") >= 0));
});

test("a closed ring vouching for each other is flagged both ways", () => {
  for (const id of [C, D]) {   // older accounts, so this is about the ring, not a new account
    const key = "social/" + id + "/profile";
    store[key].value = Object.assign(clone(store[key].value), { joinedAt: sandbox.__now - 30 * DAY });
  }
  duo("r1", C, D);
  vouch(C, D, "r1");
  assert.ok(!flags().some((x) => x.giver === C), "one vouch alone is fine");
  vouch(D, C, "r1");
  const f = flags().filter((x) => (x.giver === C && x.receiver === D) || (x.giver === D && x.receiver === C));
  assert.strictEqual(f.length, 2);
  assert.ok(f.every((x) => x.reasons.indexOf("ring") >= 0));
  assert.strictEqual(people(C), 0);
  assert.strictEqual(people(D), 0);
});

test("a brand-new account that only ever played with the receiver is flagged (alt farming)", () => {
  duo("x1", E, ids[8]);
  vouch(E, ids[8], "x1");
  assert.ok(flags().some((x) => x.giver === E && x.receiver === ids[8] && x.reasons.indexOf("fresh_alt") >= 0));
  duo("x2", ids[9], ids[10], [ids[11], ids[2]]);
  vouch(ids[9], ids[10], "x2");
  assert.ok(!flags().some((x) => x.giver === ids[9]), "a new player in a real lobby is fine");
});

test("moderators see the list and can clear a flag; a cleared pair isn't flagged again; no automatic bans", () => {
  assert.throws(() => call("mod_trust_flags", A), /Not allowed/);
  call("mod_trust_flag_clear", ADMIN, { giver: C, receiver: D });
  assert.strictEqual(people(D), 1, "counts again");
  later(2 * DAY);
  duo("r2", C, D);
  vouch(C, D, "r2");
  assert.ok(!flags().some((x) => x.giver === C && x.receiver === D));
  assert.ok(!Object.keys(store).some((key) => /\/bans$/.test(key)), "nobody was banned");
});

test("deleting an account removes it from the moderators' list", () => {
  sandbox.socTrustFlagsForget(nk, A);
  assert.ok(!flags().some((x) => x.giver === A || x.receiver === A));
});

console.log("SOCIAL INTEGRITY TESTS done (" + passed + ")");
