// Private rooms with a code (MM-007, D-1068). Lead-owned.
//
// A room is a private LAST CALL lobby: the owner creates it, shares the 6-letter code, friends join with it, pick a
// team (2 per team, up to 6 teams), and the owner starts. Everyone in the room goes to the same match; nobody else
// is added. The owner chooses whether bot teams fill the empty teams (a human without a partner always gets a
// partner bot). Room matches never change MMR or rank and give limited XP (half, capped per day), no coins and no
// challenge progress, so rooms can't be used to farm (D-1068).
//
//   room_create {bots?}          → room view                 (leaves any room you were in)
//   room_join {code}             → room view                 blocked pairs, kicked players and full rooms: refused
//   room_get                     → room view | {room: null}  the app polls ~every 2 s; marks you as here
//   room_leave                   → {ok}                      the owner role passes to the next member
//   room_set {bots?, team?, mode?} → room view               bots, mode: owner only; team: your own team
//                                                            mode "last_call" (6 teams of 2), "territory" (FUT-007,
//                                                            D-1206: 2 teams of 6) or "last_train" (FUT-006, D-1207:
//                                                            3 duos); in those two, bots always fill empty seats
//   room_kick {user_id}          → room view                 owner only; they can't come back to this room
//   room_new_code                → room view                 owner only; the old code stops working
//   room_start                   → room view                 owner only; picks an idle game server for the room
// Room view: {room: {id, code, mine (am I the owner), bots, max, mode, teams, team_size, members: [{user_id, username, avatar_id, team,
//   owner, here}], match: {host, port, token, cert, ticket, duo, mode} | null}}
//   `match` is there for ~60 s after the owner starts: each phone connects once per token.
//
// Safety (AC4): two players where one blocked the other are never in the same room. Joining is refused with a
// neutral message (it never says who blocked whom); if someone blocks a member later, the one who joined later is
// taken out on the next poll. Every action checks the 18+ gate and bans (matchmaking).
// A room where nobody has polled for 5 minutes closes. Codes use letters and digits that can't be mixed up.
//
// Storage (server only): rooms/<system>/r_<id> the room, rooms/<system>/c_<code> → {id}, rooms/<user>/mine → {id},
// rooms/<system>/m_<match token> → {room, at} (match_result uses it to know a match was a room match).

const ROOMS = "rooms";
const ROOM_MAX = 12;                           // 6 duos, the size of a LAST CALL match
const ROOM_TEAMS = 6;
const ROOM_TEAM_SIZE = 2;
const ROOM_IDLE_MS = 5 * 60 * 1000;            // MM-007 edge case: an empty room closes after 5 minutes
const ROOM_HERE_MS = 15000;                    // polled in the last 15 s = "here"; only they go to the match
const ROOM_MATCH_KEEP_MS = 60000;              // the match details stay in the room for 60 s
const ROOM_PLAY_MS = 60 * 60 * 1000;           // nobody asks while they play: the room waits this long for them at the most (D-5018)
const ROOM_HOST_MS = 30000;                    // a host who isn't heard for so long: another one leads until they're back
const ROOM_AGAIN_MS = 10000;                   // a second tap on Start within this time is the same start
const ROOM_CODE_LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";   // no 0/O, 1/I/L
const ROOM_CODE_LEN = 6;
const ROOM_MODES: { [mode: string]: { teams: number; size: number } } = {
  last_call: { teams: ROOM_TEAMS, size: ROOM_TEAM_SIZE },
  territory: { teams: 2, size: 6 },        // FUT-007 TERRITORY ZERO (D-1206)
  last_train: { teams: 3, size: 2 },       // FUT-006 LAST TRAIN (D-1207): three duos on the train
};

function roomShape(room: { [key: string]: any }): { teams: number; size: number } {
  if (roomIsKv(room)) {
    return roomKvShape(room);
  }
  return ROOM_MODES[String(room.mode || "last_call")] || ROOM_MODES.last_call;
}
const ROOM_JOINS_PER_HOUR = 20;                // guessing codes is slow
const ROOM_XP_SHARE = 0.5;                     // AC3: limited XP
const ROOM_XP_PER_DAY = 600;

