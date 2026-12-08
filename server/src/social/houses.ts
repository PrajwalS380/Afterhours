// Houses, dossiers and apprentices (DR-089, ₹0 code per D-203). Decision D-1006.
//
//   house_create {name, crest}        your House: a unique, filtered family name (first claim wins; taken → suggestions)
//                                     and a cosmetic crest. One House per account; renaming isn't offered
//   house_get {user_id?}              → name, crest, legacy level and the characters whose dossiers you may see
//   dossier_set {world_id, visibility: public | friends | private}   per character (default private) (AC2)
//   dossier_get {user_id, world_id}   → a character's life from the World event log, if its visibility allows
//   house_retire {world_id, confirm}  retire your character in a World (7-day undo and an NPC mentor: DR-090,
//                                     legacy.ts); the House keeps its story and contacts for an apprentice
//   house_apprentice {world_id}       a new character of the House in that World: old contacts (NPCs who remember),
//                                     the crest and a letter. No money, gear, reputation, lives or rank (AC3)
// One active character per World per House: a House is one account, and an account has one character per World.
// Account deletion removes the House and releases its name; World events no longer name the player (AC4).

const HOUSE_NAMES = "house_names";
const HOUSE_CRESTS = ["lion", "elephant", "peacock", "cobra", "lotus", "tiger", "falcon", "anchor", "wheel", "moon", "sun", "key"];
const HOUSE_VIS = ["public", "friends", "private"];
const HOUSE_INHERIT = ["contacts", "crest", "letter", "house"];   // AC3: everything an apprentice receives

function houseNameProblem(name: string): string {
  if (!/^[A-Za-z][A-Za-z ]{1,18}[A-Za-z]$/.test(name) || name.indexOf("  ") >= 0) {
    return "Use 3 to 20 letters and single spaces.";
  }
  const safe = safetyCheck(name, { shieldContacts: true, filter: "strict" });
  if (socNameBlocked(name.replace(/ /g, "")) || crewAccNameRefused(name) || safe.text !== name || safe.review.length > 0 || safe.contactHidden) {
    return "That name isn't available.";
  }
  return "";
}

function houseKey(name: string): string {
  return socNameKey(name.replace(/ /g, ""));     // look-alikes ("H0use", "House ") count as the same name
}

function rpcHouseCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const name = String(req.name || "").trim();
  const crest = String(req.crest || "");
  const problem = houseNameProblem(name);
  if (problem !== "") {
    throw socError(problem, 3);
  }
  if (HOUSE_CRESTS.indexOf(crest) < 0) {
    throw socError("Bad request.", 3);
  }
  if (socRead(nk, me, "house").name) {
    throw socError("You already have a House.", 6);
  }
  const key = houseKey(name);
  const held = nk.storageRead([{ collection: HOUSE_NAMES, key: key, userId: SYSTEM_USER }]);
  const free = held.length === 0 || socPlain(held[0].value).userId === "deleted";
  try {
    // AC1: version "*" (or the released record's version): the first claim wins, even with two taps at once.
    nk.storageWrite([{ collection: HOUSE_NAMES, key: key, userId: SYSTEM_USER, value: { userId: me, name: name, at: socNow() },
      version: held.length === 0 ? "*" : free ? held[0].version : "x-taken", permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    return JSON.stringify({ ok: false, status: "taken", suggestions: houseSuggestions(nk, name) });
  }
  socUpdate(nk, [{ userId: me, key: "house", edit: function (v) { v.name = name; v.crest = crest; v.at = socNow(); v.retired = v.retired || {}; } }]);
  return JSON.stringify({ ok: true, name: name });
}

function houseSuggestions(nk: nkruntime.Nakama, name: string): string[] {
  const base = name.substring(0, 12);
  const out: string[] = [];
  ["House " + base, base + " Line", base + " Clan", "Old " + base, base + " Kin"].forEach(function (s) {
    const t = s.substring(0, 20).trim();
    if (out.length < 3 && houseNameProblem(t) === "" && nk.storageRead([{ collection: HOUSE_NAMES, key: houseKey(t), userId: SYSTEM_USER }]).length === 0) {
      out.push(t);
    }
  });
  return out;
}

function houseCharacters(nk: nkruntime.Nakama, user: string): any[] {
  const out: any[] = [];
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 5; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(user, WORLD_CHARS, 100, cursor);
    (listed.objects || []).forEach(function (o) { out.push(socPlain(o.value)); });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  return out;
}

// Legacy level from the characters' achievements: life XP and good reputation, retired characters included.
function houseLegacy(chars: any[], retired: { [w: string]: any }): number {
  let points = 0;
  const add = function (xp: { [life: string]: number }, rep: number) {
    Object.keys(xp || {}).forEach(function (l) { points += Number(xp[l] || 0) / 100; });
    points += Math.max(0, rep) / 50;
  };
  chars.forEach(function (c) { add((c.lives || {}).xp || {}, Number(c.reputation || 0)); });
  Object.keys(retired || {}).forEach(function (w) { (retired[w].past || []).forEach(function (p: any) { add(p.xp || {}, Number(p.reputation || 0)); }); });
  return Math.min(50, Math.floor(Math.sqrt(points)));
}

// AC2: who may see a character's dossier.
function houseCanSee(nk: nkruntime.Nakama, viewer: string, owner: string, vis: string): boolean {
  if (viewer === owner) { return true; }
  if (isBlocked(nk, viewer, owner)) { return false; }
  return vis === "public" || (vis === "friends" && socAreConnected(nk, viewer, owner));
}

function rpcHouseGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const user = socUserIdFrom(parseJson(payload), "user_id") || me;
  const h = socRead(nk, user, "house");
  if (!h.name || (user !== me && isBlocked(nk, me, user))) {
    throw socError("No House here.", 5);
  }
  const vis = socRead(nk, user, "dossier").vis || {};
  const chars = houseCharacters(nk, user);
  return JSON.stringify({ name: h.name, crest: h.crest, legacy_level: houseLegacy(chars, h.retired || {}),
    characters: chars.filter(function (c) { return houseCanSee(nk, me, user, vis[c.worldId] || "private"); })
      .map(function (c) { return { world_id: c.worldId, visibility: user === me ? vis[c.worldId] || "private" : undefined }; }) });
}

function rpcDossierSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const vis = String(req.visibility || "");
  if (HOUSE_VIS.indexOf(vis) < 0 || !wldChar(nk, me, worldId)) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ userId: me, key: "dossier", edit: function (v) { v.vis = v.vis || {}; v.vis[worldId] = vis; } }]);
  return JSON.stringify({ ok: true, visibility: vis });
}

