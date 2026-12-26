// The wreck of the month on the server (S-37, chapter 69, D-1940 to D-1942). The phone's twin is game/kv/purse/kv_wreck.gd.
//
// SWITCHED OFF until remote config has kv_wreck = {"mode": "ordered"} or {"mode": "drawn"}. "ordered": the hatches open in
// a fixed order that everybody sees, no chance at all. "drawn": what lies where is settled on the first visit and kept.
// A lawyer has to answer in writing before a release gets "drawn" (D-1623).
//
//   kv_wreck_get {}                → {mode, id, price, days_left, things, order?, open: {hatch: thing}, mohar, spent, limit}
//   kv_wreck_open {order, hatch}   → {got: [thing], …the same as above}
//   kv_wreck_all {order}           → {got: [things], …}          all that is left, without chance
//
// Mohar are bought coins and nothing else (wallet key "mohar"): a coin pack with "coin": "mohar" adds them (billing.ts).
// Payment, thing and order number are written in one step, all or nothing. An order number that comes twice gives the same
// answer and is paid once. What lies behind a closed hatch is never told in "drawn".

const KV_MOHAR = "mohar";
const KV_WRECK_KEY = "kv_wreck";
const KV_WRECK_PRICE = 149;
const KV_WRECK_FIRST = 2026 * 12 + 11;             // December 2026
const KV_WRECK_LIMIT = 2000;                       // Mohar in one month
const KV_WRECKS = [
  { id: "rainkeeper", top: "kestrel/cloudburst", with: ["kestrel/clockmaker", "revolver/ferryman", "longshot/bird_watcher", "winch/tram_driver",
    "vesper/gold_seams", "khatmal/salt_tide", "shikra/moss_garden", "breaker/cinder", "rifle/gold_seams"] },
  { id: "tin_circus", top: "breaker/tin_tiger", with: ["breaker/tea_seller", "shotgun/lorry_driver", "khatmal/radio_mender", "shikra/tailor",
    "kestrel/cinder", "vesper/moss_garden", "winch/gold_seams", "revolver/salt_tide", "longshot/cinder"] },
  { id: "paper_sail", top: "vesper/kite_cutter", with: ["vesper/projectionist", "rifle/lightkeeper", "longeye/map_maker", "bagula/fisher",
    "shikra/gold_seams", "kestrel/moss_garden", "revolver/cinder", "shotgun/gold_seams", "breaker/salt_tide"] },
  { id: "stopped_clock", top: "revolver/three_seventeen", with: ["kestrel/clockmaker", "khatmal/radio_mender", "vesper/projectionist", "revolver/salt_tide",
    "shikra/gold_seams", "breaker/cinder", "longshot/cinder", "winch/gold_seams", "rifle/gold_seams"] },
  { id: "last_tram", top: "shotgun/last_tram", with: ["winch/tram_driver", "shotgun/lorry_driver", "breaker/tea_seller", "shotgun/gold_seams",
    "kestrel/cinder", "vesper/moss_garden", "revolver/cinder", "khatmal/salt_tide", "shikra/moss_garden"] },
  { id: "eelheart", top: "shikra/eelheart", with: ["bagula/fisher", "revolver/ferryman", "rifle/lightkeeper", "breaker/salt_tide",
    "khatmal/salt_tide", "vesper/gold_seams", "kestrel/moss_garden", "longshot/cinder", "shotgun/gold_seams"] },
  { id: "moth_lantern", top: "longshot/atlas_moth", with: ["longshot/bird_watcher", "shikra/tailor", "longeye/map_maker", "shikra/moss_garden",
    "kestrel/moss_garden", "revolver/cinder", "rifle/gold_seams", "breaker/cinder", "vesper/gold_seams"] },
  { id: "deep_well", top: "rifle/stepwell", with: ["rifle/lightkeeper", "longeye/map_maker", "revolver/ferryman", "vesper/moss_garden",
    "shikra/moss_garden", "breaker/salt_tide", "winch/gold_seams", "kestrel/cinder", "revolver/salt_tide"] },
];

