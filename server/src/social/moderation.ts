// Moderation backend (Agent B task B-11: SAF-009, SAF-010, SAF-011, SAF-013, LIVE-003). Decisions D-119, D-120.
// No UI here: the moderator console (SAF-009, T-09) calls these RPCs. Moderators = admins (liveops.ts, D-118).
//
// Moderators:
//   mod_reports_list {status?: "open"|"resolved", limit?}  → {reports}   urgent first, then oldest first
//   mod_report_resolve {report_id, outcome: "action_taken"|"no_action", note?} → {ok}   the reporter is told only the outcome
//   mod_warn {user, reason}                                 → {ok}
//   mod_ban {user, feature, days, reason, report_id?}       → {ok, ban_id}   days 0 = permanent
//   mod_unban {user, ban_id}                                → {ok}
//   mod_appeals_list                                        → {appeals}
//   mod_appeal_decide {appeal_id, decision: "uphold"|"overturn", note?} → {ok}
//   mod_audit_list {limit?}                                 → {actions}   every moderator action, newest first
//   mod_metrics {day}                                       → safety numbers for one day (LIVE-003)
//   mod_purge_deleted                                       → {purged}    D-109: strips ids from old reports
// Players:
//   my_restrictions → {bans: [{ban_id, feature, until, reason, appeal}], warnings: [...]}
//   appeal_submit {ban_id, text} → {ok, appeal_id}          one appeal per ban (SAF-011)
// Server code: hasBan(nk, user, feature) — every social RPC checks it; the Lead adds it to block/report and matchmaking.
//              socUnderageSignal(nk, target, reporter) — the SAF-013 fast path (call it from report_player).

const MOD_AUDIT = "mod_audit";
const APPEALS = "appeals";
const SAFETY_METRICS = "safety_metrics";
const BAN_FEATURES = ["chat", "connections", "dating", "calls", "voice", "matchmaking", "all"];
const SOCIAL_FEATURES = ["chat", "connections", "dating", "calls", "voice"];   // the SAF-013 restriction
const UNDERAGE_REPORTERS = 2;                 // D-120: different players needed before the automatic restriction
const UNDERAGE_WINDOW_MS = 7 * SOC_DAY_MS;
const APPEAL_MAX_LEN = 1000;
const REPORT_SCAN_PAGES = 20;                 // 2,000 reports; enough until a real database index is needed

// ---------------------------------------------------------------- bans

// True if `userId` may not use `feature` right now ("all" covers everything).
function hasBan(nk: nkruntime.Nakama, userId: string, feature: string): boolean {
  const now = socNow();
  const bans = socItems(socRead(nk, userId, "bans"));
  for (let i = 0; i < bans.length; i++) {
    const b = bans[i];
    const active = Number(b.until) === 0 || now < Number(b.until);
    const covers = b.feature === "all" || b.feature === feature || (b.feature === "social" && SOCIAL_FEATURES.indexOf(feature) >= 0);
    if (active && covers) {
      return true;
    }
  }
  return false;
}

function socRequireNoBan(nk: nkruntime.Nakama, userId: string, feature: string): void {
  if (hasBan(nk, userId, feature)) {
    throw socError("You can't do this right now because of an account restriction. See your account notices.", 7);
  }
}

function socAudit(nk: nkruntime.Nakama, by: string, action: string, details: { [key: string]: any }): void {
  const id = nk.uuidv4();
  const now = socNow();
  nk.storageWrite([{ collection: MOD_AUDIT, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: { id: id, at: now, by: by, action: action, details: details } }]);
  socMetric(nk, now, function (v) { v.actions = v.actions || {}; v.actions[action] = Number(v.actions[action] || 0) + 1; });
}

function socMetric(nk: nkruntime.Nakama, at: number, edit: (v: { [key: string]: any }) => void): void {
  try {
    socUpdate(nk, [{ collection: SAFETY_METRICS, userId: SYSTEM_USER, key: "day_" + socDay(at), edit: edit }]);
  } catch (e) {
    // metrics are best effort
  }
}

function socAddBan(nk: nkruntime.Nakama, user: string, feature: string, days: number, reason: string, by: string,
                   report: string, pending: boolean): string {
  const id = nk.uuidv4();
  const now = socNow();
  socUpdate(nk, [{ userId: user, key: "bans", edit: function (v) {
    const items = socItems(v);
    items.push({ id: id, feature: feature, until: days > 0 ? now + days * SOC_DAY_MS : 0, reason: reason, by: by,
      at: now, report: report, pending: pending });
    v.items = items.slice(-100);
  } }]);
  return id;
}

// ---------------------------------------------------------------- SAF-013 fast path (D-120)

