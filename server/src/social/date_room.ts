// Date Night session state (Agent B task B-35, DATE-002/004/005). Decision D-145.
//
// A live "room" for one date, kept on the server so both phones see the same thing:
//   date_room_join   {date_id}            → room (below)      I'm here (also a heartbeat: call every few seconds)
//   date_room_get    {date_id}            → room
//   date_room_next   {date_id}            → room              only the person whose turn it is; the turn passes over
//   date_room_answer {date_id, choice}    → room              this-or-that: 0, 1 (or 2); revealed when both answered
//   date_room_move   {date_id, x, z, yaw, pose, emote} → room   DATE-002 rooftop: where I am (also a heartbeat);
//                                                               the room then has them_at = {x, z, yaw, pose, emote}
//   date_room_space  {date_id, let_close} → room              HUB-004: let my date inside my 1 m personal space
//   date_room_photo  {date_id, filter, cam: {x, y, z, yaw, pitch}} → room   DATE-008: take a photo of us both;
//                                                               the other person is asked to keep it
//   date_room_photo_answer {date_id, id, keep} → room          the other person: keep (→ both Memory Books) or not
//   date_room_gentle {date_id, on}       → room              DATE-007: my "Gentle interactions" switch (off by default)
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
// DATE-002 rooftop (D-1060): positions stay on the roof, only these poses and emotes, at most 4 writes a second.
const ROOF_HALF_X = 9;
const ROOF_HALF_Z = 7;
// DATE-006: each spot's walkable area (half sizes in metres, centred on 0,0), matching the scene on the phone.
const SPOT_HALF: { [spot: string]: number[] } = { rooftop: [ROOF_HALF_X, ROOF_HALF_Z], night_market: [2.6, 14], bonfire: [10, 8],
  ferris_wheel: [1.05, 0.85] };

function socSpotHalf(spot: any): number[] {
  return SPOT_HALF[String(spot || "rooftop")] || SPOT_HALF.rooftop;
}
const ROOF_POSES = ["stand", "sit"];
const ROOF_EMOTES = ["", "wave", "laugh", "shrug", "peace", "hold_hands", "lean", "high_five"];
// DATE-007 (D-1065): gentle paired emotes play only while BOTH people have "Gentle interactions" switched on.
const GENTLE_EMOTES = ["hold_hands", "lean", "high_five"];
const ROOF_MOVE_MIN_MS = 250;
const ROOF_FRESH_MS = 5 * 1000;
const PERSONAL_SPACE_M = 1.0;
// DATE-008 photo mode (D-1062): a photo is a small recipe (where both stood, poses, camera, filter), redrawn on each
// phone, never an image upload. Kept only if the other person says yes; at most one waiting and 20 per date.
const PHOTO_FILTERS = ["none", "warm", "noir", "neon", "film"];
const PHOTO_WAIT_MS = 60 * 1000;
const PHOTO_GAP_MS = 5 * 1000;
const PHOTO_MAX = 20;      // HUB-004: nobody's shared spot comes closer than this unless they allowed it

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
  const spot = (r.at || {})[other];
  if (present.them && spot && now - Number(spot.t || 0) < ROOF_FRESH_MS) {
    out.them_at = { x: spot.x, z: spot.z, yaw: spot.yaw, pose: spot.pose, emote: spot.emote };
  }
  const ph = r.photo;
  if (ph && now - Number(ph.at || 0) < PHOTO_WAIT_MS) {
    out.photo = { id: ph.id, by: ph.by === me ? "me" : "them", filter: ph.filter };   // waiting for the other's answer
  }
  if (r.photo_result && r.photo_result.by === me && now - Number(r.photo_result.at || 0) < PHOTO_WAIT_MS) {
    out.photo_result = { id: r.photo_result.id, kept: r.photo_result.kept === true };
  }
  const gentle = r.gentle || {};
  out.gentle = { me: gentle[me] === true, on: gentle[me] === true && gentle[other] === true };   // their switch alone stays private
  if (out.them_at && GENTLE_EMOTES.indexOf(out.them_at.emote) >= 0 && !out.gentle.on) {
    out.them_at.emote = "";
  }
  const close = r.close || {};
  out.let_close = { me: close[me] === true, them: close[other] === true };   // false = boundary on (the default)
  const ch = socChallengeView(d, me);   // DATE-005
  if (ch) {
    out.challenge = ch;
  }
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


