// The World's night clock, phases, midnight events, Last Run caches, contracts and the dawn report (DR-050).
// D-201 (Confirmed): city nights run 8 PM → 4 AM city time, about 2 real hours each, back to back all day; the night
// starting at 8 PM IST is the Prime Night. Decision D-172. ₹0 code (D-203).
//
//   night_state {world_id}          → {night, prime, city_time: "HH:MM", phase: {id, price, police, reward, heat},
//                                      starts_at, ends_at, midnight: {type?, variant?, location?, at},
//                                      now, next: {id, at}}   (now/next: DR-049 client clock)
//   night_cache_open {world_id, cache_id} → {ok, cache}   Last Run (from city 3:00): needs a `cache_key` in your World
//                                      gear; at most 2 caches per crew per night; each cache opens once (AC4)
//   night_contracts {world_id}      → {contracts: [{id, kind, district, pay}]}   3 per player per night, scaled by level;
//                                      pay halves after 6 contracts done in one real day (DR-051 completes them)
//   night_report {world_id, night?} → {night, items: [...], money_change}   at dawn: the player's own and public events
//                                      of that night only (AC5); kept 7 days
//   night_config_set {world_id, phases?, night_minutes?, jitter?} (admins) → {ok, from_night}   applies NEXT night (AC2)
// Everything is a pure function of the World record (epoch, seed, config) and the time, so every server computes the
// same city time (AC1) and a restart loses nothing (AC6).

const NIGHT_DAY_ANCHOR_MS = 14 * 60 * 60 * 1000 + 30 * 60 * 1000;   // 20:00 IST = 14:30 UTC
const NIGHT_DEFAULT_MIN = 120;
const NIGHT_EVENT_TYPES = ["blackout_market", "smuggler_drop", "rooftop_race", "harbour_fire", "police_raid", "vault_alarm",
  "lost_courier", "night_market_rush", "ferry_hijack", "crane_collapse", "rain_flood", "power_cut", "rival_ambush",
  "witness_hunt", "stolen_ledger", "dock_strike", "signal_jam", "fog_bank", "street_parade", "warehouse_auction",
  "train_delay", "bridge_closure", "fireworks", "radio_leak", "gang_truce_talks", "medic_shortage", "tide_surge",
  "billboard_hack", "tea_stall_rumour", "midnight_chase"];
const NIGHT_EVENT_MIN_PLAYERS = 12;
const NIGHT_SPOTS_DEFAULT: { id: string; district: string; hq: boolean }[] = [
  { id: "pier4_yard", district: "docks", hq: false }, { id: "customs_roof", district: "docks", hq: false },
  { id: "net_market_lane", district: "market", hq: false }, { id: "clock_square", district: "old_port", hq: false },
  { id: "ferry_ramp", district: "harbour", hq: false }, { id: "signal_hut", district: "old_port", hq: false },
  { id: "rail_bridge", district: "rail", hq: false }, { id: "cold_store", district: "docks", hq: false },
  { id: "temple_steps", district: "temple", hq: false }, { id: "tea_stall_row", district: "market", hq: false },
  { id: "owls_hq", district: "docks", hq: true }, { id: "rats_hq", district: "market", hq: true },
];
const NIGHT_PHASES_DEFAULT = [
  { id: "dusk", from: "20:00", price: 1, police: 0.6, reward: 1, heat: 1 },
  { id: "night", from: "22:00", price: 1.1, police: 0.8, reward: 1.1, heat: 1 },
  { id: "midnight", from: "00:00", price: 1.2, police: 1, reward: 1.3, heat: 1.2 },
  { id: "late", from: "01:00", price: 1.1, police: 0.9, reward: 1.2, heat: 1.1 },
  { id: "last_run", from: "03:00", price: 1.3, police: 1.2, reward: 1.5, heat: 1.5 },
];

function nightCityMinutes(hhmm: string): number {
  const m = /^(\d{2}):(\d{2})$/.exec(String(hhmm));
  if (!m) { return -1; }
  const min = Number(m[1]) * 60 + Number(m[2]);
  // City nights run 20:00 → 04:00: minutes since 20:00, so the order is 20:00 < 23:00 < 00:30 < 03:59.
  return Number(m[1]) < 24 && Number(m[2]) < 60 ? (min - 20 * 60 + 1440) % 1440 : -1;
}