// A sign that `target` may be under 18. reporter "system" = they said it themselves in chat (decisive);
// otherwise it takes reports from 2 different players within 7 days. Then social features are restricted at once
// (not gameplay) until a moderator decides. Returns true if a restriction was added.
function socUnderageSignal(nk: nkruntime.Nakama, target: string, reporter: string, reportId: string): boolean {
  if (!SOC_UUID.test(target) || hasBan(nk, target, "chat")) {
    return false;
  }
  const now = socNow();
  let reporters: string[] = [];
  socUpdate(nk, [{ userId: target, key: "underage_flags", edit: function (v) {
    const items = socItems(v).filter(function (f: any) { return now - Number(f.at) < UNDERAGE_WINDOW_MS && f.by !== reporter; });
    items.push({ by: reporter, at: now });
    v.items = items;
    reporters = items.map(function (f: any) { return String(f.by); });
  } }]);
  if (reporter !== "system" && reporters.length < UNDERAGE_REPORTERS) {
    return false;
  }
  socAddBan(nk, target, "social", 0, "underage_review", "system", reportId, true);
  socAudit(nk, "system", "restrict_pending_review", { user: target, report: reportId });
  return true;
}

// ---------------------------------------------------------------- reports

function socAllReports(nk: nkruntime.Nakama): any[] {
  const out: any[] = [];
  let cursor: string | undefined = undefined;
  for (let page = 0; page < REPORT_SCAN_PAGES; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, REPORTS, 100, cursor);
    const objects = listed.objects || [];
    for (let i = 0; i < objects.length; i++) {
      out.push(socPlain(objects[i].value));
    }
    cursor = listed.cursor;
    if (!cursor || objects.length === 0) {
      break;
    }
  }
  return out;
}

function rpcModReportsList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const status = String(req.status || "open");
  const limit = Math.max(1, Math.min(Number(req.limit) || 50, 200));
  const reports = socAllReports(nk).filter(function (r: any) { return String(r.status) === status; });
  reports.sort(function (a: any, b: any) {
    const ua = a.priority === "urgent" ? 0 : 1;
    const ub = b.priority === "urgent" ? 0 : 1;
    return ua - ub || Number(a.createdAt) - Number(b.createdAt);
  });
  const page = reports.slice(0, limit);
  const ids: string[] = [];
  for (let i = 0; i < page.length; i++) {
    [page[i].reporter, page[i].target].forEach(function (id: any) {
      if (SOC_UUID.test(String(id)) && ids.indexOf(String(id)) < 0) { ids.push(String(id)); }
    });
  }
  const profiles = socProfiles(nk, ids);
  const name = function (id: any) { return profiles[String(id)] ? String(profiles[String(id)].username || "") : ""; };
  return JSON.stringify({ reports: page.map(function (r: any) {
    r.reporter_name = name(r.reporter);
    r.target_name = name(r.target);
    return r;
  }) });
}

