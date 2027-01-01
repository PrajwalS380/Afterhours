// Coins on the server (S-24, LB-1, D-5001 to D-5006). The phone's twin is game/kv/purse: it shows and asks, this decides.
//
//   kv_purse_get  {phone}                 → {joined: false, take_over}, or the purse
//   kv_purse_take {phone, purse?}         → the purse. Once: what a tester's phone already had (only where that is allowed)
//   kv_purse_tell {phone, orders, say?}   → {answers: {nr: {...}}, …the purse}
//
// An order is {nr, do, …}:
//   {do: "night", night: {...}}           → {ok, kauri, moti, first, tired, stones, gifts, week}
//   {do: "chest", kind}                   → {ok, got}
//   {do: "wake", id, power}               → {ok}
//   {do: "wreck", ship, hatch}            → {ok, got: [ids]}      (wreck.ts)
// `say` is what may be said as often as one likes: {on: {gun: look}, seen: [ids], landed: [ids]}.
//
// Nothing twice: every phone counts its orders, and the purse remembers how far each phone has come. That number, the coins,
// the thing and the ledger row are written in ONE step, or not at all. An order that comes again gets its old answer.
// Kauri, Moti and Mohar lie in Nakama's wallet, so its ledger is the book of every change.
// A phone that lies: what it says is cut to what one night of that level can hold, and nights can't take more time than has
// really passed (v.clock). What a chest holds is thrown here.

const KV_PURSE = "kv_purse";
const KV_TELL_MOST = 20;                 // orders in one call
const KV_ANSWERS = 60;                   // answers remembered
const KV_PHONES = 20;
const KV_BOOK_WHY = 64;
const KV_LATE_MS = 7 * 86400000;       // a night may be told a week late
const KV_BEFORE_MS = 86400000;         // and may have been played on the day before the first hello
const KV_SLACK_MS = 2 * 60 * 1000;
const KV_LEAST_S = 60;                   // even a night that was left at once took a minute
const KV_DAY_SHIFT = 330 * 60 * 1000;    // the day turns at midnight in India (D-5002)
const KV_TEST_PURSE = { kauri: 8000, moti: 400, mohar: 3000 };            // D-1918: enough to try everything
const KV_TAKE_MOST: { [coin: string]: number } = { kauri: 60000, moti: 3000, mohar: 3000 };
const KV_COUNTS = ["nights", "survived", "won", "beaten", "downs", "hits", "blows", "shots", "shots_hit", "heads", "seconds", "best_beaten", "coats"];

let kvGrades: { [id: string]: number } | null = null;

function kvGrade(id: string): number {
  if (kvGrades === null) {
    const g: { [id: string]: number } = {};
    for (let i = 0; i < KV_LOOKS.length; i++) {
      for (let j = 0; j < KV_LOOKS[i].length; j++) { g[KV_LOOKS[i][j]] = i; }
    }
    kvGrades = g;
  }
  return Object.prototype.hasOwnProperty.call(kvGrades, id) ? kvGrades[id] : -1;
}

function kvHas(d: any, k: string): boolean {
  return Object.prototype.hasOwnProperty.call(d, k);
}

// A whole number between 0 and `most`, whatever was sent.
function kvInt(v: any, most: number): number {
  return typeof v === "number" && isFinite(v) ? Math.max(0, Math.min(Math.floor(v), most)) : 0;
}

// Test servers only (the same switch that lets phones in without an account), or what remote config says: kv_purse = {test: true | false}.
function kvTestServer(ctx: nkruntime.Context, nk: nkruntime.Nakama): boolean {
  const said = socPlain((socConfig(nk).values || {}).kv_purse).test;
  return said === true || said !== false && ((ctx as any).env || {}).AH_ALLOW_DEVICE_AUTH === "true";
}

interface KvBag {
  me: string;
  there: boolean;                                   // has this player joined?
  version: string;
  v: { [key: string]: any };
  coins: { [coin: string]: number };                // as they are after the changes below
  book: any[];       // wallet changes that wait to be written with it
}

