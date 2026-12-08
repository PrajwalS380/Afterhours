// Text chat between connections (Agent B task B-6: PHN-002, PHN-003; SAF-004/005/006 wiring, D-44).
// Decisions: D-110 (chat rules), D-111 (team chat rule for strangers in a match).
//
// RPCs (signed-in players):
//   chat_send {to, text}         → {ok, message: {id, at}}
//   chat_history {with, before?} → {messages: [{id, from_me, text, at, warning?}], their_read_at, more}
//                                  (newest last, 50 per page; also marks the thread read)
//   chat_threads                 → {threads: [{with: {user_id, username, avatar_id}, last_at, last_text, unread}]}
// Pure function for the Lead: teamChatAllowed(text) → {allowed, text, reasons}   (in-match chat between strangers)
//
// Rules in plain words:
// - Only mutual connections can chat; blocked pairs can't send or read; banned features come with B-11.
// - The server keeps the original text privately (moderator evidence) and filters it for each READER at read time,
//   with the reader's own filter (privacy setting chat_filter: off / standard / strict). Contact details stay hidden
//   unless both are Trust Level 5 and both agreed to share numbers (socContactsAllowed, B-12/B-13).
//   The sender sees their own words.
// - Money-request messages carry warning "scam" for the receiver (the app shows a banner with a report shortcut).
// - Threats, sexual harassment, underage hints and scams are copied to the moderator queue as evidence.
// - If the receiver muted the sender, messages still arrive but don't count as unread (no nagging).
// - Chats live while the connection exists: removing the connection or deleting the account deletes them.
//
// Storage:
//   chat/<system>/<a>_<b> {msgs: [{id, from, text, at, scam: [...], review: [...]}], read: {userId: at}}  ≤ 200 messages
//   social/<user>/threads {items: {otherId: {at, unread}}}

const CHAT = "chat";
const CHAT_MAX_LEN = 500;
const CHAT_KEEP = 200;                       // messages kept per pair (oldest dropped)
const CHAT_PAGE = 50;
const CHAT_PER_MINUTE = 20;
const CHAT_PER_DAY = 500;
const TEAM_CHAT_MAX_LEN = 120;
const AUTO_REPORT_GAP_MS = 60 * 60 * 1000;   // at most one automatic report per sender, category and hour
// Review reasons from the safety check → report category in the moderator queue. "age_check" ("how old are you")
// is normal talk on its own, so it isn't queued.
const REVIEW_TO_REPORT: { [reason: string]: string } = {
  threat: "harassment", sexual: "sexual_content", underage: "underage", scam: "scam",
};

function socPairKey(a: string, b: string): string {
  return a < b ? a + "_" + b : b + "_" + a;
}

function rpcChatSend(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const req = parseJson(payload);
  const to = socUserIdFrom(req, "to");
  if (to === "" || to === me) {
    throw socError("Unknown player.", 3);
  }
  const text = String(req.text === undefined || req.text === null ? "" : req.text).replace(/^\s+|\s+$/g, "");
  if (text === "") {
    throw socError("Type a message.", 3);
  }
  if (text.length > CHAT_MAX_LEN) {
    throw socError("Messages can be up to " + CHAT_MAX_LEN + " characters.", 3);
  }
  if (isBlocked(nk, me, to) || !socAreConnected(nk, me, to)) {
    throw socError("You can only message your connections.", 7);   // same answer when blocked: nothing to learn
  }
  socRequireNoBan(nk, me, "chat");   // B-11
  socRateLimit(nk, me, "chat_minute", CHAT_PER_MINUTE, 60 * 1000, "Slow down a little.");
  socRateLimit(nk, me, "chat_day", CHAT_PER_DAY, SOC_DAY_MS, "You've sent a lot of messages today.");

  const now = socNow();
  socSpamCheck(nk, logger, me, to, text, now);   // B-38: broadcasts, link/number spam, new accounts writing to many
  socFirstMessageCap(nk, me, to, now);           // SAF-007: new conversations nobody answered yet (after the spam check, so it still flags)
  const check = safetyCheck(text, { shieldContacts: true, filter: "standard" });
  const id = nk.uuidv4();
  const muted = readList(nk, to, "mutes").indexOf(me) >= 0;
  const key = socPairKey(me, to);
  socUpdate(nk, [
    { collection: CHAT, userId: SYSTEM_USER, key: key, edit: function (v) {
      const msgs: any[] = socIsArray(v.msgs) ? v.msgs : [];
      msgs.push({ id: id, from: me, text: text, at: now, scam: check.scam, review: check.review });
      v.msgs = msgs.slice(-CHAT_KEEP);
      v.read = v.read || {};
      v.read[me] = now;           // you've obviously read up to your own message
    } },
    { userId: to, key: "threads", edit: function (v) {
      v.items = v.items || {};
      const t = v.items[me] || { at: 0, unread: 0 };
      t.at = now;
      t.unread = Number(t.unread || 0) + (muted ? 0 : 1);
      v.items[me] = t;
    } },
    { userId: me, key: "threads", edit: function (v) {
      v.items = v.items || {};
      const t = v.items[to] || { at: 0, unread: 0 };
      t.at = now;
      v.items[to] = t;
    } },
  ]);
  socAutoReport(nk, logger, me, to, check.review, text, now);
  socNotify(nk, to, "message", me, { count: 1 });   // B-7: one per sender, grouped; never for muted senders
  return JSON.stringify({ ok: true, message: { id: id, at: now } });
}

