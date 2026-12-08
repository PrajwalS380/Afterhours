// Evidence board storage and votes (SYS-M5, server part). Decisions D-52, D-153.
// One board per case per group, readable and writable only by the group's current members (AC1).
//
//   board_get {case_id}  → {case_id, group_id, rev, status, of, attempts_left, cooldown_until, wait_for_match,
//                           sheet: {title, story, slots: [{id, label, candidates: [{id, name}]}]},
//                           cards: [{clueId, kind, text, secured_by: {user_id, username} | null, match_id, x, y}],
//                           lines: [{id, a, b, label, text}], notes: [{id, text, by: {user_id, username} | null,
//                           former, mine, at, x, y}], strikes: {WHO: [ids], …}, proposal: {id, by, answer, at,
//                           expires, votes: {user_id: true|false}} | null, members: [{user_id, username, online}],
//                           answer?, missed?}
//   board_update {case_id, ops: [...]} → the board. Ops (max 20 per call, 60 calls a minute):
//     {op: "move", clue_id, x, y}                  last write wins per card (x, y clamped to 0 … 4000)
//     {op: "line_add", a, b, label, text?}         label: same_person | same_place | time | contradicts; text ≤ 40
//     {op: "line_remove", id}
//     {op: "note_add", text, x, y}                 ≤ 140 characters, through text safety; at most 60 notes
//     {op: "note_remove", id}                      your own notes only
//     {op: "strike", slot, candidate, on}          the suspect sheet; the server doesn't judge strikes
//   board_propose {case_id, answer} → the board   one pending proposal at a time, open for 2 minutes
//   board_vote {case_id, proposal_id, yes} → the board (+ `result` when the accusation ran, SYS-M6)
//     Duo (2 members): both must agree; a "no" cancels. Bigger groups: a majority of members online now.
//     A solo player can just use mystery_accuse.
// Only SECURED clues are cards, with text from this server (AC2). Line texts and notes pass text_safety.ts (AC3).
// A removed or blocked member disappears from the board at once; their notes stay as "former member" (AC7) unless
// moderation hides them (mysBoardHideNote). A closed or solved case's board is read-only and shows the answer.
// Live updates: every change sends the other online members a Nakama notification (code 120, not stored)
// {case_id, rev}; the app then calls board_get.

declare namespace nkruntime {
  interface Nakama {
    notificationSend(userId: string, subject: string, content: { [key: string]: any }, code: number, senderId?: string, persistent?: boolean): void;
  }
}

const MYS_BOARDS = "mystery_board";
const MYS_BOARD_NOTES = 60;
const MYS_BOARD_LINES = 40;
const MYS_NOTE_LEN = 140;
const MYS_LINE_LEN = 40;
const MYS_PROPOSAL_MS = 2 * 60 * 1000;
const MYS_LINE_LABELS = ["same_person", "same_place", "time", "contradicts"];
const MYS_BOARD_CODE = 120;

function mysBoardKey(caseId: string, groupId: string): string {
  return caseId + "_" + groupId;
}

function mysClamp(n: any): number {
  const v = Math.round(Number(n));
  return isFinite(v) ? Math.max(0, Math.min(v, 4000)) : 0;
}

// Text a group member wrote: contact details hidden, slurs masked; anything flagged for review is refused here
// (a board is small and private, so we don't keep threats or sexual messages at all).
function mysBoardText(raw: any, max: number): string {
  const text = String(raw || "").replace(/\s+/g, " ").trim();
  if (text === "") {
    throw socError("Write something first.", 3);
  }
  if (text.length > max) {
    throw socError("That's too long.", 3);
  }
  const r = safetyCheck(text, { shieldContacts: true, filter: "standard" });
  if (r.review.length > 0) {
    throw socError("That note can't be posted.", 3);
  }
  return r.text;
}

function mysOnline(nk: nkruntime.Nakama, userId: string): boolean {
  try {
    return socPresenceFor(nk, userId).status !== "offline";
  } catch (e) {
    return false;
  }
}

function mysBoardFor(nk: nkruntime.Nakama, me: string, caseId: string): { c: any; t: MysTemplate; gid: string; a: { [key: string]: any } } {
  const found = mysLoadForMember(nk, me, caseId);
  const a = mysReadAttempts(nk, found.c.caseId, found.gid);
  if (!a || mysActiveMembers(a).indexOf(me) < 0) {
    throw socError("You're not in a group for this case.", 7);
  }
  return { c: found.c, t: found.t, gid: found.gid, a: a };
}

