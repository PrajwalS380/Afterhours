// B-35: Date Night room: presence, a shared card, server-checked turns, this-or-that revealed together, auto-end.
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
const [ADMIN, A, B, C] = [1, 2, 3, 4].map(u);
const as = (uid) => ({ env: {}, node: "t", userId: uid });
const call = (name, uid, body) => JSON.parse(rpc[name](as(uid), logger, nk, JSON.stringify(body || {})));
const later = (ms) => { sandbox.__now += ms; };
nk.storageWrite([{ collection: "admin", key: "admins", userId: SYS, value: { ids: [ADMIN] }, permissionRead: 0, permissionWrite: 0 }]);

let passed = 0;
function test(name, fn) { fn(); passed++; console.log("ok   ", name); }
const DATE = "11111111-2222-3333-4444-555555555555";
nk.storageWrite([
  { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
  { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
  { collection: "dates", key: DATE, userId: SYS, value: { id: DATE, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } },
]);
const join = (uid) => call("date_room_join", uid, { date_id: DATE });
const get = (uid) => call("date_room_get", uid, { date_id: DATE });
const next = (uid) => call("date_room_next", uid, { date_id: DATE });
const answer = (uid, choice) => call("date_room_answer", uid, { date_id: DATE, choice });

test("options from this-or-that cards", () => {
  assert.deepStrictEqual(clone(sandbox.socCardOptions("Chai or coffee?")), ["Chai", "coffee"]);
  assert.deepStrictEqual(clone(sandbox.socCardOptions("Biryani ya pizza?")), ["Biryani", "pizza"]);
  assert.deepStrictEqual(clone(sandbox.socCardOptions("Pehle game, phir khana — ya pehle khana?")), ["Pehle game, phir khana", "pehle khana"]);
  assert.deepStrictEqual(clone(sandbox.socCardOptions("Introvert, extrovert, or depends on the day?")), ["Introvert", "extrovert", "depends on the day"]);
});

test("both phones see the same card; live once both are here", () => {
  assert.strictEqual(join(A).state, "waiting");
  const b = join(B);
  assert.strictEqual(b.state, "live");
  assert.deepStrictEqual(get(A).card, b.card, "the same card for both");
  assert.strictEqual(get(A).turn, "me");
  assert.strictEqual(get(B).turn, "them");
  assert.throws(() => call("date_room_get", C, { date_id: DATE }), /Date not found/, "only the two of them");
});

test("turns are checked by the server", () => {
  assert.throws(() => next(B), /their turn/);
  const r = next(A);
  assert.strictEqual(r.round, 1);
  assert.strictEqual(r.turn, "them");
  assert.throws(() => next(A), /their turn/);
});

test("this-or-that answers stay hidden until both answered", () => {
  let who = get(A).turn === "me" ? A : B;
  for (let i = 0; i < 80 && get(A).card.type !== "this_or_that"; i++) { next(who); who = who === A ? B : A; }
  assert.strictEqual(get(A).card.type, "this_or_that");
  assert.throws(() => answer(A, 7), /Pick one/);
  assert.deepStrictEqual(answer(A, 0).answers, { me: 0, them: null });
  assert.deepStrictEqual(get(B).answers, { me: null, them: "hidden" }, "B can't see A's answer yet");
  assert.deepStrictEqual(answer(B, 1).answers, { me: 1, them: 0 });
  assert.deepStrictEqual(get(A).answers, { me: 0, them: 1 }, "revealed to both at the same moment");
  answer(A, 1);
  assert.strictEqual(get(A).answers.me, 0, "an answer can't be changed");
});

test("End date always wins", () => {
  call("date_end", B, { date_id: DATE });
  assert.deepStrictEqual([get(A).state, get(A).ended_reason], ["ended", "ended"]);
  assert.throws(() => next(get(A).turn === "me" ? A : B), /has ended/);
});

test("an empty room ends after 2 minutes", () => {
  const D2 = "22222222-3333-4444-5555-666666666666";
  nk.storageWrite([{ collection: "dates", key: D2, userId: SYS, value: { id: D2, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } }]);
  call("date_room_join", A, { date_id: D2 });
  later(60 * 1000);
  assert.strictEqual(call("date_room_get", B, { date_id: D2 }).state, "waiting");
  later(70 * 1000);
  const r = call("date_room_get", B, { date_id: D2 });
  assert.deepStrictEqual([r.state, r.ended_reason], ["ended", "empty"]);
  assert.strictEqual(clone(store["dates/" + SYS + "/" + D2].value).status, "ended", "stored");
});

test("DATE-002 rooftop: positions are shared, clamped, rate-limited and never outside the pair", () => {
  const D4 = "44444444-5555-6666-7777-888888888888";
  nk.storageWrite([{ collection: "dates", key: D4, userId: SYS, value: { id: D4, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } }]);
  const move = (uid, body) => call("date_room_move", uid, Object.assign({ date_id: D4 }, body));
  move(A, { x: 2, z: 1, yaw: 0.5, pose: "stand", emote: "wave" });
  later(300);
  let r = move(B, { x: 50, z: -99, yaw: 1, pose: "lie_down", emote: "<script>" });
  assert.deepStrictEqual(r.them_at, { x: 2, z: 1, yaw: 0.5, pose: "stand", emote: "wave" }, "B sees where A is");
  later(300);
  r = move(A, { x: 0, z: 0 });
  assert.deepStrictEqual(r.them_at, { x: 9, z: -7, yaw: 1, pose: "stand", emote: "" }, "clamped to the roof; unknown pose/emote dropped");
  r = move(A, { x: 5, z: 5 });
  assert.strictEqual(call("date_room_get", B, { date_id: D4 }).state, "live");
  later(300);
  assert.deepStrictEqual(move(B, {}).them_at.x, 0, "a second write within 250 ms is ignored");
  later(6000);
  move(B, {});
  assert.strictEqual(call("date_room_get", B, { date_id: D4 }).them_at, undefined, "a stale position isn't shown");
  assert.throws(() => call("date_room_move", C, { date_id: D4, x: 1 }), /Date not found/, "only the two on the date");
  call("date_end", A, { date_id: D4 });
  assert.strictEqual(move(B, { x: 1 }).state, "ended", "End date always wins");
});

test("HUB-004 personal space: nobody's shared spot comes inside 1 m unless that person allowed it", () => {
  const D5 = "55555555-6666-7777-8888-999999999999";
  nk.storageWrite([{ collection: "dates", key: D5, userId: SYS, value: { id: D5, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } }]);
  const move = (uid, body) => call("date_room_move", uid, Object.assign({ date_id: D5 }, body));
  later(300);
  let r = move(A, { x: 0, z: 0 });
  assert.deepStrictEqual(r.let_close, { me: false, them: false }, "boundary on by default for both");
  later(300);
  move(B, { x: 0.3, z: 0, pose: "sit" });
  later(300);
  r = move(A, { x: 0, z: 0 });
  assert.deepStrictEqual([r.them_at.x, r.them_at.z, r.them_at.pose], [1.01, 0, "stand"], "pushed back to the edge of A's space");
  later(300);
  move(B, { x: 0, z: 0 });
  later(300);
  assert.ok(Math.abs(move(A, { x: 0, z: 0 }).them_at.x) >= 1, "standing on top of A: still pushed out");
  later(300);
  move(A, { x: 9, z: 0 });
  later(300);
  assert.strictEqual(move(B, { x: 8.8, z: 0 }).them_at.x, 9, "at the roof edge");
  later(300);
  assert.strictEqual(move(A, { x: 9, z: 0 }).them_at.x, 7.99, "pushed the other way, never off the roof");
  r = call("date_room_space", A, { date_id: D5, let_close: true });
  assert.deepStrictEqual(r.let_close, { me: true, them: false });
  later(300);
  move(B, { x: 8.6, z: 0 });
  later(300);
  assert.strictEqual(move(A, { x: 9, z: 0 }).them_at.x, 8.6, "A let B come close");
  later(300);
  move(A, { x: 8.7, z: 0 });
  assert.strictEqual(call("date_room_get", B, { date_id: D5 }).them_at.x, 7.59, "B's boundary is still on: A is kept out of it");
  assert.throws(() => call("date_room_space", C, { date_id: D5, let_close: true }), /Date not found/);
});

test("DATE-008 photos: both spots from the server, kept only if the other says yes, only in the pair's book", () => {
  const D6 = "66666666-7777-8888-9999-000000000000";
  nk.storageWrite([{ collection: "dates", key: D6, userId: SYS, value: { id: D6, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } }]);
  const move = (uid, body) => call("date_room_move", uid, Object.assign({ date_id: D6 }, body));
  const photo = (uid, body) => call("date_room_photo", uid, Object.assign({ date_id: D6 }, body));
  const keep = (uid, id, yes) => call("date_room_photo_answer", uid, { date_id: D6, id, keep: yes });
  const photos = (uid, other) => call("memory_book", uid, { with: other }).entries.filter((e) => e.type === "photo");
  const before = photos(A, B).length;
  later(300);
  move(A, { x: -0.55, z: -4.05, yaw: 0, pose: "sit", emote: "peace" });
  assert.throws(() => photo(A, {}), /both need to be on the rooftop/, "not alone");
  later(300);
  move(B, { x: 0.55, z: -4.05, yaw: 0, pose: "sit", emote: "laugh" });
  let r = photo(A, { filter: "noir", cam: { x: 0, y: 1.4, z: -6.5, yaw: 3.14, pitch: 0.1 }, people: "ignored" });
  assert.deepStrictEqual([r.photo.by, r.photo.filter], ["me", "noir"]);
  assert.throws(() => keep(A, r.photo.id, true), /other person decides/, "the taker can't approve their own photo");
  const id = r.photo.id;
  assert.strictEqual(call("date_room_get", B, { date_id: D6 }).photo.by, "them", "B is asked");
  assert.throws(() => photo(B, {}), /Wait for the answer/, "one at a time");
  r = keep(B, id, false);
  assert.strictEqual(r.photo, undefined);
  assert.deepStrictEqual(call("date_room_get", A, { date_id: D6 }).photo_result, { id, kept: false }, "A sees it wasn't saved");
  assert.strictEqual(photos(A, B).length, before, "one declines: not saved");
  assert.throws(() => photo(A, {}), /every few seconds/);
  later(5000);
  move(A, { x: -0.55, z: -4.05, yaw: 0, pose: "sit", emote: "peace" });
  move(B, { x: 0.55, z: -4.05, yaw: 0, pose: "sit", emote: "laugh" });
  const id2 = photo(B, { filter: "<b>", cam: { x: 99, y: 1.5, z: -6, yaw: 0, pitch: 0 } }).photo.id;
  keep(A, id2, true);
  const mine = photos(A, B);
  assert.strictEqual(mine.length, before + 1, "both agreed: saved");
  assert.deepStrictEqual(photos(B, A).map((e) => e.data.id), mine.map((e) => e.data.id), "in both books");
  const shot = mine[0].data;
  assert.strictEqual(shot.filter, "none", "unknown filter dropped");
  assert.strictEqual(shot.cam.x, 13, "camera kept near the roof");
  assert.deepStrictEqual(shot.people.map((p) => [p.id, p.spot.pose, p.spot.emote]), [[B, "sit", "laugh"], [A, "sit", "peace"]]);
  assert.throws(() => call("memory_book", C, { with: A }), /Not found/, "only the pair");
  assert.throws(() => keep(B, id2, true), /isn't waiting/);
  call("connection_remove", A, { target: B });
  assert.strictEqual(nk.storageRead([{ collection: "memories", key: sandbox.socPairKey(A, B), userId: SYS }]).length, 0,
    "AC4: removing the connection deletes the photos with the book");
  nk.storageWrite([   // connect them again for the next test
    { collection: "social", key: "connections", userId: A, value: { ids: [B], meta: {} } },
    { collection: "social", key: "connections", userId: B, value: { ids: [A], meta: {} } },
  ]);
});

test("DATE-006: each spot keeps people inside its own area", () => {
  const D7 = "77777777-8888-9999-0000-111111111111";
  nk.storageWrite([{ collection: "dates", key: D7, userId: SYS, value: { id: D7, a: A, b: B, spot: "ferris_wheel", at: sandbox.__now, status: "scheduled" } }]);
  const move = (uid, body) => call("date_room_move", uid, Object.assign({ date_id: D7 }, body));
  later(300);
  move(A, { x: 5, z: -5, pose: "sit" });
  later(300);
  const r = move(B, { x: 0, z: 0.55 });
  assert.deepStrictEqual([r.them_at.x, r.them_at.z], [1.05, -0.85], "inside the cabin");
  const D8 = "88888888-9999-0000-1111-222222222222";
  nk.storageWrite([{ collection: "dates", key: D8, userId: SYS, value: { id: D8, a: A, b: B, spot: "night_market", at: sandbox.__now, status: "scheduled" } }]);
  later(300);
  call("date_room_move", A, { date_id: D8, x: 9, z: 13 });
  later(300);
  assert.deepStrictEqual(call("date_room_move", B, { date_id: D8, x: 0, z: 0 }).them_at.x, 2.6, "the market lane is narrow but long");
});

test("DATE-005 duo challenges: split clues, one shared score, quit any time, nothing by chance", () => {
  const D9 = "99999999-0000-1111-2222-333333333333";
  nk.storageWrite([{ collection: "dates", key: D9, userId: SYS, value: { id: D9, a: A, b: B, spot: "bonfire", at: sandbox.__now, status: "scheduled" } }]);
  const c = (name, uid, body) => call("date_challenge_" + name, uid, Object.assign({ date_id: D9 }, body || {}));
  later(300);
  call("date_room_join", A, { date_id: D9 });
  assert.throws(() => c("start", A, { kind: "escape" }), /both need to be here/);
  call("date_room_join", B, { date_id: D9 });
  assert.throws(() => c("start", A, { kind: "poker" }), /Pick a challenge/);
  // Escape room: each sees half the clues; together they make the answer.
  let ra = c("start", A, { kind: "escape" }).challenge;
  let rb = call("date_room_get", B, { date_id: D9 }).challenge;
  assert.strictEqual(ra.id, rb.id);
  assert.strictEqual(ra.clues.length, 2);
  assert.strictEqual(rb.clues.length, 2);
  assert.notDeepStrictEqual(ra.clues, rb.clues, "different halves");
  assert.strictEqual(JSON.stringify(ra).indexOf("answer"), -1, "the answer never leaves the server");
  assert.throws(() => c("start", B, { kind: "lights" }), /Finish or quit/);
  const solve = (va, vb) => {
    const all = [va.clues[0], vb.clues[0], va.clues[1], vb.clues[1]];
    if (va.stage === 0) return all.map((t) => { const m = t.match(/is (\d+) \+ (\d+)/); return String(+m[1] + +m[2]); }).join("");
    return all.map((t) => (t.match(/is the (\w+)\./) || t.match(/Cut the (\w+) wire/))[1]).join(",");
  };
  let r = c("act", B, { answer: "0000" }).challenge;
  assert.strictEqual(r.wrong, 1);
  for (let stage = 0; stage < 3; stage++) {
    ra = call("date_room_get", A, { date_id: D9 }).challenge;
    rb = call("date_room_get", B, { date_id: D9 }).challenge;
    r = c("act", stage % 2 ? A : B, { answer: solve(ra, rb) }).challenge;
  }
  assert.strictEqual(r.state, "done");
  assert.strictEqual(r.score, 80 + 100 + 100, "one wrong try costs 20 on that lock");
  assert.strictEqual(call("date_room_get", A, { date_id: D9 }).challenge.score, 280, "the same score for both");
  // Tin cans: each plays a run; hits add up to one score; a second report is refused; impossible hits count as 0.
  r = c("start", B, { kind: "cans" }).challenge;
  assert.strictEqual(r.count, 20);
  c("act", A, { hits: 14 });
  assert.throws(() => c("act", A, { hits: 20 }), /had your turn/);
  r = c("act", B, { hits: 99 }).challenge;
  assert.deepStrictEqual([r.state, r.score, r.my_hits, r.their_hits], ["done", 140, 0, 14]);
  // Lights: each presses only their own half; solving it needs both.
  r = c("start", A, { kind: "lights" }).challenge;
  assert.deepStrictEqual(r.cols, [0, 1]);
  assert.throws(() => c("act", A, { cell: 2 }), /partner's side/);
  assert.deepStrictEqual(call("date_room_get", B, { date_id: D9 }).challenge.cols, [2, 3]);
  const before = r.grid.slice();
  r = c("act", A, { cell: 1 }).challenge;
  assert.notDeepStrictEqual(r.grid, before);
  assert.strictEqual(r.grid[2], before[2] ^ 1, "my press reaches into their half: you need each other");
  // Quit: either person, any time.
  r = c("quit", B).challenge;
  assert.strictEqual(r.state, "quit");
  assert.strictEqual(c("start", B, { kind: "lights" }).challenge.state, "on", "a new one can start after a quit");
  const book = call("memory_book", A, { with: B }).entries.filter((e) => e.type === "challenge");
  assert.deepStrictEqual(book.slice(0, 2).map((e) => [e.data.kind, e.data.score]), [["cans", 140], ["escape", 280]], "finished ones go in the Memory Book");
  call("date_end", A, { date_id: D9 });
  assert.throws(() => c("act", B, { cell: 0 }), /No challenge is running/, "End date stops everything");
});

test("lights out never starts already solved", () => {
  for (let s = 1; s < 30; s++) {
    const g = clone(sandbox.socLightsGrid(sandbox.socSeeded(s)));
    assert.ok(g.some((x) => x === 1));
  }
});

test("DATE-007 gentle interactions: only when both switched on, off stops them at once, partner's switch stays private", () => {
  const DG = "12121212-3434-5656-7878-909090909090";
  nk.storageWrite([{ collection: "dates", key: DG, userId: SYS, value: { id: DG, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } }]);
  const move = (uid, body) => call("date_room_move", uid, Object.assign({ date_id: DG }, body));
  const gentle = (uid, on) => call("date_room_gentle", uid, { date_id: DG, on });
  later(300);
  move(A, { x: 0, z: 0, emote: "hold_hands" });
  later(300);
  let r = move(B, { x: 1.0, z: 0 });
  assert.strictEqual(r.them_at.emote, "", "off by default: not stored");
  assert.deepStrictEqual(r.gentle, { me: false, on: false });
  r = gentle(A, true);
  assert.deepStrictEqual(r.gentle, { me: true, on: false }, "one switch alone does nothing");
  assert.deepStrictEqual(call("date_room_get", B, { date_id: DG }).gentle, { me: false, on: false }, "B isn't told A switched on (no pressure)");
  later(300);
  move(A, { x: 0, z: 0, emote: "hold_hands" });
  assert.strictEqual(call("date_room_get", B, { date_id: DG }).them_at.emote, "", "still needs both");
  gentle(B, true);
  later(300);
  move(A, { x: 0, z: 0, emote: "hold_hands" });
  r = call("date_room_get", B, { date_id: DG });
  assert.deepStrictEqual([r.gentle.on, r.them_at.emote], [true, "hold_hands"], "both on: it plays");
  later(300);
  move(B, { x: 1.0, z: 0, emote: "hold_hands" });
  gentle(B, false);
  r = call("date_room_get", A, { date_id: DG });
  assert.deepStrictEqual([r.gentle.on, r.them_at.emote], [false, ""], "B switched off: stops at once");
  assert.strictEqual(call("date_room_get", B, { date_id: DG }).them_at.emote, "", "A's hold stops too");
  later(300);
  assert.strictEqual(move(A, { x: 0, z: 0, emote: "wave" }).them_at.emote, "", "ordinary emotes are unaffected");
  assert.strictEqual(call("date_room_get", B, { date_id: DG }).them_at.emote, "wave");
});

test("a block closes the room", () => {
  const D3 = "33333333-4444-5555-6666-777777777777";
  nk.storageWrite([{ collection: "dates", key: D3, userId: SYS, value: { id: D3, a: A, b: B, spot: "rooftop", at: sandbox.__now, status: "scheduled" } }]);
  call("block_player", A, { target: B });
  assert.throws(() => call("date_room_get", B, { date_id: D3 }), /Date not found/);
});

console.log("SOCIAL DATE ROOM TESTS done (" + passed + ")");