function kvBag(nk: nkruntime.Nakama, me: string): KvBag {
  const found = nk.storageRead([{ collection: SOC, key: KV_PURSE, userId: me }]);      // first this, then the wallet: a change between them shows in the version
  let w: any = nk.accountGetId(me).wallet || {};
  if (typeof w === "string") { w = JSON.parse(w || "{}"); }
  const coins: { [coin: string]: number } = {};
  for (const c of ["kauri", "moti", KV_MOHAR]) { coins[c] = Number(w[c] || 0); }
  const v = found.length > 0 ? socPlain(found[0].value) : {};
  for (const k of ["owned", "fresh", "on", "dry", "opened", "used", "woken", "stones", "week_from", "n", "arms", "trail", "phones", "holds", "spent", "past", "sure"]) { v[k] = socPlain(v[k]); }
  for (const k of ["gifts", "answers", "said"]) { v[k] = socIsArray(v[k]) ? v[k] : []; }
  for (const k of ["day", "nights", "week", "clock", "ring", "tide", "tide_embers", "tide_best", "sure_until"]) { v[k] = Number(v[k] || 0); }
  v.level = Number(v.level || 1);
  for (const k of KV_COUNTS) { v.n[k] = Number(v.n[k] || 0); }
  v.last = socPlain(v.last);
  return { me: me, there: found.length > 0, version: found.length > 0 ? found[0].version : "*", v: v, coins: coins, book: [] };
}

// Every change of coins goes through here. False: not enough, and nothing is changed.
function kvChange(b: KvBag, why: string, kauri: number, moti: number, mohar: number, order: string): boolean {
  const by: { [coin: string]: number } = { kauri: kauri, moti: moti, mohar: mohar };
  const changes: { [coin: string]: number } = {};
  for (const c of Object.keys(by)) {
    if (b.coins[c] + by[c] < 0) { return false; }
    if (by[c] !== 0) { changes[c] = by[c]; }
  }
  for (const c of Object.keys(changes)) { b.coins[c] += changes[c]; }
  if (Object.keys(changes).length > 0) {
    b.book.push({ userId: b.me, changeset: changes, metadata: { reason: "kv_" + why.split(":")[0], source: why.substr(0, KV_BOOK_WHY), order: order } });
  }
  return true;
}

// All of it in one step, or nothing. False: somebody else was quicker, look again.
function kvKeep(nk: nkruntime.Nakama, b: KvBag): boolean {
  try {
    // Nakama 3.42 wants five: accounts, writes, deletes, wallets, ledger
    (nk as any).multiUpdate(null, [{ collection: SOC, key: KV_PURSE, userId: b.me, value: b.v, version: b.version, permissionRead: 0, permissionWrite: 0 }], null, b.book, true);
    return true;
  } catch (e) {
    return false;
  }
}

function kvGive(b: KvBag, id: string): void {
  b.v.owned[id] = 1;
  b.v.fresh[id] = 1;
}

function kvPhone(req: { [key: string]: any }): string {
  const p = String(req.phone || "");
  if (!/^[a-z0-9]{8,40}$/.test(p)) { throw socError("That couldn't be read.", 3); }
  return p;
}

// ---------------------------------------------------------------- what the phone is told

function kvTell(b: KvBag, phone: string, now: number, mode: string, alone: number[], more: { [key: string]: any }): string {
  const v = b.v;
  const out: { [key: string]: any } = {
    joined: true, kauri: b.coins.kauri, moti: b.coins.moti, mohar: b.coins[KV_MOHAR], owned: Object.keys(v.owned), fresh: Object.keys(v.fresh), on: v.on, dry: v.dry,
    opened: v.opened, used: v.used, woken: v.woken, offers: kvOffers(v), gifts: v.gifts, stones: Object.keys(v.stones), day: v.day, day_nights: v.nights, week: v.week,
    week_paid: v.week_paid === true, tasks: kvTasks(v), wreck: kvWreckTell(v, mode, now), story: kvStoryTell(v), last: v.last, alone: alone[0], alone_full_to: alone[1], nr: Number(v.phones[phone] || 0), now: Math.floor(now / 1000),
  };
  for (const k of Object.keys(more)) { out[k] = more[k]; }
  return JSON.stringify(out);
}

function rpcKvPurseGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const phone = kvPhone(parseJson(payload));
  const test = kvTestServer(ctx, nk);
  const mode = kvWreckMode(nk, test);
  for (let attempt = 0; attempt < 6; attempt++) {
    const now = socNow();
    const b = kvBag(nk, me);
    if (!b.there) { return JSON.stringify({ joined: false, take_over: test }); }
    kvTurnTide(b.v, now);
    kvTurnWeek(b.v, now);                            // only shown: the next order writes it down
    if (kvWreckSettle(nk, b.v, mode, now) && !kvKeep(nk, b)) { continue; }      // the other phone was here at the same moment: what it settled counts
    return kvTell(b, phone, now, mode, kvAlone(nk), {});
  }
  throw socError("Busy right now. Try again.", 8);
}

