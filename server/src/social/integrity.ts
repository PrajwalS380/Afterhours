// Vouch and Chemistry abuse checks (Agent B task B-29, trust integrity). Decision D-139.
//
// A vouch is flagged as suspicious when (checked when it's given):
//   • same_device  — the giver and the receiver have used the same phone (Nakama device ids; server-side only);
//   • ring         — they vouched for each other AND both play in a tiny closed circle (each has played with at most
//                    2 different people in the last 7 days);
//   • fresh_alt    — the giver's account is less than 3 days old and has only ever played with the receiver
//                    (a new account made to boost a main one).
// The numbers are tunable in remote config `integrity` {ring_circle_max: 1…5, fresh_days: 1…14}; a small closed beta
// has small circles, so they start cautious.
// A flagged vouch stops counting toward the receiver's Trust Level (B-12). The badge number stays as it is, and
// nobody is told who or why. Same-device pairs also earn no Chemistry. There are no automatic bans: moderators see
// a list and can clear a flag that turns out to be fine.
//
// Moderators (admins):
//   mod_trust_flags                                 → {flags: [{giver, receiver, reasons, at}]}   newest first
//   mod_trust_flag_clear {giver, receiver}          → {ok}

const TRUST_FLAGS = "trust_flags";
const TRUST_FLAGS_KEEP = 500;
const RING_CIRCLE_MAX = 2;
const FRESH_DAYS = 3;

// Device ids this account has signed in with (never shown to anyone). [] if unknown.
function socDevicesOf(nk: nkruntime.Nakama, userId: string): string[] {
  try {
    const acc: any = nk.accountGetId(userId);
    const devices = acc && socIsArray(acc.devices) ? acc.devices : [];
    return devices.map(function (d: any) { return String(d && d.id ? d.id : ""); }).filter(function (id: string) { return id !== ""; });
  } catch (e) {
    return [];
  }
}

function socSameDevice(nk: nkruntime.Nakama, a: string, b: string): boolean {
  const da = socDevicesOf(nk, a);
  if (da.length === 0) {
    return false;
  }
  const db = socDevicesOf(nk, b);
  return da.some(function (id) { return db.indexOf(id) >= 0; });
}

// How many different people this player played with in the last 7 days (B-3).
function socCircleSize(nk: nkruntime.Nakama, userId: string): number {
  const now = socNow();
  const seen: string[] = [];
  socItems(socRead(nk, userId, "recent")).forEach(function (r: any) {
    if (now - Number(r.at) < SOC_RECENT_MS && seen.indexOf(String(r.user)) < 0) {
      seen.push(String(r.user));
    }
  });
  return seen.length;
}

function socVouchedFor(nk: nkruntime.Nakama, giver: string, receiver: string): boolean {
  const g = socRead(nk, giver, "vouches_given");
  return (socIsArray(g.ever) && g.ever.indexOf(receiver) >= 0) ||
    socItems(g).some(function (v: any) { return v.to === receiver; });
}

// Reasons this vouch looks suspicious ([] = fine).
function socVouchSuspicion(nk: nkruntime.Nakama, giver: string, receiver: string): string[] {
  const reasons: string[] = [];
  if (socSameDevice(nk, giver, receiver)) {
    reasons.push("same_device");
  }
  const o = socTuneObj(socTuning(nk).integrity);
  const circleMax = socTuneNum(o.ring_circle_max, RING_CIRCLE_MAX, 1, 5);
  const giverCircle = socCircleSize(nk, giver);
  if (socVouchedFor(nk, receiver, giver) && giverCircle <= circleMax && socCircleSize(nk, receiver) <= circleMax) {
    reasons.push("ring");
  }
  const joined = Number(socRead(nk, giver, "profile").joinedAt || socNow());
  if (socNow() - joined < socTuneNum(o.fresh_days, FRESH_DAYS, 1, 14) * SOC_DAY_MS && giverCircle <= 1) {
    reasons.push("fresh_alt");
  }
  return reasons;
}

function socFlagVouch(nk: nkruntime.Nakama, giver: string, receiver: string, reasons: string[]): void {
  const now = socNow();
  socUpdate(nk, [
    { userId: receiver, key: "vouch_flags", edit: function (v) {
      v.givers = v.givers && typeof v.givers === "object" ? v.givers : {};
      v.givers[giver] = { reasons: reasons, at: now };
    } },
    { collection: TRUST_FLAGS, userId: SYSTEM_USER, key: "index", edit: function (v) {
      v.items = socItems(v).filter(function (it: any) { return !(it.giver === giver && it.receiver === receiver); })
        .concat([{ giver: giver, receiver: receiver, reasons: reasons, at: now }]).slice(-TRUST_FLAGS_KEEP);
    } },
  ]);
}

// Called by vouch_give (B-4) after a vouch is stored. Best effort: never breaks the vouch itself.
function socCheckVouch(nk: nkruntime.Nakama, giver: string, receiver: string): void {
  try {
    const reasons = socVouchSuspicion(nk, giver, receiver);
    if (reasons.length === 0) {
      return;
    }
    const cleared = function (g: string, r: string) {
      const c = socRead(nk, r, "vouch_flags").cleared;
      return socIsArray(c) && c.indexOf(g) >= 0;     // a moderator said this pair is fine
    };
    if (!cleared(giver, receiver)) {
      socFlagVouch(nk, giver, receiver, reasons);
    }
    if ((reasons.indexOf("ring") >= 0 || reasons.indexOf("same_device") >= 0) && !cleared(receiver, giver)) {
      socFlagVouch(nk, receiver, giver, reasons);   // the vouch the other way is part of the same ring
    }
  } catch (e) {
    // a check that fails never blocks the vouch
  }
}

// Givers whose vouches don't count toward this player's Trust Level.
function socFlaggedGivers(nk: nkruntime.Nakama, userId: string): string[] {
  const g = socRead(nk, userId, "vouch_flags").givers || {};
  const out: string[] = [];
  for (const id in g) {
    out.push(id);
  }
  return out;
}

function rpcModTrustFlags(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  const f = nk.storageRead([{ collection: TRUST_FLAGS, key: "index", userId: SYSTEM_USER }]);
  const items = f.length > 0 ? socItems(socPlain(f[0].value)) : [];
  return JSON.stringify({ flags: items.slice().reverse().slice(0, 200) });
}

function rpcModTrustFlagClear(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const giver = socUserIdFrom(req, "giver");
  const receiver = socUserIdFrom(req, "receiver");
  if (giver === "" || receiver === "") {
    throw socError("Unknown player.", 3);
  }
  socUpdate(nk, [
    { userId: receiver, key: "vouch_flags", edit: function (v) {
      if (v.givers) {
        delete v.givers[giver];
      }
      v.cleared = (socIsArray(v.cleared) ? v.cleared : []).concat([giver]).slice(-200);   // don't flag this pair again
    } },
    { collection: TRUST_FLAGS, userId: SYSTEM_USER, key: "index", edit: function (v) {
      v.items = socItems(v).filter(function (it: any) { return !(it.giver === giver && it.receiver === receiver); });
    } },
  ]);
  socAudit(nk, admin, "trust_flag_clear", { giver: giver, receiver: receiver });
  return JSON.stringify({ ok: true });
}

// Account deletion (B-5): the moderators' list forgets this player.
function socTrustFlagsForget(nk: nkruntime.Nakama, userId: string): void {
  socEditIfExistsIn(nk, TRUST_FLAGS, SYSTEM_USER, "index", function (v) {
    v.items = socItems(v).filter(function (it: any) { return it.giver !== userId && it.receiver !== userId; });
  });
}
