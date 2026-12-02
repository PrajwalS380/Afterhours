// Afterparty room (Agent B task B-19, CON-001/002). Decision D-129.
//
// A short room after a match for the REAL players of that lobby who choose to join. No free text: only fixed emotes.
// Connect and vouch from the room use the normal RPCs (connection_request, vouch_give): everyone in the room played
// this match together, so those rules already allow it.
//
//   afterparty_join  {match_id}                  → room (below)          opt-in; only players in the match report
//   afterparty_get   {match_id}                  → {open, closes_at, members: [{user_id, username, avatar_id}],
//                                                    reactions: [{from, emote, to?, at}], emotes: [...]}
//   afterparty_react {match_id, emote, to?}      → {ok, reaction_id?}    fixed emotes only; `to` must be in the room
//   afterparty_accept {match_id, reaction_id}    → {ok}                  CON-002: accept a paired emote sent to you
//   afterparty_rematch {match_id, yes}           → {ok, rematch}         CON-003: the rematch vote
//   afterparty_leave {match_id}                  → {ok}
// CON-002: "toast" and "high_five" are PAIRED: they need a `to` and only happen when that person accepts within
// 30 s; until then only the two of them see it, and an ignored one just expires. One reaction every 1.5 s at most.
// CON-003: a rematch needs MORE than half of the match's real players (bots have no ticket, so they never vote)
// voting yes within 60 s of the first vote; a tie or the time running out means no rematch. The yes-voters become
// one lobby for find_match (socRematchFor, Lead), never two players who blocked each other (the later voter is
// left out).
//
// Rules: the room opens when the game server's match report arrives (2+ real players) and closes 3 minutes later.
// Bots never join (they have no ticket, so they're never in the report). Blocks work both ways: you never see a
// blocked player, their reactions, or reactions to them; reactions from people you muted are hidden too.
// Up to 12 people (a full LAST CALL lobby). Rooms are deleted a few minutes after they close.

const AFTERPARTY = "afterparty";
const AFTERPARTY_MS = 3 * 60 * 1000;
const AFTERPARTY_KEEP_MS = 10 * 60 * 1000;      // a closed room is deleted after this
const AFTERPARTY_MAX = 12;
const AFTERPARTY_INDEX_MAX = 500;
const AFTERPARTY_REACTIONS = 200;
const AFTERPARTY_REACTS_EACH = 30;              // per player and room
const AFTERPARTY_EMOTES = ["gg", "wave", "clap", "laugh", "fire", "thanks", "salute", "nice_save", "rematch", "toast", "high_five"];
const AFTERPARTY_PAIRED = ["toast", "high_five"];
const AFTERPARTY_PAIRED_MS = 30 * 1000;
const AFTERPARTY_GAP_MS = 1500;
const AFTERPARTY_REMATCH_MS = 60 * 1000;
const AFTERPARTY_REMATCH_KEEP_MS = 5 * 60 * 1000;

// Called by match_roster / match_result with the ticket-verified humans of a match. Creates the room once.
function socAfterpartyOpen(nk: nkruntime.Nakama, matchId: string, playerIds: string[], now: number): void {
  if (playerIds.length < 2) {
    return;
  }
  try {
    nk.storageWrite([{ collection: AFTERPARTY, key: matchId, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
      value: { match_id: matchId, players: playerIds.slice(0, 50), opened_at: now, closes_at: now + AFTERPARTY_MS, members: [], reactions: [] } }]);
  } catch (e) {
    return;   // already open (a retried report): keep the first room
  }
  // Keep an index of rooms so closed ones are deleted (storage stays small).
  let stale: string[] = [];
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: "index", edit: function (v) {
    const items: any[] = socItems(v);
    stale = items.filter(function (it: any) { return now - Number(it.closes_at) > AFTERPARTY_KEEP_MS; })
      .map(function (it: any) { return String(it.id); });
    const keep = items.filter(function (it: any) { return stale.indexOf(String(it.id)) < 0; });
    keep.push({ id: matchId, closes_at: now + AFTERPARTY_MS });
    while (keep.length > AFTERPARTY_INDEX_MAX) {
      stale.push(String(keep.shift().id));
    }
    v.items = keep;
  } }]);
  if (stale.length > 0) {
    nk.storageDelete(stale.map(function (id) { return { collection: AFTERPARTY, key: id, userId: SYSTEM_USER }; }));
  }
}