// ---------------------------------------------------------------- once: what a tester's phone already had

function rpcKvPurseTake(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const phone = kvPhone(req);
  const test = kvTestServer(ctx, nk);
  const had = test && req.purse && typeof req.purse === "object" && !socIsArray(req.purse) ? socPlain(req.purse) : {};
  const mode = kvWreckMode(nk, test);
  const id = /^[a-z0-9]{16,64}$/.test(String(had.id || "")) ? String(had.id) : "";
  for (let attempt = 0; attempt < 4; attempt++) {
    const now = socNow();
    const b = kvBag(nk, me);
    if (b.there) { return kvTell(b, phone, now, mode, kvAlone(nk), { took: false }); }          // joined already: a second phone, or the same call again
    const mark = { collection: "kv_taken", key: id, userId: SYSTEM_USER };
    const took = id !== "" && nk.storageRead([mark]).length === 0;
    b.v.clock = now - KV_BEFORE_MS;
    if (took) { kvTakeOver(b, had, now); }
    if (test && !b.v.stones.tester) {
      b.v.stones.tester = 1;
      kvChange(b, "tester", KV_TEST_PURSE.kauri, KV_TEST_PURSE.moti, 0, "");
    }
    if (test && !b.v.stones.tester_mohar) {          // not real money: a test server has no shop
      b.v.stones.tester_mohar = 1;
      kvChange(b, "tester_mohar", 0, 0, KV_TEST_PURSE.mohar, "");
    }
    kvTurnWeek(b.v, now);
    kvTurnTide(b.v, now);
    kvWreckSettle(nk, b.v, mode, now);
    const writes: nkruntime.StorageWriteRequest[] = [{ collection: SOC, key: KV_PURSE, userId: me, value: b.v, version: "*", permissionRead: 0, permissionWrite: 0 }];
    if (took) {                                      // this purse is used up, for every account. No word about whose it was
      writes.push({ collection: mark.collection, key: mark.key, userId: mark.userId, value: { at: now }, version: "*", permissionRead: 0, permissionWrite: 0 });
    }
    try {
      (nk as any).multiUpdate(null, writes, null, b.book, true);
    } catch (e) {
      continue;
    }
    return kvTell(b, phone, now, mode, kvAlone(nk), { took: took });
  }
  throw socError("Busy right now. Try again.", 8);
}