// The dossier: generated from the World event log (public events naming this player), never from chats or dates.
function houseDossier(nk: nkruntime.Nakama, worldId: string, user: string, since: number): { [key: string]: any } {
  const w = wldRecord(nk, worldId);
  const top = Number(w ? w.seq : 0);
  const mine = wldReadEvents(nk, worldId, Math.max(1, top - 999), top).filter(function (e) {
    return e.visibility === "public" && (e.actors || []).indexOf(user) >= 0 && Number(e.at) >= since;
  });
  const counts: { [type: string]: number } = {};
  mine.forEach(function (e) { counts[e.type] = (counts[e.type] || 0) + 1; });
  return { counts: counts, recent: mine.slice(-20).reverse().map(function (e) { return { type: e.type, at: e.at }; }) };
}

function rpcDossierGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const user = socUserIdFrom(req, "user_id") || me;
  const worldId = String(req.world_id || "");
  const ch = wldChar(nk, user, worldId);
  const vis = (socRead(nk, user, "dossier").vis || {})[worldId] || "private";
  if (!ch || !houseCanSee(nk, me, user, vis)) {
    throw socError("This dossier is private.", 7);   // the same answer whether or not it exists
  }
  const h = socRead(nk, user, "house");
  return JSON.stringify(Object.assign({ world_id: worldId, house: h.name || "", created: ch.created,
    apprentice_of: ch.house && ch.house.apprentice ? true : false }, houseDossier(nk, worldId, user, Number(ch.created || 0))));
}

function rpcHouseRetire(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const h = socRead(nk, me, "house");
  const ch = wldChar(nk, me, worldId);
  if (!h.name || !ch) {
    throw socError("Bad request.", 3);
  }
  if (ch.iron) {
    throw socError("Iron characters can't retire. Leave Iron first if you haven't fought yet.", 9);
  }
  if (req.confirm !== true) {
    throw socError("Retiring is for good. Confirm to continue.", 3);
  }
  const topLife = Object.keys((ch.lives || {}).xp || {}).sort(function (a, b) { return Number(ch.lives.xp[b]) - Number(ch.lives.xp[a]); })[0] || "";
  const record = { charId: ch.charId, created: ch.created, retired: socNow(), xp: (ch.lives || {}).xp || {}, reputation: Number(ch.reputation || 0),
    contacts: socIsArray(ch.contacts) ? ch.contacts.slice(0, 50) : [], topLife: topLife };
  // The House keeps the story first (once per character, so a retry can't double it), then the World character goes.
  socUpdate(nk, [{ userId: me, key: "house", edit: function (v) {
    v.retired = v.retired || {};
    const r = v.retired[worldId] = v.retired[worldId] || { past: [] };
    if (!r.past.some(function (p: any) { return p.charId === record.charId; })) { r.past = r.past.concat([record]).slice(-10); }
  } }]);
  const until = legacyRetireCore(nk, me, worldId, ch);   // DR-090: 7-day undo, then an NPC mentor
  logger.info("legacy retire");                    // telemetry: retirements, no ids
  return JSON.stringify({ ok: true, undo_until: until });
}

function rpcHouseApprentice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const h = socRead(nk, me, "house");
  const past: any[] = h.name && h.retired && h.retired[worldId] ? h.retired[worldId].past || [] : [];
  const last = past[past.length - 1];
  if (!last || last.apprenticed) {
    throw socError("Your House has no retired character in this World.", 9);
  }
  rpcCharacterCreate(ctx, logger, nk, JSON.stringify({ world_id: worldId }));   // throws if one already exists
  // AC3: only the listed items. Money, gear, reputation, lives and rank start from zero like any new character.
  socCharEdit(nk, me, worldId, function (v) {
    v.contacts = (last.contacts || []).slice(0, 50);
    v.crest = h.crest;
    v.letter = { from: "mentor", life: last.topLife || "", at: socNow() };
    v.house = { name: h.name, apprentice: true };
  });
  socUpdate(nk, [{ userId: me, key: "house", edit: function (v) {
    const p = v.retired[worldId].past;
    p[p.length - 1].apprenticed = socNow();
  } }]);
  return JSON.stringify({ ok: true, inherited: HOUSE_INHERIT });
}

// AC4: account deletion releases the House name (the House itself is a social object, deleted with the rest).
function socHousesForget(nk: nkruntime.Nakama, me: string): void {
  const h = socRead(nk, me, "house");
  if (h.name) {
    nk.storageWrite([{ collection: HOUSE_NAMES, key: houseKey(String(h.name)), userId: SYSTEM_USER, value: { userId: "deleted", releasedAt: socNow() },
      permissionRead: 0, permissionWrite: 0 }]);
  }
}