function roomRead(nk: nkruntime.Nakama, key: string, userId?: string): { value: { [key: string]: any }; version: string } | null {
  const found = nk.storageRead([{ collection: ROOMS, key: key, userId: userId || SYSTEM_USER }]);
  return found.length > 0 ? { value: socPlain(found[0].value), version: found[0].version } : null;
}

function roomWrite(nk: nkruntime.Nakama, key: string, value: { [key: string]: any }, userId?: string, version?: string): void {
  const w: nkruntime.StorageWriteRequest = { collection: ROOMS, key: key, userId: userId || SYSTEM_USER, value: value,
    permissionRead: 0, permissionWrite: 0 };
  if (version) {
    w.version = version;
  }
  nk.storageWrite([w]);
}

function roomDelete(nk: nkruntime.Nakama, key: string, userId?: string): void {
  nk.storageDelete([{ collection: ROOMS, key: key, userId: userId || SYSTEM_USER }]);
}

function roomNewCode(nk: nkruntime.Nakama): string {
  for (let attempt = 0; attempt < 20; attempt++) {
    const hex = nk.uuidv4().replace(/-/g, "").slice(-ROOM_CODE_LEN * 2);
    let code = "";
    for (let i = 0; i < ROOM_CODE_LEN; i++) {
      code += ROOM_CODE_LETTERS.charAt(parseInt(hex.substring(i * 2, i * 2 + 2), 16) % ROOM_CODE_LETTERS.length);
    }
    if (!roomRead(nk, "c_" + code)) {
      return code;
    }
  }
  throw socError("Couldn't make a room code. Try again.", 14);
}

function roomCleanCode(raw: unknown): string {
  return String(raw || "").toUpperCase().replace(/[^A-Z0-9]/g, "").substring(0, ROOM_CODE_LEN);
}

// The room I'm in (tidied: closed if idle, blocked pairs split), or null.
function roomMine(nk: nkruntime.Nakama, me: string, now: number): { [key: string]: any } | null {
  const mine = roomRead(nk, "mine", me);
  if (!mine || !mine.value.id) {
    return null;
  }
  const r = roomRead(nk, "r_" + mine.value.id);
  if (!r || !roomHas(r.value, me)) {
    roomDelete(nk, "mine", me);
    return null;
  }
  if (roomIdle(r.value, now)) {
    roomClose(nk, r.value);
    return null;
  }
  return r.value;
}

function roomHas(room: { [key: string]: any }, user: string): boolean {
  return (room.members || []).some(function (m: any) { return m.user === user; });
}

// Nobody has asked for five minutes. While a match runs nobody asks, so the time counts from its end.
function roomIdle(room: { [key: string]: any }, now: number): boolean {
  const p = room.playing;
  if (p && roomIsKv(room) && now - Number(p.at) < ROOM_PLAY_MS && (!p.over || now - Number(p.over) <= ROOM_IDLE_MS)) {
    return false;
  }
  return (room.members || []).every(function (m: any) { return now - Number(m.seen || 0) > ROOM_IDLE_MS; });
}

// Does the match this room started still run? Its game server says so, not a clock.
function roomPlays(nk: nkruntime.Nakama, room: { [key: string]: any }, now: number): boolean {
  const p = room.playing;
  if (!p || p.over || now - Number(p.at) > ROOM_PLAY_MS) {
    return false;
  }
  return mmServers(nk, now).some(function (s) { return s.token === p.token; });
}

// The game server of a room's match has ended it, or came back empty after a crash.
function roomMatchOver(nk: nkruntime.Nakama, lobby: string, token: string, now: number): void {
  const key = "r_" + lobby.replace(/^room_/, "");
  for (let attempt = 0; attempt < 5; attempt++) {
    const r = roomRead(nk, key);
    if (!r || !r.value.playing || r.value.playing.token !== token || r.value.playing.over) {
      return;
    }
    r.value.playing.over = now;
    try {
      roomWrite(nk, key, r.value, SYSTEM_USER, r.version);
      return;
    } catch (e) {
      continue;   // somebody in the room asked at the same moment
    }
  }
}

