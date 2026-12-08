// The World manager: health, opening, merging and archiving Worlds (SYS-D1, ₹0 code per D-203). Decisions D-1016, D-1017.
//
//   wm_health {world_id?}        (admins) → {worlds: [{world_id, score, parts: {active, crews, mystery, economy}}]}
//                                 a 0–100 score from players active today, crews, mystery progress against the season
//                                 clock and economy alerts (weights and targets: config `wm_health`)
//   wm_open_plan {world_id, name}  (admins) → {cost: {monthly_inr, known, basis}}   the cost shown before opening (AC3)
//   wm_open {world_id, name, cost_seen}  (admins) → {ok}   `cost_seen` must repeat the plan's figure ("unknown" when the
//                                 cost isn't configured); then world_create runs and the World appears as a "new" card
//   wm_merge_plan {a, b}         (admins) → dry-run report (AC1): the healthier World is the target and keeps its turf
//                                 and mystery; characters moving; accounts with characters in both; crews in both;
//                                 crew-name clashes; whether both are at the same Chain point; low health. Saving the
//                                 plan gives players 7 days' notice (AC4)
//   wm_merge_choose {source, keep: source | target}  → {ok}   a player with characters in both picks which stays
//                                 active (default: the target's); the other is kept read-only
//   wm_merge_apply {source}      (admins) after the notice, with both Worlds frozen (the maintenance window): runs the
//                                 dry run again and applies it. Characters move unchanged (looks, lives, money: nothing
//                                 owned is lost, AC2); bans and blocks are account-level, so they carry over
//   wm_archive_notice {world_id} (admins) → {effective_at}   7 days' notice; legend_archive (DR-048) waits for it
//   wm_notices {}                → {notices: [{kind, world_id, into?, effective_at, choose?}]}   for the player's Worlds
// Reports hold counts, World ids and crew names only: no player data (merge never exposes private data).
// Storage: world_state/wm_notices {items}, world_state/wm_merge_<source> {plan}, merged/<user>/<world> (read-only copy).

const WM_NOTICE_MS = 7 * SOC_DAY_MS;
const WM_MERGED = "merged";
const WM_HEALTH_DEFAULT = { active_target: 100, crews_target: 10, merge_below: 40, w_active: 40, w_crews: 20, w_mystery: 20, w_economy: 20 };

function wmTune(nk: nkruntime.Nakama): { [k: string]: number } {
  const o = socTuneObj(socTuning(nk).wm_health);
  const out: { [k: string]: number } = {};
  for (const k in WM_HEALTH_DEFAULT) { out[k] = socTuneNum(o[k], (WM_HEALTH_DEFAULT as any)[k], 0, 100000); }
  return out;
}

function wmChars(nk: nkruntime.Nakama, worldId: string): { [user: string]: { [key: string]: any } } {
  const out: { [user: string]: { [key: string]: any } } = {};
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 200; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(undefined as any, WORLD_CHARS, 100, cursor);
    (listed.objects || []).forEach(function (o) { if (o.key === worldId) { out[o.userId] = socPlain(o.value); } });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  return out;
}

function wmHealth(nk: nkruntime.Nakama, worldId: string, now: number): { score: number; parts: { [k: string]: number } } {
  const t = wmTune(nk);
  const chars = wmChars(nk, worldId);
  const active = Object.keys(chars).filter(function (u) { return now - Number(chars[u].lastSeen || 0) < SOC_DAY_MS; }).length;
  const crews = Object.keys(wldPart(nk, worldId, "crews").crews || {}).length;
  const st = mysSeasonLoad(nk, worldId);
  let mystery = 1;
  if (st && st.state === "open" && st.season) {
    const tpl = mysSeasonTemplateById(String(st.season.templateId));
    const expected = Math.min(1, mysSeasonWeek(st, now) / (tpl ? tpl.weeks : 8));
    const total = (st.season.clues || []).length || 1;
    const found = Object.keys(st.released || {}).length;
    mystery = Math.min(1, (found / total) / Math.max(0.05, expected));
  }
  const e = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_ticks", userId: SYSTEM_USER }]);
  const alerts: any[] = e.length > 0 ? socPlain(e[0].value).alerts || [] : [];
  const economy = alerts.some(function (a: any) { return Number(a.hour) * 3600000 >= now - SOC_DAY_MS; }) ? 0 : 1;
  const parts = { active: Math.min(1, active / Math.max(1, t.active_target)), crews: Math.min(1, crews / Math.max(1, t.crews_target)),
    mystery: mystery, economy: economy };
  const wsum = t.w_active + t.w_crews + t.w_mystery + t.w_economy || 1;
  const score = Math.round((parts.active * t.w_active + parts.crews * t.w_crews + parts.mystery * t.w_mystery + parts.economy * t.w_economy) * 100 / wsum);
  return { score: score, parts: { active: active, crews: crews, mystery: Math.round(mystery * 100), economy: economy * 100 } };
}

