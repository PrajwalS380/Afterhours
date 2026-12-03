// The Great Mystery of a World (SYS-W13, ₹0 code per D-203). Decision D-180. Extends SYS-M1 (builder) and SYS-M2
// (checker) to a whole season; D-50, D-52, D-94.
//
// Pure part (no Nakama, no clock): mysBuildSeason(templateId, seed) → {ok, problem, tries, season}
//   season = {templateId, templateVersion, seed, subSeed, truth, vault, clues: [{clueId, tier, faction, kind,
//            spawnTag, herring, rules, text, unlock}]}
//   Tiers: street and district clues belong to the city; faction clues to one faction each; the 2 final clues are
//   time-locked (DR-023). Construction like SYS-M1: every wrong candidate is ruled out by exactly 2 clues, with three
//   forced patterns: one wrong candidate only by the two final clues (nobody can solve before they unlock) and, for
//   each faction, one wrong candidate only by OTHER factions' clues (decoding needs pieces from different factions).
// mysCheckSeason(template, season) adds two rules to R1–R4 (SYS-M2):
//   R5 multi-faction: the city's clues + any ONE faction's + the final clues never leave one answer.
//   R6 gated:         everything except the final clues never leaves one answer.
//
// Server part: mystery_seasons/<system>/<worldId> holds the season (truth and rules: never sent). Clues are World
// items: SYS-W1 "clue" events from match reports move them between crews (stealing in matches is allowed).
//   mystery_progress {world_id}       → {title, week, weeks, clues_total, clues_found, available, held: [{clue_id, tier,
//                                        crew}], state}   public; silhouettes only, no content (step 4)
//   mystery_season_board {world_id}   → {clues: [{clue_id, tier, kind, text}]}   the clues YOUR crew holds (SYS-M5 board)
//   mystery_season_spawns {world_id}  SERVERS ONLY → unlocked clues nobody holds, with spawn tags (SYS-M3)
//   mystery_season_release {world_id, source: heist | case_file, ref}  SERVERS ONLY → the next faction clue for it
// No clue can be bought or traded (D-94): no RPC does it. A crew that hasn't played for 7 days drops its clues back.

interface MysSeasonTemplate extends MysTemplate {
  weeks: number;                       // 6–10 (AC3)
  puzzles?: string[];                  // DR-042: clue types that lock real clues (art, music, genealogy, tide)
  hintsFromWeek: number;               // escalating hints may start from this week (DR-023)
  tiers: { street: number; district: number; perFaction: number; final: number };
  factions: { id: string; name: MysText }[];
  vaults: string[];                    // turf points where the final vault can be (SYS-W7 ids)
}

interface MysSeasonClue extends MysClue {
  tier: string;                        // street | district | faction | final
  faction: string;                     // "city" for street/district, a faction id, or "final"
  unlock: { day: number; source?: string; cityTime?: string };
}

interface MysSeason {
  templateId: string;
  templateVersion: number;
  seed: number;
  subSeed: number;
  truth: { [slot: string]: string };
  vault: string;
  clues: MysSeasonClue[];
}

function mysSeasonTemplates(): MysSeasonTemplate[] {
  return [mysSeasonTidewater()];
}

function mysSeasonTemplateById(id: string): MysSeasonTemplate | null {
  return mysSeasonTemplates().filter(function (t) { return t.id === id; })[0] || null;
}

function mysSeasonTemplateProblems(t: MysSeasonTemplate): string[] {
  const out: string[] = [];
  const real = t.tiers.street + t.tiers.district + t.tiers.perFaction * t.factions.length + t.tiers.final;
  if (!(t.weeks >= 6 && t.weeks <= 10)) { out.push("weeks must be 6-10"); }
  if ((t.puzzles || []).some(function (p) { return MYS_PUZZLE_TYPES.indexOf(p) < 0; }) || (t.puzzles || []).length > 6) { out.push("puzzles: up to 6 known types"); }
  if (real < 12 || real > 20 || real !== t.realClues) { out.push("12-20 real clues, equal to realClues"); }
  if (t.factions.length < 2 || t.tiers.perFaction < 1 || t.tiers.final < 2) { out.push("need 2+ factions with clues and 2+ final clues"); }
  if (mysSpaceSize(t.slots) > MYS_MAX_COMBOS) { out.push("too many answers"); }
  t.slots.forEach(function (s) { if (s.candidates.length < 3) { out.push(s.id + " needs 3+ candidates"); } });
  out.push.apply(out, mysTextProblems(t.title, "title", false).concat(mysTextProblems(t.story, "story", false)));
  return out;
}

