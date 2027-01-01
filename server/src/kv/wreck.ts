// The wreck of the month on the server (S-37, LB-2, chapter 69, D-1940 to D-1942, D-5007). The phone's twin is game/kv/purse/kv_wreck.gd.
//
// It's a part of the purse (purse.ts): what you own, what was paid and what lies behind the hatches are ONE record, so no
// thing can come twice, not from a chest and a hatch either. The purse tells
//   wreck: {mode, id, price, days_left, holds: [thing or "", ten of them]}     "" = a shut hatch: what lies there is told to nobody
// and takes the order
//   {nr, do: "wreck", ship, hatch}        hatch 0 … 9, or -1: all that is left     → {ok, got: [things]}
//
// "off": no ship. "ordered": the hatches open in a fixed order that everybody sees, no chance at all. "drawn": what lies
// where is settled on the first visit and kept. Remote config says which: kv_wreck = {"mode": "..."}; without it there is no
// ship, and on a test server "drawn". A lawyer has to answer in writing before a release gets "drawn" (D-1623).
//
// Mohar are bought coins and nothing else (wallet key "mohar"): a coin pack with "coin": "mohar" adds them (billing.ts).

const KV_MOHAR = "mohar";
const KV_WRECK_PRICE = 149;
const KV_WRECK_FIRST = 2026 * 12 + 11;             // December 2026
const KV_WRECK_LIMIT = 10 * KV_WRECK_PRICE;        // Mohar in one month: ten hatches, and nothing can take more
const KV_WRECK_LATE_MS = 60 * 60 * 1000;           // the month ended while the page was open: she waits an hour for who has been here
const KV_WRECKS = [
  { id: "rainkeeper", top: "kestrel/cloudburst", with: ["kestrel/clockmaker", "revolver/ferryman", "longshot/bird_watcher", "winch/tram_driver",
    "set/rainkeeper", "khatmal/monsoon", "shikra/washing_line", "breaker/tin_roof", "rifle/ferry"] },
  { id: "tin_circus", top: "breaker/tin_tiger", with: ["breaker/tea_seller", "shotgun/lorry_driver", "khatmal/radio_mender", "shikra/tailor",
    "kestrel/lorry", "vesper/kite", "winch/tin_roof", "revolver/chilli", "longshot/dusk"] },
  { id: "paper_sail", top: "vesper/kite_cutter", with: ["vesper/projectionist", "rifle/lightkeeper", "longeye/map_maker", "bagula/fisher",
    "shikra/ferry", "kestrel/chart", "revolver/catch", "shotgun/washing_line", "breaker/monsoon"] },
  { id: "stopped_clock", top: "revolver/three_seventeen", with: ["kestrel/clockmaker", "khatmal/radio_mender", "vesper/projectionist", "revolver/night_bus",
    "shikra/dusk", "breaker/lorry", "longshot/chart", "winch/mango_crate", "rifle/tin_roof"] },
  { id: "last_tram", top: "shotgun/last_tram", with: ["winch/tram_driver", "shotgun/lorry_driver", "breaker/tea_seller", "shotgun/night_bus",
    "kestrel/dusk", "vesper/lorry", "revolver/mango_crate", "khatmal/washing_line", "shikra/chilli"] },
  { id: "eelheart", top: "shikra/eelheart", with: ["bagula/fisher", "revolver/ferryman", "rifle/lightkeeper", "breaker/catch",
    "khatmal/ferry", "vesper/monsoon", "kestrel/mango_crate", "longshot/washing_line", "shotgun/dusk"] },
  { id: "moth_lantern", top: "longshot/atlas_moth", with: ["longshot/bird_watcher", "shikra/tailor", "longeye/map_maker", "shikra/mango_crate",
    "kestrel/night_bus", "revolver/dusk", "rifle/kite", "breaker/chilli", "vesper/washing_line"] },
  { id: "deep_well", top: "rifle/stepwell", with: ["rifle/lightkeeper", "longeye/map_maker", "revolver/ferryman", "vesper/catch",
    "shikra/monsoon", "breaker/mango_crate", "winch/chart", "kestrel/chilli", "revolver/tin_roof"] },
];