function rpcWmHealth(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const one = String(parseJson(payload).world_id || "");
  const now = socNow();
  const ids: string[] = [];
  if (one) {
    if (!wldRecord(nk, one)) { throw socError("No such World.", 5); }
    ids.push(one);
  } else {
    const listed = nk.storageList(SYSTEM_USER, WORLDS, 100, undefined as any);
    ((listed && listed.objects) || []).forEach(function (o) {
      const w = socPlain(o.value);
      if (!w.legend && w.closed !== true) { ids.push(o.key); }
    });
  }
  const worlds = ids.map(function (id) { const h = wmHealth(nk, id, now); return { world_id: id, score: h.score, parts: h.parts }; });
  logger.info("world health worlds=" + worlds.length);   // telemetry: health per World (no ids in logs)
  return JSON.stringify({ worlds: worlds });
}

function wmCost(nk: nkruntime.Nakama): { monthly_inr: number | null; known: boolean; basis: string } {
  const c = socTuneObj(socTuning(nk).world_costs);
  if (c.per_world_monthly_inr === undefined) {
    return { monthly_inr: null, known: false, basis: "not configured: ask the owner before opening (D-02)" };
  }
  return { monthly_inr: socTuneNum(c.per_world_monthly_inr, 0, 0, 1000000), known: true, basis: String(c.basis || "config world_costs").substring(0, 120) };
}

function rpcWmOpenPlan(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  if (!wldIdOk(String(req.world_id || "")) || String(req.name || "").trim() === "") {
    throw socError("Bad request.", 3);
  }
  if (wldRecord(nk, String(req.world_id))) {
    throw socError("That World already exists.", 6);
  }
  return JSON.stringify({ world_id: req.world_id, cost: wmCost(nk) });
}

function rpcWmOpen(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const cost = wmCost(nk);
  const seen = cost.known ? Number(req.cost_seen) : String(req.cost_seen);
  if (req.cost_seen === undefined || seen !== (cost.known ? cost.monthly_inr : "unknown")) {
    throw socError("Check the World's cost first.", 9);   // AC3
  }
  rpcWorldCreate(ctx, logger, nk, JSON.stringify({ world_id: req.world_id, name: req.name, settings: req.settings || {} }));
  return JSON.stringify({ ok: true, cost: cost });
}

function wmNotices(nk: nkruntime.Nakama): any[] {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: "wm_notices", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value).items || [] : [];
}

function wmNotify(nk: nkruntime.Nakama, item: { [key: string]: any }): void {
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "wm_notices", edit: function (v) {
    v.items = (socIsArray(v.items) ? v.items : []).filter(function (x: any) {
      return !(x.kind === item.kind && x.world_id === item.world_id) && Number(x.effective_at) > socNow() - 30 * SOC_DAY_MS;
    }).concat([item]).slice(-200);
  } }]);
}

// AC4: an archive or merge may affect a World only 7 days after its notice.
function wmNoticeDue(nk: nkruntime.Nakama, kind: string, worldId: string, now: number): boolean {
  return wmNotices(nk).some(function (x: any) { return x.kind === kind && x.world_id === worldId && Number(x.effective_at) <= now; });
}

function wmChainPoint(nk: nkruntime.Nakama, worldId: string): string {
  const st = mysSeasonLoad(nk, worldId);
  const ch = chainState(nk, worldId);
  return [ch ? ch.type : "first", st && st.season ? st.season.templateId : "none", st ? st.state : "none"].join("|");
}