// Season rules R1–R6 on a built season. Pure.
function mysCheckSeason(t: MysSeasonTemplate, s: MysSeason, stats?: boolean): MysCheck {
  const asCase: MysCase = { templateId: t.id, templateVersion: t.version, seed: s.seed, subSeed: s.subSeed, truth: s.truth, clues: s.clues };
  const base = mysCheckCase(t, asCase, { clueHunt: true, stats: stats === true });   // R1–R4
  if (!base.ok) {
    return base;
  }
  const combos = mysAllCombos(t.slots);
  const real = s.clues.filter(function (c) { return !c.herring; });
  const masks = real.map(function (c) { return mysMask(combos, c); });
  const idx = function (pred: (c: MysSeasonClue) => boolean) {
    return real.map(function (c, i) { return pred(c) ? i : -1; }).filter(function (i) { return i >= 0; });
  };
  for (let f = 0; f < t.factions.length; f++) {
    const fid = t.factions[f].id;
    if (mysSurvive(combos.length, masks, idx(function (c) { return c.faction === "city" || c.faction === fid || c.faction === "final"; })) <= 1) {
      return { ok: false, failedRule: "R5", difficulty: 0, leftBefore: 0, answers: 1 };
    }
  }
  if (mysSurvive(combos.length, masks, idx(function (c) { return c.tier !== "final"; })) <= 1) {
    return { ok: false, failedRule: "R6", difficulty: 0, leftBefore: 0, answers: 1 };
  }
  return base;
}

