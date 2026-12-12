// Voice for calls (PHN-004, decision D-1199). Lead-owned. SWITCHED OFF until AH_VOICE=on.
//
// Agent B's calls.ts rings, answers and hangs up (B-34). This file carries the AUDIO: instead of phone-to-phone
// WebRTC (which needs a paid TURN relay on Indian 4G and shows each phone the other's IP address), both phones join
// a small server match ("voice") over Nakama's own socket, and the server passes compressed audio between the two.
// ₹0: it runs inside the Nakama we already have. Nothing is recorded or stored: packets are forwarded and forgotten.
//
//   voice_current → {enabled, call?: {call_id, state, from_me, other, other_name}}   what the phone polls for rings
//   voice_join {call_id} → {match_id}   only the two people in an ACTIVE call; the match admits only them
//   voice_join_date {date_id} → {match_id}   DATE-002: talking on a date (both at Reveal Level 2, the date not ended).
//                               Each person switches their own voice on; you only hear each other when both did.
//
// Match messages (op codes): 1 audio packet (≤ 1,200 bytes, ≤ 40 a second), 2 "muted"/"unmuted". The server only
// forwards each to the other person.
// PHN-005 avatar video (D-1202): 4 "my avatar video is on/off" (1 byte) and 3 a face frame — ten small numbers
// (mouth open, smile, …, head turn), never a camera picture; ≤ 16 bytes. Only on calls at Reveal Level 4, and op 3
// is forwarded only while BOTH people have switched avatar video on; either can switch it off at any moment. It ends the match when the call ends (checked every second), when someone is
// blocked, after 2 hours, or 30 seconds after the room is empty.

const VOICE_ROOMS = "voice_rooms";     // call id → match id, owned by the system user
const VOICE_TICK = 20;                 // forwards every 50 ms
const VOICE_MAX_BYTES = 1200;
const VOICE_MAX_PER_SECOND = 40;
const VOICE_MAX_MS = 2 * 60 * 60 * 1000;
const VOICE_EMPTY_MS = 30 * 1000;
const VOICE_OP_AUDIO = 1;
const VOICE_OP_MUTE = 2;
const VOICE_OP_FACE = 3;
const VOICE_OP_FACE_ON = 4;
const VOICE_FACE_MAX_BYTES = 16;
const VOICE_FACE_LEVEL = 4;

function voiceOn(ctx: nkruntime.Context): boolean {
  return String(ctx.env["AH_VOICE"] || "") === "on";
}

function rpcVoiceCurrent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (!voiceOn(ctx)) {
    return JSON.stringify({ enabled: false });
  }
  const id = socCurrentCall(nk, me, socNow());
  const c = id !== "" ? socCallRead(nk, id) : null;
  if (!c) {
    return JSON.stringify({ enabled: true });
  }
  socCallNow(c, socNow());
  const other = c.from === me ? String(c.to) : String(c.from);
  const profiles = socProfiles(nk, [other]);
  return JSON.stringify({ enabled: true, call: { call_id: String(c.id), state: String(c.state), from_me: c.from === me, other: other,
    other_name: String((profiles[other] || {}).username || "") } });
}

function rpcVoiceJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (!voiceOn(ctx)) {
    throw socError("Calls aren't open yet.", 9);
  }
  const c = socCallMine(nk, me, payload);
  if (c.state !== "active") {
    throw socError("This call has ended.", 9);
  }
  const face = socRevealLevel(nk, String(c.from), String(c.to)).level >= VOICE_FACE_LEVEL;
  return JSON.stringify({ match_id: voiceRoom(nk, "call", String(c.id), String(c.from), String(c.to)), face: face });
}

function rpcVoiceJoinDate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (!voiceOn(ctx)) {
    throw socError("Voice isn't open yet.", 9);
  }
  const d = socRoomDate(nk, me, payload);   // the two people on the date, never across a block
  if (d.status === "ended") {
    throw socError("This date has ended.", 9);
  }
  if (socRevealLevel(nk, String(d.a), String(d.b)).level < 2) {
    throw socError("Voice opens at Reveal Level 2, when you both choose it.", 7);
  }
  return JSON.stringify({ match_id: voiceRoom(nk, "date", String(d.id), String(d.a), String(d.b)) });
}

// The one voice room for this call or date (created by whichever phone asks first).
function voiceRoom(nk: nkruntime.Nakama, kind: string, id: string, a: string, b: string): string {
  const key = kind + ":" + id;
  for (let attempt = 0; attempt < 3; attempt++) {
    const found = nk.storageRead([{ collection: VOICE_ROOMS, key: key, userId: SYSTEM_USER }]);
    if (found.length > 0) {
      return String(socPlain(found[0].value).match_id);
    }
    const matchId = nk.matchCreate("voice", { kind: kind, call_id: id, a: a, b: b });
    try {
      nk.storageWrite([{ collection: VOICE_ROOMS, key: key, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
        value: { match_id: matchId, at: socNow() } }]);
      return matchId;
    } catch (e) {
      // The other phone created it at the same moment: use theirs (this empty match ends by itself in 30 s).
    }
  }
  throw socError("Busy right now. Try again.", 8);
}

interface VoiceState {
  kind: string; call_id: string; a: string; b: string; started: number; empty_since: number;
  here: { [userId: string]: nkruntime.Presence }; sent: { [userId: string]: number }; ended: boolean;
  face_ok: boolean; face_on: { [userId: string]: boolean };
}