function kvWreckMode(nk: nkruntime.Nakama, test: boolean): string {
  const mode = String(socPlain((socConfig(nk).values || {}).kv_wreck).mode || (test ? "drawn" : "off"));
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

function kvWreckIsWhole(holds: any, all: string[]): boolean {
  return socIsArray(holds) && holds.length === all.length && all.every(function (x) { return holds.indexOf(x) >= 0; });
}

// The first visit: lays ten things behind ten hatches. True if `v` changed.
function kvWreckSettle(nk: nkruntime.Nakama, v: { [key: string]: any }, mode: string, now: number): boolean {
  const w = kvWreckThings(kvWreckMonth(now));
  if (mode !== "drawn" || kvWreckIsWhole(v.holds[w.id], w.all)) { return false; }
  const out = w.all.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j = kvDice(nk, i + 1);                     // the server's own true dice, never a formula
    const x = out[i];
    out[i] = out[j];
    out[j] = x;
  }
  v.holds[w.id] = out;
  return true;
}

function kvWreckTell(v: { [key: string]: any }, mode: string, now: number): { [key: string]: any } {
  if (mode === "off") { return { mode: "off" }; }
  const w = kvWreckThings(kvWreckMonth(now));
  const d = new Date(now);
  const holds: string[] = mode === "ordered" ? w.all : kvWreckIsWhole(v.holds[w.id], w.all) ? v.holds[w.id] : w.all.map(function () { return ""; });
  return {
    mode: mode, id: w.id, price: KV_WRECK_PRICE, days_left: Math.ceil((Date.UTC(d.getUTCFullYear(), d.getUTCMonth() + 1, 1) - now) / 86400000),
    holds: holds.map(function (x) { return mode === "ordered" || v.owned[x] === 1 ? x : ""; }),
  };
}

function kvWreckOpen(nk: nkruntime.Nakama, b: KvBag, ship: string, hatch: any, mode: string, order: string, now: number): { [key: string]: any } {
  const v = b.v;
  const no = function (why: string) { return { ok: false, why: why }; };
  if (mode === "off") { return no("off"); }
  if (typeof hatch !== "number" || Math.floor(hatch) !== hatch || hatch < -1 || hatch > 9) { return no("unknown"); }
  if (!accountReady(nk, b.me)) { return no("age"); }                  // 18+ and consent
  if (Number(socRead(nk, b.me, "coin_debt")["owed_" + KV_MOHAR] || 0) > 0) { return no("owed"); }      // refunded after they were spent: new coins pay that first
  let month = kvWreckMonth(now);
  if (kvWreckThings(month).id !== ship) {
    const before = kvWreckMonth(now - KV_WRECK_LATE_MS);
    if (before === month || kvWreckThings(before).id !== ship || mode === "drawn" && !v.holds[ship]) { return no("gone"); }
    month = before;
  }
  const holds: string[] = mode === "ordered" ? kvWreckThings(month).all : v.holds[ship];
  const shut = holds.filter(function (x) { return v.owned[x] !== 1; });
  const want = hatch < 0 ? shut : shut.filter(function (x) { return x === holds[hatch]; });
  if (want.length === 0) { return no("open"); }
  if (hatch >= 0 && mode === "ordered" && want[0] !== shut[0]) { return no("order"); }
  const cost = KV_WRECK_PRICE * want.length;
  const spent = Number(v.spent[String(month)] || 0);
  if (spent + cost > KV_WRECK_LIMIT) { return no("limit"); }
  if (!kvChange(b, "wreck:" + ship + ":" + (hatch < 0 ? "all" : hatch + ":" + want[0]), 0, 0, -cost, order)) { return no("short"); }
  for (const x of want) { kvGive(b, x); }
  v.spent[String(month)] = spent + cost;
  for (const m of Object.keys(v.spent)) { if (Number(m) < month - 12) { delete v.spent[m]; } }
  return { ok: true, got: want };
}