function kvWreckMode(nk: nkruntime.Nakama): string {
  const mode = String(socPlain((socConfig(nk).values || {}).kv_wreck).mode || "off");
  return mode === "ordered" || mode === "drawn" ? mode : "off";
}

function kvWreckMonth(now: number): number {
  const d = new Date(now);
  return Math.max(0, d.getUTCFullYear() * 12 + d.getUTCMonth() - KV_WRECK_FIRST);
}

function kvWreckThings(month: number): { id: string; all: string[] } {
  const w = KV_WRECKS[month % KV_WRECKS.length];
  return { id: w.id, all: w.with.concat([w.top]) };
}

// Puts what lies behind the hatches into `v` if this player hasn't been here yet. True if `v` changed.
function kvWreckSettle(nk: nkruntime.Nakama, v: { [key: string]: any }, mode: string, month: number): boolean {
  const w = kvWreckThings(month);
  v.holds = socPlain(v.holds);
  v.owned = socIsArray(v.owned) ? v.owned : [];
  v.orders = socIsArray(v.orders) ? v.orders : [];
  const kept = v.holds[w.id];
  if (mode === "ordered") {
    return false;
  }
  if (socIsArray(kept) && kept.length === w.all.length && w.all.every(function (x) { return kept.indexOf(x) >= 0; })) {
    return false;
  }
  const out = w.all.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j = parseInt(nk.uuidv4().substr(0, 8), 16) % (i + 1);      // the server's own true dice, never a formula
    const x = out[i];
    out[i] = out[j];
    out[j] = x;
  }
  v.holds[w.id] = out;
  return true;
}

function kvWreckHolds(v: { [key: string]: any }, mode: string, month: number): string[] {
  const w = kvWreckThings(month);
  return mode === "ordered" ? w.all : v.holds[w.id];
}

function kvWreckLoad(nk: nkruntime.Nakama, me: string): { v: { [key: string]: any }; version: string } {
  const found = nk.storageRead([{ collection: SOC, key: KV_WRECK_KEY, userId: me }]);
  return found.length > 0 ? { v: socPlain(found[0].value), version: found[0].version } : { v: {}, version: "*" };
}

function kvWreckWrite(v: { [key: string]: any }, version: string, me: string): nkruntime.StorageWriteRequest {
  return { collection: SOC, key: KV_WRECK_KEY, userId: me, value: v, version: version, permissionRead: 0, permissionWrite: 0 };
}

function kvWreckSpent(v: { [key: string]: any }, month: number): number {
  const s = socPlain(v.spent);
  return Number(s.month) === month ? Number(s.much || 0) : 0;
}

function kvWreckTell(nk: nkruntime.Nakama, me: string, v: { [key: string]: any }, mode: string, now: number, more: { [key: string]: any }): string {
  const month = kvWreckMonth(now);
  const w = kvWreckThings(month);
  const holds = kvWreckHolds(v, mode, month);
  const open: { [key: string]: string } = {};
  for (let i = 0; i < holds.length; i++) {
    if (v.owned.indexOf(holds[i]) >= 0) { open[String(i)] = holds[i]; }
  }
  const d = new Date(now);
  const out: { [key: string]: any } = {
    mode: mode, id: w.id, price: KV_WRECK_PRICE, things: w.all, open: open, owned: v.owned,
    days_left: Math.ceil((Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 1) - now) / 86400000),
    mohar: Number(((nk.accountGetId(me).wallet || {}) as any)[KV_MOHAR] || 0), spent: kvWreckSpent(v, month), limit: KV_WRECK_LIMIT,
  };
  if (mode === "ordered") { out.order = holds; }
  for (const k of Object.keys(more)) { out[k] = more[k]; }
  return JSON.stringify(out);
}

function rpcKvWreckGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const mode = kvWreckMode(nk);
  if (mode === "off") { return JSON.stringify({ mode: "off" }); }
  const now = socNow();
  for (let attempt = 0; attempt < 4; attempt++) {
    const got = kvWreckLoad(nk, me);
    if (!kvWreckSettle(nk, got.v, mode, kvWreckMonth(now))) { return kvWreckTell(nk, me, got.v, mode, now, {}); }
    try {
      nk.storageWrite([kvWreckWrite(got.v, got.version, me)]);
      return kvWreckTell(nk, me, got.v, mode, now, {});
    } catch (e) {
      // the other phone was here at the same moment: read what it settled
    }
  }
  throw socError("Busy right now. Try again.", 8);
}

function rpcKvWreckOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const req = parseJson(payload);
  const hatch = req.hatch;
  if (typeof hatch !== "number" || Math.floor(hatch) !== hatch || hatch < 0 || hatch > 9) { throw socError("There is no such hatch.", 3); }
  return kvWreckPay(ctx, nk, String(req.order || ""), hatch);
}

function rpcKvWreckAll(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return kvWreckPay(ctx, nk, String(parseJson(payload).order || ""), -1);
}

function kvWreckPay(ctx: nkruntime.Context, nk: nkruntime.Nakama, order: string, hatch: number): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);                         // 18+ and consent
  const mode = kvWreckMode(nk);
  if (mode === "off") { throw socError("No ship lies there now.", 9); }
  if (!/^[A-Za-z0-9:_-]{8,64}$/.test(order)) { throw socError("That couldn't be read.", 3); }
  if (Number(socRead(nk, me, "coin_debt").owed_mohar || 0) > 0) { throw socError("Some coins were refunded after you spent them. New coins pay that first.", 9); }
  const now = socNow();
  const month = kvWreckMonth(now);
  for (let attempt = 0; attempt < 4; attempt++) {
    const got = kvWreckLoad(nk, me);
    const v = got.v;
    kvWreckSettle(nk, v, mode, month);
    const before = v.orders.filter(function (o: any) { return o.id === order; })[0];
    if (before) { return kvWreckTell(nk, me, v, mode, now, { got: before.got, again: true }); }
    const holds = kvWreckHolds(v, mode, month);
    const shut = holds.filter(function (x) { return v.owned.indexOf(x) < 0; });
    const want = hatch < 0 ? shut : shut.filter(function (x) { return x === holds[hatch]; });
    if (want.length === 0) { throw socError("It's open already.", 9); }
    if (hatch >= 0 && mode === "ordered" && want[0] !== shut[0]) { throw socError("The hatches open in their order.", 9); }
    const cost = KV_WRECK_PRICE * want.length;
    const spent = kvWreckSpent(v, month);
    if (spent + cost > KV_WRECK_LIMIT) { throw socError("You have reached this month's limit.", 9); }
    if (Number(((nk.accountGetId(me).wallet || {}) as any)[KV_MOHAR] || 0) < cost) { throw socError("Not enough Mohar.", 8); }
    v.owned = v.owned.concat(want);
    v.spent = { month: month, much: spent + cost };
    v.orders = [{ id: order, got: want, at: now }].concat(v.orders).slice(0, 60);
    try {
      // Nakama 3.42 wants five: accounts, writes, deletes, wallets, ledger
      (nk as any).multiUpdate(null, [kvWreckWrite(v, got.version, me)], null,
        [{ userId: me, changeset: { [KV_MOHAR]: -cost }, metadata: { reason: "kv_wreck", source: kvWreckThings(month).id, things: want } }], true);
    } catch (e) {
      continue;                                    // something changed meanwhile: look again, nothing was paid
    }
    return kvWreckTell(nk, me, v, mode, now, { got: want });
  }
  throw socError("Busy right now. Try again.", 8);
}
