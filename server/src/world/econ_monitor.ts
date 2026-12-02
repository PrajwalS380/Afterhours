// The World economy monitor (DR-072, ₹0 code per D-203). Decision D-190. No real money anywhere.
//
// Hourly tick (from world_tick), once per hour per World (AC1: a repeated tick for the same hour does nothing):
//   money supply (characters' clean money), dirty money, crew banks, the hour's sources and sinks (from SYS-W10's daily
//   counters), velocity = flow / supply, average shop prices and an inflation index (prices vs the base table).
//   A snapshot of every balance is kept for the last 6 hours (for rollbacks). A supply jump above the alert dial
//   (20 %) raises an alert.
//   econ_dashboard {world_id}            (admins) → {ticks: [...last 48], alerts, dials, events}   aggregates only (AC2)
//   econ_dials_set {world_id, dials, reason}  (admins, audited, AC3): source multipliers (0–2), frozen sources, minimum
//                                        pay per role (DR-071), the heist payout cap (DR-056), price floor / ceiling,
//                                        the supply alert level
//   econ_event {world_id, kind: shortage | boom | crash, item?, percent, reason}  (admins or servers): a market event
//                                        on prices, bounded so the events of any 7 days move an item at most ±20 % (AC4)
//   econ_rollback {world_id, hour, reason}  (admins): every balance, the dials and the events go back to that hour's
//                                        snapshot (only the last 6 hours: limited and announced in the World log, AC5)
// Bankruptcy: money never goes below zero; a business that can't pay upkeep closes (DR-071).

const ECON_HOUR = 3600000;
const ECON_SNAPSHOTS = 6;
const ECON_EVENT_BOUND = 0.2;

function econDials(nk: nkruntime.Nakama, worldId: string): { [key: string]: any } {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_dials", userId: SYSTEM_USER }]);
  return got.length > 0 ? socPlain(got[0].value) : {};
}

// SYS-W10 hooks: the source multiplier and per-World frozen sources.
function econSourceMult(nk: nkruntime.Nakama, worldId: string, source: string): number {
  const d = econDials(nk, worldId);
  if (socIsArray(d.frozen) && d.frozen.indexOf(source) >= 0) {
    return 0;                                      // edge case: an exploit floods money → the admins freeze the source
  }
  const m = socTuneObj(d.source_mult)[source];
  return m === undefined ? 1 : Math.max(0, Math.min(2, Number(m) || 0));
}

// Market events: the product of active events' factors for an item, bounded to ±20 % (AC4), then floor / ceiling.
function econEventFactor(nk: nkruntime.Nakama, worldId: string, item: string, now: number): number {
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_events", userId: SYSTEM_USER }]);
  const items: any[] = got.length > 0 ? socPlain(got[0].value).items || [] : [];
  let f = 1;
  items.forEach(function (e: any) {
    if (now >= Number(e.at) && now < Number(e.at) + 7 * SOC_DAY_MS && (e.item === "all" || e.item === item)) { f *= 1 + Number(e.percent) / 100; }
  });
  return Math.max(1 - ECON_EVENT_BOUND, Math.min(1 + ECON_EVENT_BOUND, f));
}

function econPriceBounds(nk: nkruntime.Nakama, worldId: string): { floor: number; ceil: number } {
  const d = econDials(nk, worldId);
  return { floor: Math.max(0.1, Math.min(1, Number(d.price_floor || 0.5))), ceil: Math.max(1, Math.min(5, Number(d.price_ceiling || 2))) };
}

function econAllChars(nk: nkruntime.Nakama, worldId: string): { [user: string]: number[] } {
  const out: { [user: string]: number[] } = {};
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 200; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(undefined as any, WORLD_CHARS, 100, cursor);
    (listed.objects || []).forEach(function (o) {
      if (o.key === worldId) { const v = socPlain(o.value); out[o.userId] = [Number(v.money || 0), Number(v.dirty || 0)]; }
    });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  return out;
}