function mysBoardRead(nk: nkruntime.Nakama, caseId: string, gid: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: MYS_BOARDS, key: mysBoardKey(caseId, gid), userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

// The board as a member sees it.
function mysBoardView(nk: nkruntime.Nakama, me: string, f: { c: any; t: MysTemplate; gid: string; a: { [key: string]: any } },
  b: { [key: string]: any }, now: number): { [key: string]: any } {
  const lang = socLang();
  const a = f.a;
  const active = mysActiveMembers(a);
  const securedBy = a.securedBy || {};
  const ids: string[] = active.slice();
  for (const k in securedBy) {
    if (ids.indexOf(securedBy[k].by) < 0) { ids.push(securedBy[k].by); }
  }
  (b.notes || []).forEach(function (n: any) { if (ids.indexOf(n.by) < 0) { ids.push(n.by); } });
  const profiles = socProfiles(nk, ids);
  const person = function (id: string) {
    return active.indexOf(id) >= 0 && profiles[id] ? { user_id: id, username: String(profiles[id].username || "") } : null;
  };
  const pos = b.cards || {};
  const view = mysView(nk, f.t, f.c, a, lang, now);
  const pub = mysPublicCase(f.t, f.c.caseId, lang);
  const out: { [key: string]: any } = {
    case_id: f.c.caseId, group_id: f.gid, rev: Number(b.rev || 0), status: a.status, of: view.of,
    attempts_left: view.attempts_left, cooldown_until: view.cooldown_until, wait_for_match: view.wait_for_match,
    sheet: { title: pub.title, story: pub.story, slots: pub.slots },
    cards: (f.c.clues || []).filter(function (x: any) { return (a.secured || []).indexOf(x.clueId) >= 0; }).map(function (x: any, i: number) {
      const p = pos[x.clueId] || { x: 200 + 260 * i, y: 200 };
      const sb = securedBy[x.clueId] || {};
      const pc = mysPublicClue(x, lang);
      return { clueId: pc.clueId, kind: pc.kind, text: pc.text, secured_by: sb.by ? person(sb.by) : null,
        match_id: String(sb.match || ""), x: p.x, y: p.y };
    }),
    lines: (b.lines || []).map(function (l: any) { return { id: l.id, a: l.a, b: l.b, label: l.label, text: l.text || "" }; }),
    notes: (b.notes || []).filter(function (n: any) { return !n.hidden; }).map(function (n: any) {
      const who = person(n.by);
      return { id: n.id, text: n.text, by: who, former: who === null, mine: n.by === me, at: n.at, x: n.x, y: n.y };
    }),
    strikes: b.strikes || {},
    proposal: null,
    members: active.map(function (id) {
      return { user_id: id, username: profiles[id] ? String(profiles[id].username || "") : "", online: id === me || mysOnline(nk, id) };
    }),
  };
  const p = b.proposal;
  if (p && a.status === "open" && now < Number(p.expires) && active.indexOf(p.by) >= 0) {
    out.proposal = { id: p.id, by: p.by, answer: p.answer, at: p.at, expires: p.expires, votes: p.votes };
  }
  if (view.answer) {
    out.answer = view.answer;
  }
  if (view.missed) {
    out.missed = view.missed;
  }
  return out;
}

// Tells the other online members that the board changed (best effort; the app also refreshes on open).
function mysBoardPing(nk: nkruntime.Nakama, me: string, f: { c: any; a: { [key: string]: any } }, rev: number): void {
  const active = mysActiveMembers(f.a);
  for (let i = 0; i < active.length; i++) {
    if (active[i] === me) {
      continue;
    }
    try {
      nk.notificationSend(active[i], "board", { case_id: f.c.caseId, rev: rev }, MYS_BOARD_CODE, me, false);
    } catch (e) {
      // offline or no socket: they'll see it on the next board_get
    }
  }
}

function mysBoardEdit(nk: nkruntime.Nakama, me: string, f: { c: any; t: MysTemplate; gid: string; a: { [key: string]: any } },
  edit: (b: { [key: string]: any }) => void): { [key: string]: any } {
  if (f.a.status !== "open") {
    throw socError("This case is closed. The board is read-only now.", 9);
  }
  let saved: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: MYS_BOARDS, userId: SYSTEM_USER, key: mysBoardKey(f.c.caseId, f.gid), edit: function (b) {
    b.cards = b.cards || {};
    b.lines = b.lines || [];
    b.notes = b.notes || [];
    b.strikes = b.strikes || {};
    edit(b);
    b.rev = Number(b.rev || 0) + 1;
    saved = b;
  } }]);
  mysBoardPing(nk, me, f, Number(saved.rev));
  return saved;
}

function rpcBoardGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const f = mysBoardFor(nk, me, String(parseJson(payload).case_id || ""));
  return JSON.stringify(mysBoardView(nk, me, f, mysBoardRead(nk, f.c.caseId, f.gid), socNow()));
}

function rpcBoardUpdate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "board_update", 60, 60 * 1000, "Too many changes. Wait a moment.");
  const req = parseJson(payload);
  const f = mysBoardFor(nk, me, String(req.case_id || ""));
  const ops: any[] = socIsArray(req.ops) ? req.ops.slice(0, 20) : [];
  if (ops.length === 0) {
    throw socError("Bad request.", 3);
  }
  const secured: string[] = f.a.secured || [];
  // Check and clean every op BEFORE writing (text safety runs once, outside the storage retry loop).
  const clean: any[] = ops.map(function (o: any) {
    const op = String(o && o.op || "");
    if (op === "move") {
      if (secured.indexOf(String(o.clue_id)) < 0) { throw socError("That clue isn't on your board.", 3); }
      return { op: op, clue_id: String(o.clue_id), x: mysClamp(o.x), y: mysClamp(o.y) };
    }
    if (op === "line_add") {
      if (secured.indexOf(String(o.a)) < 0 || secured.indexOf(String(o.b)) < 0 || o.a === o.b) { throw socError("That clue isn't on your board.", 3); }
      if (MYS_LINE_LABELS.indexOf(String(o.label)) < 0) { throw socError("Bad request.", 3); }
      return { op: op, a: String(o.a), b: String(o.b), label: String(o.label),
        text: o.text === undefined || o.text === "" ? "" : mysBoardText(o.text, MYS_LINE_LEN) };
    }
    if (op === "line_remove" || op === "note_remove") {
      return { op: op, id: String(o.id || "") };
    }
    if (op === "note_add") {
      return { op: op, text: mysBoardText(o.text, MYS_NOTE_LEN), x: mysClamp(o.x), y: mysClamp(o.y) };
    }
    if (op === "strike") {
      const slot = f.t.slots.filter(function (s) { return s.id === String(o.slot); })[0];
      if (!slot || !slot.candidates.some(function (x) { return x.id === String(o.candidate); })) { throw socError("Bad request.", 3); }
      return { op: op, slot: slot.id, candidate: String(o.candidate), on: o.on !== false };
    }
    throw socError("Bad request.", 3);
  });
  const now = socNow();
  let problem = "";
  const b = mysBoardEdit(nk, me, f, function (v) {
    problem = "";
    for (let i = 0; i < clean.length && problem === ""; i++) {
      const o = clean[i];
      if (o.op === "move") {
        v.cards[o.clue_id] = { x: o.x, y: o.y };
      } else if (o.op === "line_add") {
        if (v.lines.length >= MYS_BOARD_LINES) { problem = "The board is full. Remove something first."; break; }
        v.lines.push({ id: nk.uuidv4(), a: o.a, b: o.b, label: o.label, text: o.text, by: me, at: now });
      } else if (o.op === "line_remove") {
        v.lines = v.lines.filter(function (l: any) { return l.id !== o.id; });
      } else if (o.op === "note_add") {
        if (v.notes.filter(function (n: any) { return !n.hidden; }).length >= MYS_BOARD_NOTES) { problem = "The board is full. Remove something first."; break; }
        v.notes.push({ id: nk.uuidv4(), by: me, text: o.text, at: now, x: o.x, y: o.y });
      } else if (o.op === "note_remove") {
        const n = v.notes.filter(function (x: any) { return x.id === o.id; })[0];
        if (n && n.by !== me) { problem = "You can only remove your own notes."; break; }
        v.notes = v.notes.filter(function (x: any) { return x.id !== o.id; });
      } else if (o.op === "strike") {
        const list: string[] = v.strikes[o.slot] || [];
        const at = list.indexOf(o.candidate);
        if (o.on && at < 0) { list.push(o.candidate); }
        if (!o.on && at >= 0) { list.splice(at, 1); }
        v.strikes[o.slot] = list;
      }
    }
    if (problem !== "") {
      throw socError(problem, 8);                  // nothing is written
    }
  });
  return JSON.stringify(mysBoardView(nk, me, f, b, now));
}