// AC1: the dry run. Pure reads; nothing changes.
function wmMergeReport(nk: nkruntime.Nakama, a: string, b: string, now: number): { [key: string]: any } {
  const ha = wmHealth(nk, a, now);
  const hb = wmHealth(nk, b, now);
  const target = ha.score >= hb.score ? a : b;      // the healthier World keeps its turf and mystery
  const source = target === a ? b : a;
  const cs = wmChars(nk, source);
  const ct = wmChars(nk, target);
  const both = Object.keys(cs).filter(function (u) { return !!ct[u]; });
  const crewsS = wldPart(nk, source, "crews").crews || {};
  const crewsT = wldPart(nk, target, "crews").crews || {};
  const name = function (id: string) { const c = socCrew(nk, id); return c ? String(c.name) : ""; };
  const namesT: { [n: string]: boolean } = {};
  Object.keys(crewsT).forEach(function (id) { namesT[name(id).toLowerCase()] = true; });
  const clashes = Object.keys(crewsS).filter(function (id) { return !crewsT[id] && name(id) !== "" && namesT[name(id).toLowerCase()]; }).map(name);
  const below = wmTune(nk).merge_below;
  return {
    source: source, target: target, scores: { [source]: target === a ? hb.score : ha.score, [target]: target === a ? ha.score : hb.score },
    low_health: ha.score < below && hb.score < below,
    chain_point_ok: wmChainPoint(nk, a) === wmChainPoint(nk, b),
    characters_moving: Object.keys(cs).length - both.length,
    accounts_in_both: both.length,
    crews_in_both: Object.keys(crewsS).filter(function (id) { return !!crewsT[id]; }).length,
    crew_name_clashes: clashes,                     // crew names are unique across Worlds, so this is normally empty
    resets: { turf: "target", mystery: "target" },
  };
}

function rpcWmMergePlan(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const a = String(req.a || "");
  const b = String(req.b || "");
  const wa = wldRecord(nk, a);
  const wb = wldRecord(nk, b);
  if (!wa || !wb || a === b || wa.legend || wb.legend || wa.closed || wb.closed) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  const report = wmMergeReport(nk, a, b, now);
  const problems: string[] = [];
  if (!report.low_health) { problems.push("not_low_health"); }
  if (!report.chain_point_ok) { problems.push("different_chain_point"); }
  if (problems.length > 0 || req.save !== true) {
    return JSON.stringify({ dry_run: true, report: report, problems: problems });
  }
  const effective = now + WM_NOTICE_MS;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "wm_merge_" + report.source, edit: function (v) {
    if (v.state === "planned") { throw socError("A merge is already planned for this World.", 6); }
    v.source = report.source; v.target = report.target; v.created = now; v.effective_at = effective; v.state = "planned";
    v.choices = {}; v.report = report;
  } }]);
  wmNotify(nk, { kind: "merge", world_id: report.source, into: report.target, effective_at: effective });
  wmNotify(nk, { kind: "merge_in", world_id: report.target, from: report.source, effective_at: effective });
  socAudit(nk, admin, "wm_merge_plan", { source: report.source, target: report.target });
  return JSON.stringify({ dry_run: false, report: report, effective_at: effective });
}