// AC2: the phase table is data, checked: ordered, starting at 20:00, inside the night, numbers in sane ranges.
function nightPhasesProblems(phases: any): string[] {
  const out: string[] = [];
  if (!socIsArray(phases) || phases.length < 1 || phases.length > 12) {
    return ["1-12 phases"];
  }
  let last = -1;
  for (let i = 0; i < phases.length; i++) {
    const p = phases[i] || {};
    const at = nightCityMinutes(String(p.from));
    if (!/^[a-z_]{2,20}$/.test(String(p.id))) { out.push("bad id " + i); }
    if (at < 0 || at >= 480 || at <= last || (i === 0 && at !== 0)) { out.push("bad time " + i); }
    last = at;
    ["price", "police", "reward", "heat"].forEach(function (k) {
      if (!(Number(p[k]) >= 0 && Number(p[k]) <= 5)) { out.push(k + " out of range " + i); }
    });
  }
  return out;
}

// The config in force for night n: the newest change with from_night <= n (a change applies from the next night).
function nightConfigFor(w: { [key: string]: any }, n: number): { minutes: number; jitter: boolean; phases: any[] } {
  const list: any[] = ((w.settings || {}).night_configs || []).filter(function (c: any) { return Number(c.from_night) <= n; });
  const c = list.length > 0 ? list[list.length - 1] : {};
  return { minutes: Number(c.minutes || NIGHT_DEFAULT_MIN), jitter: c.jitter === true,
    phases: socIsArray(c.phases) ? c.phases : NIGHT_PHASES_DEFAULT };
}

// The nights of one real day (anchored at 20:00 IST): their lengths in ms. 24 h is split into nights of `minutes`;
// with jitter each night is seeded 90–150 minutes and the day is scaled to exactly 24 h.
function nightDayPlan(w: { [key: string]: any }, dayIndex: number, cfg: { minutes: number; jitter: boolean }): number[] {
  const count = Math.max(1, Math.round(1440 / cfg.minutes));
  const lens: number[] = [];
  const rng = mysRng(mysHash(String(w.seed || 0) + "|nightday|" + dayIndex));
  for (let i = 0; i < count; i++) {
    lens.push(cfg.jitter ? 90 + mysPick(rng, 61) : cfg.minutes);
  }
  const sum = lens.reduce(function (a, b) { return a + b; }, 0);
  const ms = lens.map(function (l) { return Math.floor((l / sum) * SOC_DAY_MS); });
  ms[ms.length - 1] += SOC_DAY_MS - ms.reduce(function (a, b) { return a + b; }, 0);
  return ms;
}

// AC1: which night `at` falls in, the same on every server. Night numbers count from the World's first day.
function nightAt(w: { [key: string]: any }, at: number): { night: number; prime: boolean; start: number; end: number; cfg: any } {
  const dayIndex = Math.floor((at - NIGHT_DAY_ANCHOR_MS) / SOC_DAY_MS);
  const dayStart = dayIndex * SOC_DAY_MS + NIGHT_DAY_ANCHOR_MS;
  const firstDay = Math.floor((Number(w.opened || at) - NIGHT_DAY_ANCHOR_MS) / SOC_DAY_MS);
  // Night numbers: nights per day may change with config, so count with each day's own config.
  let night = 0;
  for (let d = firstDay; d < dayIndex && d - firstDay < 4000; d++) {
    night += nightDayPlan(w, d, nightConfigFor(w, night)).length;
  }
  const cfg = nightConfigFor(w, night);
  const plan = nightDayPlan(w, dayIndex, cfg);
  let t = dayStart;
  for (let i = 0; i < plan.length; i++) {
    if (at < t + plan[i]) {
      return { night: night + i, prime: i === 0, start: t, end: t + plan[i], cfg: nightConfigFor(w, night + i) };
    }
    t += plan[i];
  }
  return { night: night + plan.length - 1, prime: false, start: t - plan[plan.length - 1], end: t, cfg: cfg };
}

function nightCityTime(n: { start: number; end: number }, at: number): { minutes: number; text: string } {
  const into = Math.floor(((at - n.start) / Math.max(1, n.end - n.start)) * 480);   // 8 city hours per night
  const m = (20 * 60 + into) % 1440;
  const hh = ("0" + Math.floor(m / 60)).slice(-2);
  const mm = ("0" + (m % 60)).slice(-2);
  return { minutes: into, text: hh + ":" + mm };
}