// The rooftop's only shared state is where each person stands and what they're doing (DATE-002). Numbers are
// clamped to the roof, poses and emotes come from fixed lists, and nothing else (no free text) is stored here.
function socRoofSpot(req: { [key: string]: any }, half: number[]): { [key: string]: any } {
  const num = function (v: any, lo: number, hi: number): number {
    const n = Number(v);
    return isFinite(n) ? Math.min(hi, Math.max(lo, Math.round(n * 100) / 100)) : 0;
  };
  const pose = String(req.pose || "stand");
  const emote = String(req.emote || "");
  return { x: num(req.x, -half[0], half[0]), z: num(req.z, -half[1], half[1]), yaw: num(req.yaw, -7, 7),
    pose: ROOF_POSES.indexOf(pose) >= 0 ? pose : "stand", emote: ROOF_EMOTES.indexOf(emote) >= 0 ? emote : "" };
}

// Moves a spot out of someone's personal space (HUB-004): straight away from them, or the other way if the roof
// edge is in the way. The spot is already clamped to the roof.
function socKeepSpace(spot: { [key: string]: any }, theirs: { [key: string]: any }, half: number[]): void {
  let dx = Number(spot.x) - Number(theirs.x);
  let dz = Number(spot.z) - Number(theirs.z);
  const d = Math.sqrt(dx * dx + dz * dz);
  if (d >= PERSONAL_SPACE_M) {
    return;
  }
  if (d < 0.01) {
    dx = 1;
    dz = 0;
  } else {
    dx /= d;
    dz /= d;
  }
  const r = PERSONAL_SPACE_M + 0.01;
  for (const sign of [1, -1]) {
    const x = Number(theirs.x) + sign * dx * r;
    const z = Number(theirs.z) + sign * dz * r;
    if (Math.abs(x) <= half[0] && Math.abs(z) <= half[1]) {
      spot.x = Math.round(x * 100) / 100;
      spot.z = Math.round(z * 100) / 100;
      spot.pose = "stand";
      return;
    }
  }
}

// DATE-008: I take a photo of us both. Both spots come from the server (what each phone last sent), so nobody can
// pose the other person. The other person is asked; nothing is saved until they say keep.
function rpcDateRoomPhoto(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  const req = parseJson(payload);
  const filter = PHOTO_FILTERS.indexOf(String(req.filter || "none")) >= 0 ? String(req.filter || "none") : "none";
  const c = req.cam && typeof req.cam === "object" ? req.cam : {};
  const num = function (v: any, lo: number, hi: number): number {
    const n = Number(v);
    return isFinite(n) ? Math.min(hi, Math.max(lo, Math.round(n * 100) / 100)) : 0;
  };
  const h = socSpotHalf(d.spot);
  const cam = { x: num(c.x, -h[0] - 4, h[0] + 4), y: num(c.y, 0, 8), z: num(c.z, -h[1] - 4, h[1] + 4),
    yaw: num(c.yaw, -7, 7), pitch: num(c.pitch, -1.5, 1.5) };
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    const now = socNow();
    if (v.status === "ended") {
      return "This date has ended.";
    }
    const other = v.a === me ? v.b : v.a;
    const at = v.room.at || {};
    const fresh = function (id: string): boolean { return !!at[id] && now - Number(at[id].t || 0) < ROOF_FRESH_MS; };
    if (!fresh(me) || !fresh(other)) {
      return "You both need to be on the rooftop for a photo.";
    }
    const ph = v.room.photo;
    if (ph && now - Number(ph.at || 0) < PHOTO_WAIT_MS) {
      return "Wait for the answer to the last photo.";
    }
    if (now - Number(v.room.photo_last || 0) < PHOTO_GAP_MS) {
      return "One photo every few seconds.";
    }
    if (Number(v.room.photos || 0) >= PHOTO_MAX) {
      return "That's the most photos for one date.";
    }
    const spot = function (s: { [key: string]: any }): { [key: string]: any } {
      return { x: s.x, z: s.z, yaw: s.yaw, pose: s.pose, emote: s.emote };
    };
    v.room.photo = { id: nk.uuidv4(), by: me, at: now, filter: filter, cam: cam, people: [{ id: me, spot: spot(at[me]) }, { id: other, spot: spot(at[other]) }] };
    v.room.photo_last = now;
    v.room.photos = Number(v.room.photos || 0) + 1;
    return "";
  }));
}