function socAfterpartyRoom(nk: nkruntime.Nakama, payload: string): { [key: string]: any } {
  const id = String(parseJson(payload).match_id || "");
  if (!/^[A-Za-z0-9_\-]{1,64}$/.test(id) || id === "index") {
    throw socError("Room not found.", 5);
  }
  const found = nk.storageRead([{ collection: AFTERPARTY, key: id, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    throw socError("Room not found.", 5);
  }
  return socPlain(found[0].value);
}

// The room as `me` sees it: blocked people and their reactions are hidden, so are reactions from muted people.
function socAfterpartyView(nk: nkruntime.Nakama, room: { [key: string]: any }, me: string): { [key: string]: any } {
  const now = socNow();
  const members: string[] = (socIsArray(room.members) ? room.members : []).map(function (m: any) { return String(m.user); });
  const muted = readList(nk, me, "mutes");
  const hidden: { [id: string]: boolean } = {};
  for (let i = 0; i < members.length; i++) {
    if (members[i] !== me && isBlocked(nk, me, members[i])) {
      hidden[members[i]] = true;
    }
  }
  const visible = members.filter(function (id) { return !hidden[id]; });
  const profiles: { [id: string]: any } = {};
  const found = visible.length > 0 ? nk.storageRead(visible.map(function (id) { return { collection: SOC, key: "profile", userId: id }; })) : [];
  for (let i = 0; i < found.length; i++) {
    profiles[found[i].userId] = socPlain(found[i].value);
  }
  const reactions = (socIsArray(room.reactions) ? room.reactions : []).filter(function (r: any) {
    if (r.pending === true && (now - Number(r.at) >= AFTERPARTY_PAIRED_MS || (r.from !== me && r.to !== me))) {
      return false;                              // CON-002: a paired emote shows to the room only once accepted
    }
    return !hidden[r.from] && !(r.to && hidden[r.to]) && (r.from === me || muted.indexOf(r.from) < 0);
  }).map(function (r: any) {
    const out: { [key: string]: any } = { from: r.from, emote: r.emote, at: r.at };
    if (r.to) {
      out.to = r.to;
    }
    if (r.id) {
      out.reaction_id = r.id;
      out.pending = r.pending === true;
    }
    return out;
  });
  return {
    match_id: room.match_id, open: now < Number(room.closes_at), closes_at: Number(room.closes_at),
    members: visible.map(function (id) { return socPerson(id, profiles[id]); }),
    reactions: reactions, emotes: AFTERPARTY_EMOTES, paired: AFTERPARTY_PAIRED, rematch: socRematchView(room, me, now),
  };
}

function socAfterpartyMe(ctx: nkruntime.Context, nk: nkruntime.Nakama): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);                       // B-0: shows other people
  socRequireNoBan(nk, me, "connections");        // B-11: a social restriction keeps you out of rooms
  return me;
}

function rpcAfterpartyJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socAfterpartyMe(ctx, nk);
  const room = socAfterpartyRoom(nk, payload);
  if (!socIsArray(room.players) || room.players.indexOf(me) < 0) {
    throw socError("Room not found.", 5);         // only players of this match; same answer as a missing room
  }
  if (socNow() >= Number(room.closes_at)) {
    throw socError("This afterparty has ended.", 3);
  }
  let full = false;
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: String(room.match_id), edit: function (v) {
    const members: any[] = socIsArray(v.members) ? v.members : [];
    if (members.some(function (m: any) { return m.user === me; })) {
      return;
    }
    if (members.length >= AFTERPARTY_MAX) {
      full = true;
      return;
    }
    members.push({ user: me, at: socNow() });
    v.members = members;
  } }]);
  if (full) {
    throw socError("This afterparty is full.", 8);
  }
  return JSON.stringify(socAfterpartyView(nk, socAfterpartyRoom(nk, payload), me));
}

function socAfterpartyMember(room: { [key: string]: any }, me: string): boolean {
  return socIsArray(room.members) && room.members.some(function (m: any) { return m.user === me; });
}

function rpcAfterpartyGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socAfterpartyMe(ctx, nk);
  const room = socAfterpartyRoom(nk, payload);
  if (!socAfterpartyMember(room, me)) {
    throw socError("Room not found.", 5);
  }
  return JSON.stringify(socAfterpartyView(nk, room, me));
}