function rpcBoardPropose(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "board_propose", 10, 60 * 1000, "Too many tries. Wait a minute.");
  const req = parseJson(payload);
  const f = mysBoardFor(nk, me, String(req.case_id || ""));
  const answer = mysCheckAnswer(f.t, req.answer);
  const now = socNow();
  // No vote while the group must wait (SYS-M6 cooldowns), so an agreed answer is never lost.
  if (f.a.status === "open" && Number(f.a.cooldownUntil || 0) > now) {
    throw socError("Try again in {n} seconds.".replace("{n}", String(Math.ceil((Number(f.a.cooldownUntil) - now) / 1000))), 8);
  }
  if (f.a.status === "open" && Number(f.a.waitAfter || 0) > 0 && !mysPlayedSince(nk, f.a.members || [], Number(f.a.waitAfter))) {
    throw socError("Play another match before the next try.", 8);
  }
  const b = mysBoardEdit(nk, me, f, function (v) {
    const p = v.proposal;
    if (p && now < Number(p.expires) && mysActiveMembers(f.a).indexOf(p.by) >= 0) {
      throw socError("There's already an answer waiting for votes.", 8);
    }
    const votes: { [id: string]: boolean } = {};
    votes[me] = true;
    v.proposal = { id: nk.uuidv4(), by: me, answer: answer, at: now, expires: now + MYS_PROPOSAL_MS, votes: votes };
  });
  const out = mysBoardView(nk, me, f, b, now);
  const result = mysBoardMaybeAccuse(nk, logger, me, f, now);
  if (result) {
    out.result = result;
    return JSON.stringify(mysBoardAfterAccuse(nk, me, f, out, now));
  }
  return JSON.stringify(out);
}

function rpcBoardVote(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const f = mysBoardFor(nk, me, String(req.case_id || ""));
  const yes = req.yes === true;
  const now = socNow();
  const b = mysBoardEdit(nk, me, f, function (v) {
    const p = v.proposal;
    if (!p || p.id !== String(req.proposal_id || "") || now >= Number(p.expires)) {
      throw socError("That vote has ended.", 5);
    }
    if (!yes && (mysActiveMembers(f.a).length <= 2 || p.by === me)) {
      v.proposal = null;                         // duo: a "no" cancels; the proposer can always cancel
      return;
    }
    p.votes[me] = yes;
  });
  const out = mysBoardView(nk, me, f, b, now);
  const result = mysBoardMaybeAccuse(nk, logger, me, f, now);
  if (result) {
    out.result = result;
    return JSON.stringify(mysBoardAfterAccuse(nk, me, f, out, now));
  }
  return JSON.stringify(out);
}

// AC4: once the rule is met, the proposal is taken off the board (only one caller wins) and accused (SYS-M6).
function mysBoardMaybeAccuse(nk: nkruntime.Nakama, logger: nkruntime.Logger, me: string,
  f: { c: any; t: MysTemplate; gid: string; a: { [key: string]: any } }, now: number): { [key: string]: any } | null {
  const active = mysActiveMembers(f.a);
  let take: { [key: string]: any } | null = null;
  socUpdate(nk, [{ collection: MYS_BOARDS, userId: SYSTEM_USER, key: mysBoardKey(f.c.caseId, f.gid), edit: function (v) {
    take = null;
    const p = v.proposal;
    if (!p || now >= Number(p.expires)) {
      return;
    }
    const yes = active.filter(function (id) { return p.votes[id] === true; }).length;
    let agreed: boolean;
    if (active.length <= 2) {
      agreed = yes === active.length;            // duo (or solo): everyone
    } else {
      const online = active.filter(function (id) { return id === me || id === p.by || mysOnline(nk, id); }).length;
      agreed = yes * 2 > online;                 // squad / crew: a majority of members online now
    }
    if (agreed) {
      take = p;
      v.proposal = null;
      v.rev = Number(v.rev || 0) + 1;
    }
  } }]);
  if (!take) {
    return null;
  }
  const proposal = take as { [key: string]: any };
  logger.info("board agreed after " + Math.round((now - Number(proposal.at)) / 1000) + " s");   // telemetry: agreement time
  return mysAccuse(nk, logger, String(proposal.by), { c: f.c, t: f.t, gid: f.gid }, proposal.answer);
}