function kvTakeOver(b: KvBag, had: { [key: string]: any }, now: number): void {
  const v = b.v;
  const list = function (x: any): string[] { return (socIsArray(x) ? x : []).slice(0, 4000).map(function (s: any) { return String(s); }); };
  const counted = function (x: any, most: number, ok: (k: string) => boolean): { [k: string]: number } {
    const from = socPlain(x);
    const out: { [k: string]: number } = {};
    for (const k of Object.keys(from)) { if (ok(k) && kvInt(from[k], most) > 0) { out[k] = kvInt(from[k], most); } }
    return out;
  };
  kvChange(b, "taken_over", kvInt(had.kauri, KV_TAKE_MOST.kauri), kvInt(had.moti, KV_TAKE_MOST.moti), kvInt(had.mohar, KV_TAKE_MOST.mohar), "");
  for (const id of list(had.owned)) { if (kvGrade(id) >= 0) { v.owned[id] = 1; } }
  for (const id of list(had.fresh)) { if (v.owned[id] === 1) { v.fresh[id] = 1; } }
  v.gifts = list(had.gifts).filter(function (id) { return v.owned[id] === 1; });
  const mine = function (k: string) { return v.owned[k] === 1; };
  v.used = counted(had.used, 10000, function (k) { return mine(k) && kvIsLiving(k); });
  v.dry = counted(had.dry, 100, function (k) { return kvHas(KV_CHESTS, k); });
  v.opened = counted(had.opened, 100000, function (k) { return kvHas(KV_CHESTS, k); });
  v.n = counted(had.n, 100000000, function (k) { return KV_COUNTS.indexOf(k) >= 0; });
  for (const k of KV_COUNTS) { v.n[k] = Number(v.n[k] || 0); }
  v.arms = counted(had.arms, 100000, kvIsArm);
  kvStoryTakeOver(v, had, now);
  for (const s of list(had.stones)) { if (kvIsStone(s)) { v.stones[s] = 1; } }
  v.day = Math.min(kvInt(had.day, 1e6), kvDay(now));                   // today's first night, and this week's prize, aren't there twice either
  v.nights = v.day === kvDay(now) ? kvInt(had.day_nights, 1000) : 0;
  kvTurnWeek(v, now);
  if (kvInt(had.week, 1e6) === v.week) {
    v.week_paid = had.week_paid === true;
    const from = socPlain(had.week_from);
    for (const k of Object.keys(v.week_from)) { v.week_from[k] = Math.min(kvInt(from[k], 1e9), v.n[k]); }
  }
  const ships = socPlain(had.wrecks);                // what lies where was settled on the first visit, and stays
  for (let i = 0; i < KV_WRECKS.length; i++) {
    const w = kvWreckThings(i);
    const holds = String(ships[w.id] || "").split(",");
    if (kvWreckIsWhole(holds, w.all)) { v.holds[w.id] = holds; }
  }
  const woken = socPlain(had.woken);
  for (const id of Object.keys(woken)) {
    if (mine(id) && kvIsLiving(id)) { v.woken[id] = String(woken[id]).split(",").filter(function (p, i, all) { return KV_POWERS.indexOf(p) >= 0 && all.indexOf(p) === i; }).join(","); }
  }
  kvWear(v, had.on);
}

function kvIsLiving(id: string): boolean {
  return KV_LIVING.indexOf(id.split("/")[1] || "") >= 0;
}

function kvIsArm(k: string): boolean {
  return /^[a-z][a-z0-9_]{0,23}$/.test(k);
}

function kvIsStone(s: string): boolean {
  return kvHas(kvStones(), s) || /^twice_[a-z_]{1,24}$/.test(s) || s === "tester" || s === "tester_mohar";
}

let kvStoneList: { [id: string]: any[] } | null = null;

// Every milestone: its name → [what is counted, which one, how many]
function kvStones(): { [id: string]: any[] } {
  if (kvStoneList === null) {
    const all: { [id: string]: any[] } = {};
    for (const k of Object.keys(KV_STONES)) { for (const n of KV_STONES[k]) { all[k + "_" + n] = ["n", k, n]; } }
    for (const g of KV_GUNS) { for (const n of KV_GUN_STONES) { all["gun:" + g + "_" + n] = ["arms", g, n]; } }
    for (const l of Object.keys(KV_LEVEL_MOTI)) { all["level_" + l] = ["level", "", Number(l)]; }
    for (const q of KV_GIFTS) { all[q[1]] = ["gift", "", q[0]]; }
    kvStoneList = all;
  }
  return kvStoneList;
}

// ---------------------------------------------------------------- orders

function rpcKvPurseTell(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const phone = kvPhone(req);
  const orders: any[] = (socIsArray(req.orders) ? req.orders : []).slice(0, KV_TELL_MOST);
  const mode = kvWreckMode(nk, kvTestServer(ctx, nk));
  for (let attempt = 0; attempt < 6; attempt++) {
    const now = socNow();
    const b = kvBag(nk, me);
    if (!b.there) { throw socError("Say hello first.", 9); }
    const answers: { [nr: string]: any } = {};
    let fresh = kvWreckSettle(nk, b.v, mode, now);
    for (const o of orders) {
      const nr = o && typeof o === "object" ? kvInt(o.nr, 1e9) : 0;
      if (nr < 1) { continue; }
      if (nr <= Number(b.v.phones[phone] || 0)) {    // done already: the same answer, or that it was long ago
        const old = b.v.answers.filter(function (a: any) { return a.phone === phone && a.nr === nr; })[0];
        answers[String(nr)] = old ? old.say : { ok: false, why: "done" };
        continue;
      }
      const say = kvDo(nk, b, socPlain(o), phone + ":" + nr, mode, now);
      kvCountPhone(b.v, phone, nr);
      b.v.answers = [{ phone: phone, nr: nr, say: say }].concat(b.v.answers).slice(0, KV_ANSWERS);
      answers[String(nr)] = say;
      fresh = true;
    }
    const said = kvSay(b.v, req.say);
    if (fresh || said) {
      if (!kvKeep(nk, b)) { continue; }
    }
    return kvTell(b, phone, now, mode, kvAlone(nk), { answers: answers });
  }
  throw socError("Busy right now. Try again.", 8);
}

