// Account gate (Lead): 18+ age confirmation (ACC-004) and consent records (ACC-005).
// Nothing social or online works until both are done; accountReady() is the single check.
//
//   account_status            → {adult, blocked_until?, consent_ok, optional: {analytics, marketing}, versions}
//   age_confirm {dob}         → {ok, adult} ("YYYY-MM-DD"; under 18 → blocked for a while, birth date not kept)
//   consent_set {terms, privacy, guidelines, analytics, marketing} → {ok}
//
// Storage: account/<user>/gate = {adult, dob?, ageAt?, blockedUntil?, consent: {...}}, readable by the server only.

const ACCOUNT = "account";
const UNDERAGE_COOLDOWN_MS = 30 * 24 * 60 * 60 * 1000;   // D-46: no retry with another date for 30 days
// Current versions of the documents the player agrees to. Bump one → everyone is asked again.
const CONSENT_VERSIONS: { [doc: string]: string } = { terms: "2026-12-01", privacy: "2026-12-01", guidelines: "2026-12-01" };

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
  if (gate.blockedUntil && Number(gate.blockedUntil) > Date.now()) {
    out.blocked_until = Number(gate.blockedUntil);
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

function rpcAgeConfirm(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);   // B-30: answers in the player's language
  const gate = accountGate(nk, me);
  const now = Date.now();
  if (gate.adult === true) {
    throw socError("Your date of birth is already set and can't be changed.", 9);
  }
  if (gate.blockedUntil && Number(gate.blockedUntil) > now) {
    throw socError("AFTERHOURS is for adults (18+). You can't try again for a while.", 7);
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
    logger.info("Age gate: account blocked as under 18 (attempt %s).", String(gate.underageAttempts));
    return JSON.stringify({ ok: true, adult: false, blocked_until: gate.blockedUntil });
  }
  gate.adult = true;
  gate.dob = dob;          // kept (server only): can't be changed, and later checked against age estimation (SAF-008)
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
  writeAccountGate(nk, me, gate);
  return JSON.stringify({ ok: true });
}
