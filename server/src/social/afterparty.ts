// Afterparty room (Agent B task B-19, CON-001/002). Decision D-129.
//
// A short room after a match for the REAL players of that lobby who choose to join. No free text: only fixed emotes.
// Connect and vouch from the room use the normal RPCs (connection_request, vouch_give): everyone in the room played
// this match together, so those rules already allow it.
//
//   afterparty_join  {match_id}                  → room (below)          opt-in; only players in the match report
//   afterparty_get   {match_id}                  → {open, closes_at, members: [{user_id, username, avatar_id}],
//                                                    reactions: [{from, emote, to?, at}], emotes: [...]}
//   afterparty_react {match_id, emote, to?}      → {ok}                  fixed emotes only; `to` must be in the room
//   afterparty_leave {match_id}                  → {ok}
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
const AFTERPARTY_EMOTES = ["gg", "wave", "clap", "laugh", "fire", "thanks", "salute", "nice_save", "rematch"];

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
    return !hidden[r.from] && !(r.to && hidden[r.to]) && (r.from === me || muted.indexOf(r.from) < 0);
  }).map(function (r: any) {
    const out: { [key: string]: any } = { from: r.from, emote: r.emote, at: r.at };
    if (r.to) {
      out.to = r.to;
    }
    return out;
  });
  return {
    match_id: room.match_id, open: now < Number(room.closes_at), closes_at: Number(room.closes_at),
    members: visible.map(function (id) { return socPerson(id, profiles[id]); }),
    reactions: reactions, emotes: AFTERPARTY_EMOTES,
  };
}

function socAfterpartyMe(ctx: nkruntime.Context, nk: nkruntime.Nakama): string {
  const me = requireUser(ctx);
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
  let tooMany = false;
  socUpdate(nk, [{ collection: AFTERPARTY, userId: SYSTEM_USER, key: String(room.match_id), edit: function (v) {
    const list: any[] = socIsArray(v.reactions) ? v.reactions : [];
    if (list.filter(function (r: any) { return r.from === me; }).length >= AFTERPARTY_REACTS_EACH) {
      tooMany = true;
      return;
    }
    const r: { [key: string]: any } = { from: me, emote: emote, at: socNow() };
    if (to !== "") {
      r.to = to;
    }
    list.push(r);
    v.reactions = list.slice(-AFTERPARTY_REACTIONS);
  } }]);
  if (tooMany) {
    throw socError("That's enough reactions for this room.", 8);
  }
  return JSON.stringify({ ok: true });
}

function rpcAfterpartyLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);                   // leaving is always allowed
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