function rpcModReportResolve(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.report_id || "");
  const outcome = String(req.outcome || "");
  if (outcome !== "action_taken" && outcome !== "no_action") {
    throw socError("Outcome must be action_taken or no_action.", 3);
  }
  const found = nk.storageRead([{ collection: REPORTS, key: id, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    throw socError("Report not found.", 5);
  }
  const report = socPlain(found[0].value);
  const now = socNow();
  socUpdate(nk, [{ collection: REPORTS, userId: SYSTEM_USER, key: id, edit: function (v) {
    v.status = "resolved";
    v.outcome = outcome;
    v.resolvedBy = me;
    v.resolvedAt = now;
    v.modNote = String(req.note || "").substring(0, 500);
  } }]);
  if (report.status === "open") {
    const waited = now - Number(report.createdAt || now);
    socMetric(nk, now, function (v) {
      v.first_action_ms = Number(v.first_action_ms || 0) + waited;
      v.first_action_count = Number(v.first_action_count || 0) + 1;
    });
  }
  socAudit(nk, me, "report_resolve", { report: id, outcome: outcome });
  if (outcome === "action_taken" && report.status === "open") {
    socTrustMark(nk, String(report.target), id);   // an upheld report lowers the Trust Level for 90 days (B-12)
  }
  if (SOC_UUID.test(String(report.reporter))) {
    socNotify(nk, String(report.reporter), "report_outcome", "", { outcome: outcome });   // never who or what
  }
  return JSON.stringify({ ok: true });
}

// ---------------------------------------------------------------- actions

function socModTarget(req: { [key: string]: any }): string {
  const user = socUserIdFrom(req, "user");
  if (user === "") {
    throw socError("Unknown player.", 3);
  }
  return user;
}

function rpcModWarn(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const user = socModTarget(req);
  const reason = String(req.reason || "").substring(0, 200);
  if (reason === "") {
    throw socError("Give a reason.", 3);
  }
  const now = socNow();
  socUpdate(nk, [{ userId: user, key: "warnings", edit: function (v) {
    v.items = socItems(v).concat([{ reason: reason, at: now }]).slice(-50);
  } }]);
  socAudit(nk, me, "warn", { user: user, reason: reason });
  return JSON.stringify({ ok: true });
}

function rpcModBan(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const user = socModTarget(req);
  const feature = String(req.feature || "");
  const days = Number(req.days);
  const reason = String(req.reason || "").substring(0, 200);
  if (BAN_FEATURES.indexOf(feature) < 0) {
    throw socError("Feature must be one of: " + BAN_FEATURES.join(", ") + ".", 3);
  }
  if (!(days >= 0 && days <= 3650) || Math.floor(days) !== days) {
    throw socError("Days must be a whole number from 0 (permanent) to 3650.", 3);
  }
  if (reason === "") {
    throw socError("Give a reason.", 3);
  }
  const id = socAddBan(nk, user, feature, days, reason, me, String(req.report_id || "").substring(0, 64), false);
  socAudit(nk, me, "ban_" + feature, { user: user, ban: id, days: days, reason: reason });
  return JSON.stringify({ ok: true, ban_id: id });
}

function socRemoveBan(nk: nkruntime.Nakama, user: string, banId: string): boolean {
  let removed = false;
  socUpdate(nk, [{ userId: user, key: "bans", edit: function (v) {
    const before = socItems(v);
    v.items = before.filter(function (b: any) { return b.id !== banId; });
    removed = v.items.length !== before.length;
  } }]);
  return removed;
}

function rpcModUnban(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const user = socModTarget(req);
  const banId = String(req.ban_id || "");
  if (!socRemoveBan(nk, user, banId)) {
    throw socError("Ban not found.", 5);
  }
  socAudit(nk, me, "unban", { user: user, ban: banId });
  return JSON.stringify({ ok: true });
}

// ---------------------------------------------------------------- appeals (SAF-011)

function rpcAppealSubmit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  const req = parseJson(payload);
  const banId = String(req.ban_id || "");
  const text = String(req.text || "").replace(/^\s+|\s+$/g, "").substring(0, APPEAL_MAX_LEN);
  if (text === "") {
    throw socError("Tell us why in a few words.", 3);
  }
  const ban = socItems(socRead(nk, me, "bans")).filter(function (b: any) { return b.id === banId; })[0];
  if (!ban) {
    throw socError("Restriction not found.", 5);
  }
  if (ban.appeal) {
    throw socError("You already appealed this restriction.", 7);
  }
  const id = nk.uuidv4();
  const now = socNow();
  nk.storageWrite([{ collection: APPEALS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: { id: id, user: me, ban: banId, feature: ban.feature, text: text, at: now, status: "open" } }]);
  socUpdate(nk, [{ userId: me, key: "bans", edit: function (v) {
    v.items = socItems(v).map(function (b: any) {
      if (b.id === banId) { b.appeal = id; }
      return b;
    });
  } }]);
  socMetric(nk, now, function (v) { v.appeals = Number(v.appeals || 0) + 1; });
  return JSON.stringify({ ok: true, appeal_id: id });
}

function rpcModAppealsList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const listed = nk.storageList(SYSTEM_USER, APPEALS, 100);
  const appeals = (listed.objects || []).map(function (o) { return socPlain(o.value); })
    .filter(function (a: any) { return a.status === "open"; })
    .sort(function (a: any, b: any) { return Number(a.at) - Number(b.at); });
  return JSON.stringify({ appeals: appeals });
}

function rpcModAppealDecide(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const id = String(req.appeal_id || "");
  const decision = String(req.decision || "");
  if (decision !== "uphold" && decision !== "overturn") {
    throw socError("Decision must be uphold or overturn.", 3);
  }
  const found = nk.storageRead([{ collection: APPEALS, key: id, userId: SYSTEM_USER }]);
  if (found.length === 0 || socPlain(found[0].value).status !== "open") {
    throw socError("Open appeal not found.", 5);
  }
  const appeal = socPlain(found[0].value);
  socUpdate(nk, [{ collection: APPEALS, userId: SYSTEM_USER, key: id, edit: function (v) {
    v.status = decision === "uphold" ? "upheld" : "overturned";
    v.decidedBy = me;
    v.decidedAt = socNow();
    v.modNote = String(req.note || "").substring(0, 500);
  } }]);
  if (decision === "overturn") {
    socRemoveBan(nk, appeal.user, appeal.ban);
  }
  socAudit(nk, me, "appeal_" + decision, { appeal: id, user: appeal.user, ban: appeal.ban });
  return JSON.stringify({ ok: true });
}