// DATE-008 AC2: only the other person answers. Keep → it goes into both Memory Books (only the pair can see it,
// and it goes when the connection does). Don't keep → gone, and the taker just sees "not saved".
function rpcDateRoomPhotoAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  const req = parseJson(payload);
  let kept: { [key: string]: any } | null = null;
  const view = socRoomEdit(nk, d, me, function (v) {
    const ph = v.room.photo;
    if (!ph || String(ph.id) !== String(req.id) || socNow() - Number(ph.at || 0) >= PHOTO_WAIT_MS) {
      return "That photo isn't waiting any more.";
    }
    if (ph.by === me) {
      return "The other person decides about your photo.";
    }
    const keep = req.keep === true && v.status !== "ended";
    v.room.photo = null;
    v.room.photo_result = { id: ph.id, by: ph.by, at: socNow(), kept: keep };
    if (keep) {
      kept = ph;
    }
    return "";
  });
  if (kept !== null) {
    const ph: { [key: string]: any } = kept;
    socMemoryAdd(nk, d.a, d.b, "photo", { id: ph.id, spot: String(d.spot || "rooftop"), filter: ph.filter, cam: ph.cam, people: ph.people }, "");
  }
  return JSON.stringify(view);
}

// DATE-007: my "Gentle interactions" switch. Off by default. Switching off stops any gentle emote at once, for both.
function rpcDateRoomGentle(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  const on = parseJson(payload).on === true;
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    v.room.gentle = v.room.gentle || {};
    v.room.gentle[me] = on && v.status !== "ended";
    if (!on) {
      const at = v.room.at || {};
      for (const id in at) {
        if (at[id] && GENTLE_EMOTES.indexOf(at[id].emote) >= 0) {
          at[id].emote = "";
        }
      }
    }
    return "";
  }));
}

// HUB-004 AC3: let my date come inside my personal space (off by default; either can turn it back on any time).
function rpcDateRoomSpace(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  const allow = parseJson(payload).let_close === true;
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    v.room.close = v.room.close || {};
    v.room.close[me] = allow;
    return "";
  }));
}

function rpcDateRoomMove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const d = socRoomDate(nk, me, payload);
  const now = socNow();
  const last = Number((((d.room || {}).at || {})[me] || {}).t || 0);
  if (d.status !== "ended" && now - last < ROOF_MOVE_MIN_MS) {
    return JSON.stringify(socRoomView(nk, d, me));   // too soon: no write, just the room
  }
  const half = socSpotHalf(d.spot);
  const spot = socRoofSpot(parseJson(payload), half);
  return JSON.stringify(socRoomEdit(nk, d, me, function (v) {
    if (v.status === "ended") {
      return "";
    }
    v.room.seen = v.room.seen || {};
    v.room.seen[me] = now;
    v.room.at = v.room.at || {};
    const other = v.a === me ? v.b : v.a;
    const theirs = v.room.at[other];
    const g = v.room.gentle || {};
    if (GENTLE_EMOTES.indexOf(spot.emote) >= 0 && !(g[me] === true && g[other] === true)) {
      spot.emote = "";                   // not unless both said yes
    }
    if (theirs && now - Number(theirs.t || 0) < ROOF_FRESH_MS && (v.room.close || {})[other] !== true) {
      socKeepSpace(spot, theirs, half);
    }
    spot.t = now;
    v.room.at[me] = spot;
    return "";
  }));
}