function rpcAfterpartyReact(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socAfterpartyMe(ctx, nk);
  const req = parseJson(payload);
  const room = socAfterpartyRoom(nk, payload);
  if (!socAfterpartyMember(room, me)) {
    throw socError("Room not found.", 5);
  }
  if (socNow() >= Number(room.closes_at)) {
    throw socError("This afterparty has ended.", 3);
  }
  const emote = String(req.emote || "");
  if (AFTERPARTY_EMOTES.indexOf(emote) < 0) {
    throw socError("Pick one of the emotes.", 3);
  }
  const to = socUserIdFrom(req, "to");
  if (to !== "" && (to === me || !socAfterpartyMember(room, to) || isBlocked(nk, me, to))) {
    throw socError("That player isn't here.", 5);
  }
  const paired = AFTERPARTY_PAIRED.indexOf(emote) >= 0;
  if (paired && to === "") {
    throw socError("Pick who to send it to.", 3);
  }
  let problem = "";
  const id = paired ? nk.uuidv4() : "";
  const now = socNow();
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: String(room.match_id), edit: function (v) {
    problem = "";
    const list: any[] = socIsArray(v.reactions) ? v.reactions : [];
    const mine = list.filter(function (r: any) { return r.from === me; });
    if (mine.length >= AFTERPARTY_REACTS_EACH) {
      problem = "That's enough reactions for this room.";
      return;
    }
    if (mine.length > 0 && now - Number(mine[mine.length - 1].at) < AFTERPARTY_GAP_MS) {
      problem = "Slow down a little.";            // CON-002: spam cooldown
      return;
    }
    const r: { [key: string]: any } = { from: me, emote: emote, at: now };
    if (to !== "") {
      r.to = to;
    }
    if (paired) {
      r.id = id;
      r.pending = true;
    }
    list.push(r);
    v.reactions = list.slice(-AFTERPARTY_REACTIONS);
  } }]);
  if (problem !== "") {
    throw socError(problem, 8);
  }
  return JSON.stringify(paired ? { ok: true, reaction_id: id } : { ok: true });
}

// CON-002: the person a paired emote was sent to accepts it (within 30 s); then everyone sees it.
function rpcAfterpartyAccept(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socAfterpartyMe(ctx, nk);
  const req = parseJson(payload);
  const room = socAfterpartyRoom(nk, payload);
  if (!socAfterpartyMember(room, me)) {
    throw socError("Room not found.", 5);
  }
  const id = String(req.reaction_id || "");
  const now = socNow();
  let ok = false;
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: String(room.match_id), edit: function (v) {
    ok = false;
    (socIsArray(v.reactions) ? v.reactions : []).forEach(function (r: any) {
      if (r.id === id && r.to === me && r.pending === true && now - Number(r.at) < AFTERPARTY_PAIRED_MS && !isBlocked(nk, me, r.from)) {
        r.pending = false;
        r.accepted_at = now;
        ok = true;
      }
    });
  } }]);
  if (!ok) {
    throw socError("That's no longer waiting for you.", 5);
  }
  return JSON.stringify({ ok: true });
}

// ---------------------------------------------------------------- CON-003: rematch vote

function socRematchView(room: { [key: string]: any }, me: string, now: number): { [key: string]: any } | null {
  const r = room.rematch;
  if (!r) {
    return null;
  }
  const players: string[] = socIsArray(room.players) ? room.players : [];
  const yes = Object.keys(r.votes || {}).filter(function (u) { return r.votes[u] === true && players.indexOf(u) >= 0; }).length;
  const result = r.result ? r.result : (now >= Number(r.ends_at) ? "failed" : "");
  return { yes: yes, needed: Math.floor(players.length / 2) + 1, ends_at: Number(r.ends_at), my_vote: (r.votes || {})[me] === undefined ? null : r.votes[me],
    result: result };
}