// Copies a flagged message into the moderator queue (same format as report_player in safety.ts), at most once per
// sender, category and hour. The text is kept as evidence (server-only); nothing is logged.
function socAutoReport(nk: nkruntime.Nakama, logger: nkruntime.Logger, from: string, to: string, review: string[],
                       text: string, now: number): void {
  const cats: string[] = [];
  for (let i = 0; i < review.length; i++) {
    const c = REVIEW_TO_REPORT[review[i]];
    if (c && cats.indexOf(c) < 0) {
      cats.push(c);
    }
  }
  if (cats.length === 0) {
    return;
  }
  const log = socRead(nk, from, "auto_reports");
  const recent: any[] = socItems(log).filter(function (r: any) { return now - Number(r.at) < AUTO_REPORT_GAP_MS; });
  const writes: nkruntime.StorageWriteRequest[] = [];
  for (let i = 0; i < cats.length; i++) {
    const cat = cats[i];
    if (recent.filter(function (r: any) { return r.cat === cat; }).length > 0) {
      continue;
    }
    const id = nk.uuidv4();
    writes.push({ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
      id: id, reporter: "system", target: from, category: cat, priority: cat === "underage" ? "urgent" : "normal",
      matchId: "", note: "Automatic: flagged chat message", source: "chat", other: to,
      evidence: { text: text.substring(0, CHAT_MAX_LEN), at: now }, createdAt: now, status: "open",
    } });
    recent.push({ cat: cat, at: now });
    if (cat === "underage") {
      logger.warn("URGENT automatic report (underage hint in chat) — review within the fast-path time limit");
      socUnderageSignal(nk, from, "system", id);   // SAF-013: they said it themselves → social features paused (B-11)
    }
  }
  if (writes.length > 0) {
    nk.storageWrite(writes);
    socWrite(nk, from, "auto_reports", { items: recent });
  }
}

// One message as `viewer` sees it: own messages as written; others' through the viewer's filter, and the contact
// shield unless `contactsOk` (both Level 5 and both agreed to share numbers, B-12/B-13).
function socShowMessage(m: any, viewer: string, filter: string, contactsOk?: boolean): { [key: string]: any } {
  const mine = m.from === viewer;
  const out: { [key: string]: any } = { id: m.id, from_me: mine, at: m.at };
  if (mine) {
    out.text = m.text;
    return out;
  }
  const shown = safetyCheck(String(m.text), { shieldContacts: contactsOk !== true, filter: filter });
  out.text = shown.text;
  if (socIsArray(m.scam) && m.scam.length > 0) {
    out.warning = "scam";    // the app shows a "careful: money request" banner with a report shortcut (SAF-006)
  }
  return out;
}

function rpcChatHistory(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const req = parseJson(payload);
  const other = socUserIdFrom(req, "with");
  if (other === "" || other === me) {
    throw socError("Unknown player.", 3);
  }
  if (isBlocked(nk, me, other)) {
    return JSON.stringify({ messages: [], their_read_at: 0, more: false });
  }
  const key = socPairKey(me, other);
  const found = nk.storageRead([{ collection: CHAT, key: key, userId: SYSTEM_USER }]);
  const thread = found.length > 0 ? socPlain(found[0].value) : {};
  const all: any[] = socIsArray(thread.msgs) ? thread.msgs : [];
  const before = Number(req.before || 0);
  const older = before > 0 ? all.filter(function (m: any) { return Number(m.at) < before; }) : all;
  const page = older.slice(-CHAT_PAGE);
  const filter = socPrivacy(nk, me).chat_filter;
  const contactsOk = socContactsAllowed(nk, me, other);
  const now = socNow();
  if (all.length > 0 && before === 0) {
    socUpdate(nk, [
      { collection: CHAT, userId: SYSTEM_USER, key: key, edit: function (v) { v.read = v.read || {}; v.read[me] = now; } },
      { userId: me, key: "threads", edit: function (v) {
        v.items = v.items || {};
        if (v.items[other]) {
          v.items[other].unread = 0;
        }
      } },
    ]);
  }
  return JSON.stringify({
    messages: page.map(function (m: any) { return socShowMessage(m, me, filter, contactsOk); }),
    their_read_at: Number((thread.read || {})[other] || 0),
    more: older.length > page.length,
  });
}

