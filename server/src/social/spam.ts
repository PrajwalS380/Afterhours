// Chat spam and broadcast detection (Agent B task B-38, SAF-007). Decision D-148.
//
// Checked on every chat message (chat_send, B-6), BEFORE it is stored:
//   • broadcast:   the same or nearly the same text (letters only, case and spacing ignored; 20+ letters, so
//                  "good game" to five teammates is fine) sent to 5 or more different people within an hour;
//   • link_number: messages with a link or an Indian mobile number sent to 3 or more different people within an hour;
//   • new_account: an account less than 3 days old writing to 8 or more different people in a day.
// When one fires, the sender is slowed down: at most 1 message a minute for the next hour ("Slow down a little."),
// and ONE report a day goes to the moderators' queue (category "spam", with the signal, never the full chat).
// No automatic bans. Numbers are tunable in remote config `spam` (clamped).

const SPAM_WINDOW_MS = 60 * 60 * 1000;
const SPAM_KEEP = 200;
const SPAM_SLOW_MS = 60 * 60 * 1000;

// Letters only, lower case: "Hey!! check THIS out 😊" and "hey check this out" are the same broadcast.
function socSpamFingerprint(text: string): string {
  return String(text).toLowerCase().replace(/[^a-zऀ-ॿ]/g, "").substring(0, 120);
}

function socHasLinkOrNumber(text: string): boolean {
  // Numbers: only what looks like an Indian mobile (10 digits starting 6–9, maybe after +91 / 91 / 0), so clue
  // codes like "3172 9981 04" or scores never count (The Drift note, B-38).
  const digits = String(text).replace(/(\d)[\s\-](?=\d)/g, "$1");
  return /(https?:\/\/|www\.|\b[a-z0-9-]+\.(com|in|net|org|me|ly|io|xyz|co)\b|t\.me\/|wa\.me\/)/i.test(text) ||
    /(^|[^\d])(\+?91|0)?[6-9]\d{9}([^\d]|$)/.test(digits);
}

function socSpamRules(nk: nkruntime.Nakama): { broadcast: number; links: number; fresh: number; freshDays: number } {
  const o = socTuneObj(socTuning(nk).spam);
  return { broadcast: socTuneNum(o.broadcast_people, 5, 2, 50), links: socTuneNum(o.link_people, 3, 2, 50),
    fresh: socTuneNum(o.new_account_people, 8, 3, 100), freshDays: socTuneNum(o.new_account_days, 3, 1, 30) };
}

// Called by chat_send before the message is stored. Throws "Slow down a little." while a sender is slowed down.
function socSpamCheck(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, me: string, to: string, text: string, now: number): void {
  const rules = socSpamRules(nk);
  const fp = socSpamFingerprint(text);
  const link = socHasLinkOrNumber(text);
  let slowUntil = 0;
  let lastSent = 0;
  const signals: string[] = [];
  socUpdate(nk, [{ userId: me, key: "spam_watch", edit: function (v) {
    signals.length = 0;
    const items: any[] = socItems(v).filter(function (it: any) { return now - Number(it.at) < SOC_DAY_MS; });
    slowUntil = Number(v.slow_until || 0);
    lastSent = Number(v.last_at || 0);
    const hour = items.filter(function (it: any) { return now - Number(it.at) < SPAM_WINDOW_MS; });
    const people = function (list: any[]) {
      const seen: string[] = [];
      list.forEach(function (it: any) { if (seen.indexOf(it.to) < 0) { seen.push(it.to); } });
      return seen.length;
    };
    const withThis = hour.concat([{ to: to, fp: fp, link: link, at: now }]);
    // Only longer texts count as a broadcast: "good game" to five teammates is normal.
    if (fp.length >= 20 && people(withThis.filter(function (it: any) { return it.fp === fp; })) >= rules.broadcast) {
      signals.push("broadcast");
    }
    if (link && people(withThis.filter(function (it: any) { return it.link === true; })) >= rules.links) {
      signals.push("link_number");
    }
    const joined = Number(socRead(nk, me, "profile").joinedAt || now);
    if (now - joined < rules.freshDays * SOC_DAY_MS && people(items.concat([{ to: to, at: now }])) >= rules.fresh) {
      signals.push("new_account");
    }
    if (signals.length > 0 && slowUntil <= now) {
      v.slow_until = now + SPAM_SLOW_MS;
    }
    v.items = items.concat([{ to: to, fp: fp, link: link, at: now }]).slice(-SPAM_KEEP);
  } }]);
  // While slowed down: one message a minute.
  if (slowUntil > now && now - lastSent < 60 * 1000) {
    throw socError("Slow down a little.", 8);
  }
  socUpdate(nk, [{ userId: me, key: "spam_watch", edit: function (v) { v.last_at = now; } }]);
  if (signals.length > 0) {
    socSpamReport(nk, logger, me, signals, now);
  }
}

// One moderator report a day per sender; only the signal and counts, never the whole conversation.
function socSpamReport(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, me: string, signals: string[], now: number): void {
  let fresh = false;
  socUpdate(nk, [{ userId: me, key: "spam_watch", edit: function (v) {
    fresh = now - Number(v.reported_at || 0) >= SOC_DAY_MS;
    if (fresh) {
      v.reported_at = now;
    }
  } }]);
  if (!fresh) {
    return;
  }
  const id = nk.uuidv4();
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
    id: id, reporter: "system", target: me, category: "spam", priority: "normal", matchId: "",
    note: "Automatic: chat " + signals.join(", "), source: "chat", createdAt: now, status: "open",
  } }]);
  if (logger) {
    logger.info("spam signal reported");          // no ids or text in logs
  }
}