function econAllBanks(nk: nkruntime.Nakama, worldId: string): { [crew: string]: number[] } {
  const out: { [crew: string]: number[] } = {};
  const prefix = worldId + "_bank_";
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 200; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, WORLD_STATE, 100, cursor);
    (listed.objects || []).forEach(function (o) {
      if (o.key.indexOf(prefix) === 0) { const v = socPlain(o.value); out[o.key.substring(prefix.length)] = [Number(v.clean || 0), Number(v.dirty || 0)]; }
    });
    if (!listed.cursor || (listed.objects || []).length === 0) { break; }
    cursor = listed.cursor;
  }
  return out;
}

function econSum(m: { [k: string]: number[] }, i: number): number {
  return Object.keys(m).reduce(function (s, k) { return s + m[k][i]; }, 0);
}

// The hourly tick. Returns false if this hour was already done.
function wldEconTick(nk: nkruntime.Nakama, worldId: string, now: number): boolean {
  const w = wldRecord(nk, worldId);
  if (!w) {
    return false;
  }
  const hour = Math.floor(now / ECON_HOUR);
  const keyT = worldId + "_econ_ticks";
  const prev = nk.storageRead([{ collection: WORLD_STATE, key: keyT, userId: SYSTEM_USER }]);
  const pv = prev.length > 0 ? socPlain(prev[0].value) : { ticks: [], alerts: [] };
  if (Number(pv.lastHour) === hour) {
    return false;                                   // AC1: idempotent per hour
  }
  const chars = econAllChars(nk, worldId);
  const banks = econAllBanks(nk, worldId);
  const supply = econSum(chars, 0) + econSum(banks, 0);
  const dirty = econSum(chars, 1) + econSum(banks, 1);
  const dayRec = nk.storageRead([{ collection: WORLD_ECON, key: worldId + "_" + socDay(now), userId: SYSTEM_USER }]);
  const today = dayRec.length > 0 ? socPlain(dayRec[0].value) : {};
  const tot = function (o: any) { return Object.keys(o || {}).reduce(function (s, k) { return s + Number(o[k]); }, 0); };
  const last = (pv.ticks || [])[(pv.ticks || []).length - 1] || null;
  const sameDay = last && last.day === socDay(now);
  const sources = tot(today.in) - (sameDay ? Number(last.dayIn) : 0);
  const sinks = tot(today.out) - (sameDay ? Number(last.dayOut) : 0);
  const table = wldPriceTable().items;
  const ids = Object.keys(table);
  const prices: { [id: string]: number } = {};
  let ratio = 0;
  ids.forEach(function (id) { prices[id] = wldPriceNow(nk, w, id); ratio += prices[id] / Number(table[id].price); });
  const tick = { hour: hour, day: socDay(now), at: now, supply: supply, dirty: dirty, players: Object.keys(chars).length,
    sources: Math.max(0, sources), sinks: Math.max(0, sinks), dayIn: tot(today.in), dayOut: tot(today.out),
    velocity: Math.round(100 * (Math.max(0, sources) + Math.max(0, sinks)) / Math.max(1, supply)) / 100,
    inflation: Math.round(100 * ratio / Math.max(1, ids.length)), prices: prices };
  const alertPct = socTuneNum(econDials(nk, worldId).supply_alert_pct, 20, 1, 500);
  const alerts: any[] = [];
  if (last && last.supply > 0 && (supply - last.supply) * 100 / last.supply > alertPct) {
    alerts.push({ hour: hour, kind: "supply_spike", pct: Math.round((supply - last.supply) * 100 / last.supply) });
  }
  // Snapshot for rollbacks (6 rolling slots), with the dials and events of the moment.
  const ev = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_events", userId: SYSTEM_USER }]);
  nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_econ_snap_" + (hour % ECON_SNAPSHOTS), userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: { hour: hour, chars: chars, banks: banks, dials: econDials(nk, worldId), events: ev.length > 0 ? socPlain(ev[0].value) : { items: [] } } }]);
  let wrote = false;
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: keyT, edit: function (v) {
    wrote = Number(v.lastHour) !== hour;
    if (!wrote) { return; }
    v.lastHour = hour;
    v.ticks = (socIsArray(v.ticks) ? v.ticks : []).concat([tick]).slice(-48);
    v.alerts = (socIsArray(v.alerts) ? v.alerts : []).concat(alerts).slice(-50);
  } }]);
  if (wrote && alerts.length > 0) {
    wldAppend(nk, worldId, [{ type: "econ_alert", at: now, by: "economy", visibility: "staff", actors: [], data: alerts[0] }]);
  }
  return wrote;
}

