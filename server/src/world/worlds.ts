// Choosing a World (DR-011, ₹0 code per D-203). Decision D-179.
//
//   world_cards                 → {cards: [{kind: "recommended" | "friends" | "new", world_id, name, band, clues_found,
//                                 clues_total, languages, chapter, opens_at?, friends?: {count, names}}]}   up to 3
//   world_join {world_id}       → {ok, world_id} | {ok: false, error: "world_full", alternatives: [world_id]}
//                                 | {ok: false, error: "all_full", queued: true}
//   world_move {world_id}       → {ok}   30-day cooldown, a World-money cost, not during a job, trial or war (AC5)
//   world_health {world_id}     (admins) → aggregated counts only (AC8)
// One home World per player (social/world_home {world, at, movedAt}); a character per World stays (SYS-W5).
// Capacity: world_state/<system>/<worldId>_pop {count}, versioned: two joins at once can't overfill (AC4). A small
// share of extra slots is kept for players joining a connection (edge case: friends in a full World).
// "Where my friends are" uses only connections who turned on the privacy setting `show_world` (default nobody, AC2),
// never blocked players (AC3). The shared part of the cards (populations, clues) is cached for a minute (AC6).
// Stage A has one World: the API already returns the card shape (AC7).

const WORLD_HOME = "world_home";
const WORLD_CAPACITY = 2000;
const WORLD_FRIEND_SLOTS = 0.05;
const WORLD_MOVE_DAYS = 30;
const WORLD_MOVE_COST = 5000;
const WORLD_CARDS_CACHE_MS = 60000;

function worldsBase(nk: nkruntime.Nakama, now: number): any[] {
  const cached = nk.storageRead([{ collection: WORLD_STATE, key: "cards_cache", userId: SYSTEM_USER }]);
  if (cached.length > 0 && now - Number(socPlain(cached[0].value).at) < WORLD_CARDS_CACHE_MS) {
    return socPlain(cached[0].value).worlds || [];
  }
  const worlds: any[] = [];
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 10; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, WORLDS, 100, cursor);
    (listed.objects || []).forEach(function (o) { worlds.push(socPlain(o.value)); });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  const reads: nkruntime.StorageReadRequest[] = [];
  worlds.forEach(function (w) {
    reads.push({ collection: WORLD_STATE, key: w.worldId + "_pop", userId: SYSTEM_USER });
    reads.push({ collection: WORLD_STATE, key: w.worldId + "_clues", userId: SYSTEM_USER });
  });
  const found: { [k: string]: any } = {};
  for (let i = 0; i < reads.length; i += 100) {
    nk.storageRead(reads.slice(i, i + 100)).forEach(function (o) { found[o.key] = socPlain(o.value); });
  }
  const base = worlds.filter(function (w) { return w.frozen !== true && w.closed !== true && !w.legend; }).map(function (w) {
    const s = w.settings || {};
    const cap = socTuneNum(s.capacity, WORLD_CAPACITY, 10, 100000);
    const pop = Number((found[w.worldId + "_pop"] || {}).count || 0);
    const clues = (found[w.worldId + "_clues"] || {}).clues || {};
    return { world_id: w.worldId, name: String(w.name || w.worldId), pop: pop, cap: cap,
      band: pop >= cap * 0.95 ? "full" : pop >= cap * 0.4 ? "busy" : "quiet",
      clues_found: Object.keys(clues).filter(function (k) { return clues[k].holder; }).length,
      clues_total: socTuneNum(s.clues_total, 24, 0, 1000),
      languages: socIsArray(s.languages) ? s.languages.slice(0, 3) : ["en", "hi"],
      chapter: socTuneNum(s.chapter, 1, 1, 50), region: String(s.region || "in"),
      opens_at: Number(s.opens_at || 0), opened: Number(w.opened || 0) };
  });
  try {
    nk.storageWrite([{ collection: WORLD_STATE, key: "cards_cache", userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: { at: now, worlds: base } }]);
  } catch (e) {
    // another request refreshed it
  }
  return base;
}

function worldsCard(kind: string, b: any): { [key: string]: any } {
  const c: { [key: string]: any } = { kind: kind, world_id: b.world_id, name: b.name, band: b.band, clues_found: b.clues_found,
    clues_total: b.clues_total, languages: b.languages, chapter: b.chapter };
  if (b.opens_at > 0) { c.opens_at = b.opens_at; }
  return c;
}

