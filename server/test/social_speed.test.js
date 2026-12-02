// Hardening: simple speed checks with 10,000 fake users, so an accidentally slow algorithm (e.g. comparing every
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
const USERS = 10000;
const u = (i) => "f6f6f6f6-1919-1919-1919-" + String(i).padStart(12, "0");
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const time = (fn) => { const t = process.hrtime.bigint(); fn(); return Number(process.hrtime.bigint() - t) / 1e6; };

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

test(`${USERS} players pick usernames (unique index, safety checks) quickly`, () => {
  const ms = time(() => { for (let i = 0; i < USERS; i++) call("username_set", u(i), { name: "speedy" + i }); });
  console.log(`      ${USERS} usernames in ${ms.toFixed(0)} ms (${(ms / USERS).toFixed(2)} ms each)`);
  assert.ok(ms / USERS < 5, "under 5 ms each");
});

test("1,000 full 12-player match reports (recently played, Chemistry, XP, MMR, coins)", () => {
  let worst = 0;
  const ms = time(() => {
    for (let m = 0; m < 1000; m++) {
      const players = [];
      for (let p = 0; p < 12; p++) {
        const id = u((m * 12 + p * 7) % USERS);
        if (players.some((x) => x.user_id === id)) continue;
        players.push({ user_id: id, team: Math.floor(p / 2), placement: Math.floor(p / 2) + 1, extracted: p < 4, cash: p < 4 ? 500 : 0,
          eliminations: p % 3, downs: p % 4, revives: p % 2, alive_s: 600, near_partner_s: 300 });
      }
      const one = time(() => rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: "s" + m, teams: 6,
        duration_s: 960, players, events: [{ type: "revive", by: players[0].user_id, for: players[1].user_id }] })));
      worst = Math.max(worst, one);
    }
  });
  console.log(`      1,000 reports in ${ms.toFixed(0)} ms (${(ms / 1000).toFixed(2)} ms each, worst ${worst.toFixed(1)} ms)`);
  assert.ok(ms / 1000 < 50, "under 50 ms per report");
});

test("formDuos pairs a queue of 10,000 solo players fast (not every player against every other)", () => {
  const entries = [];
  for (let i = 0; i < USERS; i++) {
    entries.push({ id: u(i), members: [u(i)], mmr: 700 + ((i * 7919) % 1000), waited_s: (i * 31) % 120, blocked: i % 40 === 0 ? [u(i + 1)] : [] });
  }
  let r;
  const ms = time(() => { r = sandbox.formDuos(entries); });
  console.log(`      10,000 players → ${r.duos.length} duos in ${ms.toFixed(0)} ms`);
  assert.ok(ms < 1000, "under 1 second");
  assert.ok(r.duos.length >= 4990);
  for (const d of r.duos) {
    const a = entries.find((e) => e.id === d.members[0]);
    assert.ok(a.blocked.indexOf(d.members[1]) < 0, "never a blocked pair");
  }
});

test("reading a busy player's social screens stays fast", () => {
  const me = u(0);
  const ms = time(() => {
    for (let i = 0; i < 200; i++) {
      call("profile_get", me, { user_id: u(i + 1) });
      call("recently_played", me);
      call("match_history", me);
      call("notifications_list", me);
    }
  });
  console.log(`      800 screen loads in ${ms.toFixed(0)} ms`);
  assert.ok(ms / 800 < 20, "under 20 ms each");
});

test("worst case: 1,000 different people vouch in all 5 categories — badges still count, object stays small", () => {
  const T = u(9999);
  const cats = ["great_teammate", "clutch", "respectful", "good_comms", "funny"];
  for (let c = 0; c < cats.length; c++) {
    for (let chunk = 0; chunk < 10; chunk++) {
      const givers = [];
      for (let g = 0; g < 99; g++) givers.push(u(chunk * 100 + g));
      const mid = "v" + c + "_" + chunk;
      rpc.match_result({ env: {}, node: "t" }, logger, nk, JSON.stringify({ match_id: mid,
        players: givers.map((id, i) => ({ user_id: id, team: 1 + (i % 5) })).concat([{ user_id: T, team: 0 }]) }));
      for (const g of givers) call("vouch_give", g, { target: T, match_id: mid, category: cats[c] });
      sandbox.__now += 5 * 60 * 60 * 1000;   // new day every few chunks keeps givers under their daily limit
    }
  }
  const counts = call("vouch_summary", u(1), { user_id: T }).vouches;
  assert.deepStrictEqual(Object.values(counts), [990, 990, 990, 990, 990], "every different person counted");
  const size = store.get("social/" + T + "/vouches").json.length;
  console.log(`      vouches object with 4,950 vouches: ${(size / 1024).toFixed(1)} KB`);
  assert.ok(size < 64 * 1024);
});

test("a busy player's stored objects stay small (storage budget)", () => {
  let biggest = ["", 0];
  for (const [key, o] of store) {
    if (o.json.length > biggest[1]) biggest = [key, o.json.length];
  }
  console.log(`      biggest object: ${biggest[0]} (${(biggest[1] / 1024).toFixed(1)} KB)`);
  assert.ok(biggest[1] < 64 * 1024, "every object under 64 KB");
});

test("spam checks on 2,000 chat messages from 200 senders stay fast (B-38)", () => {
  const people = Array.from({ length: 400 }, (_, i) => u(i));
  const ms = time(() => {
    for (let i = 0; i < 2000; i++) {
      sandbox.socSpamCheck(nk, null, people[i % 200], people[200 + ((i * 7) % 200)], "hello there number " + (i % 13) + " www.example.com", sandbox.__now + i * 61000);
    }
  });
  console.log("      " + ms.toFixed(0) + " ms (" + (ms / 2000).toFixed(2) + " ms each)");
  assert.ok(ms / 2000 < 5, "under 5 ms a message");
});

console.log(`SOCIAL SPEED TESTS done (${passed})`);