function wmPlan(nk: nkruntime.Nakama, source: string): { [key: string]: any } | null {
  if (!wldIdOk(source)) { return null; }
  const got = nk.storageRead([{ collection: WORLD_STATE, key: "wm_merge_" + source, userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function rpcWmMergeChoose(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const p = wmPlan(nk, String(req.source || ""));
  const keep = String(req.keep || "");
  if (!p || p.state !== "planned" || ["source", "target"].indexOf(keep) < 0 || !wldChar(nk, me, p.source) || !wldChar(nk, me, p.target)) {
    throw socError("Bad request.", 3);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "wm_merge_" + p.source, edit: function (v) {
    v.choices = v.choices || {}; v.choices[me] = keep;
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcWmMergeApply(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const source = String(parseJson(payload).source || "");
  const p = wmPlan(nk, source);
  if (!p || (p.state !== "planned" && p.state !== "applying")) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  if (now < Number(p.effective_at)) {
    throw socError("Players need 7 days' notice first.", 9);
  }
  const ws = wldRecord(nk, p.source);
  const wt = wldRecord(nk, p.target);
  if (!ws || !wt || ws.frozen !== true || wt.frozen !== true) {
    throw socError("Freeze both Worlds for the maintenance window first.", 9);
  }
  // The dry run again, just before applying. The planned target stays the target (health moves day to day); a
  // different Chain point stops the merge.
  const report = wmMergeReport(nk, p.target, p.source, now);
  if (p.state === "planned" && !report.chain_point_ok) {
    return JSON.stringify({ ok: false, report: report, problems: ["plan_changed"] });
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: "wm_merge_" + source, edit: function (v) { v.state = "applying"; } }]);
  const cs = wmChars(nk, p.source);
  let moved = 0;
  let kept = 0;
  Object.keys(cs).forEach(function (u) {
    const ch = cs[u];
    const there = wldChar(nk, u, p.target);
    const led = nk.storageRead([{ collection: WORLD_LEDGER, key: p.source, userId: u }]);
    const writes: nkruntime.StorageWriteRequest[] = [];
    if (!there) {
      writes.push({ collection: WORLD_CHARS, key: p.target, userId: u, value: ch, version: "*", permissionRead: 0, permissionWrite: 0 });
      if (led.length > 0) { writes.push({ collection: WORLD_LEDGER, key: p.target, userId: u, value: led[0].value, permissionRead: 0, permissionWrite: 0 }); }
      moved++;
    } else {
      const keepSource = (p.choices || {})[u] === "source";
      const shelved = keepSource ? there : ch;      // edge case: the other character is kept read-only
      writes.push({ collection: WM_MERGED, key: keepSource ? p.target : p.source, userId: u, value: { char: shelved, at: now, merge: p.source },
        permissionRead: 0, permissionWrite: 0 });
      if (keepSource) {
        const cur = nk.storageRead([{ collection: WORLD_CHARS, key: p.target, userId: u }])[0];
        writes.push({ collection: WORLD_CHARS, key: p.target, userId: u, value: ch, version: cur.version, permissionRead: 0, permissionWrite: 0 });
        if (led.length > 0) { writes.push({ collection: WORLD_LEDGER, key: p.target, userId: u, value: led[0].value, permissionRead: 0, permissionWrite: 0 }); }
      }
      kept++;
    }
    try {
      nk.storageWrite(writes);
    } catch (e) {
      return;                                       // already moved by an earlier, interrupted apply: skip
    }
    nk.storageDelete([{ collection: WORLD_CHARS, key: p.source, userId: u }, { collection: WORLD_LEDGER, key: p.source, userId: u }]);
    if (socRead(nk, u, WORLD_HOME).world === p.source) {
      socUpdate(nk, [{ userId: u, key: WORLD_HOME, edit: function (v) { v.world = p.target; } }]);
    }
  });
  socUpdate(nk, [
    { collection: WORLD_STATE, userId: SYSTEM_USER, key: p.target + "_pop", edit: function (v) { v.count = Number(v.count || 0) + moved; } },
    { collection: WORLD_STATE, userId: SYSTEM_USER, key: p.source + "_pop", edit: function (v) { v.count = 0; } },
    { collection: WORLDS, userId: SYSTEM_USER, key: p.source, edit: function (v) { v.closed = true; v.merged_into = p.target; } },
    { collection: WORLD_STATE, userId: SYSTEM_USER, key: "wm_merge_" + source, edit: function (v) { v.state = "done"; v.done = now; v.moved = moved; v.kept = kept; } },
  ]);
  socAudit(nk, admin, "wm_merge_apply", { source: p.source, target: p.target, moved: moved, both: kept });
  logger.info("world merge moved=" + moved);       // telemetry: merges
  return JSON.stringify({ ok: true, moved: moved, accounts_in_both: kept });
}

function rpcWmArchiveNotice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  if (!wldRecord(nk, worldId)) {
    throw socError("No such World.", 5);
  }
  const effective = socNow() + WM_NOTICE_MS;
  wmNotify(nk, { kind: "archive", world_id: worldId, effective_at: effective });
  socAudit(nk, admin, "wm_archive_notice", { world: worldId });
  return JSON.stringify({ ok: true, effective_at: effective });
}

function rpcWmNotices(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const now = socNow();
  const out = wmNotices(nk).filter(function (x: any) {
    return Number(x.effective_at) > now - SOC_DAY_MS && !!wldChar(nk, me, String(x.world_id));
  }).map(function (x: any) {
    const row: { [key: string]: any } = { kind: x.kind, world_id: x.world_id, effective_at: x.effective_at };
    if (x.into) { row.into = x.into; row.choose = !!wldChar(nk, me, String(x.into)); }
    if (x.from) { row.from = x.from; }
    return row;
  });
  return JSON.stringify({ notices: out });
}