function nightPhase(cfg: { phases: any[] }, cityMinutes: number): { [key: string]: any } {
  let cur = cfg.phases[0];
  for (let i = 0; i < cfg.phases.length; i++) {
    if (nightCityMinutes(cfg.phases[i].from) <= cityMinutes) { cur = cfg.phases[i]; }
  }
  return { id: cur.id, price: cur.price, police: cur.police, reward: cur.reward, heat: cur.heat };
}

// DR-049: the phase after the current one and when it starts (real ms); after the last phase comes dawn (the night's end).
// The client counts down to it with the server's `now`, never the phone's clock.
function nightNextPhase(n: { start: number; end: number; cfg: { phases: any[] } }, cityMinutes: number): { [key: string]: any } {
  for (let i = 0; i < n.cfg.phases.length; i++) {
    const at = nightCityMinutes(n.cfg.phases[i].from);
    if (at > cityMinutes) {
      return { id: n.cfg.phases[i].id, at: n.start + Math.round((n.end - n.start) * at / 480) };
    }
  }
  return { id: "dawn", at: n.end };
}

// AC3: the midnight event of night n: a seeded shuffle of the pool per cycle, with the first 5 of each cycle moved
// away from the last 5 of the cycle before, so no type repeats within 5 nights. The location is a seeded spot that
// is never an HQ.
function nightCycle(seed: string, c: number): string[] {
  const perm = mysShuffle(mysRng(mysHash(seed + "|cycle|" + c)), NIGHT_EVENT_TYPES);
  if (c === 0) {
    return perm;
  }
  const prevTail = mysShuffle(mysRng(mysHash(seed + "|cycle|" + (c - 1))), NIGHT_EVENT_TYPES).slice(-5);
  // move clashes out of the first 5 slots (swap with the first safe slot after them)
  for (let i = 0; i < 5; i++) {
    if (prevTail.indexOf(perm[i]) >= 0) {
      for (let j = 5; j < perm.length - 5; j++) {
        if (prevTail.indexOf(perm[j]) < 0) {
          const tmp = perm[i]; perm[i] = perm[j]; perm[j] = tmp;
          break;
        }
      }
    }
  }
  return perm;
}

function nightMidnight(w: { [key: string]: any }, n: number): { type: string; location: string; district: string; variant: string } {
  const seed = String(w.seed || 0);
  const P = NIGHT_EVENT_TYPES.length;
  const type = nightCycle(seed, Math.floor(n / P))[n % P];
  const spots = ((w.settings || {}).spots || NIGHT_SPOTS_DEFAULT).filter(function (s: any) { return s.hq !== true; });
  const spot = spots[mysPick(mysRng(mysHash(seed + "|spot|" + n)), spots.length)];
  return { type: type, location: spot.id, district: spot.district,
    variant: Number(w.population || 0) < NIGHT_EVENT_MIN_PLAYERS ? "small" : "full" };   // edge case: too few players
}

// Last Run caches of night n: 6–10 seeded, never in an HQ.
function nightCaches(w: { [key: string]: any }, n: number): { id: string; spot: string; district: string }[] {
  const rng = mysRng(mysHash(String(w.seed || 0) + "|caches|" + n));
  const spots = mysShuffle(rng, ((w.settings || {}).spots || NIGHT_SPOTS_DEFAULT).filter(function (s: any) { return s.hq !== true; }));
  const count = Math.min(spots.length, 6 + mysPick(rng, 5));
  return spots.slice(0, count).map(function (s: any, i: number) { return { id: "cache_" + n + "_" + i, spot: s.id, district: s.district }; });
}

function rpcNightState(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const n = nightAt(w, now);
  const ct = nightCityTime(n, now);
  const midAt = n.start + Math.floor((n.end - n.start) * 4 / 8);        // city 00:00 is 4 of the 8 city hours in
  const ev = nightMidnight(w, n.night);
  const mid: { [key: string]: any } = { at: midAt };
  if (now >= midAt - 2 * 60 * 1000) { mid.type = ev.type; mid.variant = ev.variant; }   // announced 2 min ahead
  if (now >= midAt - 30 * 1000) { mid.location = ev.location; mid.district = ev.district; }   // location 30 s ahead
  return JSON.stringify({ night: n.night, prime: n.prime, city_time: ct.text, phase: nightPhase(n.cfg, ct.minutes),
    starts_at: n.start, ends_at: n.end, midnight: mid, now: now, next: nightNextPhase(n, ct.minutes) });
}

function rpcNightCacheOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const n = nightAt(w, now);
  if (nightCityTime(n, now).minutes < 7 * 60) {
    throw socError("The Last Run starts at 3:00.", 9);
  }
  const cache = nightCaches(w, n.night).filter(function (c) { return c.id === String(req.cache_id || ""); })[0];
  if (!cache) {
    throw socError("Not found.", 5);
  }
  const ch = wldChar(nk, me, worldId);
  if (!ch || (ch.gear || []).indexOf("cache_key") < 0) {
    throw socError("You need a cache key.", 9);   // AC4: key requirement
  }
  const crew = socMyCrew(nk, me);
  const crewId = crew ? String(crew.id) : "solo_" + me;
  let problem = "";
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_lastrun_" + n.night, edit: function (v) {
    problem = "";
    v.claims = v.claims || {};
    v.perCrew = v.perCrew || {};
    if (v.claims[cache.id]) { problem = "Someone got there first."; return; }
    if (Number(v.perCrew[crewId] || 0) >= 2) { problem = "Your crew has opened 2 caches tonight."; return; }   // AC4: max 2
    v.claims[cache.id] = { crew: crewId, at: now };
    v.perCrew[crewId] = Number(v.perCrew[crewId] || 0) + 1;
  } }]);
  if (problem !== "") {
    throw socError(problem, 8);
  }
  socCharEdit(nk, me, worldId, function (v) {
    const g: string[] = v.gear || [];
    g.splice(g.indexOf("cache_key"), 1);           // the key is used up
    v.gear = g;
  });
  return JSON.stringify({ ok: true, cache: cache });
}

// DR-051 groundwork: 3 contracts per player per night, seeded; pay scales with level; halves after 6 done in a day.
function rpcNightContracts(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const list = nightContractList(nk, me, worldId, w);
  return JSON.stringify({ contracts: list.contracts.map(contractDecorate), done_today: list.done,
    crew_job_pay: contractCrewJobPay(list.contracts) });   // DR-051: details and crew-job pay (world/contracts.ts)
}

// Tonight's 3 contracts for one player (seeded, so start/result can check an id without storing the offer).
function nightContractList(nk: nkruntime.Nakama, me: string, worldId: string, w: { [key: string]: any }): { night: number; done: number; contracts: any[] } {
  const n = nightAt(w, socNow());
  const level = socLevelFromXp(Number(socRead(nk, me, "progress").xp || 0), socXpCurve(socTuning(nk))).level;
  const done = nightContractsDoneToday(nk, me, worldId);
  const rng = mysRng(mysHash(String(w.seed) + "|contracts|" + me + "|" + n.night));
  const kinds = ["delivery", "escort", "recon", "recover", "stakeout"];
  const spots = ((w.settings || {}).spots || NIGHT_SPOTS_DEFAULT).filter(function (s: any) { return s.hq !== true; });
  const contracts: any[] = [];
  for (let i = 0; i < 3; i++) {
    const base = 100 + 10 * Math.min(level, 50);
    contracts.push({ id: "k_" + n.night + "_" + i, kind: kinds[mysPick(rng, kinds.length)], district: spots[mysPick(rng, spots.length)].district,
      pay: done >= 6 ? Math.floor(base / 2) : base });
  }
  // DR-051 edge case (D-1086): from 3:00, a player without tonight's cache key gets a quick key contract.
  const now = socNow();
  if (nightCityTime(n, now).minutes >= 7 * 60) {
    const ch = wldChar(nk, me, worldId);
    const runs = socRead(nk, me, "contract_runs");
    const keyGiven = runs.world === worldId && Number(runs.night) === n.night && runs.key_given === true;
    if (ch && !keyGiven && !lastRunHasKey(ch, n.night)) {
      contracts.push({ id: "k_" + n.night + "_key", kind: "recover", district: spots[mysPick(rng, spots.length)].district, pay: 0, key: true });
    }
  }
  return { night: n.night, done: done, contracts: contracts };
}

