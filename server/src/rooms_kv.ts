// KAALVANSH rooms (S-29, chapter 66): up to 50 people, team sizes, rules, helpers, keys and invitations.
// Everything about codes, seats, kicking and blocks is in rooms.ts; this only widens it.
//
//   room_set {level?, team_size?, rules?}   host and helpers (rules: only what stands in ROOM_RULES)
//   room_set {dress: {who, wear}}           how you stand on the ferry deck: body and clothes; looks come from your purse
//   room_helper {user_id, on}      → room view      host only; how many depends on the key
//   room_invite {user_id}          → {ok}           friends, teammates of the last days, crew; they see it for 10 minutes
//   room_invites                   → {invites: [{id, from: person, mode, people, at}]}
//   room_join {invite}             → room view      by an invitation instead of a code
//   room_keys                      → {keys: {room, master}, kauri?: …}
//   room_use_key {kind, order}     → room view      the host opens the room for 50; the time begins with the first match
//
// A room without a key: 10 people, every mode, basic rules. A key changes nothing in a fight.
// Storage: rooms/<user>/keys = {room: n, master: n, orders: [..]}, rooms/<user>/invites = {items: [{id, room, from, at}]}

const ROOM_KV_FREE = 10;
const ROOM_KV_MAX = 50;
const ROOM_KV_LEVELS = 720;
const ROOM_INVITE_MS = 10 * 60 * 1000;
const ROOM_INVITES_PER_HOUR = 60;
const ROOM_INVITE_CODE = 121;                  // Nakama notification, not stored
const ROOM_SEEN_MS = 5000;                     // a phone that polls is written down this often, not each time
const ROOM_SPLIT_MS = 15000;                   // big rooms: blocks among all of them are looked through this often
const ROOM_KEYS: { [kind: string]: { max: number; ms: number; helpers: number; all: boolean } } = {
  none: { max: ROOM_KV_FREE, ms: 0, helpers: 0, all: false },
  room: { max: ROOM_KV_MAX, ms: 24 * 3600 * 1000, helpers: 1, all: false },
  master: { max: ROOM_KV_MAX, ms: 7 * 24 * 3600 * 1000, helpers: 3, all: true },
};
// mode → most people, teams (0: as many as needed), team sizes that may be chosen
const ROOM_KV_MODES: { [mode: string]: { max: number; teams: number; sizes: number[] } } = {
  kv_survive: { max: 50, teams: 0, sizes: [1, 2, 4] },
  kv_armoury: { max: 10, teams: 1, sizes: [10] },
  kv_deathmatch: { max: 16, teams: 2, sizes: [8] },
  kv_ladder: { max: 16, teams: 0, sizes: [1] },
  kv_duel: { max: 4, teams: 2, sizes: [1, 2] },
  kv_snipers: { max: 16, teams: 2, sizes: [8] },
  kv_hardcore: { max: 50, teams: 0, sizes: [1, 2, 4] },
};
// rule → what it may be; the first one is how it comes. `all`: only with a Master Key
const ROOM_RULES: { [rule: string]: { of: (string | number | boolean)[]; all: boolean } } = {
  bots: { of: ["fill", "off", "only"], all: false },
  bots_skill: { of: ["normal", "easy", "hard"], all: false },
  view: { of: ["free", "tpp", "fpp"], all: false },
  friendly_fire: { of: [false, true], all: false },
  length: { of: [1, 0.5, 0.75, 1.5], all: false },
  entry: { of: ["code", "friends", "crew"], all: false },
  guns: { of: ["all", "pistol", "smg", "ar", "shotgun", "sniper", "none"], all: true },
  crates: { of: [1, 0, 0.5, 2, 3], all: true },
  damage: { of: [1, 0.5, 0.75, 1.5, 2], all: true },
  weather: { of: ["level", "clear", "rain", "fog", "snow", "storm"], all: true },
  start: { of: ["empty", "dressed", "armed"], all: true },
  assist: { of: [true, false], all: true },
  gyro: { of: [true, false], all: true },
  armour: { of: [true, false], all: true },
  crosshair: { of: [true, false], all: true },
  rounds: { of: [1, 3, 5, 7], all: true },
  watch_delay: { of: [30, 0, 120], all: true },
};

function roomIsKv(room: { [key: string]: any }): boolean {
  return ROOM_KV_MODES[String(room.mode || "")] !== undefined;
}