function rpcAfterpartyRematch(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socAfterpartyMe(ctx, nk);
  const req = parseJson(payload);
  const room = socAfterpartyRoom(nk, payload);
  if (!socAfterpartyMember(room, me)) {
    throw socError("Room not found.", 5);
  }
  const now = socNow();
  let problem = "";
  let lobby: string[] = [];
  let saved: { [key: string]: any } = {};
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: String(room.match_id), edit: function (v) {
    problem = "";
    lobby = [];
    const players: string[] = socIsArray(v.players) ? v.players : [];
    const r = v.rematch || { started: now, ends_at: Math.min(now + AFTERPARTY_REMATCH_MS, Number(v.closes_at)), votes: {}, order: [] };
    if (r.result || now >= Number(r.ends_at)) {
      problem = "The rematch vote has ended.";
      return;
    }
    if (r.votes[me] === undefined) {
      r.order.push(me);
    }
    r.votes[me] = req.yes === true;
    const yesVoters: string[] = r.order.filter(function (u: string) { return r.votes[u] === true && players.indexOf(u) >= 0; });
    if (yesVoters.length * 2 > players.length) {    // CON-003 AC1: MORE than half of the real players
      // AC3: never two players who blocked each other in the lobby; the earlier voter keeps their place.
      for (let i = 0; i < yesVoters.length; i++) {
        if (!lobby.some(function (x) { return isBlocked(nk, x, yesVoters[i]); })) {
          lobby.push(yesVoters[i]);
        }
      }
      r.result = "requeued";
      r.lobby = lobby;
    }
    v.rematch = r;
    saved = v;
  } }]);
  if (problem !== "") {
    throw socError(problem, 9);
  }
  if (lobby.length > 0) {
    socUpdate(nk, lobby.map(function (u) {
      return { userId: u, key: "rematch", edit: function (v: { [key: string]: any }) {
        v.match = room.match_id;
        v.lobby = lobby;
        v.at = now;
      } };
    }));
    logger.info("rematch agreed players=" + lobby.length);   // telemetry, no ids
  }
  return JSON.stringify({ ok: true, rematch: socRematchView(saved, me, now) });
}

// For find_match (Lead): the players a rematch put in one lobby with this player, if it was agreed in the last
// 5 minutes; [] otherwise. Blocks are checked again at queue time.
function socRematchFor(nk: nkruntime.Nakama, userId: string): string[] {
  const r = socRead(nk, userId, "rematch");
  if (!r.lobby || socNow() - Number(r.at || 0) > AFTERPARTY_REMATCH_KEEP_MS) {
    return [];
  }
  return (r.lobby as string[]).filter(function (u) { return u === userId || !isBlocked(nk, userId, u); });
}

// MM-004: are both players members of this Afterparty room right now?
function socAfterpartyTogether(nk: nkruntime.Nakama, matchId: string, a: string, b: string): boolean {
  if (!/^[A-Za-z0-9_\-]{1,64}$/.test(matchId) || matchId === "index") {
    return false;
  }
  const found = nk.storageRead([{ collection: AFTERPARTY, key: matchId, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    return false;
  }
  const room = socPlain(found[0].value);
  return socNow() < Number(room.closes_at) + AFTERPARTY_REMATCH_KEEP_MS && socAfterpartyMember(room, a) && socAfterpartyMember(room, b);
}

function rpcAfterpartyLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);                   // leaving is always allowed
  const room = socAfterpartyRoom(nk, payload);
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: String(room.match_id), edit: function (v) {
    v.members = (socIsArray(v.members) ? v.members : []).filter(function (m: any) { return m.user !== me; });
    v.reactions = (socIsArray(v.reactions) ? v.reactions : []).filter(function (r: any) { return r.from !== me; });
  } }]);
  return JSON.stringify({ ok: true });
}

// Account deletion (B-5): remove the player from every room still kept (players, members and reactions).
function socAfterpartyForget(nk: nkruntime.Nakama, userId: string): void {
  const f = nk.storageRead([{ collection: AFTERPARTY, key: "index", userId: SYSTEM_USER }]);
  const index = socItems(f.length > 0 ? socPlain(f[0].value) : {});
  if (index.length === 0) {
    return;
  }
  const rooms = nk.storageRead(index.map(function (it: any) { return { collection: AFTERPARTY, key: String(it.id), userId: SYSTEM_USER }; }));
  for (let i = 0; i < rooms.length; i++) {
    const room = socPlain(rooms[i].value);
    if (JSON.stringify(room).indexOf(userId) < 0) {
      continue;
    }
    socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: rooms[i].key, edit: function (v) {
      v.players = (socIsArray(v.players) ? v.players : []).filter(function (id: string) { return id !== userId; });
      v.members = (socIsArray(v.members) ? v.members : []).filter(function (m: any) { return m.user !== userId; });
      v.reactions = (socIsArray(v.reactions) ? v.reactions : []).filter(function (r: any) { return r.from !== userId && r.to !== userId; });
    } }]);
  }
}