// How far each phone has come. Too many phones: one that was silent for long is forgotten.
function kvCountPhone(v: { [key: string]: any }, phone: string, nr: number): void {
  v.phones[phone] = nr;
  const all = Object.keys(v.phones);
  if (all.length > KV_PHONES) {
    const last = v.answers.map(function (a: any) { return a.phone; });
    const quiet = all.filter(function (p) { return p !== phone && last.indexOf(p) < 0; });
    delete v.phones[quiet.length > 0 ? quiet[0] : all.filter(function (p) { return p !== phone; })[0]];
  }
}

function kvDo(nk: nkruntime.Nakama, b: KvBag, o: { [key: string]: any }, order: string, mode: string, now: number): { [key: string]: any } {
  switch (o["do"]) {
    case "night": return kvNight(nk, b, socPlain(o.night), order, now, false);
    case "chest": return kvOpen(nk, b, String(o.kind), order);
    case "wake": return kvWake(b, String(o.id), String(o.power), order);
    case "wreck": return kvWreckOpen(nk, b, String(o.ship), o.hatch, mode, order, now);
  }
  return { ok: false, why: "unknown" };
}

function kvWear(v: { [key: string]: any }, on: any): boolean {
  if (!on || typeof on !== "object" || socIsArray(on)) { return false; }
  const out: { [gun: string]: string } = {};
  for (const gun of Object.keys(on).slice(0, 200)) {
    const look = on[gun];
    if (KV_SLOTS.indexOf(gun) < 0 && KV_GUNS.indexOf(gun) < 0 && gun !== "set") { continue; }
    const id = (KV_SLOTS.indexOf(gun) >= 0 ? "wear" : gun) + "/" + look;
    if (typeof look === "string" && v.owned[id] === 1) { out[gun] = look; }
  }
  const was = JSON.stringify(v.on);
  v.on = out;
  return JSON.stringify(out) !== was;
}

function kvSay(v: { [key: string]: any }, say: any): boolean {
  if (!say || typeof say !== "object") { return false; }
  let did = say.on !== undefined && kvWear(v, say.on);
  for (const id of (socIsArray(say.seen) ? say.seen : []).slice(0, 1000)) {
    if (kvHas(v.fresh, String(id))) { delete v.fresh[String(id)]; did = true; }
  }
  for (const id of (socIsArray(say.landed) ? say.landed : []).slice(0, 1000)) {
    const at = v.gifts.indexOf(String(id));
    if (at >= 0) { v.gifts.splice(at, 1); did = true; }
  }
  return did;
}

// ---------------------------------------------------------------- a night

function kvDay(at: number): number {
  return Math.floor((at + KV_DAY_SHIFT) / SOC_DAY_MS);
}