// What a player sees about their own account (SAF-011: status visible in the app).
function rpcMyRestrictions(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  const now = socNow();
  const bans = socItems(socRead(nk, me, "bans")).filter(function (b: any) { return Number(b.until) === 0 || now < Number(b.until); });
  const appealIds = bans.filter(function (b: any) { return b.appeal; }).map(function (b: any) {
    return { collection: APPEALS, key: String(b.appeal), userId: SYSTEM_USER };
  });
  const appeals: { [id: string]: string } = {};
  const found = appealIds.length > 0 ? nk.storageRead(appealIds) : [];
  for (let i = 0; i < found.length; i++) {
    appeals[found[i].key] = String(socPlain(found[i].value).status);
  }
  return JSON.stringify({
    bans: bans.map(function (b: any) {
      return { ban_id: b.id, feature: b.feature, until: Number(b.until), reason: b.reason, pending_review: b.pending === true,
        appeal: b.appeal ? appeals[b.appeal] || "open" : "" };
    }),
    warnings: socItems(socRead(nk, me, "warnings")),
    matchmaking: socMatchmakingBlock(nk, me),   // B-18: ban or leaver cool-down
    leaver: socLeaverSummary(nk, me),
  });
}

// ---------------------------------------------------------------- audit, metrics, purge

function rpcModAuditList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const limit = Math.max(1, Math.min(Number(parseJson(payload).limit) || 100, 500));
  const all: any[] = [];
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 20; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(SYSTEM_USER, MOD_AUDIT, 100, cursor);
    (listed.objects || []).forEach(function (o) { all.push(socPlain(o.value)); });
    cursor = listed.cursor;
    if (!cursor) {
      break;
    }
  }
  all.sort(function (a: any, b: any) { return Number(b.at) - Number(a.at); });
  return JSON.stringify({ actions: all.slice(0, limit) });
}

// LIVE-003: reports per 1,000 matches, reports by reason, average time to the first moderator action, actions, appeals.
function rpcModMetrics(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const day = String(parseJson(payload).day || socDay(socNow()));
  if (!/^\d{4}-\d{2}-\d{2}$/.test(day)) {
    throw socError("Use a day like 2026-12-01.", 3);
  }
  const found = nk.storageRead([{ collection: SAFETY_METRICS, key: "day_" + day, userId: SYSTEM_USER }]);
  const m = found.length > 0 ? socPlain(found[0].value) : {};
  const byReason: { [category: string]: number } = {};
  let total = 0;
  socAllReports(nk).forEach(function (r: any) {
    if (socDay(Number(r.createdAt || 0)) === day) {
      byReason[r.category] = (byReason[r.category] || 0) + 1;
      total++;
    }
  });
  const matches = Number(m.matches || 0);
  const count = Number(m.first_action_count || 0);
  return JSON.stringify({
    day: day, matches: matches, reports: total, reports_by_reason: byReason,
    reports_per_1000_matches: matches > 0 ? Math.round((total * 1000 / matches) * 10) / 10 : null,
    avg_hours_to_first_action: count > 0 ? Math.round((Number(m.first_action_ms) / count / 3600000) * 10) / 10 : null,
    actions: m.actions || {}, appeals: Number(m.appeals || 0),
  });
}

// D-109: after the 180-day retention, reports by or about a deleted account lose their ids and evidence text.
function rpcModPurgeDeleted(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socRequireAdmin(ctx, nk);
  const now = socNow();
  const tombs = (nk.storageList(SYSTEM_USER, DELETED_ACCOUNTS, 100).objects || []).filter(function (o) {
    return Number(socPlain(o.value).purgeAfter) <= now;
  });
  if (tombs.length === 0) {
    return JSON.stringify({ purged: 0 });
  }
  const gone = tombs.map(function (o) { return o.key; });
  let purged = 0;
  socAllReports(nk).forEach(function (r: any) {
    const hit = gone.indexOf(String(r.reporter)) >= 0 || gone.indexOf(String(r.target)) >= 0 || gone.indexOf(String(r.other)) >= 0;
    if (!hit) {
      return;
    }
    socUpdate(nk, [{ collection: REPORTS, userId: SYSTEM_USER, key: r.id, edit: function (v) {
      if (gone.indexOf(String(v.reporter)) >= 0) { v.reporter = "deleted"; }
      if (gone.indexOf(String(v.target)) >= 0) { v.target = "deleted"; }
      if (gone.indexOf(String(v.other)) >= 0) { v.other = "deleted"; }
      v.note = "";
      if (v.evidence) { v.evidence = { at: v.evidence.at }; }
    } }]);
    purged++;
  });
  nk.storageDelete(gone.map(function (id) { return { collection: DELETED_ACCOUNTS, key: id, userId: SYSTEM_USER }; }));
  socAudit(nk, me, "purge_deleted", { accounts: gone.length, reports: purged });
  return JSON.stringify({ purged: purged });
}
