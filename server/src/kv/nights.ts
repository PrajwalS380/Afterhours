// What a night brings is said by the server (LB-3, D-5007, D-5009 to D-5012). The phone's twins are game/kv/home/kv_embers.gd and
// kv_story.gd: they show it at once, this decides.
//
// Two kinds of night:
//   a shared one: the game server saw all of it and says what each player did. Everything counts.
//       kv_night_said {token, night, of: [{ticket, ago, night: {...}}]}  → {of: [{ok, …} or {ok: false, why}]}      game servers only
//       The same night again gets "again": nobody is paid twice, and a lost answer does no harm.
//   one alone on the phone: nobody saw it, so the phone's word is cut to what a person can do in that time, and it is worth
//       less: kv_night = {"alone": 0.5, "alone_full_to": 5} in remote config. Whoever is still at level 1 to 5 gets all of it: everybody
//       plays those alone. Above that it is half, whichever level one goes back to. After twelve nights in one day it brings nothing.
//
// Level, Embers, the season's clock and the Lantern Trail are counted here and belong to the purse's one record (purse.ts).

const KV_ALONE = 0.5;
const KV_ALONE_FULL_TO = 5;
// At most so much of one night that nobody saw: what Embers pay for (five people), and an honest good night of the rest.
const KV_ALONE_MOST: { [count: string]: number } = { beaten: 5, downs: 8, hits: 60, blows: 60, shots: 400, shots_hit: 60, heads: 5, coats: 3 };
const KV_DOORS = 0.69;                    // of the night: before the great storm nobody gets into the last shelter
const KV_SAID = 30;                      // shared nights remembered for each player
const KV_SAID_MOST = 50;                 // players in one call
const KV_SEASONS = 40;                   // past seasons remembered

// → [what a night alone is worth, up to which level of the player it counts in full]
function kvAlone(nk: nkruntime.Nakama): number[] {
  const said = socPlain((socConfig(nk).values || {}).kv_night);
  return [typeof said.alone === "number" && said.alone >= 0 && said.alone <= 1 ? said.alone : KV_ALONE,
    typeof said.alone_full_to === "number" && said.alone_full_to >= 0 ? said.alone_full_to : KV_ALONE_FULL_TO];
}

// Embers of one night, every part a whole number, as KvEmbers.night.
function kvEmbers(d: { level: number; people: number; before: number; lasted: number; up: boolean; won: boolean; beaten: number }, share: number): number {
  const e = KV_EMBERS;
  const ahead = Math.max(0, Math.min(d.before / Math.max(d.people - 1, 1), 1));
  let all = Math.round(e.lasted * Math.max(0, Math.min(d.lasted, 1)) * share) + Math.round(e.outlasted * ahead * share);
  all += d.up ? Math.round(e.in * share) : 0;
  all += d.up && d.won ? Math.round(e.won * share) : 0;
  all += Math.round(Math.min(e.beaten * d.beaten, e.beaten_most) * share);
  return d.up || d.level < e.costs_from || ahead >= e.early ? all : all - Math.round(e.costs * share);
}

function kvNeeds(level: number): number {
  return KV_LEVEL_EMBERS[Math.min(level, KV_LEVEL_EMBERS.length) - 1];
}

// 0 … 12, and 13 is 3:17 (KvStory._hour).
function kvHour(embers: number): number {
  if (embers >= KV_EMBERS.top) { return 13; }
  let h = 0;
  while (h < 12 && embers >= KV_EMBERS.hour * (h + 1) * (h + 2) / 2) { h++; }
  return h;
}

function kvTide(now: number): number {
  return Math.max(1, Math.floor((now / 1000 - KV_EMBERS.tide_0) / KV_EMBERS.tide_s) + 1);
}

// A new season: the best hour is remembered, and half of the Embers go along.
function kvTurnTide(v: { [key: string]: any }, now: number): void {
  const tide = kvTide(now);
  if (tide <= v.tide) { return; }
  if (v.tide > 0) {
    if (v.tide_best > 0) { v.past[String(v.tide)] = v.tide_best; }
    v.tide_embers = tide === v.tide + 1 ? Math.floor(v.tide_embers / 2) : 0;
    for (const t of Object.keys(v.past)) { if (Number(t) < tide - KV_SEASONS) { delete v.past[t]; } }
  }
  v.tide = tide;
  v.tide_best = kvHour(v.tide_embers);
}