// Connections who show their World (AC2), never blocked either way (AC3): {worldId: [names]}.
function worldsOfFriends(nk: nkruntime.Nakama, me: string): { [worldId: string]: string[] } {
  const ids: string[] = (socRead(nk, me, "connections").ids || []).slice(0, 300);
  const out: { [worldId: string]: string[] } = {};
  if (ids.length === 0) {
    return out;
  }
  const reads: nkruntime.StorageReadRequest[] = [];
  ids.forEach(function (id) {
    reads.push({ collection: SOC, key: "privacy", userId: id });
    reads.push({ collection: SOC, key: WORLD_HOME, userId: id });
    reads.push({ collection: SOC, key: "profile", userId: id });
  });
  const f: { [k: string]: any } = {};
  for (let i = 0; i < reads.length; i += 100) {
    nk.storageRead(reads.slice(i, i + 100)).forEach(function (o) { f[o.key + "/" + o.userId] = socPlain(o.value); });
  }
  ids.forEach(function (id) {
    const show = String((f["privacy/" + id] || {}).show_world || "nobody");
    const home = String((f[WORLD_HOME + "/" + id] || {}).world || "");
    if (home === "" || (show !== "connections" && show !== "everyone") || isBlocked(nk, me, id)) {
      return;
    }
    (out[home] = out[home] || []).push(String((f["profile/" + id] || {}).username || ""));
  });
  return out;
}

function rpcWorldCards(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const now = socNow();
  const t0 = Date.now();
  const base = worldsBase(nk, now);
  const open = base.filter(function (b) { return b.opens_at <= now; });
  const lang = String(socRead(nk, me, "settings").lang || "en") === "en" ? "en" : "hi";
  const region = "in";
  // AC1: headroom, language, a chapter that suits a newcomer, region.
  const score = function (b: any) {
    const headroom = Math.max(0, 1 - b.pop / b.cap);
    return headroom * 30 + (b.languages.indexOf(lang) >= 0 ? 30 : 0) + (b.chapter <= 2 ? 30 : 0) + (b.region === region ? 10 : 0);
  };
  const cards: any[] = [];
  const rec = open.filter(function (b) { return b.band !== "full"; }).sort(function (a, b) { return score(b) - score(a) || a.world_id.localeCompare(b.world_id); })[0];
  if (rec) { cards.push(worldsCard("recommended", rec)); }
  const friends = worldsOfFriends(nk, me);
  const fw = Object.keys(friends).filter(function (id) { return open.some(function (b) { return b.world_id === id; }); })
    .sort(function (a, b) { return friends[b].length - friends[a].length; })[0];
  if (fw) {
    const c = worldsCard("friends", open.filter(function (b) { return b.world_id === fw; })[0]);
    c.friends = { count: friends[fw].length, names: friends[fw].filter(function (n) { return n !== ""; }).slice(0, 3) };
    cards.push(c);
  }
  const fresh = base.filter(function (b) { return b.opens_at > now || now - b.opened < 7 * SOC_DAY_MS; })
    .filter(function (b) { return !cards.some(function (c) { return c.world_id === b.world_id; }); })
    .sort(function (a, b) { return (a.opens_at || a.opened) - (b.opens_at || b.opened); })[0];
  if (fresh) { cards.push(worldsCard("new", fresh)); }
  logger.info("world cards n=" + cards.length + " ms=" + (Date.now() - t0));   // telemetry, no ids
  return JSON.stringify({ cards: cards });
}

// Takes a slot in a World (versioned). `friend` = joining a connection there: may use the reserved slots.
function worldsTakeSlot(nk: nkruntime.Nakama, worldId: string, cap: number, friend: boolean): boolean {
  let ok = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_pop", edit: function (v) {
    const count = Number(v.count || 0);
    ok = count < cap || (friend && count < Math.floor(cap * (1 + WORLD_FRIEND_SLOTS)));
    if (ok) { v.count = count + 1; }
  } }]);
  return ok;
}

function worldsFreeSlot(nk: nkruntime.Nakama, worldId: string): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_pop", edit: function (v) {
    v.count = Math.max(0, Number(v.count || 0) - 1);
  } }]);
}

function worldsCap(w: { [key: string]: any }): number {
  return socTuneNum((w.settings || {}).capacity, WORLD_CAPACITY, 10, 100000);
}

function worldsEnsureCharacter(nk: nkruntime.Nakama, me: string, worldId: string): void {
  if (wldChar(nk, me, worldId)) {
    return;
  }
  try {
    rpcCharacterCreate({ userId: me } as any, { info: function () {}, warn: function () {}, error: function () {} } as any, nk, JSON.stringify({ world_id: worldId }));
  } catch (e) {
    // made meanwhile
  }
}

function worldsFull(nk: nkruntime.Nakama, me: string, worldId: string): string {
  const base = worldsBase(nk, socNow());
  const alts = base.filter(function (b) { return b.world_id !== worldId && b.band !== "full" && b.opens_at <= socNow(); })
    .map(function (b) { return b.world_id; }).slice(0, 3);
  if (alts.length > 0) {
    return JSON.stringify({ ok: false, error: "world_full", alternatives: alts });
  }
  // Edge case: every World is full → queue the player and alert the admins to open a new World.
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "join_queue", edit: function (v) {
    v.users = (socIsArray(v.users) ? v.users : []).filter(function (u: string) { return u !== me; }).concat([me]).slice(-5000);
    v.alert = { at: socNow(), kind: "all_worlds_full" };
  } }]);
  return JSON.stringify({ ok: false, error: "all_full", queued: true });
}

