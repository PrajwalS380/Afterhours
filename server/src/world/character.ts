// Character persistence per World (SYS-W5, ₹0 code per D-203). Decision D-171.
//
//   character_create {world_id}                 → {character}   one per World per account (AC1; D-56)
//   character_get {world_id, user_id?}          → own: the full record; someone else: a public card {name, look,
//                                                 crew, reputation} (blocked or banned: not found)
//   character_look_set {world_id}               → {ok}   copies your current look (appearance_get, DR-006, already
//                                                 validated) onto this character
//   character_settings_set {world_id, settings: {show_reputation: bool}} → {ok}
//   character_ledger {world_id, before?}        → {entries: [{at, change, balance, source, reason}], more}   your own
// The client can't write anything else (AC3). Gear and money change ONLY from the game server's signed match report:
// each player in `match_result.players` may carry `world_char: {money, gear_add: [ids], gear_remove: [ids],
// reputation}`, applied once per match and character (idempotency key = match id + character, edge case).
// World money is its own currency with its own ledger (one row per change, with the source; AC2). It can never be
// bought with real money, turned into coins or cashed out, and no RPC sells it (AC5; ECO-006/007).
// Storage (owned by the player, server-only): world_chars/<user>/<worldId>, world_ledger/<user>/<worldId>.

const WORLD_CHARS = "world_chars";
const WORLD_LEDGER = "world_ledger";
const CHAR_GEAR_MAX = 200;
const CHAR_LEDGER_KEEP = 500;
const CHAR_MONEY_STEP = 100000;

function wldChar(nk: nkruntime.Nakama, userId: string, worldId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: WORLD_CHARS, key: worldId, userId: userId }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function rpcCharacterCreate(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  if (w.legend) {
    throw socError(LEGEND_READ_ONLY, 9);           // DR-048: no new characters in a Legend World
  }
  const now = socNow();
  const app = socAppearanceRead(nk, me);
  const value = { charId: nk.uuidv4(), worldId: worldId, accountId: me, look: app ? socAppearanceRender(app) : null,
    lives: {}, skills: {}, reputation: 0, gear: [], money: 0, heat: 0, settings: { show_reputation: true },
    created: now, lastSeen: now, applied: [] };
  try {
    // Version "*" = only if there is none yet: one character per World per account, even with two taps at once.
    nk.storageWrite([{ collection: WORLD_CHARS, key: worldId, userId: me, value: value, version: "*", permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    throw socError("You already have a character in this World.", 6);
  }
  logger.info("character created");               // telemetry: characters per account, no ids
  return JSON.stringify({ character: value });
}

function rpcCharacterGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const target = socUserIdFrom(req, "user_id") || me;
  const c = wldChar(nk, target, worldId);
  if (target === me) {
    return JSON.stringify({ character: c });
  }
  socRequireReady(nk, me);
  // AC4: a banned player's character leaves public views; blocks hide it both ways.
  if (!c || isBlocked(nk, me, target) || hasBan(nk, target, "all") || hasBan(nk, target, "matchmaking")) {
    return JSON.stringify({ found: false });
  }
  const profile = socRead(nk, target, "profile");
  const crew = socMyCrew(nk, target);
  return JSON.stringify({ card: { name: String(profile.username || ""), look: c.look, crew: crew ? { crew_id: crew.id, name: crew.name } : null,
    reputation: (c.settings || {}).show_reputation === false ? null : Number(c.reputation || 0) } });
}

function rpcCharacterLookSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const app = socAppearanceRead(nk, me);
  if (!app) {
    throw socError("Build your look first.", 9);
  }
  socCharEdit(nk, me, worldId, function (v) { v.look = socAppearanceRender(socAppearanceView(nk, app)); });
  return JSON.stringify({ ok: true });
}

function rpcCharacterSettingsSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const s = req.settings && typeof req.settings === "object" ? req.settings : {};
  for (const k in s) {
    if (k !== "show_reputation") {
      throw socError("Bad request.", 3);           // AC3: nothing else is writable
    }
  }
  socCharEdit(nk, me, String(req.world_id || ""), function (v) {
    v.settings = v.settings || {};
    if (s.show_reputation !== undefined) { v.settings.show_reputation = s.show_reputation === true; }
  });
  return JSON.stringify({ ok: true });
}

