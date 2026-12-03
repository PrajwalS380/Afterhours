// The World's tide schedule (DR-042 AC4; the base for the Lead's DR-043). Decision D-1009.
// Two high tides every night at seeded times: the first between 10 % and 30 % of the night, the second between 60 %
// and 80 %. Pure: the same World seed and night always give the same water.
//
//   tide_get {world_id}               → {level 0–100, night, next_high_at}

const TIDE_HALF_WIDTH = 0.1;          // a high tide covers ±10 % of the night around its peak

function tideHighs(seed: number, night: number): number[] {
  const rng = mysRng(mysHash(seed + "|tide|" + night));
  return [0.1 + rng() * 0.2, 0.6 + rng() * 0.2];
}

// Level 0–100 at a fraction (0–1) of a night.
function tideLevelAt(seed: number, night: number, frac: number): number {
  let level = 0;
  tideHighs(seed, night).forEach(function (h) {
    const x = Math.abs(frac - h);
    if (x < TIDE_HALF_WIDTH) {
      const c = Math.cos(Math.PI / 2 * x / TIDE_HALF_WIDTH);
      level = Math.max(level, 100 * c * c);
    }
  });
  return Math.round(level);
}

function wldTideLevel(w: { [key: string]: any }, ms: number): { level: number; night: number; nextHigh: number } {
  const n = nightAt(w, ms);
  const len = Math.max(1, n.end - n.start);
  const frac = Math.max(0, Math.min(1, (ms - n.start) / len));
  const highs = tideHighs(Number(w.seed || 0), n.night).map(function (h) { return n.start + Math.round(h * len); }).filter(function (t) { return t > ms; });
  return { level: tideLevelAt(Number(w.seed || 0), n.night, frac), night: n.night, nextHigh: highs.length > 0 ? highs[0] : 0 };
}

function rpcTideGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const w = wldRecord(nk, String(parseJson(payload).world_id || ""));
  if (!w) {
    throw socError("No such World.", 5);
  }
  const t = wldTideLevel(w, socNow());
  return JSON.stringify({ level: t.level, night: t.night, next_high_at: t.nextHigh });
}
