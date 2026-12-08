// The Last Run (DR-051 AC5–AC8, Lead, D-1086): city 3:00–3:17, the night's final rush before the LAST CALL siren.
// It is a short instanced run on a game server (mode "last_run", about 4 real minutes in a 2-hour night): the night's
// caches that nobody has opened yet are placed in the streets, and a Syndicate courier van makes for the city exit.
//   night_lastrun {world_id}           → {night, active, from_at, siren_at, now, caches: [{id, district, spot, taken}],
//                                        crew: {opened, max}, key: {have}, courier: {stopped}}   caches only from 3:00 (AC5)
//   night_lastrun_play {world_id}      → {match: {host, port, token, cert, ticket, mode: "last_run"}} | {queued: true}
//   night_lastrun_server {token}       SERVERS ONLY → {night, caches: [{id, spot, pay}], key, siren_in_ms, courier_seed}
//   night_cache_claim {token, cache_id} SERVERS ONLY → {ok, paid}   the player held the cache for 10 s in the run: needs
//                                        TONIGHT's key, max 2 per crew per night (AC6), first come (contested caches)
// match_result with mode "last_run" and `last_run: {courier_stopped}` pays the courier once per player per night (AC7).
// Keys: a contract (or the 3 AM key contract for late arrivals) gives `cache_key` and records the night it is for;
// a key only opens caches on that night (AC5).

const LR_FROM_MIN = 7 * 60;          // 03:00 city time (minutes since 20:00)
const LR_SIREN_MIN = 7 * 60 + 17;    // 03:17: the LAST CALL siren
const LR_CREW_MAX = 2;
const LR_CACHE_PAY = [600, 1400];    // before the phase's reward multiplier (1.5 in the Last Run)
const LR_COURIER_PAY = 1200;
const LR_PLAY_TIMEOUT_MS = 15 * 60 * 1000;

function lastRunAt(nk: nkruntime.Nakama, worldId: string, now: number): any {
  const w = wldRecord(nk, worldId);
  if (!w) {
    return null;
  }
  const n = nightAt(w, now);
  const span = Math.max(1, n.end - n.start);
  const minutes = nightCityTime(n, now).minutes;
  return { w: w, n: n, minutes: minutes, fromAt: n.start + Math.floor(span * LR_FROM_MIN / 480),
    sirenAt: n.start + Math.floor(span * LR_SIREN_MIN / 480),
    active: minutes >= LR_FROM_MIN && minutes < LR_SIREN_MIN, reward: Number(nightPhase(n.cfg, minutes).reward || 1) };
}

function lastRunCachePay(w: any, night: number, cacheId: string): number {
  const rng = mysRng(mysHash(String(w.seed || 0) + "|cachepay|" + night + "|" + cacheId));
  return LR_CACHE_PAY[0] + mysPick(rng, LR_CACHE_PAY[1] - LR_CACHE_PAY[0] + 1);
}

function lastRunCrewId(nk: nkruntime.Nakama, user: string): string {
  const crew = socMyCrew(nk, user);
  return crew ? String(crew.id) : "solo_" + user;
}

function lastRunState(nk: nkruntime.Nakama, worldId: string, night: number): any {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_lastrun_" + night, userId: SYSTEM_USER }]);
  const v = got.length > 0 ? socPlain(got[0].value) : {};
  v.claims = v.claims || {};
  v.perCrew = v.perCrew || {};
  v.courier = v.courier || {};
  return v;
}

// Tonight's key: the item, earned for this night.
function lastRunHasKey(ch: any, night: number): boolean {
  return !!ch && (ch.gear || []).indexOf("cache_key") >= 0 && Number(ch.key_night) === night;
}

function rpcNightLastRun(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const now = socNow();
  const lr = lastRunAt(nk, worldId, now);
  if (!lr) {
    throw socError("No such World.", 5);
  }
  const s = lastRunState(nk, worldId, lr.n.night);
  const open = lr.minutes >= LR_FROM_MIN;   // AC5: everyone sees the caches at 3:00, at once
  const caches = open ? nightCaches(lr.w, lr.n.night).map(function (c) {
    return { id: c.id, district: c.district, spot: c.spot, taken: !!s.claims[c.id] };
  }) : [];
  return JSON.stringify({ night: lr.n.night, active: lr.active, from_at: lr.fromAt, siren_at: lr.sirenAt, now: now, caches: caches,
    crew: { opened: Number(s.perCrew[lastRunCrewId(nk, me)] || 0), max: LR_CREW_MAX },
    key: { have: lastRunHasKey(wldChar(nk, me, worldId), lr.n.night) }, courier: { stopped: s.courier[me] === true } });
}