function rpcWorldJoin(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w || w.frozen === true || Number((w.settings || {}).opens_at || 0) > socNow()) {
    throw socError("No such World.", 5);
  }
  const home = socRead(nk, me, WORLD_HOME);
  if (home.world === worldId) {
    worldsEnsureCharacter(nk, me, worldId);
    return JSON.stringify({ ok: true, world_id: worldId });
  }
  if (home.world) {
    throw socError("You already live in a World. Moving has its own rules.", 7);   // AC5: one World; use world_move
  }
  const friend = worldsOfFriends(nk, me)[worldId] !== undefined;
  if (!worldsTakeSlot(nk, worldId, worldsCap(w), friend)) {
    return worldsFull(nk, me, worldId);           // AC4: coded error + alternatives
  }
  let raced = false;
  socUpdate(nk, [{ userId: me, key: WORLD_HOME, edit: function (v) {
    raced = !!v.world && v.world !== worldId;
    if (!raced) { v.world = worldId; v.at = v.at || socNow(); }
  } }]);
  if (raced) {
    worldsFreeSlot(nk, worldId);                   // two taps on two Worlds at once: only the first counts
    throw socError("You already live in a World. Moving has its own rules.", 7);
  }
  worldsEnsureCharacter(nk, me, worldId);
  return JSON.stringify({ ok: true, world_id: worldId });
}

function rpcWorldMove(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  const home = socRead(nk, me, WORLD_HOME);
  const from = String(home.world || "");
  if (!w || w.frozen === true || from === "" || from === worldId || Number((w.settings || {}).opens_at || 0) > socNow()) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const t = socTuneObj(socTuning(nk).world_move);
  const days = socTuneNum(t.days, WORLD_MOVE_DAYS, 0, 365);
  const cost = socTuneNum(t.cost, WORLD_MOVE_COST, 0, 1000000);
  if (now - Number(home.movedAt || home.at || 0) < days * SOC_DAY_MS) {
    throw socError("You can move to another World once every " + days + " days.", 8);
  }
  const ch = wldChar(nk, me, from);
  const trial = socRead(nk, me, "crew_trial");
  const crew = socMyCrew(nk, me);
  if ((ch && Number(ch.busy_until || 0) > now) || Number(trial.expires || 0) > now || (crew !== null && socCrewInWar(nk, from, crew.id))) {
    throw socError("You can't move during a job, a crew trial or a war.", 7);
  }
  if (!worldsTakeSlot(nk, worldId, worldsCap(w), worldsOfFriends(nk, me)[worldId] !== undefined)) {
    return worldsFull(nk, me, worldId);
  }
  try {
    if (cost > 0) {
      wldSpend(nk, me, from, cost, "toll", "world_move:" + worldId);   // in-game money only
    }
  } catch (e) {
    worldsFreeSlot(nk, worldId);
    throw e;
  }
  socUpdate(nk, [{ userId: me, key: WORLD_HOME, edit: function (v) { v.world = worldId; v.movedAt = now; } }]);
  worldsFreeSlot(nk, from);
  worldsEnsureCharacter(nk, me, worldId);
  return JSON.stringify({ ok: true, world_id: worldId });
}

function rpcWorldHealth(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const pop = Number(wldPart(nk, worldId, "pop").count || 0);
  // New vs veteran from the characters' creation dates (counts only).
  let fresh = 0;
  let total = 0;
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 100; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(undefined as any, WORLD_CHARS, 100, cursor);
    (listed.objects || []).forEach(function (o) {
      if (o.key !== worldId) { return; }
      total++;
      if (now - Number(socPlain(o.value).created || 0) < 7 * SOC_DAY_MS) { fresh++; }
    });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  const q = nk.storageRead([{ collection: WORLD_STATE, key: "join_queue", userId: SYSTEM_USER }]);
  const queue = q.length > 0 ? socPlain(q[0].value) : {};
  return JSON.stringify({ world_id: worldId, population: pop, capacity: worldsCap(w), characters: total, new_7d: fresh,
    veterans: total - fresh, queue: (queue.users || []).length, alert: queue.alert || null,
    gender_ratio: "not collected", island_split: "not applicable" });
}

// Account deletion: free the player's slot.
function socWorldHomeForget(nk: nkruntime.Nakama, me: string): void {
  const home = socRead(nk, me, WORLD_HOME);
  if (home.world) {
    worldsFreeSlot(nk, String(home.world));
  }
}