function rpcEconDashboard(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const worldId = String(parseJson(payload).world_id || "");
  const t = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_ticks", userId: SYSTEM_USER }]);
  const v = t.length > 0 ? socPlain(t[0].value) : { ticks: [], alerts: [] };
  const ev = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_events", userId: SYSTEM_USER }]);
  return JSON.stringify({ ticks: (v.ticks || []).map(function (x: any) {
    return { hour: x.hour, supply: x.supply, dirty: x.dirty, players: x.players, sources: x.sources, sinks: x.sinks, velocity: x.velocity, inflation: x.inflation };
  }), alerts: v.alerts || [], dials: econDials(nk, worldId), events: ev.length > 0 ? socPlain(ev[0].value).items || [] : [] });
}

function rpcEconDialsSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const d = req.dials && typeof req.dials === "object" ? req.dials : null;
  const reason = String(req.reason || "").trim().substring(0, 200);
  if (!wldRecord(nk, worldId) || !d || reason === "") {
    throw socError("Bad request.", 3);
  }
  const clean: { [key: string]: any } = {};
  if (d.source_mult) {
    clean.source_mult = {};
    ECON_SOURCES.forEach(function (s) { if (d.source_mult[s] !== undefined) { clean.source_mult[s] = Math.max(0, Math.min(2, Number(d.source_mult[s]) || 0)); } });
  }
  if (socIsArray(d.frozen)) { clean.frozen = d.frozen.filter(function (s: any) { return ECON_SOURCES.indexOf(String(s)) >= 0; }); }
  if (d.min_pay) {
    clean.min_pay = {};
    Object.keys(BIZ_ROLES).forEach(function (r) { if (d.min_pay[r] !== undefined) { clean.min_pay[r] = socTuneNum(d.min_pay[r], BIZ_ROLES[r], 0, 100000); } });
  }
  if (d.heist_cap !== undefined) { clean.heist_cap = socTuneNum(d.heist_cap, 20000, 0, 200000); }
  if (d.price_floor !== undefined) { clean.price_floor = Math.max(0.1, Math.min(1, Number(d.price_floor) || 0.5)); }
  if (d.price_ceiling !== undefined) { clean.price_ceiling = Math.max(1, Math.min(5, Number(d.price_ceiling) || 2)); }
  if (d.supply_alert_pct !== undefined) { clean.supply_alert_pct = socTuneNum(d.supply_alert_pct, 20, 1, 500); }
  let before: any = {};
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_econ_dials", edit: function (v) {
    before = JSON.parse(JSON.stringify(v));
    for (const k in clean) { v[k] = clean[k]; }
  } }]);
  socAudit(nk, admin, "econ_dials_set", { world: worldId, before: before, set: clean, reason: reason });   // AC3
  return JSON.stringify({ ok: true, dials: econDials(nk, worldId) });
}