function lastRunMatchInfo(ctx: nkruntime.Context, nk: nkruntime.Nakama, me: string, gs: any): any {
  return { host: gs.host, port: gs.port, token: gs.token, cert: gs.cert || "", ticket: matchTicket(ctx, nk, me, String(gs.token)),
    mode: "last_run" };
}

function rpcNightLastRunPlay(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const now = socNow();
  const lr = lastRunAt(nk, worldId, now);
  if (!lr) {
    throw socError("No such World.", 5);
  }
  if (!wldChar(nk, me, worldId)) {
    throw socError("You don't have a character in this World.", 5);
  }
  if (!lr.active) {
    throw socError(lr.minutes < LR_FROM_MIN ? "The Last Run starts at 3:00." : "The siren has gone. The Last Run is over.", 9);
  }
  const mine = socRead(nk, me, "lastrun_play");
  const servers = mmServers(nk, now);
  if (mine.world === worldId && mine.night === lr.n.night && now - Number(mine.at || 0) < LR_PLAY_TIMEOUT_MS) {
    for (const gs of servers) {
      if (gs.token === mine.gs) {
        return JSON.stringify({ match: lastRunMatchInfo(ctx, nk, me, gs) });
      }
    }
  }
  for (const gs of servers) {
    if (!gs.token && gs.state === "idle") {
      gs.token = nk.uuidv4().replace(/-/g, "");
      gs.seed = Math.floor(Math.random() * 1000000) + 1;
      gs.assigned = now;
      gs.humansExpected = 1;
      gs.reserved = 1;
      gs.mode = "last_run";
      gs.lobby = "";
      gs.caseId = "";
      gs.room = false;
      gs.ranked = false;
      gs.bots = true;
      if (!writeServerIf(nk, gs, gs._v || "*")) {
        continue;
      }
      nk.storageWrite([{ collection: MM, key: "lr_m_" + gs.token, userId: SYSTEM_USER,
        value: { user: me, world: worldId, night: lr.n.night }, permissionRead: 0, permissionWrite: 0 }]);
      socWrite(nk, me, "lastrun_play", { world: worldId, night: lr.n.night, gs: gs.token, at: now });
      return JSON.stringify({ match: lastRunMatchInfo(ctx, nk, me, gs) });
    }
  }
  return JSON.stringify({ queued: true });
}