function mysBuildSeason(templateId: string, seed: number): { ok: boolean; problem: string; tries: number; season: MysSeason | null } {
  const t = mysSeasonTemplateById(templateId);
  if (!t) {
    return { ok: false, problem: "unknown season template", tries: 0, season: null };
  }
  const problems = mysSeasonTemplateProblems(t);
  if (problems.length > 0) {
    return { ok: false, problem: "template broken: " + problems.join("; "), tries: 0, season: null };
  }
  const s0 = seed >>> 0;
  const truthRng = mysRng(mysHash("season-truth|" + t.id + "|" + s0));
  const truth: { [slot: string]: string } = {};
  t.slots.forEach(function (s) { truth[s.id] = s.candidates[mysPick(truthRng, s.candidates.length)].id; });
  const vault = t.vaults[mysPick(truthRng, t.vaults.length)];
  // The clue layout: [street…, district…, faction 1…, faction 2…, …, final…]
  const layout: { tier: string; faction: string }[] = [];
  for (let i = 0; i < t.tiers.street; i++) { layout.push({ tier: "street", faction: "city" }); }
  for (let i = 0; i < t.tiers.district; i++) { layout.push({ tier: "district", faction: "city" }); }
  t.factions.forEach(function (f) { for (let i = 0; i < t.tiers.perFaction; i++) { layout.push({ tier: "faction", faction: f.id }); } });
  for (let i = 0; i < t.tiers.final; i++) { layout.push({ tier: "final", faction: "final" }); }
  const n = layout.length;
  const ofFaction = function (fid: string) { return layout.map(function (l, i) { return l.faction === fid ? i : -1; }).filter(function (i) { return i >= 0; }); };
  const finals = ofFaction("final");
  for (let sub = 0; sub < MYS_MAX_SUBSEEDS; sub++) {
    const rng = mysRng(mysHash("season-clues|" + t.id + "|" + s0 + "|" + sub));
    const wrong: { slot: string; id: string }[] = [];
    t.slots.forEach(function (s) { s.candidates.forEach(function (c) { if (c.id !== truth[s.id]) { wrong.push({ slot: s.id, id: c.id }); } }); });
    const order = mysShuffle(rng, wrong);
    const elim: { [slot: string]: string[] }[] = layout.map(function () { return {}; });
    const slotsOf = function (c: number) { return Object.keys(elim[c]); };
    const room = function (c: number, slot: string) { return elim[c][slot] !== undefined || slotsOf(c).length < 3; };
    const give = function (c: number, w: { slot: string; id: string }) { (elim[c][w.slot] = elim[c][w.slot] || []).push(w.id); };
    let fits = true;
    order.forEach(function (w, k) {
      if (!fits) { return; }
      let pair: number[] = [];
      if (k === 0) {
        pair = [finals[0], finals[1]];                                  // R6: only the final clues rule this out
      } else if (k <= t.factions.length) {
        const others = t.factions.filter(function (_f, i) { return i !== k - 1; }).map(function (f) { return f.id; });   // R5
        const a = ofFaction(others[0]);
        const b = ofFaction(others[1 % others.length]);
        pair = [a[mysPick(rng, a.length)], b[mysPick(rng, b.length)]];
      } else {
        // Prefer clues that have nothing yet, so every clue says something.
        const empty = mysShuffle(rng, layout.map(function (_l, i) { return i; }).filter(function (i) { return slotsOf(i).length === 0 && room(i, w.slot); }));
        const any = mysShuffle(rng, layout.map(function (_l, i) { return i; }).filter(function (i) { return room(i, w.slot) && layout[i].tier !== "final"; }));
        const first = empty.length > 0 ? empty[0] : any[0];
        const second = (empty.length > 1 ? empty.slice(1) : any).filter(function (i) { return i !== first; })[0];
        pair = [first, second];
      }
      if (pair[0] === undefined || pair[1] === undefined || pair[0] === pair[1] || !room(pair[0], w.slot) || !room(pair[1], w.slot)) {
        fits = false;
        return;
      }
      give(pair[0], w);
      give(pair[1], w);
    });
    if (!fits || layout.some(function (_l, i) { return slotsOf(i).length === 0; })) {
      continue;
    }
    const kinds = mysShuffle(rng, t.kinds);
    const weeks = t.weeks;
    const clues: MysSeasonClue[] = layout.map(function (l, i) {
      const rules: MysRule[] = t.slots.filter(function (s) { return elim[i][s.id] !== undefined; }).map(function (s) {
        const out = elim[i][s.id];
        const keep = s.candidates.map(function (c) { return c.id; }).filter(function (id) { return out.indexOf(id) < 0; });
        const pos = function (ids: string[]) {
          return s.candidates.map(function (c, j) { return ids.indexOf(c.id) >= 0 ? j : -1; }).filter(function (j) { return j >= 0; });
        };
        return keep.length >= 2 && keep.length < out.length ? { slot: s.id, op: "in", values: mysIdsAt(s, pos(keep)) }
          : { slot: s.id, op: "notin", values: mysIdsAt(s, pos(out)) };
      });
      const kind = kinds[i % kinds.length];
      const text: { [lang: string]: string } = {};
      MYS_LANGS.forEach(function (lang) { text[lang] = mysClueText(t, kind, rules, lang); });
      // Unlocks (real days after the season opens): street in week 1, district in weeks 2–3, faction clues from
      // heists / Case Files after week 2, final clues time-locked in the last weeks at 03:17 city time.
      const unlock = l.tier === "street" ? { day: mysPick(rng, 7) }
        : l.tier === "district" ? { day: 7 + mysPick(rng, 14) }
        : l.tier === "faction" ? { day: 14 + mysPick(rng, 21), source: rng() < 0.5 ? "heist" : "case_file" }
        : { day: (weeks - 2) * 7 + finals.indexOf(i) * 3, cityTime: "03:17" };
      return { clueId: "", kind: kind.id, spawnTag: kind.spawnTags[mysPick(rng, kind.spawnTags.length)], herring: false, rules: rules,
        text: text, tier: l.tier, faction: l.faction, unlock: unlock };
    });
    mysShuffle(rng, t.herrings).slice(0, mysPick(rng, t.maxHerrings + 1)).forEach(function (h) {
      const kind = t.kinds.filter(function (x) { return x.id === h.kind; })[0];
      const text: { [lang: string]: string } = {};
      MYS_LANGS.forEach(function (lang) { text[lang] = (kind.lead as any)[lang] + " " + (h.text as any)[lang]; });
      clues.push({ clueId: "", kind: kind.id, spawnTag: kind.spawnTags[0], herring: true, rules: [], text: text, tier: "street",
        faction: "city", unlock: { day: mysPick(rng, 7) } });
    });
    clues.forEach(function (c, i) { c.clueId = "gm" + (i + 1); });      // ids say nothing about tiers or truth
    const season: MysSeason = { templateId: t.id, templateVersion: t.version, seed: s0, subSeed: sub, truth: truth, vault: vault, clues: clues };
    if (mysCheckSeason(t, season).ok && mysAttachPuzzles(clues, t.puzzles || [], mysHash(s0 + "|" + sub), s0)) {
      return { ok: true, problem: "", tries: sub + 1, season: season };
    }
  }
  return { ok: false, problem: "no solvable season in " + MYS_MAX_SUBSEEDS + " sub-seeds", tries: MYS_MAX_SUBSEEDS, season: null };
}

// ------------------------------------------------------------------ server part

