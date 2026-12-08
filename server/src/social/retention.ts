// Data retention and clean-up (Agent B task B-28, DPDP / privacy notice). Decision D-138.
//
//   maintenance_run {step?, cursor?, pages?: 1…20} → {step, cursor, done, checked, changed, deleted}   (admins, or the dev server's nightly cron with the http key: H-5)
//   Each call handles up to `pages` pages of 100 objects, then returns where to continue: call again with the
//   returned {step, cursor} until done is true. A full run never times out, and running it twice is harmless.
//
// Rules (defaults; tunable with remote config `retention`, clamped):
//   1. social:     per-player objects: read notifications older than 30 days (any notification after 30 days),
//                  expired connection requests (after their cooldown), party/date/crew invites that ran out,
//                  old rate-limit stamps, leaver strikes older than 30 days.
//   2. chat:       chat messages older than 180 days (chat_days, 30…730); an empty chat is deleted.
//   3. dates:      ended dates 7 days after they ended (and scheduled ones 7 days after their time), from both lists.
//   4. analytics:  daily totals older than 400 days (analytics_days, 90…800). They hold no personal data.
//   5. servers:    game-server records not seen for a day (stale matchmaking entries).
//   6. afterparty: rooms left behind (normally cleaned within minutes).
//   7. guests:     guests who never passed the age gate and consent, 30 days after their last launch (guest_days,
//                  7…90): their first-launch data (DR-002) AND their Nakama guest account.
//   8. calls:      ended calls after an hour (B-34).
//   9. world_events: World events older than 90 days, after they are counted into a daily summary (SYS-W14).
//  10. times: builds each World's Kalapur Times after the Prime Night and deletes editions over 30 days old (DR-012).
// Never touched here: reports, bans, appeals, the audit log, grievances, safety metrics, account deletion
// tombstones — they follow their own periods (D-109, D-119, D-133).

const RET_STEPS = ["social", "chat", "dates", "analytics", "servers", "afterparty", "guests", "calls", "world_events", "times"];
const RET_PAGE = 100;

function socRetentionRules(tuning: { [key: string]: any }): { chatMs: number; notifyMs: number; analyticsMs: number; guestMs: number } {
  const o = socTuneObj(tuning.retention);
  return { chatMs: socTuneNum(o.chat_days, 180, 30, 730) * SOC_DAY_MS, notifyMs: socTuneNum(o.notification_days, 30, 7, 90) * SOC_DAY_MS,
    analyticsMs: socTuneNum(o.analytics_days, 400, 90, 800) * SOC_DAY_MS, guestMs: socTuneNum(o.guest_days, 30, 7, 90) * SOC_DAY_MS };
}

// Cleans one per-player social object in place. Returns true if it changed.
function socRetainSocial(key: string, v: { [key: string]: any }, now: number, rules: { [key: string]: number }): boolean {
  const before = JSON.stringify(v);
  const keep = function (pred: (it: any) => boolean) { v.items = socItems(v).filter(pred); };
  switch (key) {
    case "notifications":
      keep(function (it: any) { return now - Number(it.at) < rules.notifyMs && !(it.read === true && now - Number(it.at) >= rules.notifyMs); });
      break;
    case "requests_in":
      keep(function (r: any) { return now < Number(r.at) + REQUEST_LIFETIME_MS; });
      break;
    case "requests_out":
      keep(function (r: any) { return now < Number(r.coolUntil); });
      break;
    case "party_invites":
      keep(function (it: any) { return now - Number(it.at) < PARTY_INVITE_MS; });
      break;
    case "date_invites":
      keep(function (it: any) { return now - Number(it.sent) < DATE_INVITE_MS; });
      break;
    case "crew_invites":
      keep(function (it: any) { return now - Number(it.at) < CREW_INVITE_MS; });
      break;
    case "limits":
      for (const action in v) {
        if (socIsArray(v[action])) {
          v[action] = v[action].filter(function (t: number) { return now - Number(t) < 2 * SOC_DAY_MS; });   // longest window is a day
          if (v[action].length === 0) {
            delete v[action];
          }
        }
      }
      break;
    case "leaver":
      v.strikes = socItems({ items: v.strikes }).filter(function (s: any) { return now - Number(s.at) < 30 * SOC_DAY_MS; });
      break;
    default:
      return false;
  }
  return JSON.stringify(v) !== before;
}