// The booking behind a game server's token: {user, world, night}, or null.
function lastRunBooking(nk: nkruntime.Nakama, token: string): any {
  if (!/^[A-Za-z0-9]{8,64}$/.test(token)) {
    return null;
  }
  const got = nk.storageRead([{ collection: MM, key: "lr_m_" + token, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function rpcNightLastRunServer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const b = lastRunBooking(nk, String(parseJson(payload).token || ""));
  if (!b) {
    throw socError("No such run.", 5);
  }
  const now = socNow();
  const lr = lastRunAt(nk, String(b.world), now);
  if (!lr || lr.n.night !== Number(b.night)) {
    throw socError("That Last Run is over.", 9);
  }
  const s = lastRunState(nk, String(b.world), lr.n.night);
  const caches = nightCaches(lr.w, lr.n.night).filter(function (c) { return !s.claims[c.id]; }).map(function (c) {
    return { id: c.id, spot: c.spot, pay: Math.floor(lastRunCachePay(lr.w, lr.n.night, c.id) * lr.reward) };
  });
  return JSON.stringify({ night: lr.n.night, caches: caches, key: lastRunHasKey(wldChar(nk, String(b.user), String(b.world)), lr.n.night),
    siren_in_ms: Math.max(0, lr.sirenAt - now), courier_seed: mysHash(String(lr.w.seed || 0) + "|courier|" + lr.n.night) });
}

// AC5/AC6: tonight's key, 2 per crew, first come. The key is used up; the cache's cash goes to the player.
function lastRunClaim(nk: nkruntime.Nakama, user: string, worldId: string, cacheId: string, now: number): any {
  const lr = lastRunAt(nk, worldId, now);
  if (!lr || !lr.active) {
    throw socError("The Last Run isn't on.", 9);
  }
  const cache = nightCaches(lr.w, lr.n.night).filter(function (c) { return c.id === cacheId; })[0];
  if (!cache) {
    throw socError("Not found.", 5);
  }
  if (!lastRunHasKey(wldChar(nk, user, worldId), lr.n.night)) {
    throw socError("You need tonight's cache key.", 9);
  }
  const crewId = lastRunCrewId(nk, user);
  let problem = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_lastrun_" + lr.n.night, edit: function (v) {
    problem = "";
    v.claims = v.claims || {};
    v.perCrew = v.perCrew || {};
    if (v.claims[cache.id]) { problem = "Someone got there first."; return; }
    if (Number(v.perCrew[crewId] || 0) >= LR_CREW_MAX) { problem = "Your crew has opened 2 caches tonight."; return; }
    v.claims[cache.id] = { crew: crewId, at: now };
    v.perCrew[crewId] = Number(v.perCrew[crewId] || 0) + 1;
  } }]);
  if (problem !== "") {
    throw socError(problem, 8);
  }
  const pay = Math.floor(lastRunCachePay(lr.w, lr.n.night, cache.id) * lr.reward);
  const rules = wldEconRules(nk);
  let paid = 0;
  let balance = 0;
  socCharEdit(nk, user, worldId, function (v) {
    const g: string[] = v.gear || [];
    g.splice(g.indexOf("cache_key"), 1);   // the key is used up
    v.gear = g;
    paid = wldEarnInEdit(v, rules, "cache", pay, now);
    balance = Number(v.money || 0);
  });
  wldLedgerAdd(nk, user, worldId, [{ at: now, change: paid, balance: balance, source: "cache:" + cache.id, reason: "cache" }]);
  wldEconDaily(nk, worldId, "in", "cache", paid, now);
  return { ok: true, paid: paid, cache: cache.id };
}

function rpcNightCacheClaim(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const b = lastRunBooking(nk, String(req.token || ""));
  if (!b) {
    throw socError("No such run.", 5);
  }
  return JSON.stringify(lastRunClaim(nk, String(b.user), String(b.world), String(req.cache_id || ""), socNow()));
}

// Called by match_result: a Last Run on this token is over. Stopping the courier pays once per player per night (AC7).
function lastRunOnResult(nk: nkruntime.Nakama, req: { [key: string]: any }): void {
  if (String(req.mode || "") !== "last_run") {
    return;
  }
  const token = String(req.token || "");
  const b = lastRunBooking(nk, token);
  if (!b) {
    return;
  }
  const players: any[] = socIsArray(req.players) ? req.players : [];
  const lr = req.last_run && typeof req.last_run === "object" ? req.last_run : {};
  nk.storageDelete([{ collection: MM, key: "lr_m_" + token, userId: SYSTEM_USER }]);
  if (lr.courier_stopped !== true || !players.some(function (p: any) { return p && p.user_id === b.user; })) {
    return;
  }
  const user = String(b.user);
  const worldId = String(b.world);
  let first = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_lastrun_" + Number(b.night), edit: function (v) {
    v.courier = v.courier || {};
    first = v.courier[user] !== true;
    v.courier[user] = true;
  } }]);
  if (!first) {
    return;
  }
  const now = socNow();
  const rules = wldEconRules(nk);
  let paid = 0;
  let balance = 0;
  socCharEdit(nk, user, worldId, function (v) {
    paid = wldEarnInEdit(v, rules, "cache", LR_COURIER_PAY, now);
    balance = Number(v.money || 0);
  });
  wldLedgerAdd(nk, user, worldId, [{ at: now, change: paid, balance: balance, source: "courier:" + Number(b.night), reason: "courier" }]);
  wldEconDaily(nk, worldId, "in", "cache", paid, now);
}
