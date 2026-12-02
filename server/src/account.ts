// Account gate (Lead): 18+ age confirmation (ACC-004) and consent records (ACC-005).
// Nothing social or online works until both are done; accountReady() is the single check.
//
//   account_status            → {adult, blocked_until?, consent_ok, optional: {analytics, marketing}, versions}
//   age_confirm {dob}         → {ok, adult} ("YYYY-MM-DD"; under 18 → blocked for a while, birth date not kept)
//   consent_set {terms, privacy, guidelines, analytics, marketing} → {ok}
//
// Storage: account/<user>/gate = {adult, birthYm?, ageRule?, ageConfirmedAt?, blockedUntil?, consent: {...},
// consentLog: [...]}, readable by the server only.
//   • D-202: for adults only the year and month of birth are kept ("YYYY-MM"), never the day. Minors: nothing (D-46).
//   • DR-005: an under-18 answer also locks every device linked to the account for 30 days (keyed hash only,
//     socDeviceLockSet), so a reinstall or a new account on the same phone can't try again with another date.
//   • DR-005: at most AGE_TRIES_PER_DAY date answers per device per day (and per account), so dates can't be guessed.
//   • SAF-016: every consent change is appended to consentLog (what, which version, when); kept with the account.

const ACCOUNT = "account";
const UNDERAGE_COOLDOWN_MS = 30 * 24 * 60 * 60 * 1000;   // D-46: no retry with another date for 30 days
// Current versions of the documents the player agrees to. Bump one → everyone is asked again.
const CONSENT_VERSIONS: { [doc: string]: string } = { terms: "2026-12-01", privacy: "2026-12-01", guidelines: "2026-12-01" };
const AGE_RULE_VERSION = "18plus-2026-12";       // D-202: which age rule confirmed this adult
const AGE_TRIES_PER_DAY = 3;
const CONSENT_LOG_MAX = 100;
const AGE_TRIES = "age_tries";

// Device ids linked to this account (Nakama keeps them on the account). Empty if none or on error.
function accountDevices(nk: nkruntime.Nakama, userId: string): string[] {
  try {
    const acc: any = nk.accountGetId(userId);
    return ((acc && acc.devices) || []).map(function (d: any) { return String(d.id || ""); })
      .filter(function (id: string) { return id !== ""; });
  } catch (e) {
    return [];
  }
}

// Counts one date answer for the account and each of its devices today; false if any is over the daily limit.
function ageTryAllowed(nk: nkruntime.Nakama, userId: string, devices: string[], now: number): boolean {
  const day = new Date(now).toISOString().slice(0, 10);
  const keys = ["u|" + userId].concat(devices.map(function (d) { return "d|" + socDeviceHash(nk, d); }));
  const reads = keys.map(function (k) { return { collection: AGE_TRIES, key: k, userId: SYSTEM_USER }; });
  const got = nk.storageRead(reads);
  const count: { [key: string]: number } = {};
  for (let i = 0; i < got.length; i++) {
    const v: any = got[i].value || {};
    count[String(got[i].key || "")] = v.day === day ? Number(v.n || 0) : 0;
  }
  for (let i = 0; i < keys.length; i++) {
    if ((count[keys[i]] || 0) >= AGE_TRIES_PER_DAY) {
      return false;
    }
  }
  nk.storageWrite(keys.map(function (k) {
    return { collection: AGE_TRIES, key: k, userId: SYSTEM_USER, value: { day: day, n: (count[k] || 0) + 1 },
      permissionRead: 0, permissionWrite: 0 };
  }));
  return true;
}

// The longest under-18 lock on any of these devices, or 0.
function deviceLockUntil(nk: nkruntime.Nakama, devices: string[], now: number): number {
  let until = 0;
  for (let i = 0; i < devices.length; i++) {
    until = Math.max(until, socDeviceLockUntil(nk, devices[i], now));
  }
  return until;
}

function accountGate(nk: nkruntime.Nakama, userId: string): { [key: string]: any } {
  const found = nk.storageRead([{ collection: ACCOUNT, key: "gate", userId: userId }]);
  return found.length > 0 && found[0].value ? JSON.parse(JSON.stringify(found[0].value)) : {};
}

function writeAccountGate(nk: nkruntime.Nakama, userId: string, gate: { [key: string]: any }): void {
  nk.storageWrite([{ collection: ACCOUNT, key: "gate", userId: userId, value: gate, permissionRead: 0, permissionWrite: 0 }]);
}

function consentCurrent(gate: { [key: string]: any }): boolean {
  const c = gate.consent || {};
  for (const doc in CONSENT_VERSIONS) {
    if (!c[doc] || c[doc].version !== CONSENT_VERSIONS[doc]) {
      return false;
    }
  }
  return true;
}

// True when the player is a confirmed adult and has agreed to the current terms, privacy notice and rules.
function accountReady(nk: nkruntime.Nakama, userId: string): boolean {
  const gate = accountGate(nk, userId);
  return gate.adult === true && consentCurrent(gate) && socBetaOk(nk, userId);   // B-26: closed-beta invite code
}

function rpcAccountStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  const gate = accountGate(nk, me);
  const out: { [key: string]: any } = {
    adult: gate.adult === true, consent_ok: consentCurrent(gate), versions: CONSENT_VERSIONS,
    optional: { analytics: !!(gate.consent && gate.consent.analytics), marketing: !!(gate.consent && gate.consent.marketing) },
  };
  const blocked = Math.max(Number(gate.blockedUntil || 0), gate.adult === true ? 0 : deviceLockUntil(nk, accountDevices(nk, me), Date.now()));
  if (blocked > Date.now()) {
    out.blocked_until = blocked;
  }
  return JSON.stringify(out);
}

// Age from a "YYYY-MM-DD" birth date on a given day (UTC date parts; the 1-day timezone edge is harmless here).
function ageOn(dob: string, now: number): number {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(dob);
  if (!m) {
    return -1;
  }
  const y = Number(m[1]), mo = Number(m[2]), d = Number(m[3]);
  const check = new Date(Date.UTC(y, mo - 1, d));
  if (check.getUTCFullYear() !== y || check.getUTCMonth() !== mo - 1 || check.getUTCDate() !== d) {
    return -1;   // no such date (e.g. 31 Feb)
  }
  const today = new Date(now);
  let age = today.getUTCFullYear() - y;
  if (today.getUTCMonth() + 1 < mo || (today.getUTCMonth() + 1 === mo && today.getUTCDate() < d)) {
    age--;
  }
  return age;
}

// Age in whole years from the stored year + month of birth (D-202), counting the birthday as the 1st of that month.
// Only used for dating age ranges (PRO-004), where a few weeks don't matter; the 18+ check uses the full date
// at the moment it is entered. Old records with a full "dob" still work. -1 if unknown.
function accountAgeOf(nk: nkruntime.Nakama, userId: string, now: number): number {
  const found = nk.storageRead([{ collection: ACCOUNT, key: "gate", userId: userId }]);
  const gate: any = found.length > 0 ? found[0].value || {} : {};
  const ym = String(gate.birthYm || String(gate.dob || "").slice(0, 7));
  return /^\d{4}-\d{2}$/.test(ym) ? ageOn(ym + "-01", now) : -1;
}

function rpcAgeConfirm(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  const gate = accountGate(nk, me);
  const now = Date.now();
  if (gate.adult === true) {
    throw socError("Your date of birth is already set and can't be changed.", 9);
  }
  const devices = accountDevices(nk, me);
  if ((gate.blockedUntil && Number(gate.blockedUntil) > now) || deviceLockUntil(nk, devices, now) > 0) {
    throw socError("AFTERHOURS is for adults (18+). You can't try again for a while.", 7);
  }
  if (!ageTryAllowed(nk, me, devices, now)) {
    throw socError("Too many tries today. Please try again tomorrow.", 8);
  }
  const dob = String(parseJson(payload).dob || "");
  const age = ageOn(dob, now);
  if (age < 0 || age > 110) {
    throw socError("Please enter a real date of birth.", 3);
  }
  if (age < 18) {
    // Under 18: blocked with a cooldown; the birth date itself is not kept (it belongs to a minor).
    gate.blockedUntil = now + UNDERAGE_COOLDOWN_MS;
    gate.underageAttempts = Number(gate.underageAttempts || 0) + 1;
    writeAccountGate(nk, me, gate);
    for (let i = 0; i < devices.length; i++) {
      socDeviceLockSet(nk, devices[i], now);   // survives a reinstall or a new account on this phone (DR-005)
    }
    logger.info("Age gate: account blocked as under 18 (attempt %s).", String(gate.underageAttempts));
    return JSON.stringify({ ok: true, adult: false, blocked_until: gate.blockedUntil });
  }
  gate.adult = true;
  gate.birthYm = dob.slice(0, 7);   // D-202: year and month only (server only); never changed; SAF-008 checks it
  delete gate.dob;
  gate.ageRule = AGE_RULE_VERSION;
  gate.ageConfirmedAt = now;
  delete gate.blockedUntil;
  writeAccountGate(nk, me, gate);
  return JSON.stringify({ ok: true, adult: true });
}

function rpcConsentSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  const req = parseJson(payload);
  const gate = accountGate(nk, me);
  const now = Date.now();
  const consent: { [key: string]: any } = gate.consent || {};
  for (const doc in CONSENT_VERSIONS) {
    if (String(req[doc] || "") !== CONSENT_VERSIONS[doc]) {
      throw socError("Please accept the current terms, privacy notice and community rules to continue.", 3);
    }
    consent[doc] = { version: CONSENT_VERSIONS[doc], at: now };
  }
  consent.analytics = req.analytics === true;
  consent.marketing = req.marketing === true;
  consent.optionalAt = now;
  gate.consent = consent;
  const log: any[] = gate.consentLog || [];
  log.push({ at: now, terms: CONSENT_VERSIONS.terms, privacy: CONSENT_VERSIONS.privacy, guidelines: CONSENT_VERSIONS.guidelines,
    analytics: consent.analytics, marketing: consent.marketing });
  gate.consentLog = log.slice(-CONSENT_LOG_MAX);   // SAF-016: the history of what was agreed, and when
  writeAccountGate(nk, me, gate);
  return JSON.stringify({ ok: true });
}
