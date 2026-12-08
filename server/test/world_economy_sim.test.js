// SYS-W10 AC4: economy simulation, 1,000 simulated players × 30 real days, using the server's own caps and price
// table. The median money must stay inside the target band and the richest 10 % must not run away. Printed in CI.
// It's a model of behaviour, not a replay: it checks that the caps and sinks keep money meaningful (D-94, no idle income).
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const assert = require("assert");

const sb = {};
vm.createContext(sb);
vm.runInContext(fs.readFileSync(path.join(__dirname, "..", "build", "index.js"), "utf8"), sb);
const caps = JSON.parse(JSON.stringify(vm.runInContext("ECON_CAPS", sb)));
const prices = JSON.parse(JSON.stringify(sb.wldPriceTable())).items;
const BAND = { low: 3000, high: 40000 };        // a working player can afford gear in a few nights, never "infinite"
const PLAYERS = 1000;
const DAYS = 30;

let seed = 11;
const rnd = () => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648; };
const between = (a, b) => a + Math.floor(rnd() * (b - a + 1));
const phase = () => 0.75 + rnd() * 0.5;          // the night's price factor, clamped ±25 %

const players = Array.from({ length: PLAYERS }, (_, i) => ({
  money: 0, crew: rnd() < 0.6, activity: [0.2, 0.5, 0.8][i % 3],   // casual, regular, keen
  gearValue: 0,
}));
const table = [];
for (let day = 1; day <= DAYS; day++) {
  for (const p of players) {
    if (rnd() > p.activity) continue;            // didn't play today
    const earned = { match: 0, job: 0, turf_job: 0 };
    const add = (src, n) => { const got = Math.max(0, Math.min(n, caps[src] - earned[src])); earned[src] += got; p.money += got; };
    const matches = between(1, 6);
    for (let m = 0; m < matches; m++) {
      add("match", between(200, 900));
      p.money -= Math.min(p.money, Math.round((prices.ammo_box.price + prices.bandage.price) * phase()));   // per-match costs
      if (rnd() < 0.2) p.money -= Math.min(p.money, 300);                 // repairs
    }
    for (let j = between(0, 3); j > 0; j--) add("job", between(250, 600));
    if (p.crew) {
      for (let t = between(0, 2); t > 0; t--) add("turf_job", between(300, 700));
      p.money -= Math.min(p.money, 150);                                  // turf / HQ upkeep
    }
    if (rnd() < 0.05) p.money -= Math.min(p.money, 500);                  // a fine
    // Buying gear when there's money to spend (the main sink).
    const wish = ["pistol_kestrel", "vest_light", "smg_harrier", "engine_tune", "hq_lockers"][between(0, 4)];
    const cost = Math.round(prices[wish].price * phase());
    if (p.money > cost * 1.5 && rnd() < 0.35) { p.money -= cost; p.gearValue += cost; }
  }
  if ([1, 7, 14, 30].includes(day)) {
    const sorted = players.map((p) => p.money).sort((a, b) => a - b);
    const total = sorted.reduce((a, b) => a + b, 0);
    const top10 = sorted.slice(-PLAYERS / 10).reduce((a, b) => a + b, 0);
    table.push({ day, p10: sorted[PLAYERS * 0.1], median: sorted[PLAYERS / 2], p90: sorted[PLAYERS * 0.9], top10_share: total ? +(top10 / total).toFixed(2) : 0 });
  }
}
console.log("  day      p10   median      p90   top-10% share   (target median " + BAND.low + "–" + BAND.high + ")");
for (const r of table) console.log(`  ${String(r.day).padStart(3)} ${String(r.p10).padStart(8)} ${String(r.median).padStart(8)} ${String(r.p90).padStart(8)}   ${r.top10_share}`);
const last = table[table.length - 1];
assert.ok(last.median >= BAND.low && last.median <= BAND.high, "median money at day 30 inside the band: " + last.median);
assert.ok(last.top10_share < 0.5, "the richest 10 % hold less than half of all money: " + last.top10_share);
assert.ok(table[table.length - 1].median < table[1].median * 6, "no runaway between day 7 and day 30");
console.log("world economy sim: 1000 players x 30 days inside the band");
