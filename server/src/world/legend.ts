// Legend Worlds and the new Chain carry-over (DR-048, with the DR-084 money cap; ₹0 code per D-203). Decision D-1012.
//
//   legend_archive {world_id}           (admins, audited) → {ok, bytes}   after the ending is decided (DR-047) and 7 days
//                                        after `wm_archive_notice` (SYS-D1): stores
//                                        one compact snapshot and makes the World read-only (AC1, AC2)
//   legend_get {world_id}               → {world, archived_at, ending, chapters, map, anniversaries, my_carry}
//                                        everyone; names, statues and couples are filled in when read (AC4)
//   chain_carry {from_world, to_world}  → {ok, carried: {money, titles, tier, look}, already?}   once per character
//                                        (AC3): your look, life titles and reputation tier; World money capped at 10 %
//                                        of the old World's average (DR-084 AC4); never gear, unlocks or XP
// Read-only (AC2): a Legend World takes no World events, match reports, ticks, new characters or character edits
// (guards in world.ts and character.ts). Name, skill rating and the Memory Book live on the account, so they carry
// over by themselves.
// The snapshot holds display data only (edge case: storage growth): history chapters as compiled (ids, counts and
// names at the time), the ending's public result, the final map (district owners and control, point owners) and the
// money average. No events, ledgers, per-tick data or private data. Size estimate: about 2–6 KB per World.
// Anniversaries (AC5) come from data: remote config `legend_anniversaries` [{kind: archive | ending | chapter,
// every_days, length_hours}]; default: the ending and each chapter every 365 days, open for 24 hours.
// Storage: world_state/<world>_legend (system, create-only); legend/<user>/<world>_carry (the player's own record of
// the carry-over: auditable, removed with the account).

const LEGEND = "legend";
const LEGEND_READ_ONLY = "This is a Legend World now. It can be visited, not changed.";
const LEGEND_MONEY_SHARE = 0.1;                    // DR-084 AC4
const LEGEND_TITLE_MIN_RANK = 2;                   // "Rookie" isn't a title worth carrying
const LEGEND_REP_TIERS = [                         // the reputation tier carried over (highest match first)
  { min: 600, tier: "legend" }, { min: 300, tier: "respected" }, { min: 100, tier: "known" },
  { min: -100, tier: "newcomer" }, { min: -100000, tier: "notorious" },
];
const LEGEND_ANNIV_DEFAULT = [
  { kind: "ending", every_days: 365, length_hours: 24 },
  { kind: "chapter", every_days: 365, length_hours: 24 },
];

function legendRead(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } | null {
  if (!wldIdOk(worldId)) {
    return null;
  }
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_legend", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function legendTier(rep: number): string {
  for (let i = 0; i < LEGEND_REP_TIERS.length; i++) {
    if (rep >= LEGEND_REP_TIERS[i].min) { return LEGEND_REP_TIERS[i].tier; }
  }
  return "notorious";
}

function legendAnnivRules(nk: nkruntime.Nakama): { kind: string; every_days: number; length_hours: number }[] {
  const raw = socTuning(nk).legend_anniversaries;
  const list = socIsArray(raw) ? raw : LEGEND_ANNIV_DEFAULT;
  return list.filter(function (r: any) {
    return r && ["archive", "ending", "chapter"].indexOf(String(r.kind)) >= 0;
  }).slice(0, 10).map(function (r: any) {
    return { kind: String(r.kind), every_days: socTuneNum(r.every_days, 365, 1, 3650), length_hours: socTuneNum(r.length_hours, 24, 1, 168) };
  });
}