// `sure`: a game server saw it. Else only the phone says so (nights.ts).
function kvNight(nk: nkruntime.Nakama, b: KvBag, d: { [key: string]: any }, order: string, now: number, sure: boolean): { [key: string]: any } {
  const v = b.v;
  const level = Math.max(1, kvInt(d.level, sure ? KV_LEVEL_MINUTES.length : v.level));
  const alone = kvAlone(nk);
  const learns = v.level <= alone[1];                 // the player's own level: whoever is further gets no full pay for going back
  const share = sure || learns ? 1 : alone[0];
  const long = KV_LEVEL_MINUTES[level - 1] * 60;
  const seconds = kvInt(d.seconds, Math.ceil(long * 1.5));
  const ended = typeof d.ended === "number" && isFinite(d.ended) ? Math.max(now - KV_LATE_MS, Math.min(d.ended * 1000, now)) : now;
  // Nights lie one after the other in real time: a phone can't have played more than that, and nobody is in two places.
  const from = Math.max(v.clock, now - KV_LATE_MS);
  const until = from + Math.max(seconds, KV_LEAST_S) * 1000;
  const stayed = d.stayed === undefined ? seconds : kvInt(d.stayed, seconds);      // who came late has seen less of it
  if (sure ? ended - stayed * 1000 < v.sure_until - KV_SLACK_MS : until > now + KV_SLACK_MS) { return { ok: false, why: "time" }; }
  v.clock = sure ? Math.min(until, now) : until;
  if (sure) { v.sure_until = ended; }
  const up = d.up === true && (sure || seconds >= long * KV_DOORS);
  const won = up && d.won === true;
  const people = KV_LEVEL_PEOPLE[level - 1];
  const most = function (k: string, n: number): number { return sure ? n : Math.min(n, KV_ALONE_MOST[k]); };
  const beaten = kvInt(d.beaten, learns ? people - 1 : most("beaten", people - 1));
  const shots = kvInt(d.shots, most("shots", 5000));
  const hit = kvInt(d.shots_hit, Math.min(shots, most("shots_hit", shots)));
  const counted: { [k: string]: number } = { nights: 1, survived: up ? 1 : 0, won: won ? 1 : 0, beaten: beaten, downs: kvInt(d.downs, most("downs", 200)), hits: kvInt(d.hits, most("hits", 5000)),
    blows: kvInt(d.blows, most("blows", 5000)), shots: shots, shots_hit: hit, heads: kvInt(d.heads, Math.min(hit, most("heads", hit))), seconds: seconds, coats: kvInt(d.coats, most("coats", 50)) };
  const day = kvDay(ended);
  if (day > v.day) {
    v.day = day;
    v.nights = 0;
  }
  if (!sure && v.nights >= KV_FULL_NIGHTS) {         // the thirteenth night of a day that nobody saw counts for nothing at all
    v.nights += 1;
    return { ok: true, kauri: 0, moti: 0, first: false, tired: true, stones: [], gifts: [], week: false, embers: 0, level: v.level, ring: v.ring, rose: false };
  }
  kvTurnTide(v, now);
  kvTurnWeek(v, ended);                              // before it is counted: this night belongs to the week it ended in
  for (const k of Object.keys(counted)) {
    v.n[k] += counted[k];
    if (sure) { v.sure[k] = Number(v.sure[k] || 0) + counted[k]; }          // what a server saw, for whatever others get to see one day
  }
  v.n.best_beaten = Math.max(v.n.best_beaten, beaten);
  let left = beaten;
  const arms = socPlain(d.arms);
  for (const k of Object.keys(arms).slice(0, 16)) {
    const n = kvIsArm(k) ? kvInt(arms[k], left) : 0;
    left -= n;
    if (n > 0) { v.arms[k] = Number(v.arms[k] || 0) + n; }
  }
  v.nights += 1;
  const tired = v.nights > KV_FULL_NIGHTS;
  const burnt = kvBurn(v, level, up, kvEmbers({ level: level, people: people, before: kvInt(d.before, people - 1), lasted: seconds / long, up: up, won: won, beaten: beaten }, share));
  const out: { [key: string]: any } = { ok: true, kauri: 0, moti: 0, first: false, tired: false, stones: [], gifts: [], week: false,
    embers: burnt.embers, level: burnt.level, ring: burnt.ring, rose: burnt.rose };
  if (d.quit !== true) {
    const good = 0.60 * Math.min(seconds / long, 1) + 0.30 * Math.min(beaten / 4, 1) + 0.10 * Math.min(kvInt(d.helped, 2) / 2, 1);
    out.first = v.nights === 1;
    out.tired = tired;
    out.kauri = Math.round((KV_NIGHT[0] + (KV_NIGHT[1] - KV_NIGHT[0]) * good) * (out.first ? 2 : out.tired ? 0.5 : 1) * share);
    for (const id of (socIsArray(d["with"]) ? d["with"] : []).slice(0, 32).map(String).map(function (x: string) {
      return sure && x.indexOf("/") < 0 ? x + "/" + String(v.on[x] || "") : x;        // a game server knows the gun, this knows its look
    }).filter(function (x: string, i: number, all: string[]) { return all.indexOf(x) === i; })) {
      if (v.owned[id] === 1 && kvIsLiving(id)) { v.used[id] = Number(v.used[id] || 0) + 1; }
    }
  }
  kvChange(b, "night", out.kauri, 0, 0, order);
  const pay = function (why: string, moti: number) {
    kvChange(b, why, 0, moti, 0, order);
    out.moti += moti;
  };
  for (const w of Object.keys(v.trail)) {            // the trail came to something that a chest had brought before
    if (v.owned["wear/" + w] === 1 && !v.stones["twice_" + w]) {
      v.stones["twice_" + w] = 1;
      pay("twice_" + w, KV_TWICE_MOTI);
    }
  }
  const all = kvStones();
  for (const id of Object.keys(all)) {
    const q = all[id];
    if (v.stones[id] || (q[0] === "level" || q[0] === "gift" ? v.level : Number(v[q[0]][q[1]] || 0)) < q[2]) { continue; }
    if (q[0] === "gift") {
      const grade = KV_GIFTS.filter(function (g) { return g[1] === id; })[0][2];
      const there = kvLeft(v)[grade];
      if (there.length === 0) { continue; }          // it comes when there is a new one
      const got = there[kvDice(nk, there.length)];
      v.stones[id] = 1;
      kvGive(b, got);
      v.gifts.push(got);
      out.gifts.push(got);
      continue;
    }
    v.stones[id] = 1;
    out.stones.push(id);
    pay("stone_" + id, q[0] === "level" ? KV_LEVEL_MOTI[String(q[2])] : KV_STONE_MOTI);
  }
  if (v.week_paid !== true && kvTasks(v).filter(function (t) { return t.done; }).length >= KV_TASKS_NEED) {
    v.week_paid = true;
    out.week = true;
    pay("week", KV_TASK_MOTI);
  }
  return out;
}