function nightContractsDoneToday(nk: nkruntime.Nakama, me: string, worldId: string): number {
  const v = socRead(nk, me, "contracts_done");
  return v.day === socDay(socNow()) ? Number((v.count || {})[worldId] || 0) : 0;
}

// Dawn report (AC5): that night's events the player may see (their crew's and public ones) plus their own money
// change; kept 7 days.
function rpcNightReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const now = socNow();
  const cur = nightAt(w, now).night;
  const night = req.night !== undefined ? Math.floor(Number(req.night)) : cur - 1;
  if (night >= cur || night < 0) {
    throw socError("That night isn't over yet.", 9);
  }
  const cache = socRead(nk, me, "night_reports");
  const key = worldId + "_" + night;
  if (cache[key] && now - Number(cache[key].made) < 7 * SOC_DAY_MS) {
    return JSON.stringify(cache[key].report);
  }
  const crew = socMyCrew(nk, me);
  const myCrew = crew ? String(crew.id) : "";
  const top = Number(w.seq || 0);
  const names: { [id: string]: string } = {};
  const lang = socLang();
  const items = wldReadEvents(nk, worldId, top - 999, top).filter(function (e) {
    return e.night === night && wldVisible(e, me, myCrew, false);
  }).map(function (e) { return { type: e.type, text: wldEventText(nk, e, lang, names).text }; }).filter(function (x) { return x.text !== ""; });
  // money change from my own World ledger rows in that night
  const start = nightStartOf(w, night);
  const end = nightStartOf(w, night + 1);
  const led = nk.storageRead([{ collection: WORLD_LEDGER, key: worldId, userId: me }]);
  const rows: any[] = led.length > 0 ? socPlain(led[0].value).entries || [] : [];
  const money = rows.filter(function (r: any) { return Number(r.at) >= start && Number(r.at) < end; })
    .reduce(function (s: number, r: any) { return s + Number(r.change || 0); }, 0);
  const report = { night: night, items: items, money_change: money };
  socUpdate(nk, [{ userId: me, key: "night_reports", edit: function (v) {
    for (const k in v) { if (now - Number((v[k] || {}).made || 0) >= 7 * SOC_DAY_MS) { delete v[k]; } }   // kept 7 days
    v[key] = { made: now, report: report };
  } }]);
  return JSON.stringify(report);
}

// When night n starts: walk the World's days, each with its own plan, until night n.
function nightStartOf(w: { [key: string]: any }, n: number): number {
  const firstDay = Math.floor((Number(w.opened || 0) - NIGHT_DAY_ANCHOR_MS) / SOC_DAY_MS);
  let count = 0;
  for (let d = firstDay; d - firstDay < 4000; d++) {
    const plan = nightDayPlan(w, d, nightConfigFor(w, count));
    if (n < count + plan.length) {
      let t = d * SOC_DAY_MS + NIGHT_DAY_ANCHOR_MS;
      for (let i = 0; i < n - count; i++) { t += plan[i]; }
      return t;
    }
    count += plan.length;
  }
  return 0;
}

function rpcNightConfigSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  const phases = req.phases !== undefined ? req.phases : undefined;
  if (phases !== undefined && nightPhasesProblems(phases).length > 0) {
    throw socError("Bad phase table: " + nightPhasesProblems(phases).join("; "), 3);
  }
  const minutes = req.night_minutes !== undefined ? Number(req.night_minutes) : undefined;
  if (minutes !== undefined && !(minutes >= 90 && minutes <= 150)) {
    throw socError("Nights last 90 to 150 minutes.", 3);
  }
  const from = nightAt(w, socNow()).night + 1;    // AC2 / edge case: applies from the next night
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    v.settings = v.settings || {};
    const list: any[] = socIsArray(v.settings.night_configs) ? v.settings.night_configs : [];
    const last = list.length > 0 ? list[list.length - 1] : {};
    list.push({ from_night: from, minutes: minutes !== undefined ? minutes : (last.minutes || NIGHT_DEFAULT_MIN),
      jitter: req.jitter !== undefined ? req.jitter === true : last.jitter === true, phases: phases !== undefined ? phases : (last.phases || NIGHT_PHASES_DEFAULT) });
    v.settings.night_configs = list.slice(-20);
  } }]);
  socAudit(nk, admin, "night_config_set", { world: worldId, from_night: from });
  return JSON.stringify({ ok: true, from_night: from });
}