// One page of one step. Returns counts and the next cursor ("" = this step is finished).
function socRetainPage(nk: nkruntime.Nakama, step: string, cursor: string, now: number,
                       rules: { [key: string]: number }): { cursor: string; checked: number; changed: number; deleted: number } {
  const coll = step === "social" ? SOC : step === "chat" ? CHAT : step === "dates" ? DATES : step === "analytics" ? ANALYTICS :
    step === "servers" ? SERVERS : step === "guests" ? INTRO : step === "calls" ? CALLS : step === "world_events" ? WORLD_EVENTS : step === "times" ? WORLDS : AFTERPARTY;
  const owner = step === "social" || step === "guests" ? undefined : SYSTEM_USER;   // every player's objects
  const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(owner, coll, RET_PAGE, cursor || undefined);
  const objects = listed.objects || [];
  let changed = 0;
  const drop: nkruntime.StorageDeleteRequest[] = [];
  const writes: nkruntime.StorageWriteRequest[] = [];
  for (let i = 0; i < objects.length; i++) {
    const o = objects[i];
    const v = socPlain(o.value);
    const del = function () { drop.push({ collection: coll, key: o.key, userId: o.userId, version: o.version }); };
    if (step === "social") {
      if (socRetainSocial(o.key, v, now, rules)) {
        writes.push({ collection: coll, key: o.key, userId: o.userId, value: v, version: o.version, permissionRead: 0, permissionWrite: 0 });
      }
    } else if (step === "chat") {
      const msgs = socIsArray(v.msgs) ? v.msgs : [];
      const kept = msgs.filter(function (m: any) { return now - Number(m.at) < rules.chatMs; });
      if (kept.length === 0 && msgs.length > 0) {
        del();
      } else if (kept.length !== msgs.length) {
        v.msgs = kept;
        writes.push({ collection: coll, key: o.key, userId: o.userId, value: v, version: o.version, permissionRead: 0, permissionWrite: 0 });
      }
    } else if (step === "dates") {
      const old = v.status === "ended" ? now - Number(v.endedAt || 0) > DATE_KEEP_ENDED_MS : now - Number(v.at || 0) > DATE_KEEP_ENDED_MS;
      if (old && v.a && v.b) {
        del();
        const id = String(v.id || o.key);
        const dropId = function (x: { [key: string]: any }) { x.ids = (socIsArray(x.ids) ? x.ids : []).filter(function (d: string) { return d !== id; }); };
        socEditIfExists(nk, String(v.a), "dates", dropId);
        socEditIfExists(nk, String(v.b), "dates", dropId);
      }
    } else if (step === "analytics") {
      const m = /^day_(\d{4}-\d{2}-\d{2})_/.exec(o.key);
      if (m && now - Date.parse(m[1] + "T00:00:00Z") > rules.analyticsMs) {
        del();
      }
    } else if (step === "servers") {
      if (now - Number(v.lastSeen || 0) > SOC_DAY_MS) {
        del();
      }
    } else if (step === "guests") {
      if (now - Number(v.updatedAt || 0) > rules.guestMs && !accountReady(nk, o.userId)) {
        del();                                   // DR-002 AC9: a guest who never upgraded
        try {
          nk.accountDeleteId(o.userId, false);   // Lead answer (Round 11): the guest account itself goes too
        } catch (e) {
          // already gone
        }
      }
    } else if (step === "world_events") {
      if (socRetainWorldEvent(nk, o, now)) {
        del();                                     // SYS-W14: 90 days in detail, then only the daily summary
      }
    } else if (step === "times") {
      if (wldTimesBuild(nk, o.key, now)) {          // DR-012: one Times edition per World per day; old ones go
        changed++;
      }
      if (wldHistoryBuild(nk, o.key, now, false) > 0) {   // DR-024: the chapter, after the Drift night
        changed++;
      }
    } else if (step === "calls") {
      const c = socCallNow(v, now);
      if (c.state === "ended" && now - Number(c.ended_at || c.created_at || 0) > CALL_KEEP_MS) {
        del();                                     // B-34: ended calls go after an hour
      }
    } else if (o.key !== "index" && now - Number(v.closes_at || 0) > AFTERPARTY_KEEP_MS) {
      del();
    }
  }
  for (let i = 0; i < writes.length; i++) {
    try {
      nk.storageWrite([writes[i]]);
      changed++;
    } catch (e) {
      // changed by its owner meanwhile: it's fresh, the next run checks it again
    }
  }
  let deleted = 0;
  for (let i = 0; i < drop.length; i++) {
    try {
      nk.storageDelete([drop[i]]);
      deleted++;
    } catch (e) {
      // changed meanwhile: skip
    }
  }
  return { cursor: listed.cursor && objects.length > 0 ? String(listed.cursor) : "", checked: objects.length, changed: changed, deleted: deleted };
}

function rpcMaintenanceRun(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  // H-5: the dev server's nightly cron calls this with Nakama's runtime http key (server to server: no user, and the
  // key never leaves the server). Players can't call an RPC without a session, so no user id means the http key.
  const admin = ctx.userId ? socRequireAdmin(ctx, nk) : "cron";
  const req = parseJson(payload);
  let step = RET_STEPS.indexOf(String(req.step || "")) >= 0 ? String(req.step) : RET_STEPS[0];
  let cursor = String(req.cursor || "");
  const pages = socTuneNum(req.pages, 5, 1, 20);
  const rules = socRetentionRules(socTuning(nk));
  const now = socNow();
  const total = { checked: 0, changed: 0, deleted: 0 };
  let done = false;
  for (let p = 0; p < pages; p++) {
    const r = socRetainPage(nk, step, cursor, now, rules);
    total.checked += r.checked;
    total.changed += r.changed;
    total.deleted += r.deleted;
    cursor = r.cursor;
    if (cursor === "") {
      const next = RET_STEPS.indexOf(step) + 1;
      if (next >= RET_STEPS.length) {
        done = true;
        break;
      }
      step = RET_STEPS[next];
    }
  }
  if (done || total.changed + total.deleted > 0) {
    socAudit(nk, admin, "maintenance_run", { checked: total.checked, changed: total.changed, deleted: total.deleted, done: done });
  }
  logger.info("maintenance_run: %s checked, %s changed, %s deleted", String(total.checked), String(total.changed), String(total.deleted));
  return JSON.stringify({ step: done ? "" : step, cursor: done ? "" : cursor, done: done,
    checked: total.checked, changed: total.changed, deleted: total.deleted });
}