// Who leads. `host` is whose room it is, `owner` who leads just now. A host whose line broke gets it back when they return
// (chapter 66); who leaves the room gives it away for good. Nobody takes it while the host is playing.
function roomPassOn(nk: nkruntime.Nakama, room: { [key: string]: any }, now: number): void {
  const helpers = (room.helpers || []).filter(function (u: string) { return roomHas(room, u); });
  if (!room.host || !roomHas(room, room.host)) {
    room.host = roomHas(room, room.owner) ? room.owner : helpers[0] || room.members[0].user;
    room.owner = room.host;
  }
  if (!roomIsKv(room)) {
    if (!roomHas(room, room.owner)) { room.owner = room.host; }
    return;
  }
  const seen = function (user: string): number {
    return Number((room.members.filter(function (m: any) { return m.user === user; })[0] || {}).seen || 0);
  };
  if (now - seen(room.host) <= ROOM_HOST_MS) {
    room.owner = room.host;
    return;
  }
  if (roomHas(room, room.owner) && room.owner !== room.host && now - seen(room.owner) <= ROOM_HOST_MS) {
    return;   // somebody leads already
  }
  const here = function (user: string): boolean { return now - seen(user) < ROOM_HERE_MS; };
  const next = helpers.filter(here)[0] || room.members.map(function (m: any) { return m.user; }).filter(here)[0];
  if (next && !(room.playing && (room.playing.who || []).indexOf(room.host) >= 0 && roomPlays(nk, room, now))) {
    room.owner = next;
  } else if (!roomHas(room, room.owner)) {
    room.owner = room.host;
  }
}

function roomClose(nk: nkruntime.Nakama, room: { [key: string]: any }): void {
  for (const m of room.members || []) {
    const mine = roomRead(nk, "mine", m.user);
    if (mine && mine.value.id === room.id) {
      roomDelete(nk, "mine", m.user);
    }
  }
  roomDelete(nk, "c_" + room.code);
  roomDelete(nk, "r_" + room.id);
}

// AC4: whoever joined later leaves when a block exists between two members. Returns the users taken out.
function roomSplitBlocked(nk: nkruntime.Nakama, room: { [key: string]: any }): string[] {
  const keep: any[] = [];
  const out: string[] = [];
  const blocks: { [user: string]: any } = {};   // each list is read once, not once for every pair
  for (const m of room.members || []) {
    blocks[m.user] = readList(nk, m.user, "blocks");
  }
  for (const m of room.members || []) {
    if (keep.some(function (k: any) { return blocks[k.user].indexOf(m.user) >= 0 || blocks[m.user].indexOf(k.user) >= 0; })) {
      out.push(m.user);
    } else {
      keep.push(m);
    }
  }
  room.members = keep;
  return out;
}

// Reads, changes and writes the room with a version check (two phones polling at once can't lose a change).
function roomEdit(nk: nkruntime.Nakama, id: string, edit: (room: { [key: string]: any }) => void): { [key: string]: any } {
  for (let attempt = 0; attempt < 5; attempt++) {
    const r = roomRead(nk, "r_" + id);
    if (!r) {
      throw socError("This room has closed.", 5);
    }
    const room = r.value;
    edit(room);
    // Two who blocked each other: looked through each time in small rooms, every 15 s in big ones (50 people asking all
    // the time would be thousands of reads).
    const big = (room.members || []).length > ROOM_MAX;
    const removed = !big || Date.now() - Number(room.split_at || 0) > ROOM_SPLIT_MS ? roomSplitBlocked(nk, room) : [];
    if (big && Date.now() - Number(room.split_at || 0) > ROOM_SPLIT_MS) {
      room.split_at = Date.now();
    }
    if ((room.members || []).length === 0) {
      roomClose(nk, room);
      return room;
    }
    roomPassOn(nk, room, Date.now());
    try {
      roomWrite(nk, "r_" + id, room, SYSTEM_USER, r.version);
    } catch (e) {
      continue;   // someone else changed the room at the same moment: read it again
    }
    for (const u of removed) {
      roomForgetMine(nk, u, id);
    }
    return room;
  }
  throw socError("The room is busy. Try again in a moment.", 14);
}

function roomForgetMine(nk: nkruntime.Nakama, user: string, id: string): void {
  const mine = roomRead(nk, "mine", user);
  if (mine && mine.value.id === id) {
    roomDelete(nk, "mine", user);
  }
}

function roomFreeTeam(room: { [key: string]: any }): number {
  const shape = roomShape(room);
  let best = 0;
  for (let t = 0; t < shape.teams; t++) {
    if (room.mode === "territory" || roomIsKv(room) && shape.teams === 2) {   // two big teams: the emptier one
      if (roomTeamCount(room, t) < roomTeamCount(room, best)) {
        best = t;
      }
    } else if (roomTeamCount(room, t) < shape.size) {
      return t;
    }
  }
  return best;
}