// AC5: the next (or current) occurrence of each anniversary, from the snapshot's dates and the data above.
function legendAnniversaries(nk: nkruntime.Nakama, snap: { [key: string]: any }, now: number): any[] {
  const out: any[] = [];
  legendAnnivRules(nk).forEach(function (r) {
    const every = r.every_days * SOC_DAY_MS;
    const len = r.length_hours * 3600000;
    const bases: { chapter?: number; at: number }[] = [];
    if (r.kind === "archive") { bases.push({ at: Number(snap.archived_at) }); }
    if (r.kind === "ending" && snap.ending) { bases.push({ at: Number(snap.ending.at) }); }
    if (r.kind === "chapter") {
      (snap.chapters || []).forEach(function (c: any) { bases.push({ chapter: Number(c.chapter), at: Number(c.to) }); });
    }
    bases.forEach(function (b) {
      if (!(b.at > 0)) { return; }
      let n = Math.max(1, Math.ceil((now - len - b.at) / every));   // the first one that hasn't finished yet
      let start = b.at + n * every;
      if (start + len <= now) { n++; start += every; }
      const row: { [key: string]: any } = { kind: r.kind, years: n, starts: start, ends: start + len, active: now >= start && now < start + len };
      if (b.chapter !== undefined) { row.chapter = b.chapter; }
      out.push(row);
    });
  });
  return out.sort(function (a, b) { return a.starts - b.starts; });
}

function rpcLegendArchive(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const w = wldRecord(nk, worldId);
  if (!w) {
    throw socError("No such World.", 5);
  }
  if (legendRead(nk, worldId)) {
    return JSON.stringify({ ok: true, already: true });
  }
  const res = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_ending_result", userId: SYSTEM_USER }]);
  if (res.length === 0) {
    throw socError("The World's ending isn't decided yet.", 9);
  }
  if (!wmNoticeDue(nk, "archive", worldId, socNow())) {
    throw socError("Players need 7 days' notice first.", 9);   // SYS-D1 AC4 (wm_archive_notice)
  }
  const ending = socPlain(res[0].value);
  wldApplyPending(nk, worldId);                    // the final state includes anything still pending
  const now = socNow();
  const districts = wldPart(nk, worldId, "districts").districts || {};
  const points = wldPart(nk, worldId, "points").points || {};
  const crewName = function (id: string): string {
    const c = id ? socCrew(nk, id) : null;
    return c ? String(c.name) : "";
  };
  const money = econAllChars(nk, worldId);
  const users = Object.keys(money);
  const total = users.reduce(function (s, u) { return s + Math.max(0, Number(money[u][0] || 0)); }, 0);
  const snap = {
    world_id: worldId, name: String(w.name || worldId), archived_at: now,
    chapters: historyRead(nk, worldId).chapters || [],
    ending: { at: Number(ending.at || now), winner: ending.winner, shares: ending.shares || [], scores: ending.scores || {},
      top: socIsArray(ending.top) ? ending.top.slice(0, 20) : [] },
    map: {
      districts: Object.keys(districts).sort().map(function (id) {
        return { district: id, owner: crewName(String(districts[id].owner || "")), control: Number(districts[id].control || 0) };
      }),
      points: Object.keys(points).sort().map(function (id) {
        const p = points[id];
        return { point: id, district: String(p.district || ""), name: String(p.name || id), owner: crewName(String(p.owner || "")) };
      }),
    },
    characters: users.length,
    money_avg: users.length > 0 ? Math.floor(total / users.length) : 0,
  };
  try {
    // Create-only: the snapshot is written once and never replaced.
    nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_legend", userId: SYSTEM_USER, value: snap, version: "*",
      permissionRead: 0, permissionWrite: 0 }]);
  } catch (e) {
    return JSON.stringify({ ok: true, already: true });
  }
  socUpdate(nk, [{ collection: WORLDS, userId: SYSTEM_USER, key: worldId, edit: function (v) { v.legend = { at: now }; } }]);
  socAudit(nk, admin, "legend_archive", { world: worldId });
  const bytes = JSON.stringify(snap).length;
  logger.info("legend archived bytes=" + bytes);   // telemetry: archive size, no ids
  return JSON.stringify({ ok: true, bytes: bytes });
}

function rpcLegendGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const snap = legendRead(nk, worldId);
  if (!snap) {
    throw socError("This World isn't a Legend World.", 5);
  }
  const now = socNow();
  // AC4: only players who opted in (DR-024 statues) and still have an account appear by name.
  const top = (snap.ending.top || []).filter(function (u: string) {
    return socRead(nk, u, "history").statue === true && !historyHidden(nk, u) && !isBlocked(nk, me, u);
  }).map(function (u: string) { return String(socRead(nk, u, "profile").username); });
  const carry = nk.storageRead([{ collection: LEGEND, key: worldId + "_carry", userId: me }]);
  logger.info("legend visit");                      // telemetry: visits, no ids
  return JSON.stringify({
    world: { world_id: snap.world_id, name: snap.name }, archived_at: snap.archived_at,
    ending: { winner: snap.ending.winner, shares: snap.ending.shares, scores: snap.ending.scores, top: top },
    chapters: historyRender(nk, me, worldId, snap.chapters || []),
    map: snap.map, characters: snap.characters,
    anniversaries: legendAnniversaries(nk, snap, now),
    my_carry: carry.length > 0 ? socPlain(carry[0].value) : null,
  });
}

function rpcChainCarry(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const from = String(req.from_world || "");
  const to = String(req.to_world || "");
  const snap = legendRead(nk, from);
  if (!snap) {
    throw socError("This World isn't a Legend World.", 5);
  }
  const dest = wldRecord(nk, to);
  if (!dest || from === to) {
    throw socError("No such World.", 5);
  }
  if (dest.legend) {
    throw socError(LEGEND_READ_ONLY, 9);
  }
  const old = wldChar(nk, me, from);
  if (!old) {
    throw socError("You don't have a character in this World.", 5);
  }
  if (!wldChar(nk, me, to)) {
    throw socError("You don't have a character in this World.", 5);
  }
  const cap = Math.floor(Number(snap.money_avg || 0) * LEGEND_MONEY_SHARE);
  const titles: string[] = [];
  lifeView(nk, dest, old).lives.forEach(function (l: any) {
    if (Number(l.rank || 0) >= LEGEND_TITLE_MIN_RANK && l.title) { titles.push(String(l.id) + ":" + String(l.title)); }
  });
  const carried = { from: from, money: Math.max(0, Math.min(cap, Math.floor(Number(old.money || 0)))), cap: cap,
    titles: titles.slice(0, 20), tier: legendTier(Number(old.reputation || 0)), look: old.look || null };
  const now = socNow();
  let already = false;
  let prior: any = null;
  let balance = 0;
  // AC3: one atomic write for the marker, the new character and its ledger row: applied once, even on a retry.
  socUpdate(nk, [
    { collection: LEGEND, userId: me, key: from + "_carry", edit: function (v) {
      already = Number(v.at || 0) > 0;
      if (already) { prior = socPlain(v); return; }
      v.at = now; v.to = to; v.money = carried.money; v.cap = cap; v.titles = carried.titles; v.tier = carried.tier;
    } },
    { collection: WORLD_CHARS, userId: me, key: to, edit: function (v) {
      if (already) { return; }
      v.money = Number(v.money || 0) + carried.money;
      balance = v.money;
      v.legacy = { from: from, titles: carried.titles, tier: carried.tier, at: now };
      if (carried.look && !v.look) { v.look = carried.look; }
    } },
    { collection: WORLD_LEDGER, userId: me, key: to, edit: function (l) {
      if (already || carried.money === 0) { return; }
      l.entries = (socIsArray(l.entries) ? l.entries : []).concat([{ at: now, change: carried.money, balance: balance,
        source: "carry:" + from, reason: "carry_over" }]).slice(-CHAR_LEDGER_KEEP);
    } },
  ]);
  if (already) {
    return JSON.stringify({ ok: true, already: true, carried: prior });
  }
  logger.info("chain carry-over money=" + carried.money);   // telemetry: carry-over amounts, no ids
  return JSON.stringify({ ok: true, carried: { money: carried.money, cap: cap, titles: carried.titles, tier: carried.tier,
    look: carried.look !== null } });
}

// Account deletion: the player's carry-over records go with the account (their names already vanish from displays).
function socLegendForget(nk: nkruntime.Nakama, userId: string): void {
  try {
    const listed = nk.storageList(userId, LEGEND, 100, undefined as any);
    const drop = ((listed && listed.objects) || []).map(function (o) { return { collection: LEGEND, key: o.key, userId: userId }; });
    if (drop.length > 0) {
      nk.storageDelete(drop);
    }
  } catch (e) {
    // best effort; Nakama also removes a deleted user's storage
  }
}