// Avatar video is for calls between two people at Reveal Level 4 (never on dates, never across a block).
function voiceFaceAllowed(nk: nkruntime.Nakama, s: VoiceState): boolean {
  return s.kind === "call" && socRevealLevel(nk, s.a, s.b).level >= VOICE_FACE_LEVEL;
}

function voiceMatchInit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, params: { [key: string]: string }):
    { state: VoiceState; tickRate: number; label: string } {
  const now = socNow();
  return { state: { kind: String(params.kind || "call"), call_id: String(params.call_id), a: String(params.a), b: String(params.b), started: now, empty_since: now,
    here: {}, sent: {}, ended: false, face_ok: false, face_on: {} }, tickRate: VOICE_TICK, label: "voice" };
}

function voiceCallLive(nk: nkruntime.Nakama, s: VoiceState): boolean {
  if (s.kind === "date") {
    const f = nk.storageRead([{ collection: DATES, key: s.call_id, userId: SYSTEM_USER }]);
    const d = f.length > 0 ? socPlain(f[0].value) : null;
    return !!d && d.status !== "ended" && !isBlocked(nk, s.a, s.b) && socRevealLevel(nk, s.a, s.b).level >= 2;
  }
  const c = socCallRead(nk, s.call_id);
  return !!c && socCallNow(c, socNow()).state === "active" && !isBlocked(nk, s.a, s.b);
}

function voiceMatchJoinAttempt(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher,
    tick: number, state: VoiceState, presence: nkruntime.Presence, metadata: { [key: string]: any }): { state: VoiceState; accept: boolean; rejectMessage?: string } {
  const party = presence.userId === state.a || presence.userId === state.b;
  if (!party || state.ended || !voiceCallLive(nk, state)) {
    return { state: state, accept: false, rejectMessage: "This call has ended." };
  }
  return { state: state, accept: true };
}

function voiceMatchJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher,
    tick: number, state: VoiceState, presences: nkruntime.Presence[]): { state: VoiceState } {
  presences.forEach(function (p) { state.here[p.userId] = p; });
  state.face_ok = voiceFaceAllowed(nk, state);
  return { state: state };
}

function voiceMatchLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher,
    tick: number, state: VoiceState, presences: nkruntime.Presence[]): { state: VoiceState } {
  presences.forEach(function (p) { delete state.here[p.userId]; state.face_on[p.userId] = false; });
  if (Object.keys(state.here).length === 0) {
    state.empty_since = socNow();
  }
  return { state: state };
}

function voiceMatchLoop(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher,
    tick: number, state: VoiceState, messages: nkruntime.MatchMessage[]): { state: VoiceState } | null {
  const now = socNow();
  if (tick % VOICE_TICK === 0) {
    state.sent = {};   // the per-second packet budget starts again
    const empty = Object.keys(state.here).length === 0;
    if (!voiceCallLive(nk, state) || now - state.started > VOICE_MAX_MS || (empty && now - state.empty_since > VOICE_EMPTY_MS)) {
      state.ended = true;
      nk.storageDelete([{ collection: VOICE_ROOMS, key: state.kind + ":" + state.call_id, userId: SYSTEM_USER }]);
      return null;
    }
    const wasOk = state.face_ok;
    state.face_ok = voiceFaceAllowed(nk, state);
    if (wasOk && !state.face_ok) {
      // Someone stepped back below Level 4: avatar video stops for both at once.
      state.face_on = {};
      const both = Object.keys(state.here).map(function (id) { return state.here[id]; });
      if (both.length > 0) {
        dispatcher.broadcastMessage(VOICE_OP_FACE_ON, "\u0000", both, null, true);
      }
    }
  }
  messages.forEach(function (m) {
    const from = m.sender.userId;
    const to = from === state.a ? state.b : (from === state.b ? state.a : "");
    const other = to !== "" ? state.here[to] : undefined;
    const face = m.opCode === VOICE_OP_FACE || m.opCode === VOICE_OP_FACE_ON;
    if (!other || (m.opCode !== VOICE_OP_AUDIO && m.opCode !== VOICE_OP_MUTE && !face)) {
      return;
    }
    const size = m.data ? (m.data as any).byteLength !== undefined ? (m.data as any).byteLength : String(m.data).length : 0;
    state.sent[from] = (state.sent[from] || 0) + 1;
    if (size > (face ? VOICE_FACE_MAX_BYTES : VOICE_MAX_BYTES) || state.sent[from] > VOICE_MAX_PER_SECOND) {
      return;   // too big or too many: dropped, never stored
    }
    if (face && !state.face_ok) {
      return;   // below Level 4: no avatar video
    }
    if (m.opCode === VOICE_OP_FACE_ON) {
      const raw = m.data as any;
      const first = raw && raw.byteLength !== undefined ? new Uint8Array(raw)[0] : String(raw || "").charCodeAt(0);
      state.face_on[from] = first === 1;
    } else if (m.opCode === VOICE_OP_FACE && !(state.face_on[from] && state.face_on[to])) {
      return;   // both people must have switched avatar video on
    }
    dispatcher.broadcastMessage(m.opCode, m.data, [other], m.sender, true);
  });
  return { state: state };
}

function voiceMatchTerminate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher,
    tick: number, state: VoiceState, graceSeconds: number): { state: VoiceState } {
  return { state: state };
}

function voiceMatchSignal(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, dispatcher: nkruntime.MatchDispatcher,
    tick: number, state: VoiceState, data: string): { state: VoiceState; data?: string } {
  return { state: state, data: "" };
}