function roomTeamCount(room: { [key: string]: any }, team: number): number {
  return (room.members || []).filter(function (m: any) { return m.team === team; }).length;
}

function roomCheckPlayer(nk: nkruntime.Nakama, me: string): void {
  if (!accountReady(nk, me)) {
    throw socError(socBetaOk(nk, me) ? "Confirm your age and accept the terms first." : "Enter your invite code first (closed beta).", 9);
  }
  socRequireNoBan(nk, me, "matchmaking");
}

function roomView(ctx: nkruntime.Context, nk: nkruntime.Nakama, room: { [key: string]: any } | null, me: string, now: number): string {
  if (!room || !roomHas(room, me)) {
    return JSON.stringify({ room: null });
  }
  const ids = room.members.map(function (m: any) { return m.user; });
  const profiles = socProfiles(nk, ids);
  let match: { [key: string]: any } | null = null;
  const a = (room.assigned || {})[me];
  // Who closed the game in the middle finds the way back as long as the match runs (rooms of KAALVANSH).
  if (a && (now - Number(a.at) < ROOM_MATCH_KEEP_MS || roomIsKv(room) && roomPlays(nk, room, now))) {
    match = { host: a.host, port: a.port, token: a.token, cert: a.cert, duo: a.duo, mode: String(a.mode || "last_call"),
      ticket: matchTicket(ctx, nk, me, a.token), group_id: "room_" + room.id };
  }
  return JSON.stringify({ room: {
    id: room.id, code: room.code, mine: room.owner === me, bots: room.bots !== false, max: roomMax(room, now),
    mode: String(room.mode || "last_call"), teams: roomShape(room).teams, team_size: roomShape(room).size,
    members: room.members.map(function (m: any) {
      const person = socPerson(m.user, profiles[m.user]);
      person.team = m.team;
      person.owner = m.user === room.owner;
      person.helper = roomIsHelper(room, m.user);
      if (m.dress) { person.dress = m.dress; }
      person.here = now - Number(m.seen || 0) < ROOM_HERE_MS;
      return person;
    }),
    match: match,
    kv: roomIsKv(room) ? { level: Number(room.level || 1), rules: roomRulesOf(room), changed: roomRulesChanged(roomRulesOf(room)),
      key: roomKeyKind(room, now), key_until: Number((room.key || {}).until || 0), helper: roomIsHelper(room, me) } : null,
  } });
}

function roomLeaveAny(nk: nkruntime.Nakama, me: string, now: number): void {
  const room = roomMine(nk, me, now);
  if (room) {
    roomEdit(nk, room.id, function (r) {
      r.members = (r.members || []).filter(function (m: any) { return m.user !== me; });
    });
  }
  roomDelete(nk, "mine", me);
}

function rpcRoomCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  roomCheckPlayer(nk, me);
  socRateLimit(nk, me, "room_create", 10, 3600 * 1000, "You've made a lot of rooms. Try again later.");
  const p = parseJson(payload || "{}");
  const now = Date.now();
  roomLeaveAny(nk, me, now);
  const id = nk.uuidv4().replace(/-/g, "").substring(0, 16);
  const code = roomNewCode(nk);
  const room = { id: id, code: code, owner: me, host: me, bots: p.bots !== false, created: now, kicked: [] as string[],
    members: [{ user: me, team: 0, seen: now, joined: now }], assigned: {} };
  roomWrite(nk, "c_" + code, { id: id }, SYSTEM_USER, "*");
  roomWrite(nk, "r_" + id, room);
  roomWrite(nk, "mine", { id: id }, me);
  socMetric(nk, now, function (v) { v.rooms = Number(v.rooms || 0) + 1; });   // telemetry: rooms per day
  logger.info("room created");   // no ids or codes in logs
  return roomView(ctx, nk, room, me, now);
}

function rpcRoomJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  roomCheckPlayer(nk, me);
  socRateLimit(nk, me, "room_join", ROOM_JOINS_PER_HOUR, 3600 * 1000, "Too many tries. Wait a while before joining a room.");
  const asked = parseJson(payload || "{}");
  const now = Date.now();
  const invite = asked.invite !== undefined ? String(asked.invite) : "";
  const code = roomCleanCode(asked.code);
  if (invite === "" && code.length !== ROOM_CODE_LEN) {
    throw socError("Room codes have 6 letters and numbers.", 3);
  }
  const link = invite === "" ? roomRead(nk, "c_" + code) : null;
  const target = invite !== "" ? roomRead(nk, "r_" + roomByInvite(nk, me, invite, now)) : link ? roomRead(nk, "r_" + link.value.id) : null;
  if (target && roomIdle(target.value, now)) {
    roomClose(nk, target.value);   // a code from long ago: nobody is there any more, and now it's free again
  }
  if (!target || roomIdle(target.value, now)) {
    throw socError("No room with that code. Check it with your friend.", 5);
  }
  const current = roomMine(nk, me, now);
  if (current && current.id === target.value.id) {
    return roomView(ctx, nk, current, me, now);
  }
  // Checked before leaving your current room, so a refused join changes nothing.
  const refuse = function (room: { [key: string]: any }): void {
    if ((room.kicked || []).indexOf(me) >= 0 ||
        (room.members || []).some(function (m: any) { return isBlocked(nk, me, m.user); })) {
      throw socError("You can't join this room.", 7);   // never says who blocked whom (AC4)
    }
    if (invite === "" && !roomLetsIn(nk, room, me)) {
      throw socError("The host invites people to this room.", 7);
    }
    if ((room.members || []).length >= roomMax(room, now)) {
      throw socError("This room is full.", 9);
    }
  };
  refuse(target.value);
  roomLeaveAny(nk, me, now);
  const room = roomEdit(nk, target.value.id, function (r) {
    refuse(r);
    r.members.push({ user: me, team: roomFreeTeam(r), seen: now, joined: now });
  });
  roomWrite(nk, "mine", { id: room.id }, me);
  if (invite !== "") {
    roomInviteDone(nk, me, invite, now);
  }
  return roomView(ctx, nk, room, me, now);
}

function rpcRoomGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = Date.now();
  const room = roomMine(nk, me, now);
  if (!room) {
    return JSON.stringify({ room: null });
  }
  const mine = (room.members || []).filter(function (m: any) { return m.user === me; })[0];
  if ((room.members || []).length > ROOM_MAX && now - Number(mine.seen || 0) < ROOM_SEEN_MS && now - Number(room.split_at || 0) < ROOM_SPLIT_MS) {
    return roomView(ctx, nk, room, me, now);   // a big room is only read most of the time
  }
  const plays = roomIsKv(room) && roomPlays(nk, room, now);
  const next = roomEdit(nk, room.id, function (r) {
    for (const m of r.members || []) {
      if (m.user === me) { m.seen = now; }
    }
    for (const uid in r.assigned || {}) {
      if (now - Number(r.assigned[uid].at) > ROOM_MATCH_KEEP_MS && !plays) { delete r.assigned[uid]; }
    }
  });
  return roomView(ctx, nk, next, me, now);
}

function rpcRoomLeave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  roomLeaveAny(nk, me, Date.now());
  return JSON.stringify({ ok: true });
}

function roomOwned(nk: nkruntime.Nakama, me: string, now: number): { [key: string]: any } {
  const room = roomMine(nk, me, now);
  if (!room) {
    throw socError("You're not in a room.", 5);
  }
  if (room.owner !== me) {
    throw socError("Only the room owner can do that.", 7);
  }
  return room;
}

// The host, or one of the helpers.
function roomLed(nk: nkruntime.Nakama, me: string, now: number): { [key: string]: any } {
  const room = roomMine(nk, me, now);
  return room && roomIsHelper(room, me) ? room : roomOwned(nk, me, now);
}

function rpcRoomSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const p = parseJson(payload || "{}");
  const now = Date.now();
  const room = roomMine(nk, me, now);
  if (!room) {
    throw socError("You're not in a room.", 5);
  }
  const leads = room.owner === me || roomIsHelper(room, me);
  if (p.bots !== undefined && !leads) {
    throw socError("Only the room owner can switch bots on or off.", 7);
  }
  if ((p.level !== undefined || p.team_size !== undefined || p.rules !== undefined) && !leads) {
    throw socError("Only the host can change the rules.", 7);
  }
  if (p.mode !== undefined && !leads) {
    throw socError("Only the room owner can change the mode.", 7);
  }
  if (p.mode !== undefined && !ROOM_MODES[String(p.mode)] && !ROOM_KV_MODES[String(p.mode)]) {
    throw socError("Pick LAST CALL, TERRITORY ZERO or LAST TRAIN.", 3);
  }
  const kv = roomKvAsked(room, p, now);
  const dress = p.dress !== undefined ? roomDress(nk, me, p.dress) : null;
  let team = -1;
  if (p.team !== undefined) {
    team = Math.floor(Number(p.team));
    const teams = roomShape({ mode: p.mode !== undefined ? p.mode : room.mode, team_size: kv.team_size || room.team_size }).teams;
    if (!(team >= 0 && team < teams)) {
      throw socError("Pick a team from 1 to " + String(teams) + ".", 3);
    }
  }
  const next = roomEdit(nk, room.id, function (r) {
    if (p.bots !== undefined) {
      r.bots = p.bots === true;
    }
    if (p.mode !== undefined && String(p.mode) !== String(r.mode || "last_call")) {
      const before = r.mode;
      r.mode = String(p.mode);
      if ((r.members || []).length > roomMax(r, now)) {
        r.mode = before;
        throw socError("Too many people here for that mode.", 9);
      }
      r.team_size = 0;
      roomSeatAll(r);   // in join order (the owner's own team pick below still applies)
    }
    if (kv.level !== undefined) {
      r.level = kv.level;
    }
    if (kv.team_size !== undefined && kv.team_size !== roomShape(r).size) {
      r.team_size = kv.team_size;
      roomSeatAll(r);
    }
    if (kv.rules !== undefined) {
      const rules = r.rules || {};
      for (const k in kv.rules) {
        rules[k] = kv.rules[k];
      }
      r.rules = rules;
      if (kv.rules.bots !== undefined) {
        r.bots = kv.rules.bots !== "off";
      }
    }
    if (dress) {
      for (const m of r.members || []) {
        if (m.user === me) { m.dress = dress; }
      }
    }
    if (team >= 0) {
      const m = (r.members || []).filter(function (x: any) { return x.user === me; })[0];
      if (m && m.team !== team) {
        if (roomTeamCount(r, team) >= roomShape(r).size) {
          throw socError("That team is full.", 9);
        }
        m.team = team;
      }
    }
  });
  return roomView(ctx, nk, next, me, now);
}

function rpcRoomKick(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = Date.now();
  const room = roomLed(nk, me, now);
  const who = String(parseJson(payload || "{}").user_id || "");
  if (who === "" || who === me || who === room.owner || !roomHas(room, who)) {
    throw socError("That player isn't in your room.", 5);
  }
  const next = roomEdit(nk, room.id, function (r) {
    r.members = (r.members || []).filter(function (m: any) { return m.user !== who; });
    r.kicked = (r.kicked || []).concat([who]).slice(-50);
    r.helpers = (r.helpers || []).filter(function (u: string) { return u !== who; });
    if (r.assigned) { delete r.assigned[who]; }
  });
  roomForgetMine(nk, who, room.id);
  return roomView(ctx, nk, next, me, now);
}

function rpcRoomNewCode(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = Date.now();
  const room = roomOwned(nk, me, now);
  socRateLimit(nk, me, "room_code", 20, 3600 * 1000, "You've changed the code a lot. Try again later.");
  const code = roomNewCode(nk);
  roomWrite(nk, "c_" + code, { id: room.id }, SYSTEM_USER, "*");
  const old = room.code;
  const next = roomEdit(nk, room.id, function (r) { r.code = code; });
  roomDelete(nk, "c_" + old);   // the leaked code stops working
  return roomView(ctx, nk, next, me, now);
}

