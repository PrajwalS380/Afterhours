// The weather engine (SYS-C4, ₹0 code per D-203; survival rules are DR-027). Decision D-195.
//
// Weather is a SEEDED SCHEDULE per World, region and in-game hour (a city hour of the night clock, DR-050): the same
// for everyone in a region at the same time (AC1), worked out from the World seed, never stored or rolled live.
// A slot keeps the previous slot's weather with a region's "persistence" chance, so weather lasts a while.
//   weather_regions {world_id}                  → {regions: [{id, name}]}   (the Himavat passes after the Drift)
//   weather_now {world_id, region}              → {type, effects, slot, changes_at, next_type}   for clients and
//                                                 match servers; effects are server rules, identical on every phone
//                                                 (AC2): visibility_m, grip, wind_ms, cold_per_min, rope_sway
//   weather_forecast {world_id, region, kind}    short = the next 2 in-game hours (the camp radio), long = the next 2
//                                                 in-game nights (the phone app); right about 80 % of the time (AC3)
// Changes: clients blend over 30 s from changes_at. A Crossing that runs long eases the storms (DR-027 step 6).

const WEATHER_TYPES = ["clear", "rain", "heavy_rain", "fog", "wind", "snow", "whiteout", "sandstorm"];
const WEATHER_EFFECTS: { [type: string]: { visibility_m: number; grip: number; wind_ms: number; cold_per_min: number; rope_sway: number } } = {
  clear: { visibility_m: 400, grip: 1, wind_ms: 2, cold_per_min: 0, rope_sway: 0 },
  rain: { visibility_m: 250, grip: 0.85, wind_ms: 4, cold_per_min: 0.5, rope_sway: 0.1 },
  heavy_rain: { visibility_m: 150, grip: 0.7, wind_ms: 7, cold_per_min: 1, rope_sway: 0.2 },
  fog: { visibility_m: 80, grip: 0.95, wind_ms: 1, cold_per_min: 0.3, rope_sway: 0 },
  wind: { visibility_m: 300, grip: 0.95, wind_ms: 14, cold_per_min: 1, rope_sway: 0.6 },
  snow: { visibility_m: 120, grip: 0.6, wind_ms: 6, cold_per_min: 2, rope_sway: 0.3 },
  whiteout: { visibility_m: 15, grip: 0.5, wind_ms: 18, cold_per_min: 4, rope_sway: 0.8 },
  sandstorm: { visibility_m: 25, grip: 0.8, wind_ms: 16, cold_per_min: 0, rope_sway: 0.7 },
};
// Region climates: how often each type comes up, and how likely it is to last into the next slot.
const WEATHER_REGIONS: { [id: string]: { name: string; persist: number; climate: { [type: string]: number }; after?: boolean } } = {
  coast: { name: "Kalapur coast", persist: 60, climate: { clear: 50, rain: 20, heavy_rain: 10, fog: 10, wind: 10 } },
  hills: { name: "Kalapur hills", persist: 60, climate: { clear: 40, rain: 15, fog: 20, wind: 15, snow: 10 } },
  passes: { name: "Himavat passes", persist: 70, climate: { clear: 25, wind: 20, snow: 25, whiteout: 15, fog: 15 }, after: true },
};
const WEATHER_ACCURACY = 80;
const WEATHER_EASE: { [type: string]: string } = { whiteout: "snow", heavy_rain: "rain", sandstorm: "wind" };

// The base weather of a slot from its own seed (no history).
function weatherBase(seed: string, region: string, slot: number): string {
  const c = WEATHER_REGIONS[region].climate;
  const types = Object.keys(c);
  const total = types.reduce(function (s, t) { return s + c[t]; }, 0);
  let r = mysHash(seed + "|wx|" + region + "|" + slot) % total;
  for (let i = 0; i < types.length; i++) {
    if (r < c[types[i]]) { return types[i]; }
    r -= c[types[i]];
  }
  return types[0];
}

// The weather of a slot (pure, AC1): keeps the previous slot's base weather with the persistence chance.
function weatherAt(seed: string, region: string, slot: number, ease: boolean): string {
  const keep = mysHash(seed + "|keep|" + region + "|" + slot) % 100 < WEATHER_REGIONS[region].persist;
  const t = keep ? weatherBase(seed, region, slot - 1) : weatherBase(seed, region, slot);
  return ease && WEATHER_EASE[t] ? WEATHER_EASE[t] : t;   // a Crossing that drags on gets gentler storms
}

// The forecast of a slot: right ~80 % of the time; otherwise a different type from the same climate (pure, AC3).
function weatherForecastAt(seed: string, region: string, slot: number, ease: boolean): string {
  const real = weatherAt(seed, region, slot, ease);
  if (mysHash(seed + "|fc|" + region + "|" + slot) % 100 < WEATHER_ACCURACY) {
    return real;
  }
  const others = Object.keys(WEATHER_REGIONS[region].climate).filter(function (t) { return t !== real; });
  return others[mysHash(seed + "|fcx|" + region + "|" + slot) % others.length];
}

// The in-game hour slot at a time: night number × 8 + city hour (DR-050 clock).
function weatherSlot(w: { [key: string]: any }, at: number): { slot: number; start: number; end: number } {
  const n = nightAt(w, at);
  const len = (n.end - n.start) / 8;
  const h = Math.min(7, Math.floor((at - n.start) / len));
  return { slot: n.night * 8 + h, start: n.start + h * len, end: n.start + (h + 1) * len };
}

function weatherRegionOk(w: { [key: string]: any }, region: string): boolean {
  const r = WEATHER_REGIONS[region];
  return !!r && (!r.after || w.phase === "after_drift");
}

function weatherEase(w: { [key: string]: any }, now: number): boolean {
  return Number(w.crossingStartedAt || 0) > 0 && now - Number(w.crossingStartedAt) > 5 * SOC_DAY_MS;
}

function rpcWeatherRegions(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const w = wldRecord(nk, String(parseJson(payload).world_id || ""));
  if (!w) {
    throw socError("No such World.", 5);
  }
  return JSON.stringify({ regions: Object.keys(WEATHER_REGIONS).filter(function (id) { return weatherRegionOk(w, id); })
    .map(function (id) { return { id: id, name: WEATHER_REGIONS[id].name }; }) });
}

function rpcWeatherNow(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const w = wldRecord(nk, String(req.world_id || ""));
  const region = String(req.region || "");
  if (!w || !weatherRegionOk(w, region)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const s = weatherSlot(w, now);
  const seed = String(w.seed);
  const ease = weatherEase(w, now);
  const type = weatherAt(seed, region, s.slot, ease);
  return JSON.stringify({ type: type, effects: WEATHER_EFFECTS[type], slot: s.slot, changes_at: s.end,
    next_type: weatherAt(seed, region, s.slot + 1, ease) });
}

function rpcWeatherForecast(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socMe(ctx, nk);
  const req = parseJson(payload);
  const w = wldRecord(nk, String(req.world_id || ""));
  const region = String(req.region || "");
  const kind = req.kind === "long" ? "long" : "short";
  if (!w || !weatherRegionOk(w, region)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const s = weatherSlot(w, now);
  const seed = String(w.seed);
  const ease = weatherEase(w, now);
  const count = kind === "short" ? 2 : 16;            // 2 in-game hours, or 2 in-game nights of 8 hours
  const out: any[] = [];
  for (let i = 1; i <= count; i++) {
    out.push({ slot: s.slot + i, type: weatherForecastAt(seed, region, s.slot + i, ease) });
  }
  return JSON.stringify({ kind: kind, accuracy: WEATHER_ACCURACY, slots: out });
}