const MYS_SEASONS = "mystery_seasons";
const MYS_SEASON_INACTIVE_DAYS = 7;              // "7 inactive nights" read as 7 Prime Nights = 7 real days (D-201: 12 nights a day)

function mysSeasonLoad(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: MYS_SEASONS, key: worldId, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

// Builds and stores the season when a World opens (step 1). Logs and returns false if it can't.
function mysSeasonCreate(nk: nkruntime.Nakama, logger: nkruntime.Logger, worldId: string, seed: number, templateId: string, now: number): boolean {
  const r = mysBuildSeason(templateId, seed);
  if (!r.ok || !r.season) {
    logger.warn("season not built: " + r.problem);
    return false;
  }
  try {
    nk.storageWrite([{ collection: MYS_SEASONS, key: worldId, userId: SYSTEM_USER, version: "*", permissionRead: 0, permissionWrite: 0,
      value: { season: r.season, opened: now, state: "open", released: {}, refs: [], crewSeen: {} } }]);
  } catch (e) {
    return false;                                  // already has one
  }
  return true;
}

// When does a time-locked clue unlock? The first moment at or after `from` when the night clock shows `cityTime`.
function mysTimeLockAt(w: { [key: string]: any }, from: number, cityTime: string): number {
  const hm = cityTime.split(":");
  const into = ((Number(hm[0]) * 60 + Number(hm[1]) - 20 * 60) % 1440 + 1440) % 1440;   // minutes after 20:00
  if (into >= 480) {
    return from;                                    // not a night-time clock reading: only the day counts
  }
  let n = nightAt(w, from);
  for (let i = 0; i < 3; i++) {
    const at = n.start + Math.ceil(into / 480 * (n.end - n.start));
    if (at >= from) {
      return at;
    }
    n = nightAt(w, n.end);
  }
  return from;
}

// Is a season clue available (unlocked) at `at`? (AC4 of DR-023: time-locks use the night clock.)
function mysSeasonUnlocked(w: { [key: string]: any }, st: { [key: string]: any }, c: any, at: number): boolean {
  const dayAt = Number(st.opened) + Number(c.unlock.day) * SOC_DAY_MS;
  if (at < dayAt) {
    return false;
  }
  if (c.unlock.source) {
    return (st.released || {})[c.clueId] !== undefined && Number(st.released[c.clueId]) <= at;
  }
  if (c.unlock.cityTime) {
    return at >= mysTimeLockAt(w, dayAt, String(c.unlock.cityTime));
  }
  return true;
}

// For wldFromMatch: may this clue id move in a match at `at`? Non-season ids are not ours to judge.
function mysSeasonClueOk(nk: nkruntime.Nakama, worldId: string, clueId: string, at: number): boolean {
  if (!/^gm\d+$/.test(clueId)) {
    return true;
  }
  const st = mysSeasonLoad(nk, worldId);
  const w = wldRecord(nk, worldId);
  const c = st ? (st.season.clues || []).filter(function (x: any) { return x.clueId === clueId; })[0] : null;
  return !!(st && w && c && st.state === "open" && mysSeasonUnlocked(w, st, c, at));
}

// Crews seen in a match report (for the inactive-crew rule): when they last played.
function mysSeasonSeen(nk: nkruntime.Nakama, worldId: string, crews: string[], at: number): void {
  if (crews.length === 0 || !mysSeasonLoad(nk, worldId)) {
    return;
  }
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    v.crewSeen = v.crewSeen || {};
    crews.forEach(function (c) { v.crewSeen[c] = Math.max(Number(v.crewSeen[c] || 0), at); });
  } }]);
}

function mysSeasonWeek(st: { [key: string]: any }, now: number): number {
  return Math.floor((now - Number(st.opened)) / (7 * SOC_DAY_MS)) + 1;
}

function rpcMysteryProgress(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  const st = w ? mysSeasonLoad(nk, worldId) : null;
  if (!w || !st) {
    throw socError("No such World.", 5);
  }
  const t = mysSeasonTemplateById(st.season.templateId);
  const now = socNow();
  const held = wldPart(nk, worldId, "clues").clues || {};
  const names: { [id: string]: string } = {};
  const clues: any[] = st.season.clues || [];
  const found = clues.filter(function (c) { return held[c.clueId] !== undefined; });
  const out: { [key: string]: any } = {
    title: t ? (t.title as any)[mysLang(socLang())] : "", week: mysSeasonWeek(st, now), weeks: t ? t.weeks : 8, state: st.state,
    clues_total: clues.length, clues_found: found.length,
    available: clues.filter(function (c) { return held[c.clueId] === undefined && mysSeasonUnlocked(w, st, c, now); }).length,
    held: found.map(function (c) {
      const crew = String(held[c.clueId].holder || "");
      return { clue_id: c.clueId, tier: c.tier, crew: crew ? wldCrewName(nk, crew, names) : "" };   // silhouettes only
    }),
  };
  mysFinalProgress(nk, me, worldId, st, out, now);   // DR-023: the vault, hints, the Drift
  return JSON.stringify(out);
}