// Seven tasks from Monday to Sunday, the same for everybody.
function kvTurnWeek(v: { [key: string]: any }, at: number): void {
  const now = Math.floor((at + KV_DAY_SHIFT + 3 * SOC_DAY_MS) / (7 * SOC_DAY_MS));       // 1 January 1970 was a Thursday
  if (now <= v.week) { return; }
  v.week = now;
  v.week_paid = false;
  v.week_from = {};
  for (const t of Object.keys(KV_WEEK)) { v.week_from[KV_WEEK[t][0]] = v.n[KV_WEEK[t][0]]; }
}

function kvTasks(v: { [key: string]: any }): { id: string; got: number; need: number; done: boolean }[] {
  const ids = Object.keys(KV_WEEK);
  for (let i = 0; ids.length > KV_TASKS; i++) { ids.splice(socHash("kv week " + v.week + " " + i, ids.length), 1); }
  return ids.map(function (t) {
    const k = KV_WEEK[t][0];
    const need = KV_WEEK[t][1];
    const got = Math.max(0, Math.min(Number(v.n[k] || 0) - Number(v.week_from[k] || 0), need));
    return { id: t, got: got, need: need, done: got >= need };
  });
}

// ---------------------------------------------------------------- chests

// 0 … n-1, from the server's own true dice. Nobody can work it out before.
function kvDice(nk: nkruntime.Nakama, n: number): number {
  return Math.floor(parseInt(nk.uuidv4().substr(0, 8), 16) / 4294967296 * n);
}

function kvLeft(v: { [key: string]: any }): string[][] {
  return KV_LOOKS.map(function (g) {
    return g.filter(function (id) { return v.owned[id] !== 1 && !(id.indexOf("wear/") === 0 && v.trail[id.substr(5)] === 1); });
  });
}

function kvOpen(nk: nkruntime.Nakama, b: KvBag, kind: string, order: string): { [key: string]: any } {
  if (!kvHas(KV_CHESTS, kind)) { return { ok: false, why: "unknown" }; }
  const v = b.v;
  const k = KV_CHESTS[kind];
  const there = kvLeft(v);
  if (there.slice(0, KV_BEST + 1).every(function (g) { return g.length === 0; })) { return { ok: false, why: "all" }; }
  let r = kvDice(nk, 1000000) / 10000;
  let want = 0;
  for (let g = 0; g < 4; g++) {
    if (k.odds[g] > 0) {
      want = g;
      r -= k.odds[g];
      if (r < 0) { break; }
    }
  }
  const dry = Number(v.dry[kind] || 0);
  if (k.every - dry <= 1) { want = Math.max(want, k.least); }          // the promise
  let g = -1;
  for (let i = want; i <= KV_BEST && g < 0; i++) { if (there[i].length > 0) { g = i; } }
  for (let i = want - 1; i >= 0 && g < 0; i--) { if (there[i].length > 0) { g = i; } }
  const clothes = there[g].filter(function (id) { return id.indexOf("wear/") === 0; });
  const guns = there[g].filter(function (id) { return id.indexOf("wear/") !== 0; });
  const of = clothes.length === 0 ? guns : guns.length === 0 || kvDice(nk, 1000000) / 10000 < KV_DRESS ? clothes : guns;
  const got = of[kvDice(nk, of.length)];
  if (!kvChange(b, "chest:" + kind + ":" + got, -k.kauri, -k.moti, 0, order)) { return { ok: false, why: "short" }; }
  kvGive(b, got);
  v.gifts.push(got);                                  // it stays at the shore until a phone says that it was seen
  v.dry[kind] = g >= k.least ? 0 : dry + 1;
  v.opened[kind] = Number(v.opened[kind] || 0) + 1;
  return { ok: true, got: got };
}

