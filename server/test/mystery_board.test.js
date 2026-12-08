// SYS-M5 (server part): evidence board storage and votes. Members only (AC1), secured clues only (AC2), text safety and
// limits (AC3), the agreement rule (AC4), removed/blocked members (AC7), live notifications, read-only closed boards.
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
const huntPlay = (players) => server("match_result", { match_id: "ch" + (++mid), mode: "clue_hunt", teams: 6, duration_s: 960, players });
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
const pings = [];
nk.notificationSend = (userId, subject, content, code, sender, persistent) => pings.push({ userId, subject, content: plain(content), code, sender, persistent });
const online = (...ids) => ids.forEach((id) => sandbox.socWrite(nk, id, "presence", { status: "online", lastSeen: sandbox.__now }));

const id = sandbox.mysCaseForMatch(nk, "board-0001", "mehra_ledger");
const c = caseOf(id);
const AB = sandbox.mysPairGroupId(A, B);
const realIds = c.clues.filter((x) => !x.herring).map((x) => x.clueId);
huntMatch(id, [P(A, 0, { group_id: AB }), P(B, 0, { group_id: AB }), P(C, 1, { group_id: sandbox.mysPairGroupId(C, D) }), P(D, 1, { group_id: sandbox.mysPairGroupId(C, D) })], [
  { type: "clue_secured", clue_id: realIds[0], group_id: AB, by: A },
  { type: "clue_secured", clue_id: realIds[1], group_id: AB, by: B },
  { type: "clue_secured", clue_id: realIds[2], group_id: AB, by: B },
]);
const get = (uid) => call("board_get", uid, { case_id: id });
const upd = (uid, ops) => call("board_update", uid, { case_id: id, ops });

test("AC1: only the group's members can read or change the board", () => {
  const b = get(A);
  assert.strictEqual(b.group_id, AB);
  assert.deepStrictEqual(b.members.map((m) => m.user_id).sort(), [A, B].sort());
  // C is in another group of the same case: C only ever gets C's own group's board.
  const other = get(C);
  assert.deepStrictEqual([other.group_id, other.cards.length], [sandbox.mysPairGroupId(C, D), 0]);
  upd(C, [{ op: "strike", slot: "WHO", candidate: "dev" }]);
  assert.deepStrictEqual(get(A).strikes, {}, "another group's change never reaches this board");
  fails("board_get", E, { case_id: id }, /not in a group/);
  fails("board_update", E, { case_id: id, ops: [{ op: "strike", slot: "WHO", candidate: "dev" }] }, /not in a group/);
  noSecrets("board", b);
  assert.deepStrictEqual(b.sheet.slots.map((s) => s.id), ["WHO", "WHERE", "WHEN", "HOW"]);
});