function roomKeyKind(room: { [key: string]: any }, now: number): string {
  const key = room.key || {};
  const kind = ROOM_KEYS[String(key.kind)] ? String(key.kind) : "none";
  // A key that ended while the room is in use holds until everybody has left (chapter 66, edge cases).
  return kind !== "none" && (!key.until || now < Number(key.until) || (room.members || []).length > ROOM_KV_FREE) ? kind : "none";
}

function roomMax(room: { [key: string]: any }, now: number): number {
  if (!roomIsKv(room)) {
    return ROOM_MAX;
  }
  return Math.min(ROOM_KV_MODES[String(room.mode)].max, ROOM_KEYS[roomKeyKind(room, now)].max);
}

function roomKvShape(room: { [key: string]: any }): { teams: number; size: number } {
  const m = ROOM_KV_MODES[String(room.mode)];
  let size = m.sizes.indexOf(Number(room.team_size)) >= 0 ? Number(room.team_size) : m.sizes[0];
  for (const s of m.sizes) {                   // a third friend in a duel: two against two
    if (m.teams > 0 && s > size && (room.members || []).length > m.teams * size) {
      size = s;
    }
  }
  return { teams: m.teams > 0 ? m.teams : Math.ceil(m.max / size), size: size };
}

function roomIsHelper(room: { [key: string]: any }, user: string): boolean {
  return (room.helpers || []).indexOf(user) >= 0 && roomHas(room, user);
}

function roomRulesOf(room: { [key: string]: any }): { [rule: string]: any } {
  const out: { [rule: string]: any } = {};
  for (const r in ROOM_RULES) {
    const v = (room.rules || {})[r];
    out[r] = ROOM_RULES[r].of.indexOf(v) >= 0 ? v : ROOM_RULES[r].of[0];
  }
  return out;
}

// Which rules aren't as usual: shown in gold to everybody before they press Ready.
function roomRulesChanged(rules: { [rule: string]: any }): string[] {
  return Object.keys(ROOM_RULES).filter(function (r) { return rules[r] !== ROOM_RULES[r].of[0]; });
}

// What a host or helper asked for, checked. Throws with a sentence for people.
function roomKvAsked(room: { [key: string]: any }, p: { [key: string]: any }, now: number): { [key: string]: any } {
  const out: { [key: string]: any } = {};
  const mode = String(p.mode !== undefined ? p.mode : room.mode || "");
  if (p.level !== undefined) {
    const level = Number(p.level);
    if (Math.floor(level) !== level || !(level >= 1 && level <= ROOM_KV_LEVELS)) {
      throw socError("Pick a level from 1 to " + String(ROOM_KV_LEVELS) + ".", 3);
    }
    out.level = level;
  }
  if (p.team_size !== undefined) {
    const m = ROOM_KV_MODES[mode];
    if (!m || m.sizes.indexOf(Number(p.team_size)) < 0) {
      throw socError("This mode has no teams of that size.", 3);
    }
    out.team_size = Number(p.team_size);
  }
  if (p.rules !== undefined) {
    if (typeof p.rules !== "object" || p.rules === null) {
      throw socError("That rule doesn't exist.", 3);
    }
    const all = ROOM_KEYS[roomKeyKind(room, now)].all;
    out.rules = {};
    for (const r in p.rules) {
      if (!Object.prototype.hasOwnProperty.call(ROOM_RULES, r) || ROOM_RULES[r].of.indexOf(p.rules[r]) < 0) {
        throw socError("That rule doesn't exist.", 3);
      }
      if (ROOM_RULES[r].all && !all && p.rules[r] !== ROOM_RULES[r].of[0]) {
        throw socError("This rule needs a Master Key.", 9);
      }
      out.rules[r] = p.rules[r];
    }
  }
  return out;
}

// How somebody stands on the deck. Body and found clothes are only words of the game (a phone that knows one of them not
// leaves it out); what can be bought is read from their purse, so nobody shows what they don't have.
function roomDress(nk: nkruntime.Nakama, me: string, asked: any): { [key: string]: any } {
  const word = function (w: any): boolean { return typeof w === "string" && /^[a-z0-9_]{1,24}$/.test(w); };
  const a = asked && typeof asked === "object" ? asked : {};
  const found = nk.storageRead([{ collection: SOC, key: KV_PURSE, userId: me }]);
  const on = found.length > 0 ? socPlain(socPlain(found[0].value).on) : {};
  return { who: word(a.who) ? a.who : "", wear: (socIsArray(a.wear) ? a.wear : []).filter(word).slice(0, 8),
    set: ["set"].concat(KV_SLOTS).map(function (s) { return on[s]; }).filter(word).join(",") };
}