function mysBoardAfterAccuse(nk: nkruntime.Nakama, me: string, f: { c: any; t: MysTemplate; gid: string; a: { [key: string]: any } },
  out: { [key: string]: any }, now: number): { [key: string]: any } {
  const a = mysReadAttempts(nk, f.c.caseId, f.gid) || f.a;
  const fresh = mysBoardView(nk, me, { c: f.c, t: f.t, gid: f.gid, a: a }, mysBoardRead(nk, f.c.caseId, f.gid), now);
  fresh.result = out.result;
  mysBoardPing(nk, me, { c: f.c, a: a }, Number(fresh.rev));
  return fresh;
}

// AC7: someone blocked a group member → the blocked player leaves that group (they can't see the board any more).
// Called from socOnBlock. Their notes stay as "former member".
function mysOnBlock(nk: nkruntime.Nakama, blocker: string, blocked: string): void {
  try {
    const items: any[] = socRead(nk, blocker, "mystery_cases").items || [];
    for (let i = 0; i < items.length; i++) {
      socUpdate(nk, [{ collection: MYS_ATTEMPTS, userId: SYSTEM_USER, key: mysAttemptsKey(items[i].caseId, items[i].groupId), edit: function (v) {
        if (!v.caseId || (v.members || []).indexOf(blocked) < 0) {
          return;
        }
        v.members = v.members.filter(function (m: string) { return m !== blocked; });
        if ((v.removed || []).indexOf(blocked) < 0) {
          v.removed = (v.removed || []).concat([blocked]);
        }
      } }]);
    }
  } catch (e) {
    // a block always works, even if a case update fails
  }
}

// Moderation: hide a reported note (it then doesn't show, not even as "former member"). For the moderation tools.
function mysBoardHideNote(nk: nkruntime.Nakama, caseId: string, groupId: string, noteId: string): boolean {
  let hit = false;
  socUpdate(nk, [{ collection: MYS_BOARDS, userId: SYSTEM_USER, key: mysBoardKey(caseId, groupId), edit: function (v) {
    hit = false;
    (v.notes || []).forEach(function (n: any) { if (n.id === noteId) { n.hidden = true; hit = true; } });
  } }]);
  return hit;
}

// Round 11c (SYS-M5 safety row): "Report" on a board note files a normal report (the same reports store and mod
// screen as report_player) with source "board_note", the note text and the case id.
//   mystery_note_report {case_id, note_id, category} → {ok, id}
const MYS_NOTE_REPORT_CATEGORIES = ["harassment", "sexual_content", "hate", "scam", "underage", "impersonation", "other"];

function rpcMysteryNoteReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const category = String(req.category || "");
  if (MYS_NOTE_REPORT_CATEGORIES.indexOf(category) < 0) {
    throw socError("Pick a report reason.", 3);
  }
  const f = mysBoardFor(nk, me, String(req.case_id || ""));   // only members of the group see, so only they report
  const note = (mysBoardRead(nk, f.c.caseId, f.gid).notes || []).filter(function (n: any) { return n.id === String(req.note_id || ""); })[0];
  if (!note || note.by === me) {
    throw socError("Bad request.", 3);
  }
  const already = socRead(nk, me, "note_reports");
  if ((already.ids || []).indexOf(note.id) >= 0) {
    return JSON.stringify({ ok: true, duplicate: true });
  }
  socRateLimit(nk, me, "note_report", 20, SOC_DAY_MS, "You've sent a lot of reports today. Our team is on it — try again tomorrow.");
  const id = nk.uuidv4();
  const now = socNow();
  const urgent = category === "underage";
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
    id: id, reporter: me, target: String(note.by), category: category, priority: urgent ? "urgent" : "normal", matchId: "",
    note: String(note.text).substring(0, 500), source: "board_note", case_id: f.c.caseId, note_id: note.id, createdAt: now, status: "open" } }]);
  socUpdate(nk, [{ userId: me, key: "note_reports", edit: function (v) { v.ids = (socIsArray(v.ids) ? v.ids : []).concat([note.id]).slice(-200); } }]);
  if (urgent) {
    socUnderageSignal(nk, String(note.by), me, id);   // SAF-013 fast path, like report_player
  }
  return JSON.stringify({ ok: true, id: id });
}