// Seats: each room team is a duo (one duo key); a lone player gets a partner bot (game server rule).
function rpcRoomStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  roomCheckPlayer(nk, me);
  const now = Date.now();
  const room = roomOwned(nk, me, now);
  if (mmDraining(nk, now)) {
    throw socError("The game is being updated. Try again in a few minutes.", 14);      // LB-7
  }
  const p = room.playing;
  if (roomIsKv(room) && p && roomPlays(nk, room, now)) {
    if (now - Number(p.at) < ROOM_AGAIN_MS) {
      return roomView(ctx, nk, room, me, now);   // tapped twice, or the answer was lost: one start, one game server
    }
    if ((room.members || []).some(function (m: any) { return m.user !== me && p.who.indexOf(m.user) >= 0 && Number(m.seen || 0) < Number(p.at) + ROOM_AGAIN_MS; })) {
      throw socError("Your friends are still playing. Wait for them.", 9);
    }
  }
  const here = (room.members || []).filter(function (m: any) { return m.user === me || now - Number(m.seen || 0) < ROOM_HERE_MS; });
  for (const m of here) {
    if (m.user !== me && (!accountReady(nk, m.user) || hasBan(nk, m.user, "matchmaking"))) {
      throw socError("Someone in the room can't play right now.", 9);
    }
  }
  const s = roomPickServer(nk, here, room, now);
  if (!s) {
    throw socError("No game server is free right now. Try again in a moment.", 14);
  }
  const keys: { [team: string]: string } = {};
  const next = roomEdit(nk, room.id, function (r) {
    r.assigned = {};
    for (const m of here) {
      if (keys[m.team] === undefined) {
        // A team key seats teammates together (a lone LAST CALL player gets a partner bot instead; in TERRITORY ZERO and
        // LAST TRAIN even one person's team needs its key so the server keeps the room's teams apart).
        keys[m.team] = roomTeamCount({ members: here }, m.team) >= 2 || (r.mode && r.mode !== "last_call")
          ? nk.uuidv4().replace(/-/g, "").substring(20) : "";
      }
      r.assigned[m.user] = { host: s.host, port: s.port, token: s.token || "", cert: s.cert || "", duo: keys[m.team], at: now,
        mode: String(r.mode || "last_call") };
    }
    r.playing = { token: s.token || "", at: now, who: here.map(function (m: any) { return m.user; }) };
    r.started = Number(r.started || 0) + 1;
    roomKeyBegins(r, now);
  });
  roomWrite(nk, "m_" + String(s.token), { room: room.id, at: now });   // AC3: match_result knows it was a room match
  logger.info("room match started: %s players, bots %s", String(here.length), String(room.bots !== false));
  return roomView(ctx, nk, next, me, now);
}

// An idle game server, given a brand-new token for this room only (lobby "room_<id>": find_match never adds
// strangers to it). Expected humans = the players starting, so the match begins once they've all connected.
function roomPickServer(nk: nkruntime.Nakama, here: any[], room: { [key: string]: any }, now: number): GameServer | null {
  const size = here.length;
  const servers = mmServers(nk, now);
  const seats = roomIsKv(room) ? roomKvSeats(nk, here) : [];
  for (const s of servers) {
    if (s.token || s.state !== "idle") {
      continue;
    }
    s.token = nk.uuidv4().replace(/-/g, "");
    s.seed = Math.floor(Math.random() * 1000000) + 1;
    s.assigned = now;
    s.humansExpected = size;
    s.reserved = size;
    s.mode = String(room.mode || "last_call");
    s.lobby = "room_" + room.id;
    s.caseId = "";
    s.room = true;
    s.bots = room.bots !== false;
    s.kv = roomIsKv(room) ? { level: Number(room.level || 1), team_size: roomShape(room).size, rules: roomRulesOf(room), seats } : undefined;
    if (writeServerIf(nk, s, s._v || "*")) {
      return s;
    }
  }
  return null;
}

// match_result (Agent B's recent.ts) asks whether a match token belonged to a private room (AC3).
function roomMatch(nk: nkruntime.Nakama, token: string): boolean {
  return /^[A-Za-z0-9]{8,64}$/.test(token) && roomRead(nk, "m_" + token) !== null;
}

// AC3: the XP a room match may give: half, and at most ROOM_XP_PER_DAY a day (counted in progress `v`).
function roomXp(v: { [key: string]: any }, xp: number, now: number): number {
  const day = Math.floor(now / 86400000);
  if (Number(v.room_xp_day) !== day) {
    v.room_xp_day = day;
    v.room_xp = 0;
  }
  const give = Math.max(0, Math.min(Math.floor(xp * ROOM_XP_SHARE), ROOM_XP_PER_DAY - Number(v.room_xp || 0)));
  v.room_xp = Number(v.room_xp || 0) + give;
  return give;
}