// Everybody gets a seat in the new shape, in the order they came.
function roomSeatAll(room: { [key: string]: any }): void {
  const old = (room.members || []).slice();
  room.members = [];
  for (const m of old) {
    m.team = roomFreeTeam(room);
    room.members.push(m);
  }
}

function rpcRoomHelper(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = Date.now();
  const room = roomOwned(nk, me, now);
  const p = parseJson(payload || "{}");
  const who = String(p.user_id || "");
  if (who === "" || who === me || !roomHas(room, who)) {
    throw socError("That player isn't in your room.", 5);
  }
  const next = roomEdit(nk, room.id, function (r) {
    r.helpers = (r.helpers || []).filter(function (u: string) { return u !== who && roomHas(r, u); });
    if (p.on === true) {
      const most = ROOM_KEYS[roomKeyKind(r, now)].helpers;
      if (r.helpers.length >= most) {
        throw socError(most === 0 ? "Helpers need a Room Key." : "You have no more places for helpers.", 9);
      }
      r.helpers.push(who);
    }
  });
  return roomView(ctx, nk, next, me, now);
}

// ---------------------------------------------------------------- invitations

function roomInvitesOf(nk: nkruntime.Nakama, user: string, now: number): any[] {
  const found = roomRead(nk, "invites", user);
  const items = found ? found.value.items : [];
  return (socIsArray(items) ? items : []).filter(function (i: any) { return now - Number(i.at) < ROOM_INVITE_MS; });
}

function rpcRoomInvite(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  roomCheckPlayer(nk, me);
  const target = targetFrom(payload, me);
  const now = Date.now();
  const room = roomMine(nk, me, now);
  if (!room) {
    throw socError("You're not in a room.", 5);
  }
  const crew = socMyCrew(nk, me);
  if (isBlocked(nk, me, target) || (room.kicked || []).indexOf(target) >= 0 ||
      !(socAreConnected(nk, me, target) || socRecentTeammate(nk, me, target) || (!!crew && socCrewHas(crew, target)))) {
    throw socError("You can invite friends, crew and people you just played with.", 7);
  }
  if (roomHas(room, target)) {
    throw socError("Already in your room.", 9);
  }
  socRateLimit(nk, me, "room_invite", ROOM_INVITES_PER_HOUR, 3600 * 1000, "Too many invites. Wait a little.");
  const items = roomInvitesOf(nk, target, now).filter(function (i: any) { return i.from !== me; });
  const id = nk.uuidv4();
  items.push({ id: id, room: room.id, from: me, at: now });
  roomWrite(nk, "invites", { items: items.slice(-10) }, target);
  try {
    nk.notificationSend(target, "room_invite", { id: id, mode: String(room.mode || "last_call") }, ROOM_INVITE_CODE, me, false);
  } catch (e) {
    // not online: it's in the list for ten minutes
  }
  return JSON.stringify({ ok: true });
}

function rpcRoomInvites(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = Date.now();
  const items = roomInvitesOf(nk, me, now);
  const people = socProfiles(nk, items.map(function (i: any) { return i.from; }));
  const out: any[] = [];
  for (const i of items) {
    const r = roomRead(nk, "r_" + i.room);
    if (r && !roomIdle(r.value, now) && !isBlocked(nk, me, i.from)) {
      out.push({ id: i.id, from: socPerson(i.from, people[i.from]), mode: String(r.value.mode || "last_call"),
        people: r.value.members.length, max: roomMax(r.value, now), at: i.at });
    }
  }
  return JSON.stringify({ invites: out });
}

// The room of an invitation, used once. The one who asked must still be in it.
function roomByInvite(nk: nkruntime.Nakama, me: string, id: string, now: number): string {
  const items = roomInvitesOf(nk, me, now);
  const inv = items.filter(function (i: any) { return i.id === id; })[0];
  const r = inv ? roomRead(nk, "r_" + inv.room) : null;
  if (!r || !roomHas(r.value, inv.from) || roomIdle(r.value, now)) {
    throw socError("This invite has expired.", 5);
  }
  return String(inv.room);
}

function roomInviteDone(nk: nkruntime.Nakama, me: string, id: string, now: number): void {
  roomWrite(nk, "invites", { items: roomInvitesOf(nk, me, now).filter(function (i: any) { return i.id !== id; }) }, me);
}