function socCharEdit(nk: nkruntime.Nakama, userId: string, worldId: string, edit: (v: { [key: string]: any }) => void): void {
  if (!wldChar(nk, userId, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const w = wldRecord(nk, worldId);
  if (w && w.legend) {
    throw socError(LEGEND_READ_ONLY, 9);           // DR-048 AC2: Legend characters are kept as they were
  }
  socUpdate(nk, [{ collection: WORLD_CHARS, userId: userId, key: worldId, edit: edit }]);
}

function rpcCharacterLedger(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const got = nk.storageRead([{ collection: WORLD_LEDGER, key: String(req.world_id || ""), userId: me }]);
  const all: any[] = got.length > 0 ? socPlain(got[0].value).entries || [] : [];
  const before = Number(req.before || 0);
  const older = before > 0 ? all.filter(function (e: any) { return Number(e.at) < before; }) : all;
  const page = older.slice(-50).reverse();
  return JSON.stringify({ entries: page, more: older.length > page.length });
}

// Gear, money and reputation from a checked match report (called by wldFromMatch). Once per match and character.
function wldCharactersFromMatch(nk: nkruntime.Nakama, logger: nkruntime.Logger, worldId: string, matchId: string, players: any[], now: number): void {
  const idOk = function (x: any) { return /^[a-z0-9_]{1,40}$/.test(String(x)); };
  for (let i = 0; i < players.length; i++) {
    const p = players[i];
    const ch = p && p.world_char && typeof p.world_char === "object" ? p.world_char : null;
    const user = String(p && p.user_id || "");
    if (!ch || !SOC_UUID.test(user)) {
      continue;
    }
    if (!wldChar(nk, user, worldId)) {
      logger.warn("match_result: world change for a missing character ignored");   // edge case, no ids
      continue;
    }
    const money = Math.max(-CHAR_MONEY_STEP, Math.min(CHAR_MONEY_STEP, Math.round(Number(ch.money) || 0)));
    const add: string[] = (socIsArray(ch.gear_add) ? ch.gear_add : []).slice(0, 20).filter(idOk).map(String);
    const remove: string[] = (socIsArray(ch.gear_remove) ? ch.gear_remove : []).slice(0, 20).filter(idOk).map(String);
    const rep = Math.max(-100, Math.min(100, Math.round(Number(ch.reputation) || 0)));
    const key = matchId;
    let ledgerRows: any[] = [];
    const rules = wldEconRules(nk);                // SYS-W10: match money is a source with a per-day cap
    let earned = 0;
    socUpdate(nk, [{ collection: WORLD_CHARS, userId: user, key: worldId, edit: function (v) {
      earned = 0;
      ledgerRows = [];
      const applied: string[] = socIsArray(v.applied) ? v.applied : [];
      if (applied.indexOf(key) >= 0) {
        return;                                  // a retried report: nothing twice
      }
      v.applied = applied.concat([key]).slice(-200);
      const before = Number(v.money || 0);
      if (money > 0) {
        earned = wldEarnInEdit(v, rules, "match", money, now);
      } else {
        v.money = Math.max(0, before + money);     // a loss in the match (dropped cash)
      }
      if (v.money !== before) {
        ledgerRows.push({ at: now, change: v.money - before, balance: v.money, source: "match:" + matchId, reason: "match" });
      }
      let gear: string[] = socIsArray(v.gear) ? v.gear : [];
      remove.forEach(function (g) {
        const at = gear.indexOf(g);
        if (at >= 0) {
          gear.splice(at, 1);
          ledgerRows.push({ at: now, change: 0, balance: v.money, source: "match:" + matchId, reason: "gear_lost", item: g });
        }
      });
      add.forEach(function (g) {
        if (gear.length < CHAR_GEAR_MAX) {
          gear.push(g);
          ledgerRows.push({ at: now, change: 0, balance: v.money, source: "match:" + matchId, reason: "gear_found", item: g });
        }
      });
      v.gear = gear;
      v.reputation = Math.max(-1000, Math.min(1000, Number(v.reputation || 0) + rep));
      lifeFromMatch(nk, v, ch.life_events, matchId, now);   // DR-020: life XP from the signed report
      v.lastSeen = now;
      const today = socDay(now);                     // DR-054: the days this character played (mercenary attendance)
      v.playDays = (socIsArray(v.playDays) ? v.playDays : []).filter(function (d: string) { return d !== today; }).concat([today]).slice(-21);
    } }]);
    if (ledgerRows.length > 0) {
      socUpdate(nk, [{ collection: WORLD_LEDGER, userId: user, key: worldId, edit: function (l) {
        l.entries = (socIsArray(l.entries) ? l.entries : []).concat(ledgerRows).slice(-CHAR_LEDGER_KEEP);   // AC2
      } }]);
    }
    wldEconDaily(nk, worldId, "in", "match", earned, now);
  }
}

// Account deletion (AC4): every character and ledger of the player.
function socCharactersForget(nk: nkruntime.Nakama, userId: string): void {
  try {
    const listed = nk.storageList(userId, WORLD_CHARS, 100, undefined as any);
    const objects = (listed && listed.objects) || [];
    const drop: nkruntime.StorageDeleteRequest[] = [];
    objects.forEach(function (o) {
      drop.push({ collection: WORLD_CHARS, key: o.key, userId: userId });
      drop.push({ collection: WORLD_LEDGER, key: o.key, userId: userId });
    });
    if (drop.length > 0) {
      nk.storageDelete(drop);
    }
  } catch (e) {
    // best effort; Nakama also removes a deleted user's storage
  }
}
