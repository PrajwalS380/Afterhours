// Notifications center (Agent B task B-7: HUB-005). Decision D-112.
//
//   notifications_list                    → {items: [{id, type, at, read, from?, data}], unread, groups: {type: unread}}
//   notifications_read {ids?: [...], all?} → {ok, unread}
//
// Created only by the server (players can't create them for others):
//   connection_request  {from}              someone asked to connect
//   connection_accepted {from}              someone accepted your request
//   message             {from, count}       new messages: ONE per sender, counting up until you read it
//   vouch_received      {category}          ANONYMOUS: never says who vouched
//   report_outcome      {outcome}           "we took action" on your report (no details about the other person; B-11)
//   party_invite        {from}              someone invited you to their party (B-9)
//   reveal_request      {from, level}       a connection would like to go to reveal level N (B-13; lowering is silent)
//   numbers_request     {from}              a Level-5 connection asks to share phone numbers (B-13)
//   date_invite         {from, spot, at}    a Date Night invite (B-14)
//   date_accepted       {from, date_id, at} your invite was accepted (declines are silent)
//   date_ended          {date_id}           the other person ended the date: never who or why
//   crew_invite         {from, crew_id, name}  an invite to join a crew (B-16)
// Never for: declines, removals, blocks (those stay silent), or anything from blocked / deleted / muted players.
// Stored in Nakama storage (no push service: that would need paid or extra setup). Push opt-in later (HUB-005).
//
// Storage: social/<user>/notifications {items: [...]}  — at most 200, nothing older than 30 days.

const NOTIFY_KEEP = 200;
const NOTIFY_DAYS_MS = 30 * SOC_DAY_MS;
const NOTIFY_TYPES = ["connection_request", "connection_accepted", "message", "vouch_received", "report_outcome", "party_invite", "reveal_request",
  "numbers_request", "date_invite", "date_accepted", "date_ended", "crew_invite", "matchmaking_notice", "grievance_update", "call_incoming", "crew_plan",
  "pass_settled", "night_shift_mutual", "crew_released"];   // FUT-001 (Lead): you and a Night Shift partner both picked each other   // PRG-005 (Lead): last season's unclaimed Night Pass rewards were given   // DR-061 (Lead): a crew mate walked out of prison

// Adds a notification for `to`. Best effort: a failure here never breaks the action that caused it.
function socNotify(nk: nkruntime.Nakama, to: string, type: string, from: string, data: { [key: string]: any }): void {
  if (NOTIFY_TYPES.indexOf(type) < 0 || !SOC_UUID.test(to)) {
    return;
  }
  try {
    if (from !== "" && (isBlocked(nk, to, from) || readList(nk, to, "mutes").indexOf(from) >= 0)) {
      return;
    }
    const now = socNow();
    const silent = socDndActive(nk, to);
    socUpdate(nk, [{ userId: to, key: "notifications", edit: function (v) {
      let items: any[] = socItems(v).filter(function (it: any) { return now - Number(it.at) < NOTIFY_DAYS_MS; });
      if (type === "message") {
        // Group: one unread "message" notification per sender, counting up.
        for (let i = 0; i < items.length; i++) {
          if (items[i].type === "message" && items[i].from === from && !items[i].read) {
            items[i].at = now;
            items[i].data = { count: Number((items[i].data || {}).count || 1) + 1 };
            v.items = items;
            return;
          }
        }
      }
      const item: { [key: string]: any } = { id: nk.uuidv4(), type: type, from: from, at: now, read: false, data: data };
      if (silent) {
        item.silent = true;                 // B-24: do-not-disturb / quiet hours: shown without sound
      }
      items.push(item);
      while (items.length > NOTIFY_KEEP) {
        items.shift();
      }
      v.items = items;
    } }]);
    socPushSend(nk, null, socRequestEnv(), to, type, from, silent);   // B-37: only when switched on and opted in
  } catch (e) {
    // e.g. the receiver deleted their account a moment ago: nothing to notify
  }
}

// The notifications `me` may see now: fresh, and not from someone blocked or deleted since.
function socVisibleNotifications(nk: nkruntime.Nakama, me: string): { items: any[]; profiles: { [id: string]: any } } {
  const now = socNow();
  const all = socItems(socRead(nk, me, "notifications")).filter(function (it: any) { return now - Number(it.at) < NOTIFY_DAYS_MS; });
  const senders: string[] = [];
  for (let i = 0; i < all.length; i++) {
    if (all[i].from && senders.indexOf(all[i].from) < 0) {
      senders.push(all[i].from);
    }
  }
  const profiles = socProfiles(nk, senders);
  const items = all.filter(function (it: any) {
    if (!it.from) {
      return true;
    }
    return profiles[it.from] !== undefined && !isBlocked(nk, me, it.from);
  });
  return { items: items, profiles: profiles };
}

function rpcNotificationsList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const seen = socVisibleNotifications(nk, me);
  const groups: { [type: string]: number } = {};
  let unread = 0;
  const out = seen.items.slice().reverse().map(function (it: any) {
    if (!it.read) {
      unread++;
      groups[it.type] = (groups[it.type] || 0) + 1;
    }
    const n: { [key: string]: any } = { id: it.id, type: it.type, at: it.at, read: it.read === true, data: it.data || {},
      silent: it.silent === true };
    if (it.from) {
      n.from = socPerson(it.from, seen.profiles[it.from]);
    }
    return n;
  });
  return JSON.stringify({ items: out, unread: unread, groups: groups });
}

function rpcNotificationsRead(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const req = parseJson(payload);
  const all = req.all === true;
  const ids: string[] = socIsArray(req.ids) ? req.ids.slice(0, NOTIFY_KEEP).map(function (x: any) { return String(x); }) : [];
  if (!all && ids.length === 0) {
    throw socError("Nothing to mark as read.", 3);
  }
  socUpdate(nk, [{ userId: me, key: "notifications", edit: function (v) {
    v.items = socItems(v).map(function (it: any) {
      if (all || ids.indexOf(String(it.id)) >= 0) {
        it.read = true;
      }
      return it;
    });
  } }]);
  const left = socVisibleNotifications(nk, me).items.filter(function (it: any) { return !it.read; }).length;
  return JSON.stringify({ ok: true, unread: left });
}

// Removes every notification `owner` has from `from` (connection removed or blocked, account deleted).
function socScrubNotifications(nk: nkruntime.Nakama, owner: string, from: string): void {
  socEditIfExists(nk, owner, "notifications", function (v) {
    v.items = socItems(v).filter(function (it: any) { return it.from !== from; });
  });
}