// May this one come in by the code? The host can keep a room for friends or for the crew.
function roomLetsIn(nk: nkruntime.Nakama, room: { [key: string]: any }, me: string): boolean {
  if (!roomIsKv(room)) {
    return true;
  }
  const entry = roomRulesOf(room).entry;
  if (entry === "friends") {
    return socAreConnected(nk, room.owner, me);
  }
  if (entry === "crew") {
    const crew = socMyCrew(nk, room.owner);
    return !!crew && socCrewHas(crew, me);
  }
  return true;
}

// ---------------------------------------------------------------- keys

function roomKeysOf(nk: nkruntime.Nakama, me: string): { value: { [key: string]: any }; version: string } {
  const k = roomRead(nk, "keys", me);
  return { value: { room: Math.max(0, Number(k ? k.value.room : 0) || 0), master: Math.max(0, Number(k ? k.value.master : 0) || 0),
    orders: k && socIsArray(k.value.orders) ? k.value.orders : [] }, version: k ? k.version : "*" };
}

// Gives keys (the shop, presents). `order` makes sure that the same one is never given twice.
function roomGiveKey(nk: nkruntime.Nakama, me: string, kind: string, order: string): boolean {
  if (kind !== "room" && kind !== "master") {
    return false;
  }
  for (let attempt = 0; attempt < 5; attempt++) {
    const k = roomKeysOf(nk, me);
    if (k.value.orders.indexOf(order) >= 0) {
      return false;
    }
    k.value[kind] += 1;
    k.value.orders = k.value.orders.concat([order]).slice(-100);
    try {
      roomWrite(nk, "keys", k.value, me, k.version);
      return true;
    } catch (e) {
      continue;
    }
  }
  return false;
}

function rpcRoomKeys(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const k = roomKeysOf(nk, socMe(ctx, nk)).value;
  return JSON.stringify({ keys: { room: k.room, master: k.master } });
}

function rpcRoomUseKey(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = Date.now();
  const p = parseJson(payload || "{}");
  const kind = String(p.kind || "");
  const order = "use_" + String(p.order || "");
  if (kind !== "room" && kind !== "master") {
    throw socError("Pick a Room Key or a Master Key.", 3);
  }
  if (!/^use_[A-Za-z0-9-]{8,64}$/.test(order)) {
    throw socError("Try again.", 3);
  }
  const room = roomOwned(nk, me, now);
  if (roomKeyKind(room, now) === kind) {
    return roomView(ctx, nk, room, me, now);     // tapped twice, or it's open already: no second key
  }
  const k = roomKeysOf(nk, me);
  if (k.value.orders.indexOf(order) < 0) {
    if (k.value[kind] < 1) {
      throw socError(kind === "room" ? "You have no Room Key." : "You have no Master Key.", 9);
    }
    k.value[kind] -= 1;
    k.value.orders = k.value.orders.concat([order]).slice(-100);
    roomWrite(nk, "keys", k.value, me, k.version);   // a second tap at the same moment fails here
  }
  const next = roomEdit(nk, room.id, function (r) { r.key = { kind: kind, by: me, until: 0 }; });
  return roomView(ctx, nk, next, me, now);
}

// The first match with a key starts its time.
function roomKeyBegins(room: { [key: string]: any }, now: number): void {
  if (room.key && ROOM_KEYS[String(room.key.kind)] && !room.key.until) {
    room.key.until = now + ROOM_KEYS[String(room.key.kind)].ms;
  }
}

// Who sits where in the match: the game server seats each of them in their own team (S-31).
function roomKvSeats(nk: nkruntime.Nakama, here: any[]): any[] {
  const profiles = socProfiles(nk, here.map(function (m: any) { return m.user; }));
  return here.map(function (m: any) { return { id: m.user, team: Number(m.team || 0), name: String(socPerson(m.user, profiles[m.user]).username || "") }; });
}

// Game servers only: {token, tickets} → whose tickets those are ("" for a forged one or one of another match).
function rpcRoomKvWho(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw Error("Servers only.");
  }
  const p = parseJson(payload || "{}");
  const tickets = Array.isArray(p.tickets) ? p.tickets.slice(0, 50) : [];
  return JSON.stringify({ users: tickets.map(function (t: any) { return matchTicketUser(ctx, nk, String(t || ""), String(p.token || "")); }) });
}