function rpcMysterySeasonBoard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const st = mysSeasonLoad(nk, worldId);
  const crew = socMyCrew(nk, me);
  if (!st || !crew) {
    return JSON.stringify({ clues: [] });
  }
  const held = wldPart(nk, worldId, "clues").clues || {};
  const lang = socLang();
  return JSON.stringify({ clues: (st.season.clues || []).filter(function (c: any) { return held[c.clueId] && held[c.clueId].holder === crew.id; })
    .map(function (c: any) {
      const p = mysPublicClue(c, lang);
      // DR-042: a puzzle clue shows its puzzle, and its text only once this crew has solved it.
      const locked = !!c.puzzle && !mysPuzzleSolved(nk, worldId, c.clueId, crew.id);
      return { clue_id: p.clueId, tier: c.tier, kind: p.kind, text: locked ? "" : p.text, puzzle: c.puzzle ? (c.puzzle.type as string) : "", locked: locked };
    }) });
}

function rpcMysterySeasonSpawns(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  const st = w ? mysSeasonLoad(nk, worldId) : null;
  if (!w || !st || st.state !== "open") {
    return JSON.stringify({ clues: [] });
  }
  const now = socNow();
  const held = wldPart(nk, worldId, "clues").clues || {};
  return JSON.stringify({ clues: (st.season.clues || []).filter(function (c: any) {
    return !(held[c.clueId] && held[c.clueId].holder) && mysSeasonUnlocked(w, st, c, now);
  }).map(function (c: any) { return { clue_id: c.clueId, kind: c.kind, spawn_tag: c.spawnTag, tier: c.tier }; }) });
}

function rpcMysterySeasonRelease(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw socError("Servers only.", 7);
  }
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const source = String(req.source || "");
  const ref = String(req.ref || "");
  if (["heist", "case_file"].indexOf(source) < 0 || !/^[A-Za-z0-9:_-]{1,80}$/.test(ref) || !mysSeasonLoad(nk, worldId)) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  let released = "";
  socUpdate(nk, [{ collection: MYS_SEASONS, userId: SYSTEM_USER, key: worldId, edit: function (v) {
    released = "";
    v.refs = socIsArray(v.refs) ? v.refs : [];
    if (v.refs.indexOf(ref) >= 0 || v.state !== "open") { return; }
    v.refs = v.refs.concat([ref]).slice(-500);
    v.released = v.released || {};
    const next = (v.season.clues || []).filter(function (c: any) {
      return c.unlock.source === source && v.released[c.clueId] === undefined && now >= Number(v.opened) + Number(c.unlock.day) * SOC_DAY_MS;
    }).sort(function (a: any, b: any) { return Number(a.unlock.day) - Number(b.unlock.day); })[0];
    if (next) { v.released[next.clueId] = now; released = next.clueId; }
  } }]);
  return JSON.stringify({ ok: true, released: released !== "" });
}

// Hourly tick (called by world_tick): clues held by a crew that hasn't played for 7 days, or that disbanded,
// drop back into the city (edge case).
function mysSeasonTick(nk: nkruntime.Nakama, logger: nkruntime.Logger, worldId: string, now: number): void {
  const st = mysSeasonLoad(nk, worldId);
  const w = wldRecord(nk, worldId);
  if (!st || !w || st.state !== "open") {
    return;
  }
  const held = wldPart(nk, worldId, "clues").clues || {};
  const events: any[] = [];
  (st.season.clues || []).forEach(function (c: any) {
    const crew = held[c.clueId] ? String(held[c.clueId].holder || "") : "";
    if (crew === "") { return; }
    const seen = (st.crewSeen || {})[crew];
    if (!socCrew(nk, crew) || seen === undefined || now - Number(seen) > MYS_SEASON_INACTIVE_DAYS * SOC_DAY_MS) {
      events.push({ type: "clue", at: now, by: "season", visibility: "public", actors: [crew], data: { clue_id: c.clueId, crew: "", dropped: true } });
    }
  });
  if (events.length > 0) {
    wldAppend(nk, worldId, events);
  }
  mysFinalHintTick(nk, worldId, now);               // DR-023: stuck detection and escalating hints
}