// ---------------------------------------------------------------- one's own data (social/export.ts; the Lead's word, LB-8)

// Everything the purse holds about me, in words. The names my phones are counted under stay out: they are drawn by lot and say nothing.
function kvPurseExport(nk: nkruntime.Nakama, me: string): { [key: string]: any } | null {
  const b = kvBag(nk, me);
  if (!b.there) { return null; }
  const v = b.v;
  let book: any[] = [];
  try {
    book = (nk.walletLedgerList(me, 100).items || []).filter(function (it) {
      return ["kauri", "moti", KV_MOHAR].some(function (c) { return Number((it.changeset || {})[c] || 0) !== 0; });
    }).map(function (it) { return { at: Number(it.createTime) * 1000, change: it.changeset, reason: String((it.metadata || {}).reason || "") }; });
  } catch (e) {
    // no purse at Nakama yet
  }
  return { kauri: b.coins.kauri, moti: b.coins.moti, mohar: b.coins[KV_MOHAR], changes: book, owned: Object.keys(v.owned), worn: v.on, chests_opened: v.opened,
    living: { nights: v.used, woken: v.woken }, stones: Object.keys(v.stones), counted: v.n, takedowns_by: v.arms, nights_today: v.nights, level: v.level, embers: v.ring,
    season: { nr: v.tide, embers: v.tide_embers, best_hour: v.tide_best, before: v.past }, trail: Object.keys(v.trail), phones: Object.keys(v.phones).length };
}

// ---------------------------------------------------------------- a Living gun grows

// The two powers that show themselves now; the soul comes last. Always the same two until one was chosen. The phone shows what
// the server says here (KvWakings.offered), so nobody takes one that wasn't offered (LB-8).
function kvOffered(v: { [key: string]: any }, id: string): string[] {
  const has = String(v.woken[id] || "").split(",").filter(function (p) { return p !== ""; });
  const last = KV_POWERS[KV_POWERS.length - 1];
  const rest = KV_POWERS.filter(function (p) { return p !== last && has.indexOf(p) < 0; });
  if (rest.length === 0) { return has.indexOf(last) >= 0 ? [] : [last]; }
  const word = id + " " + has.join(",");
  let h = 7;
  for (let i = 0; i < word.length; i++) { h = (h * 31 + word.charCodeAt(i)) % 2147483647; }
  while (rest.length > 2) {
    h = (h * 48271 + 11) % 2147483647;
    rest.splice(h % rest.length, 1);
  }
  return rest;
}

function kvOffers(v: { [key: string]: any }): { [id: string]: string[] } {
  const out: { [id: string]: string[] } = {};
  for (const id of Object.keys(v.owned)) { if (kvIsLiving(id)) { out[id] = kvOffered(v, id); } }
  return out;
}

function kvWake(b: KvBag, id: string, power: string, order: string): { [key: string]: any } {
  const v = b.v;
  if (v.owned[id] !== 1 || !kvIsLiving(id) || kvOffered(v, id).indexOf(power) < 0) { return { ok: false, why: "not" }; }
  const has = String(v.woken[id] || "").split(",").filter(function (p) { return p !== ""; });
  const due = KV_WAKE_NIGHTS.filter(function (n) { return Number(v.used[id] || 0) >= n; }).length - has.length;
  if (due <= 0 && !kvChange(b, "wake:" + id + ":" + power, 0, -KV_WAKE_MOTI, 0, order)) { return { ok: false, why: "short" }; }
  v.woken[id] = has.concat([power]).join(",");
  return { ok: true };
}