// One night's Embers go into level, ring, season and trail, as KvStory.night. → {embers, level, ring, rose}
function kvBurn(v: { [key: string]: any }, of: number, up: boolean, all: number): { [key: string]: any } {
  const got = of < v.level && all > 0 ? Math.floor(all / 2) : all;           // nobody climbs by going where it's easy
  const last = KV_LEVEL_MINUTES.length;
  if (up && of >= v.level) { v.in_once = true; }
  v.ring = Math.max(v.ring + got, 0);
  const needs = kvNeeds(v.level);
  const rose = v.ring >= needs && v.in_once === true && v.level < last;
  if (rose) {
    v.ring = Math.min(v.ring - needs, KV_EMBERS.carry);
    v.level += 1;
    v.in_once = false;
  } else {
    v.ring = Math.min(v.ring, needs);
  }
  v.tide_embers = Math.max(v.tide_embers + all, 0);
  v.tide_best = Math.max(v.tide_best, kvHour(v.tide_embers));
  for (const lamp of Object.keys(KV_TRAIL)) {
    if (v.tide_embers >= Number(lamp) * KV_EMBERS.lamp) { v.trail[KV_TRAIL[lamp]] = 1; }
  }
  return { embers: got, level: v.level, ring: v.ring, rose: rose };
}

// What the phone shows of it.
function kvStoryTell(v: { [key: string]: any }): { [key: string]: any } {
  return { level: v.level, ring: v.ring, in_once: v.in_once === true, tide: v.tide, tide_embers: v.tide_embers, tide_best: v.tide_best, past: v.past, trail: Object.keys(v.trail) };
}

// A tester's level and Embers, once, with the rest of the purse.
function kvStoryTakeOver(v: { [key: string]: any }, had: { [key: string]: any }, now: number): void {
  v.level = Math.max(1, kvInt(had.level, KV_LEVEL_MINUTES.length));
  v.ring = kvInt(had.ring, kvNeeds(v.level));
  v.in_once = had.in_once === true;
  v.tide = Math.max(1, Math.min(kvInt(had.tide, 1e6), kvTide(now)));
  v.tide_embers = kvInt(had.tide_embers, 2 * KV_EMBERS.top);
  v.tide_best = Math.max(kvInt(had.tide_best, 13), kvHour(v.tide_embers));
  const past = socPlain(had.past);
  for (const t of Object.keys(past)) { if (/^\d{1,3}$/.test(t) && Number(t) < v.tide && kvInt(past[t], 13) > 0) { v.past[t] = kvInt(past[t], 13); } }
  const gives = Object.keys(KV_TRAIL).map(function (l) { return KV_TRAIL[l]; });
  for (const w of (socIsArray(had.trail) ? had.trail : []).slice(0, 200)) { if (gives.indexOf(String(w)) >= 0) { v.trail[String(w)] = 1; } }
}

// ---------------------------------------------------------------- a shared night, said by the game server

function rpcKvNightSaid(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) { throw socError("Servers only.", 7); }
  const p = parseJson(payload || "{}");
  const token = String(p.token || "");
  const night = String(p.night || "");
  if (!/^[a-z0-9_-]{8,60}$/.test(night)) { throw socError("Which night?", 3); }
  const of: any[] = (socIsArray(p.of) ? p.of : []).slice(0, KV_SAID_MOST);
  return JSON.stringify({ of: of.map(function (raw: any) {
    const o = socPlain(raw);
    const me = token !== "" ? matchTicketUser(ctx, nk, String(o.ticket || "").substring(0, 200), token) : "";
    return me === "" ? { ok: false, why: "ticket" } : kvSaid(nk, me, night, kvInt(o.ago, KV_LATE_MS / 1000), socPlain(o.night));
  }) });
}

function kvSaid(nk: nkruntime.Nakama, me: string, night: string, ago: number, d: { [key: string]: any }): { [key: string]: any } {
  for (let attempt = 0; attempt < 8; attempt++) {
    const now = socNow();
    const b = kvBag(nk, me);
    if (!b.there) { return { ok: false, why: "hello" }; }              // no purse yet: nowhere to put it
    if (b.v.said.some(function (s: any) { return s === night; })) { return { ok: false, why: "again" }; }
    d.ended = now / 1000 - ago;
    const say = kvNight(nk, b, d, "night:" + night, now, true);
    if (say.ok !== true) { return say; }
    b.v.said = [night].concat(b.v.said).slice(0, KV_SAID);
    b.v.last = { at: Math.floor(d.ended), kauri: say.kauri, moti: say.moti, embers: say.embers, rose: say.rose };
    if (kvKeep(nk, b)) { return say; }
  }
  return { ok: false, why: "busy" };
}
