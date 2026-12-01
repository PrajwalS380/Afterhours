// B-27: Google sign-in hook (off until AH_ALLOW_GOOGLE_AUTH=true, usernames cleared) and linking Google to an account.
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
const SYS = "00000000-0000-0000-0000-000000000000";
const u = (i) => "cdcdcdcd-9999-9999-9999-" + String(i).padStart(12, "0");
const [ADMIN, A, B] = [1, 2, 3].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const ON = { env: { AH_ALLOW_GOOGLE_AUTH: "true" }, node: "t" };
const OFF = { env: {}, node: "t" };
const linked = [];
nk.linkGoogle = (userId, token) => {
  if (token.indexOf("taken") === 0) throw new Error("Google ID is already in use.");
  if (token.indexOf("bad") === 0) throw new Error("Could not authenticate Google profile.");
  linked.push([userId, token]);
};
const link = (ctx, uid, token) => JSON.parse(rpc.account_link_google(Object.assign({ userId: uid }, ctx), logger, nk, JSON.stringify({ token })));
const TOKEN = "eyJhbGciOiJSUzI1NiJ9.fake-google-id-token";

test("Google sign-in is refused until the owner switches it on", () => {
  const hook = sandbox.beforeAuthenticateGoogleSocial;
  assert.throws(() => hook(OFF, logger, nk, { account: { token: TOKEN }, username: "x" }), /isn't switched on yet/);
  assert.throws(() => hook({ env: { AH_ALLOW_GOOGLE_AUTH: "yes" }, node: "t" }, logger, nk, {}), /isn't switched on yet/, "only exactly 'true'");
});

test("when it's on, the username a client sends is cleared (names only through username_set)", () => {
  const out = sandbox.beforeAuthenticateGoogleSocial(ON, logger, nk, { account: { token: TOKEN }, create: true, username: "admin" });
  assert.strictEqual(out.username, undefined);
  assert.strictEqual(out.account.token, TOKEN);
});

test("linking Google keeps the tester's account and progress", () => {
  assert.throws(() => link(OFF, A, TOKEN), /isn't switched on yet/);
  assert.deepStrictEqual(link(ON, A, TOKEN), { ok: true });
  assert.deepStrictEqual(linked, [[A, TOKEN]], "linked to the signed-in account, not a new one");
  assert.throws(() => rpc.account_link_google(ON, logger, nk, JSON.stringify({ token: TOKEN })), /./, "needs sign-in");
});

test("a Google account used by someone else, or a bad token, gets a clear answer; nothing private is logged", () => {
  assert.throws(() => link(ON, B, "taken-" + TOKEN), /already used by another player/);
  assert.throws(() => link(ON, B, "bad-" + TOKEN), /didn't work/);
  assert.throws(() => link(ON, B, "short"), /didn't work/);
  assert.ok(JSON.stringify(logs).indexOf(TOKEN) < 0 && JSON.stringify(logs).indexOf(B) < 0);
});

test("5 tries an hour", () => {
  assert.throws(() => link(ON, B, "bad-1" + TOKEN), /didn't work/);
  assert.throws(() => link(ON, B, "bad-2" + TOKEN), /didn't work/);
  assert.throws(() => link(ON, B, "bad-3" + TOKEN), /didn't work/);
  assert.throws(() => link(ON, B, TOKEN), /Too many tries/, "a too-short token isn't a try; these five are");
});

console.log("SOCIAL GOOGLE TESTS done (" + passed + ")");