function rpcEconEvent(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const by = ctx.userId ? socRequireAdmin(ctx, nk) : "server";
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const kind = String(req.kind || "");
  const item = String(req.item || "all");
  const pct = Math.round(Number(req.percent) || 0);
  const sign: { [k: string]: number } = { shortage: 1, boom: 1, crash: -1 };
  if (!wldRecord(nk, worldId) || sign[kind] === undefined || (item !== "all" && !wldPriceTable().items[item]) || pct === 0 || Math.sign(pct) !== sign[kind]) {
    throw socError("Bad request.", 3);
  }
  const now = socNow();
  // AC4: the events of any 7 days together move an item at most ±20 %; an event that would go further is trimmed.
  const current = econEventFactor(nk, worldId, item === "all" ? Object.keys(wldPriceTable().items)[0] : item, now);
  const room = pct > 0 ? (1 + ECON_EVENT_BOUND) / current - 1 : (1 - ECON_EVENT_BOUND) / current - 1;
  const applied = pct > 0 ? Math.min(pct, Math.floor(room * 100)) : Math.max(pct, Math.ceil(room * 100));
  if (applied === 0) {
    throw socError("That market is already at its weekly limit.", 8);
  }
  socUpdate(nk, [{ collection: WORLD_STATE, userId: SYSTEM_USER, key: worldId + "_econ_events", edit: function (v) {
    v.items = (socIsArray(v.items) ? v.items : []).filter(function (e: any) { return now - Number(e.at) < 7 * SOC_DAY_MS; })
      .concat([{ kind: kind, item: item, percent: applied, at: now, by: by, reason: String(req.reason || "").substring(0, 120) }]);
  } }]);
  wldAppend(nk, worldId, [{ type: "market_event", at: now, by: "economy", visibility: "public", actors: [], data: { kind: kind, item: item, percent: applied } }]);
  if (by !== "server") { socAudit(nk, by, "econ_event", { world: worldId, kind: kind, item: item, percent: applied }); }
  return JSON.stringify({ ok: true, percent: applied });
}

function rpcEconRollback(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const worldId = String(req.world_id || "");
  const hour = Math.floor(Number(req.hour) || 0);
  const reason = String(req.reason || "").trim().substring(0, 200);
  const now = socNow();
  const got = nk.storageRead([{ collection: WORLD_STATE, key: worldId + "_econ_snap_" + (((hour % ECON_SNAPSHOTS) + ECON_SNAPSHOTS) % ECON_SNAPSHOTS), userId: SYSTEM_USER }]);
  const snap = got.length > 0 ? socPlain(got[0].value) : null;
  if (!snap || Number(snap.hour) !== hour || reason === "" || Math.floor(now / ECON_HOUR) - hour > ECON_SNAPSHOTS) {
    throw socError("That hour can't be rolled back.", 7);   // the window is limited (edge case)
  }
  let changed = 0;
  Object.keys(snap.chars || {}).forEach(function (u) {
    const target = snap.chars[u];
    let delta = 0;
    let balance = 0;
    socCharEdit(nk, u, worldId, function (v) {
      delta = target[0] - Number(v.money || 0);
      v.money = target[0]; v.dirty = target[1];
      balance = v.money;
    });
    if (delta !== 0) {
      changed++;
      wldLedgerAdd(nk, u, worldId, [{ at: now, change: delta, balance: balance, source: "rollback:" + hour, reason: "economy rollback" }]);
    }
  });
  Object.keys(snap.banks || {}).forEach(function (crew) {
    bankEdit(nk, worldId, crew, function (v) {
      const d = snap.banks[crew][0] - Number(v.clean || 0);
      v.clean = snap.banks[crew][0]; v.dirty = snap.banks[crew][1];
      if (d !== 0) { bankEntry(v, "rollback", "staff", "", d, 0, "economy rollback"); }
    });
  });
  nk.storageWrite([{ collection: WORLD_STATE, key: worldId + "_econ_dials", userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: snap.dials || {} },
    { collection: WORLD_STATE, key: worldId + "_econ_events", userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: snap.events || { items: [] } }]);
  socAudit(nk, admin, "econ_rollback", { world: worldId, hour: hour, characters: changed, reason: reason });
  wldAppend(nk, worldId, [{ type: "econ_rollback", at: now, by: "staff", visibility: "public", actors: [], data: { hour: hour } }]);   // announced
  return JSON.stringify({ ok: true, characters: changed });
}
