// Rift difficulty scaling and stall reinforcements (DR-038, ₹0 code per D-203). Decision D-1007.
//
//   difficulty_world {world_id, avg_mmr, avg_gear}   SERVERS ONLY: the World's average skill and gear (daily)
//   rift_progress {world_id}          SERVERS ONLY: the Rift moved forward (a boss, a gate, a zone)
//   difficulty_get {world_id, players: [{mmr, gear}]}   SERVERS ONLY → squad parameters for this encounter (AC4):
//                                     bounded and deterministic for the same input; stalls add reinforcements (AC5)
// The numbers are data (DIFF_RULES; remote config `rift_difficulty` and `rift_stall` can override within the bounds).

const DIFF_RULES = { baseSquad: 4, minSquad: 2, maxSquad: 10, perPlayers: 2, mmrBase: 1500, mmrSpan: 1000,
  minSkill: 0.2, maxSkill: 0.9, gearWeight: 0.15, minReactionMs: 250, maxReactionMs: 900 };
const DIFF_STALL = { days: 3, squadScale: 0.8, skillScale: 0.85, supplyDrops: 2 };

function diffRules(nk: nkruntime.Nakama): { [key: string]: number } {
  const o = socTuning(nk).rift_difficulty || {};
  return { baseSquad: socTuneNum(o.baseSquad, DIFF_RULES.baseSquad, 1, 8), perPlayers: socTuneNum(o.perPlayers, DIFF_RULES.perPlayers, 1, 6),
    mmrSpan: socTuneNum(o.mmrSpan, DIFF_RULES.mmrSpan, 200, 3000) };
}

function diffStall(nk: nkruntime.Nakama): { [key: string]: number } {
  const o = socTuning(nk).rift_stall || {};
  return { days: socTuneNum(o.days, DIFF_STALL.days, 1, 14), supplyDrops: socTuneNum(o.supplyDrops, DIFF_STALL.supplyDrops, 0, 5),
    squadScale: DIFF_STALL.squadScale, skillScale: DIFF_STALL.skillScale };
}

function diffClamp(n: number, lo: number, hi: number): number {
  return Math.max(lo, Math.min(hi, n));
}

// AC4: pure, bounded, deterministic. Skill blends the encounter's players (70 %) with the World (30 %).
function difficultyFor(input: { worldMmr: number; worldGear: number; players: { mmr: number; gear: number }[]; stalled: boolean },
  rules: { [key: string]: number }, stall: { [key: string]: number }): { [key: string]: number } {
  const ps = input.players.slice(0, 40);
  const n = ps.length;
  const avg = function (f: (p: any) => number, def: number) { return n > 0 ? ps.reduce(function (s, p) { return s + f(p); }, 0) / n : def; };
  const mmr = diffClamp(0.7 * avg(function (p) { return diffClamp(Number(p.mmr) || 0, 0, 5000); }, input.worldMmr) + 0.3 * diffClamp(input.worldMmr || 0, 0, 5000), 0, 5000);
  const gear = diffClamp(0.7 * avg(function (p) { return diffClamp(Number(p.gear) || 0, 0, 100); }, input.worldGear) + 0.3 * diffClamp(input.worldGear || 0, 0, 100), 0, 100);
  let skill = 0.5 + (mmr - DIFF_RULES.mmrBase) / rules.mmrSpan * 0.5 + (gear / 100 - 0.5) * DIFF_RULES.gearWeight;
  let size = rules.baseSquad + Math.floor(n / rules.perPlayers);
  if (input.stalled) {                                  // AC5: weaker squads while the World is stuck
    skill *= stall.skillScale;
    size = Math.floor(size * stall.squadScale);
  }
  skill = Math.round(diffClamp(skill, DIFF_RULES.minSkill, DIFF_RULES.maxSkill) * 100) / 100;
  size = diffClamp(size, DIFF_RULES.minSquad, DIFF_RULES.maxSquad);
  return { squad_size: size, skill: skill, accuracy: Math.round((0.15 + skill * 0.5) * 100) / 100,
    reaction_ms: Math.round(DIFF_RULES.maxReactionMs - (DIFF_RULES.maxReactionMs - DIFF_RULES.minReactionMs) * skill),
    flankers: skill >= 0.6 ? 2 : skill >= 0.4 ? 1 : 0, supply_drops: input.stalled ? stall.supplyDrops : 0 };
}

function rpcDifficultyWorld(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_difficulty", edit: function (v) {
    v.mmr = diffClamp(Number(req.avg_mmr) || 0, 0, 5000); v.gear = diffClamp(Number(req.avg_gear) || 0, 0, 100); v.at = socNow();
    v.progress = v.progress || socNow();
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcRiftProgress(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_difficulty", edit: function (v) { v.progress = socNow(); } }]);
  return JSON.stringify({ ok: true });
}

function rpcDifficultyGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("Bad request.", 3);
  }
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_difficulty", userId: SYSTEM_USER }]);
  const d = got.length > 0 ? socPlain(got[0].value) : {};
  const stall = diffStall(nk);
  const now = socNow();
  const since = Number(d.progress || w.created || now);
  const stalled = now - since >= stall.days * SOC_DAY_MS;
  if (stalled) {                                      // a public "help is coming" event, once per stalled day
    wldAppend(nk, worldId, [{ type: "rift_reinforcement", at: now, by: "difficulty", visibility: "public", actors: [], data: { supply_drops: stall.supplyDrops } }],
      "rift_reinf_" + socDay(now));
  }
  const players = (socIsArray(req.players) ? req.players : []).map(function (p: any) { return { mmr: Number(p.mmr) || 0, gear: Number(p.gear) || 0 }; });
  return JSON.stringify(Object.assign({ stalled: stalled }, difficultyFor({ worldMmr: Number(d.mmr || DIFF_RULES.mmrBase), worldGear: Number(d.gear || 50),
    players: players, stalled: stalled }, diffRules(nk), stall)));
}
