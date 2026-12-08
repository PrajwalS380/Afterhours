// Voice-call signalling, groundwork (Agent B task B-34, PHN-004/005). Decision D-144.
//
// Signalling only: the server passes the WebRTC offer, answer and ICE candidates between the two phones. The audio
// goes phone to phone (the Lead adds that side later). Polling-based, so it works with plain RPCs.
//
//   call_start  {to, offer}              → {call_id, ice_servers, ring_s}   rings for 30 s
//   call_answer {call_id, answer}        → {ok}                             the person being called agrees
//   call_decline {call_id}               → {ok}                             the caller just sees "no answer"
//   call_ice    {call_id, candidate}     → {ok}                             up to 50 per side, 1,000 characters each
//   call_get    {call_id, since?}        → {call_id, state, from_me, offer?, answer?, ice: [...], next, ended_reason?}
//   call_hangup {call_id}                → {ok}                             either person, instantly
//
// Rules:
//   • Only between connections at Reveal Level 2 or higher (B-13), never across a block, never with a "calls" ban.
//   • The person being called must allow it (B-24): not on do-not-disturb or quiet hours, and calls from this person
//     not switched off. Refusals all read "They can't take a call right now." (nothing about why).
//   • One call at a time per person. Ringing stops after 30 s ("no_answer"). Ending always wins.
//   • ICE servers: free public STUN only (remote config `stun_urls`). A TURN relay costs money: owner question.
//     With STUN only, the two phones connect directly, so each can learn the other's internet (IP) address.
//   • A "call_incoming" notification (silent during quiet hours). Ended calls are deleted after an hour.

const CALLS = "calls";
const CALL_RING_MS = 30 * 1000;
const CALL_KEEP_MS = 60 * 60 * 1000;
const CALL_SDP_MAX = 10000;
const CALL_ICE_MAX = 50;
const CALL_MIN_REVEAL = 2;
const CALL_STUN_DEFAULT = ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"];

function socIceServers(nk: nkruntime.Nakama): { urls: string[] }[] {
  const raw = socTuning(nk).stun_urls;
  const urls = socIsArray(raw) ? raw.slice(0, 5).map(function (u: any) { return String(u); })
    .filter(function (u: string) { return /^stun:[a-z0-9.\-]+(:\d{2,5})?$/i.test(u); }) : [];
  return [{ urls: urls.length > 0 ? urls : CALL_STUN_DEFAULT }];
}

function socCallRead(nk: nkruntime.Nakama, id: string): { [key: string]: any } | null {
  if (!/^[0-9a-f-]{36}$/.test(id)) {
    return null;
  }
  const f = nk.storageRead([{ collection: CALLS, key: id, userId: SYSTEM_USER }]);
  return f.length > 0 ? socPlain(f[0].value) : null;
}

// The call as it is now: a ringing call past 30 s counts as ended ("no_answer").
function socCallNow(c: { [key: string]: any }, now: number): { [key: string]: any } {
  if (c.state === "ringing" && now - Number(c.created_at) >= CALL_RING_MS) {
    c.state = "ended";
    c.ended_reason = "no_answer";
    c.ended_at = Number(c.created_at) + CALL_RING_MS;
  }
  return c;
}

// The caller's or callee's current call id, if still live.
function socCurrentCall(nk: nkruntime.Nakama, userId: string, now: number): string {
  const id = String(socRead(nk, userId, "call").id || "");
  if (id === "") {
    return "";
  }
  const c = socCallRead(nk, id);
  return c && socCallNow(c, now).state !== "ended" ? id : "";
}

function socCallMine(nk: nkruntime.Nakama, me: string, payload: string): { [key: string]: any } {
  const c = socCallRead(nk, String(parseJson(payload).call_id || ""));
  if (!c || (c.from !== me && c.to !== me)) {
    throw socError("Call not found.", 5);
  }
  return socCallNow(c, socNow());
}

function socCallEnd(nk: nkruntime.Nakama, id: string, by: string, reason: string): void {
  const now = socNow();
  socEditIfExistsIn(nk, CALLS, SYSTEM_USER, id, function (v) {
    socCallNow(v, now);
    if (v.state !== "ended") {
      v.state = "ended";
      v.ended_reason = reason;
      v.ended_by = by;
      v.ended_at = now;
    }
  });
}

function rpcCallStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  socRequireNoBan(nk, me, "calls");
  const req = parseJson(payload);
  const to = socUserIdFrom(req, "to");
  const offer = String(req.offer || "");
  if (to === "" || to === me) {
    throw socError("Unknown player.", 3);
  }
  if (offer.length < 10 || offer.length > CALL_SDP_MAX) {
    throw socError("The call couldn't start. Try again.", 3);
  }
  const now = socNow();
  if (isBlocked(nk, me, to) || !socAreConnected(nk, me, to) || socRevealLevel(nk, me, to).level < CALL_MIN_REVEAL) {
    throw socError("Calls open at Reveal Level 2 with a connection.", 7);
  }
  if (socCurrentCall(nk, me, now) !== "") {
    throw socError("You're already in a call.", 9);
  }
  if (!accountReady(nk, to) || hasBan(nk, to, "calls") || !socCallAllowed(nk, me, to) || socCurrentCall(nk, to, now) !== "") {
    throw socError("They can't take a call right now.", 9);   // the same answer whatever the reason
  }
  socRateLimit(nk, me, "call_start", socLimit(nk, me, "calls_per_hour"), 60 * 60 * 1000, "Too many calls. Wait a little.");   // SAF-007: scales with Trust Level
  const id = nk.uuidv4();
  nk.storageWrite([{ collection: CALLS, key: id, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
    value: { id: id, from: me, to: to, state: "ringing", created_at: now, offer: offer, answer: "", ice_from: [], ice_to: [] } }]);
  socUpdate(nk, [
    { userId: me, key: "call", edit: function (v) { v.id = id; } },
    { userId: to, key: "call", edit: function (v) { v.id = id; } },
  ]);
  socNotify(nk, to, "call_incoming", me, { call_id: id });
  return JSON.stringify({ call_id: id, ice_servers: socIceServers(nk), ring_s: CALL_RING_MS / 1000 });
}

function rpcCallAnswer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socCallMine(nk, me, payload);
  const answer = String(parseJson(payload).answer || "");
  if (c.to !== me) {
    throw socError("Call not found.", 5);
  }
  if (c.state !== "ringing") {
    throw socError("This call has ended.", 9);
  }
  if (answer.length < 10 || answer.length > CALL_SDP_MAX) {
    throw socError("The call couldn't start. Try again.", 3);
  }
  if (isBlocked(nk, me, String(c.from))) {
    socCallEnd(nk, String(c.id), me, "ended");
    throw socError("This call has ended.", 9);
  }
  const now = socNow();
  socEditIfExistsIn(nk, CALLS, SYSTEM_USER, String(c.id), function (v) {
    socCallNow(v, now);
    if (v.state === "ringing") {
      v.state = "active";
      v.answer = answer;
      v.answered_at = now;
    }
  });
  return JSON.stringify({ ok: true });
}

function rpcCallDecline(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socCallMine(nk, me, payload);
  if (c.to === me) {
    socCallEnd(nk, String(c.id), me, "no_answer");   // the caller just sees "no answer"
  }
  return JSON.stringify({ ok: true });
}

function rpcCallHangup(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);                       // ending always works
  const c = socCallMine(nk, me, payload);
  socCallEnd(nk, String(c.id), me, "hung_up");
  return JSON.stringify({ ok: true });
}

function rpcCallIce(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socCallMine(nk, me, payload);
  const cand = String(parseJson(payload).candidate || "");
  if (c.state === "ended") {
    throw socError("This call has ended.", 9);
  }
  if (cand.length < 1 || cand.length > 1000) {
    throw socError("The call couldn't start. Try again.", 3);
  }
  const side = c.from === me ? "ice_from" : "ice_to";
  let full = false;
  socEditIfExistsIn(nk, CALLS, SYSTEM_USER, String(c.id), function (v) {
    const list: string[] = socIsArray(v[side]) ? v[side] : [];
    full = list.length >= CALL_ICE_MAX;
    if (!full) {
      list.push(cand);
      v[side] = list;
    }
  });
  if (full) {
    throw socError("Too many network details for one call.", 8);
  }
  return JSON.stringify({ ok: true });
}

function rpcCallGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const c = socCallMine(nk, me, payload);
  const since = socTuneNum(parseJson(payload).since, 0, 0, CALL_ICE_MAX);
  const fromMe = c.from === me;
  const theirs: string[] = socIsArray(c[fromMe ? "ice_to" : "ice_from"]) ? c[fromMe ? "ice_to" : "ice_from"] : [];
  const out: { [key: string]: any } = { call_id: c.id, state: c.state, from_me: fromMe, ice: theirs.slice(since), next: theirs.length };
  if (!fromMe && c.state === "ringing") {
    out.offer = c.offer;                            // only the person being called needs the offer
  }
  if (fromMe && c.state === "active") {
    out.answer = c.answer;
  }
  if (c.state === "ended") {
    out.ended_reason = c.ended_reason === "hung_up" ? "ended" : String(c.ended_reason || "ended");   // never who or why
  }
  return JSON.stringify(out);
}

// Account deletion (B-5) and blocking: end any live call between them.
function socCallsForget(nk: nkruntime.Nakama, userId: string): void {
  const id = String(socRead(nk, userId, "call").id || "");
  if (id !== "") {
    socCallEnd(nk, id, userId, "ended");
  }
}

// Blocking (B-2 socOnBlock): a live call between the two ends at once.
function socCallEndBetween(nk: nkruntime.Nakama, a: string, b: string): void {
  const id = String(socRead(nk, a, "call").id || "");
  const c = id !== "" ? socCallRead(nk, id) : null;
  if (c && (c.from === b || c.to === b)) {
    socCallEnd(nk, id, a, "ended");
  }
}
