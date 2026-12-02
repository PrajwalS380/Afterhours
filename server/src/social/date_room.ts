// Date Night session state (Agent B task B-35, DATE-002/004/005). Decision D-145.
//
// A live "room" for one date, kept on the server so both phones see the same thing:
//   date_room_join   {date_id}            → room (below)      I'm here (also a heartbeat: call every few seconds)
//   date_room_get    {date_id}            → room
//   date_room_next   {date_id}            → room              only the person whose turn it is; the turn passes over
//   date_room_answer {date_id, choice}    → room              this-or-that: 0, 1 (or 2); revealed when both answered
//   room = {date_id, state: "waiting" | "live" | "ended", present: {me, them}, turn: "me" | "them",
//           card: {id, deck, type, text, options?}, round, answers: {me, them} | null, ended_reason?}
//
// Rules:
//   • Only the two people on the date, never across a block. "End date" (date_end, B-14) always wins: the room is over.
//   • Both present = seen in the last 20 seconds. Nobody there for 2 minutes → the date ends by itself ("empty").
//   • Turns are checked by the server: only the person whose turn it is can move to the next card.
//   • This-or-that answers stay hidden until both have answered, then both see both at the same moment.
//   • Cards come from the same decks as date_prompts (reveal level, switched-off cards respected), in one shared order.

const ROOM_PRESENT_MS = 20 * 1000;
const ROOM_EMPTY_MS = 2 * 60 * 1000;

// "Chai or coffee?" → ["Chai", "coffee"]; "Introvert, extrovert, or depends on the day?" → three options.
function socCardOptions(text: string): string[] {
  const t = text.replace(/\?\s*$/, "").replace(/\s+—\s+ya\s+/i, " or ").replace(/\s+ya\s+/i, " or ");
  const list = /,\s+or\s+/i.test(t);              // "A, B, or C": commas separate options only in a list like this
  const parts = (list ? t.replace(/,\s+or\s+/i, ", ").split(/,\s+/) : t.split(/\s+or\s+/i))
    .map(function (p) { return p.replace(/^\s+|\s+$/g, ""); }).filter(function (p) { return p !== ""; });
  return parts.length >= 2 && parts.length <= 3 ? parts : ["This", "That"];
}

function socRoomDate(nk: nkruntime.Nakama, me: string, payload: string): { [key: string]: any } {
  const id = String(parseJson(payload).date_id || "");
  const found = /^[0-9a-f-]{36}$/.test(id) ? nk.storageRead([{ collection: DATES, key: id, userId: SYSTEM_USER }]) : [];
  const d = found.length > 0 ? socPlain(found[0].value) : null;
  if (!d || (d.a !== me && d.b !== me) || isBlocked(nk, String(d.a), String(d.b))) {
    throw socError("Date not found.", 5);
  }
  return d;
}

// Ends an empty room (nobody seen for 2 minutes after it went live). Changes `d` in place; true if it changed.
function socRoomTidy(d: { [key: string]: any }, now: number): boolean {
  const r = d.room;
  if (!r || d.status === "ended") {
    return false;
  }
  const seen = r.seen || {};
  const last = Math.max(Number(seen[d.a] || 0), Number(seen[d.b] || 0));
  if (last > 0 && now - last > ROOM_EMPTY_MS) {
    d.status = "ended";
    d.endedBy = "";
    d.endedAt = now;
    d.ended_reason = "empty";
    return true;
  }
  return false;
}

function socRoomView(nk: nkruntime.Nakama, d: { [key: string]: any }, me: string): { [key: string]: any } {
  const now = socNow();
  const other = d.a === me ? d.b : d.a;
  const r = d.room || {};
  const seen = r.seen || {};
  const present = { me: now - Number(seen[me] || 0) < ROOM_PRESENT_MS, them: now - Number(seen[other] || 0) < ROOM_PRESENT_MS };
  const out: { [key: string]: any } = { date_id: d.id, state: d.status === "ended" ? "ended" : present.me && present.them ? "live" : "waiting",
    present: present, round: Number(r.round || 0) };
  if (d.status === "ended") {
    out.ended_reason = d.ended_reason === "empty" ? "empty" : "ended";   // never who or why
    return out;
  }
  const cards = socDateCards(nk, d, me);
  if (cards.length > 0) {
    const c = cards[Number(r.round || 0) % cards.length];
    const card: { [key: string]: any } = { id: c.id, deck: c.deck, type: c.type, text: c.text };
    if (c.type === "this_or_that") {
      card.options = socCardOptions(String(c.text));
    }
    out.card = card;
  }
  out.turn = String(r.turn || d.a) === me ? "me" : "them";
  const ans = r.answers || {};
  const mine = ans[me];
  const theirs = ans[other];
  if (mine !== undefined && theirs !== undefined) {
    out.answers = { me: mine, them: theirs };      // both in: both see both at the same moment
  } else {
    out.answers = { me: mine === undefined ? null : mine, them: theirs === undefined ? null : "hidden" };
  }
  return out;
}

// Applies `edit` to the date (with the room) and returns the room as `me` sees it.
function socRoomEdit(nk: nkruntime.Nakama, d: { [key: string]: any }, me: string, edit: (v: { [key: string]: any }) => string): { [key: string]: any } {
  let problem = "";
  const now = socNow();
  socEditIfExistsIn(nk, DATES, SYSTEM_USER, String(d.id), function (v) {
    problem = "";
    v.room = v.room && typeof v.room === "object" ? v.room : { round: 0, turn: v.a, seen: {}, answers: {} };
    socRoomTidy(v, now);
    problem = edit(v);
  });
  if (problem !== "") {
    throw socError(problem, problem.indexOf("turn") >= 0 ? 9 : 3);
  }
  const f = nk.storageRead([{ collection: DATES, key: String(d.id), userId: SYSTEM_USER }]);
  return socRoomView(nk, socPlain(f[0].value), me);
}

function rpcDateRoomJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    if (v.status === "ended") {
      return "";
    }
    v.room.seen = v.room.seen || {};
    v.room.seen[me] = socNow();
    return "";
  }));
}

function rpcDateRoomGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const d = socRoomDate(nk, me, payload);
  if (socRoomTidy(d, socNow())) {
    return JSON.stringify(socRoomEdit(nk, d, me, function () { return ""; }));   // store the auto-end
  }
  return JSON.stringify(socRoomView(nk, d, me));
}

function rpcDateRoomNext(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    if (v.status === "ended") {
      return "This date has ended.";
    }
    if (String(v.room.turn || v.a) !== me) {
      return "It's their turn to pick the next card.";
    }
    v.room.round = Number(v.room.round || 0) + 1;
    v.room.turn = v.a === me ? v.b : v.a;
    v.room.answers = {};
    return "";
  }));
}

function rpcDateRoomAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  const choice = Math.floor(Number(parseJson(payload).choice));
  const view = socRoomView(nk, d, me);
  const card = view.card || {};
  if (card.type !== "this_or_that" || !(choice >= 0 && choice < (card.options || []).length)) {
    throw socError("Pick one of the answers.", 3);
  }
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    if (v.status === "ended") {
      return "This date has ended.";
    }
    v.room.answers = v.room.answers || {};
    if (v.room.answers[me] === undefined) {
      v.room.answers[me] = choice;                 // an answer can't be changed after it's in
    }
    return "";
  }));
}
