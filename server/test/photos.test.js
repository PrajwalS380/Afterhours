// TRU-007 (D-1198): photo reveal storage. In-memory Nakama fake that behaves like the real one (conditional writes, wrapped values,
// paged storageList, storageDelete, accountDeleteId).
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
const deletedAccounts = [];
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
  // Pages of 2 so the paging loop is exercised.
  storageList: (userId, collection, limit, cursor) => {
    const all = Object.keys(store).filter((key) => key.indexOf(collection + "/" + userId + "/") === 0).sort();
    const from = Number(cursor || 0);
    const page = all.slice(from, from + 2).map((key) => ({ ...store[key], value: goValue(store[key].value) }));
    return { objects: page, cursor: from + 2 < all.length ? String(from + 2) : "" };
  },
  storageDelete: (keys) => keys.forEach((x) => { delete store[k(x)]; }),
  hmacSha256Hash: (input, key) => require("crypto").createHmac("sha256", key).update(input).digest(),
  base64UrlEncode: (b) => Buffer.from(b).toString("base64").replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, ""),
  uuidv4: () => "aaaaaaaa-0000-0000-0000-" + String(++n).padStart(12, "0"),
  accountUpdateId: () => {},
  accountDeleteId: (id) => { deletedAccounts.push(id); },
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
const u = (i) => "dddddddd-4444-4444-4444-" + String(i).padStart(12, "0");
const [A, B, C, D] = [1, 2, 3, 4].map(u);


const ADMIN = u(9);
const ON = { AH_PHOTOS: "on", AH_ADMIN_IDS: ADMIN };
const as = (uid, env) => ({ env: env || ON, node: "t", userId: uid });
const call = (name, uid, body, env) => JSON.parse(rpc[name](as(uid, env), logger, nk, JSON.stringify(body || {})));
const JPEG = "/9j/" + "B".repeat(300);
const put = (uid, key, value) => nk.storageWrite([{ collection: "social", key, userId: uid, value, permissionRead: 0, permissionWrite: 0 }]);
const photoKeys = (id) => Object.keys(store).filter((key) => key.indexOf("photos/" + id + "/") === 0 || key === "photo_queue/" + vm.runInContext("SYSTEM_USER", sandbox) + "/" + id);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }

[A, B, C].forEach((id, i) => { call("username_set", id, { name: "photo" + i }); call("privacy_set", id, { connection_requests: "everyone" }); });
call("connection_request", A, { target: B });
call("connection_respond", B, { request_id: call("connection_requests_incoming", B).requests[0].request_id, accept: true });

test("off by default", () => {
  assert.strictEqual(call("photo_status", A, {}, {}).available, false);
  assert.throws(() => call("photo_upload", A, { image: JPEG }, {}), /aren't open yet/);
  assert.throws(() => call("photo_view", A, { user_id: B }, {}), /aren't open yet/);
});

test("needs the selfie check first (AC1) and a JPEG", () => {
  assert.throws(() => call("photo_upload", A, { image: JPEG }), /selfie check/);
  [A, B, C].forEach((id) => put(id, "verification", { selfie: true }));
  assert.throws(() => call("photo_upload", A, { image: "iVBOR" }), /didn't work/);
  assert.strictEqual(call("photo_upload", A, { image: JPEG }).state, "pending");
  assert.strictEqual(call("photo_status", A).state, "pending");
  assert.ok(!JSON.stringify(logs).includes(JPEG));
});

test("nobody sees a photo before a moderator approves it (AC2)", () => {
  call("reveal_set", A, { with: B, level: 3 });
  call("reveal_set", B, { with: A, level: 3 });
  assert.throws(() => call("photo_view", B, { user_id: A }), /haven't shared/);
  assert.throws(() => call("photo_review_list", B), /Not allowed/);
  const list = call("photo_review_list", ADMIN);
  assert.strictEqual(list.items[0].user_id, A);
  assert.strictEqual(list.items[0].image, JPEG);
  call("photo_review_decide", ADMIN, { user_id: A, approve: true });
  assert.strictEqual(call("photo_status", A).state, "approved");
  assert.strictEqual(call("photo_view", B, { user_id: A }).image, JPEG);
  assert.strictEqual(call("photo_review_list", ADMIN).waiting, 0);
});

test("only at Level 3, checked on every view: lowering or blocking hides it at once (AC4)", () => {
  assert.throws(() => call("photo_view", C, { user_id: A }), /Level 3/, "not connected");
  call("reveal_set", B, { with: A, level: 2 });
  assert.throws(() => call("photo_view", B, { user_id: A }), /Level 3/);
  call("reveal_set", B, { with: A, level: 3 });
  call("reveal_set", A, { with: B, level: 3 });
  assert.ok(call("photo_view", B, { user_id: A }).image);
  call("block_player", A, { target: B });
  assert.throws(() => call("photo_view", B, { user_id: A }), /Level 3/);
});

test("a rejection deletes the photo and says why; the approved one stays", () => {
  call("photo_upload", A, { image: "/9j/" + "C".repeat(50) });
  assert.throws(() => call("photo_review_decide", ADMIN, { user_id: A, approve: false }), /reason/);
  call("photo_review_decide", ADMIN, { user_id: A, approve: false, reason: "nudity_or_sexual" });
  const st = call("photo_status", A);
  assert.strictEqual(st.state, "rejected");
  assert.strictEqual(st.reason, "nudity_or_sexual");
  assert.strictEqual(st.has_approved, true);
  assert.ok(!JSON.stringify(Object.values(store).map((o) => o.value)).includes("C".repeat(50)), "the rejected photo is gone");
  const audit = Object.keys(store).filter((key) => key.indexOf("mod_audit/") === 0).map((key) => store[key].value);
  assert.ok(audit.some((x) => x.action === "photo_decide" && x.details.reason === "nudity_or_sexual"));
});

test("3 uploads a day; a photo nobody reviewed in 7 days is deleted", () => {
  call("photo_upload", C, { image: JPEG });
  call("photo_upload", C, { image: JPEG });
  call("photo_upload", C, { image: JPEG });
  assert.throws(() => call("photo_upload", C, { image: JPEG }), /3 photos/);
  sandbox.__now += 7 * 24 * 60 * 60 * 1000;
  assert.strictEqual(call("photo_status", C).state, "none");
  assert.deepStrictEqual(photoKeys(C).filter((k) => !k.endsWith("/state")), []);
});

test("a moderator can't approve their own photo", () => {
  put(ADMIN, "verification", { selfie: true });
  call("photo_upload", ADMIN, { image: JPEG });
  assert.throws(() => call("photo_review_decide", ADMIN, { user_id: ADMIN, approve: true }), /Someone else/);
});

test("deleting removes everything at once (AC4)", () => {
  call("photo_delete", A);
  assert.deepStrictEqual(photoKeys(A), []);
  assert.strictEqual(call("photo_status", A).state, "none");
});

console.log(`ALL ${passed} PHOTO TESTS PASSED`);