function rpcChatThreads(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);   // B-0: account gate
  const items = socRead(nk, me, "threads").items || {};
  const ids: string[] = [];
  for (const id in items) {
    if (!isBlocked(nk, me, id)) {
      ids.push(id);
    }
  }
  ids.sort(function (a, b) { return Number(items[b].at) - Number(items[a].at); });
  const profiles = socProfiles(nk, ids);
  const filter = socPrivacy(nk, me).chat_filter;
  const found = ids.length > 0 ? nk.storageRead(ids.map(function (id) {
    return { collection: CHAT, key: socPairKey(me, id), userId: SYSTEM_USER };
  })) : [];
  const last: { [key: string]: any } = {};
  for (let i = 0; i < found.length; i++) {
    const msgs: any[] = socPlain(found[i].value).msgs || [];
    if (msgs.length > 0) {
      last[found[i].key] = msgs[msgs.length - 1];
    }
  }
  const threads = ids.map(function (id) {
    const m = last[socPairKey(me, id)];
    const shown = m ? socShowMessage(m, me, filter, socContactsAllowed(nk, me, id)) : null;
    return { with: socPerson(id, profiles[id]), last_at: Number(items[id].at || 0),
      last_text: shown ? String(shown.text).substring(0, 60) : "", unread: Number(items[id].unread || 0) };
  });
  return JSON.stringify({ threads: threads });
}

// Deletes the chat between a and b and both thread entries (connection removed, account deleted).
function socDeleteChat(nk: nkruntime.Nakama, a: string, b: string): void {
  nk.storageDelete([{ collection: CHAT, key: socPairKey(a, b), userId: SYSTEM_USER }]);
  socEditIfExists(nk, a, "threads", function (v) { if (v.items) { delete v.items[b]; } });
  socEditIfExists(nk, b, "threads", function (v) { if (v.items) { delete v.items[a]; } });
}

// ---------------------------------------------------------------- team chat between strangers (PHN-003, D-111)

// For in-match free text between players who aren't connections. Pure: the game server can call the same rules.
// Allowed: short, no threats / sexual harassment / underage hints / money requests. Contact details and masked
// words are hidden in the returned text. Not allowed → the message is dropped (the sender's app can say why).
function teamChatAllowed(raw: string): { allowed: boolean; text: string; reasons: string[] } {
  const text = String(raw || "").replace(/^\s+|\s+$/g, "");
  if (text === "") {
    return { allowed: false, text: "", reasons: ["empty"] };
  }
  if (text.length > TEAM_CHAT_MAX_LEN) {
    return { allowed: false, text: "", reasons: ["too_long"] };
  }
  const r = safetyCheck(text, { shieldContacts: true, filter: "standard" });
  const reasons: string[] = [];
  for (let i = 0; i < r.review.length; i++) {
    if (r.review[i] !== "age_check") {
      reasons.push(r.review[i]);
    }
  }
  for (let i = 0; i < r.scam.length; i++) {
    if (reasons.indexOf("scam") < 0) {
      reasons.push("scam");
    }
  }
  return reasons.length > 0 ? { allowed: false, text: "", reasons: reasons } : { allowed: true, text: r.text, reasons: [] };
}

// SAF-007 AC2/AC3 (D-1132): a message to someone who has never written back counts as opening a conversation. You
// can open at most socLimit("first_messages_per_day") different ones in 24 hours (20 at Trust Level 1; half at
// Level 0, more higher up); more messages to someone already counted today, or to anyone who has answered you, are
// never limited by this (the per-minute and per-day message caps still apply).
function socFirstMessageCap(nk: nkruntime.Nakama, me: string, to: string, now: number): void {
  const found = nk.storageRead([{ collection: CHAT, key: socPairKey(me, to), userId: SYSTEM_USER }]);
  const msgs: any[] = found.length > 0 && socIsArray((found[0].value as any).msgs) ? (found[0].value as any).msgs : [];
  for (let i = 0; i < msgs.length; i++) {
    if (msgs[i] && msgs[i].from === to) {
      return;                                    // they've written to me: a conversation, not an opener
    }
  }
  const limits = socRead(nk, me, "limits");
  const openers: any[] = (socIsArray(limits.first_msg) ? limits.first_msg : []).filter(function (o: any) {
    return o && now - Number(o.at) < SOC_DAY_MS;
  });
  if (openers.some(function (o: any) { return o.to === to; })) {
    return;
  }
  if (openers.length >= socLimit(nk, me, "first_messages_per_day")) {
    throw socError("You've started a lot of new conversations today. Wait for replies, or try again tomorrow.", 8);
  }
  openers.push({ to: to, at: now });
  limits.first_msg = openers;
  socWrite(nk, me, "limits", limits);
}