test("AC2: only secured clues are cards, with text from the server, who secured it and in which match", () => {
  const b = get(B);
  assert.deepStrictEqual(b.cards.map((x) => x.clueId).sort(), realIds.slice(0, 3).sort());
  for (const card of b.cards) {
    assert.strictEqual(card.text, c.clues.find((x) => x.clueId === card.clueId).text.en);
    assert.ok(card.secured_by && [A, B].includes(card.secured_by.user_id) && card.secured_by.username.startsWith("sleuth"));
    assert.ok(/^ch\d+$/.test(card.match_id));
  }
  const notMine = c.clues.find((x) => !realIds.slice(0, 3).includes(x.clueId)).clueId;
  fails("board_update", A, { case_id: id, ops: [{ op: "move", clue_id: notMine, x: 1, y: 1 }] }, /isn't on your board/);
  fails("board_update", A, { case_id: id, ops: [{ op: "line_add", a: realIds[0], b: notMine, label: "time" }] }, /isn't on your board/);
});

test("cards move (last write wins, clamped), lines link cards, strikes mark the sheet; every change pings the others", () => {
  const before = get(A).rev;
  pings.length = 0;
  upd(A, [{ op: "move", clue_id: realIds[0], x: 100, y: 120 }]);
  const b = upd(B, [{ op: "move", clue_id: realIds[0], x: 99999, y: -5 }]);
  assert.deepStrictEqual([b.cards.find((x) => x.clueId === realIds[0]).x, b.cards.find((x) => x.clueId === realIds[0]).y], [4000, 0]);
  assert.strictEqual(b.rev, before + 2);
  assert.deepStrictEqual(pings.map((p) => [p.userId, p.code, p.persistent, p.content.case_id]), [[B, 120, false, id], [A, 120, false, id]], "the other member, never yourself");
  const l = upd(A, [{ op: "line_add", a: realIds[0], b: realIds[1], label: "same_person", text: "both mention the ferry" }]);
  assert.deepStrictEqual(l.lines.map((x) => [x.label, x.text]), [["same_person", "both mention the ferry"]]);
  fails("board_update", A, { case_id: id, ops: [{ op: "line_add", a: realIds[0], b: realIds[1], label: "random" }] }, /Bad request/);
  fails("board_update", A, { case_id: id, ops: [{ op: "line_add", a: realIds[0], b: realIds[0], label: "time" }] }, /isn't on your board/);
  const s = upd(B, [{ op: "strike", slot: "WHO", candidate: "dev" }, { op: "strike", slot: "WHEN", candidate: "t21" }, { op: "strike", slot: "WHEN", candidate: "t21", on: false }]);
  assert.deepStrictEqual(s.strikes, { WHO: ["dev"], WHEN: [] });
  fails("board_update", B, { case_id: id, ops: [{ op: "strike", slot: "WHO", candidate: "nobody" }] }, /Bad request/);
  const gone = upd(B, [{ op: "line_remove", id: l.lines[0].id }]);
  assert.strictEqual(gone.lines.length, 0);
  fails("board_update", B, { case_id: id, ops: [] }, /Bad request/);
});

test("AC3: notes and line texts pass text safety; 140 characters; at most 60 notes; you remove only your own", () => {
  const n = upd(A, [{ op: "note_add", text: "Call me on 9876543210, the ink is wet", x: 10, y: 10 }]);
  const note = n.notes[n.notes.length - 1];
  assert.ok(note.text.includes("[contact info hidden]") && !note.text.includes("9876543210"), "contact details hidden");
  assert.deepStrictEqual([note.mine, note.former, note.by.user_id], [true, false, A]);
  assert.ok(upd(A, [{ op: "note_add", text: "this bastard lied", x: 0, y: 0 }]).notes.pop().text.indexOf("bastard") < 0, "slur masked");
  fails("board_update", A, { case_id: id, ops: [{ op: "note_add", text: "i know where you live", x: 0, y: 0 }] }, /can't be posted/);
  fails("board_update", A, { case_id: id, ops: [{ op: "note_add", text: "x".repeat(141) }] }, /too long/);
  fails("board_update", A, { case_id: id, ops: [{ op: "note_add", text: "   " }] }, /Write something/);
  fails("board_update", A, { case_id: id, ops: [{ op: "line_add", a: realIds[0], b: realIds[1], label: "time", text: "y".repeat(41) }] }, /too long/);
  fails("board_update", B, { case_id: id, ops: [{ op: "note_remove", id: note.id }] }, /only remove your own/);
  assert.strictEqual(get(B).notes.find((x) => x.id === note.id).mine, false);
  let count = get(A).notes.length;
  while (count < 60) {
    const ops = [];
    for (let i = 0; i < 20 && count < 60; i++, count++) ops.push({ op: "note_add", text: "note " + count, x: 1, y: 1 });
    upd(B, ops);
  }
  fails("board_update", A, { case_id: id, ops: [{ op: "note_add", text: "one more" }] }, /board is full/);
  upd(A, [{ op: "note_remove", id: note.id }]);
  assert.strictEqual(get(A).notes.length, 59);
});

test("board_update is rate limited (60 a minute)", () => {
  later(61000);
  for (let i = 0; i < 60; i++) upd(A, [{ op: "move", clue_id: realIds[0], x: i, y: i }]);
  fails("board_update", A, { case_id: id, ops: [{ op: "move", clue_id: realIds[0], x: 1, y: 1 }] }, /Too many changes/);
  later(61000);
});

test("AC4 duo: one proposal at a time; both must agree; a 'no' cancels; proposals end after 2 minutes", () => {
  const wrong = wrongAnswer(c, 1);
  const p = call("board_propose", A, { case_id: id, answer: wrong });
  assert.deepStrictEqual([p.proposal.by, p.proposal.votes[A], p.proposal.expires - p.proposal.at], [A, true, 120000]);
  assert.ok(!("result" in p), "one yes is not enough for a duo");
  fails("board_propose", B, { case_id: id, answer: c.truth }, /already an answer waiting/);
  fails("board_propose", A, { case_id: id, answer: { WHO: "dev" } }, /one answer for every question/);
  const no = call("board_vote", B, { case_id: id, proposal_id: p.proposal.id, yes: false });
  assert.strictEqual(no.proposal, null, "a no cancels in a duo");
  fails("board_vote", B, { case_id: id, proposal_id: p.proposal.id, yes: true }, /vote has ended/);
  const p2 = call("board_propose", B, { case_id: id, answer: wrong });
  later(121000);
  fails("board_vote", A, { case_id: id, proposal_id: p2.proposal.id, yes: true }, /vote has ended/);
  assert.strictEqual(get(A).proposal, null, "an old proposal disappears");
  const p3 = call("board_propose", B, { case_id: id, answer: wrong });
  const v = call("board_vote", A, { case_id: id, proposal_id: p3.proposal.id, yes: true });
  assert.deepStrictEqual([v.result.status, v.result.right, v.result.attempts_left, v.proposal], ["open", 1, 2, null]);
  assert.strictEqual(v.attempts_left, 2, "the board shows the new count");
  noSecrets("board after a wrong answer", v);
  assert.ok(logs.some((l) => /board agreed after \d+ s/.test(l)), "telemetry: agreement time");
  // A Clue Hunt group must play another match before voting again (an agreed answer is never lost).
  later(10000);
  fails("board_propose", A, { case_id: id, answer: c.truth }, /Play another match/);
  fails("mystery_accuse", A, { case_id: id, answer: c.truth }, /Agree on the answer on your board first/);
});

test("AC4 solved through the board: answer shown, board read-only", () => {
  later(10000);
  huntPlay([P(A, 0), P(E, 1)]);
  const p = call("board_propose", A, { case_id: id, answer: c.truth });
  const v = call("board_vote", B, { case_id: id, proposal_id: p.proposal.id, yes: true });
  assert.deepStrictEqual([v.result.status, v.status, v.result.reward.reason], ["solved", "solved", ""], "3 secured clues: rewarded");
  assert.strictEqual(v.answer.WHO.id, c.truth.WHO);
  fails("board_update", A, { case_id: id, ops: [{ op: "move", clue_id: realIds[0], x: 1, y: 1 }] }, /read-only/);
  fails("board_propose", A, { case_id: id, answer: c.truth }, /read-only/);
});

test("AC4 squad/crew: a majority of the members online now", () => {
  const sid = sandbox.mysCaseForMatch(nk, "board-0002", "pier4_breakin");
  const sc = caseOf(sid);
  const party = "eeeeeeee-0000-0000-0000-000000000009";
  sandbox.mysGroupJoin(nk, sc, party, [C, D, E, F], "", sandbox.__now);
  online(C, D);                                   // E and F are offline
  later(10000);
  const p = call("board_propose", C, { case_id: sid, answer: wrongAnswer(sc, 0) });
  assert.ok(!("result" in p), "1 of 2 online is not a majority");
  const no = call("board_vote", E, { case_id: sid, proposal_id: p.proposal.id, yes: false });
  assert.ok(no.proposal, "in a bigger group a 'no' is just a vote");
  const v = call("board_vote", D, { case_id: sid, proposal_id: p.proposal.id, yes: true });
  assert.strictEqual(v.result.status, "open", "2 yes of the 2 members online → accused");
  assert.strictEqual(v.result.right, 0);
});

test("AC7: a blocked member leaves the board at once; their notes stay as 'former member'; moderation can hide a note", () => {
  const bid = sandbox.mysCaseForMatch(nk, "board-0003", "stopped_clock");
  const bc = caseOf(bid);
  const g = sandbox.mysPairGroupId(E, F);
  huntMatch(bid, [P(E, 0, { group_id: g }), P(F, 0, { group_id: g })], [{ type: "clue_secured", clue_id: bc.clues[0].clueId, group_id: g, by: F }]);
  later(70000);
  const n = call("board_update", F, { case_id: bid, ops: [{ op: "note_add", text: "check the fuse room", x: 5, y: 5 }] });
  const noteId = n.notes[0].id;
  call("block_player", E, { target: F });
  fails("board_get", F, { case_id: bid }, /not in a group/);
  const b = call("board_get", E, { case_id: bid });
  assert.deepStrictEqual(b.members.map((m) => m.user_id), [E]);
  assert.deepStrictEqual([b.notes[0].former, b.notes[0].by, b.notes[0].text], [true, null, "check the fuse room"]);
  assert.strictEqual(b.cards[0].secured_by, null, "a former member isn't named on cards either");
  assert.strictEqual(sandbox.mysBoardHideNote(nk, bid, g, noteId), true);
  assert.strictEqual(call("board_get", E, { case_id: bid }).notes.length, 0, "hidden by moderation");
  // E is now alone: a solo player accuses directly.
  later(10000);
  assert.strictEqual(call("mystery_accuse", E, { case_id: bid, answer: bc.truth }).status, "solved");
});

test("a closed case's board is read-only and shows the answer and missed clues", () => {
  const xid = sandbox.mysCaseForMatch(nk, "board-0004", "mehra_ledger");
  const xc = caseOf(xid);
  sandbox.mysGroupJoin(nk, xc, "solo_board", [D], "", sandbox.__now);
  for (let i = 0; i < 3; i++) {
    later(10000);
    if (i > 0) huntPlay([P(D, 0), P(A, 1)]);
    call("mystery_accuse", D, { case_id: xid, answer: wrongAnswer(xc, 0) });
  }
  const b = call("board_get", D, { case_id: xid });
  assert.deepStrictEqual([b.status, b.answer.HOW.id, b.missed.length], ["closed", xc.truth.HOW, xc.clues.length]);
  fails("board_update", D, { case_id: xid, ops: [{ op: "note_add", text: "hm" }] }, /read-only/);
});

test("Round 11c: a Report on a board note files a normal report with source board_note", () => {
  const b = call("board_get", A, { case_id: id });
  const note = b.notes.find((n) => n.by && n.by.user_id === A) || upd(A, [{ op: "note_add", text: "rafiq did it at nine", x: 5, y: 5 }]).notes.pop();
  fails("mystery_note_report", B, { case_id: id, note_id: note.id, category: "spam?" }, /report reason/);
  fails("mystery_note_report", A, { case_id: id, note_id: note.id, category: "harassment" }, /Bad request/, "not your own note");
  fails("mystery_note_report", E, { case_id: id, note_id: note.id, category: "harassment" }, /not in a group|No such case|group/);
  const r = call("mystery_note_report", B, { case_id: id, note_id: note.id, category: "harassment" });
  const rep = plain(nk.storageRead([{ collection: "reports", key: r.id, userId: SYS }])[0].value);
  assert.deepStrictEqual([rep.source, rep.case_id, rep.target, rep.reporter, rep.note, rep.status], ["board_note", id, A, B, note.text, "open"]);
  assert.strictEqual(call("mystery_note_report", B, { case_id: id, note_id: note.id, category: "harassment" }).duplicate, true);
});

test("Round 11c: mystery_my_cases lists every case of the player, newest first", () => {
  const mine = call("mystery_my_cases", A, {}).cases;
  assert.ok(mine.length >= 1);
  const c = mine.find((x) => x.case_id === id);
  assert.deepStrictEqual(Object.keys(c).sort(), ["at", "case_id", "group_id", "mode", "of", "secured", "status", "title"]);
  assert.deepStrictEqual([c.group_id, c.mode, c.title, c.secured, c.of], [AB, "clue_hunt", "The Mehra Ledger", 3, 4]);
  for (let i = 1; i < mine.length; i++) assert.ok(mine[i - 1].at >= mine[i].at);
  assert.deepStrictEqual(call("mystery_my_cases", u(77), {}).cases, []);
  noSecrets("my cases", mine);
});

console.log(`mystery board: ${passed} tests passed`);
