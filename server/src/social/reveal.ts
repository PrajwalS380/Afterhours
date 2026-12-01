// Slow Reveal engine and number sharing (Agent B task B-13: TRU-005, TRU-006, TRU-008, PHN-007). Decision D-122.
//
//   identity_set {first_name}          → {ok}           stored privately; only this engine shows it (from Level 2)
//   reveal_set {with, level}            → {ok, level, mine, pending}   raise = ask; lower = instant for both
//   reveal_get {with}                   → {level, mine, theirs_waiting, capped_by?, unlocked: {...}, first_name?, number?}
//   numbers_request {with}              → {ok}           Level 5 only; the other is asked (silent decline, 30-day wait)
//   numbers_respond {with, accept}      → {ok}
//   numbers_share {with, number, confirm: true} → {ok}   after both agreed; confirm = "I understand this can't be taken back"
//   numbers_hide {with}                 → {ok}           hides THEIR number from your own view
// Server code: socNumbersShared(nk, a, b) — both agreed to share numbers (the chat contact shield, B-12).
//
// Levels (social-systems.md): 1 avatar + username + chat · 2 first name + voice calls · 3 real photo (both verified)
// · 4 avatar video, then real video · 5 phone numbers. Each player keeps the highest level they WANT with each
// connection; the level that applies is the LOWER of the two, so raising needs both and lowering is instant.
// The server also caps it: Level 3+ needs both selfie-verified (Stage 3), Level 5 needs both at Trust Level 5.
// Photos (TRU-007) need file storage, which may cost money: not built here (owner decision).
//
// Storage (server-only): social/<me>/identity {first_name}
//                        social/<me>/reveal {pairs: {other: {want, num?: {state, by, at}, cool?: until, hide?: bool}}}
//                        social/<me>/shared_numbers {other: "+91…"}   my number, kept only for the person I shared it with

const REVEAL_MAX = 5;
const NUM_REQUEST_MS = 72 * 60 * 60 * 1000;
const NUM_COOLDOWN_MS = 30 * SOC_DAY_MS;

function socRevealPair(nk: nkruntime.Nakama, me: string, other: string): { [key: string]: any } {
  return (socRead(nk, me, "reveal").pairs || {})[other] || {};
}

// The level that applies between a and b, and why it's lower than both want (if it is).
function socRevealLevel(nk: nkruntime.Nakama, a: string, b: string): { level: number; cap: string } {
  if (isBlocked(nk, a, b) || !socAreConnected(nk, a, b)) {
    return { level: 0, cap: "" };
  }
  const wantA = Math.max(1, Number(socRevealPair(nk, a, b).want || 1));
  const wantB = Math.max(1, Number(socRevealPair(nk, b, a).want || 1));
  let level = Math.min(wantA, wantB);
  let cap = "";
  if (level >= 3) {
    const verified = socRead(nk, a, "verification").selfie === true && socRead(nk, b, "verification").selfie === true;
    if (!verified) {
      level = 2;
      cap = "verification";
    }
  }
  if (level >= 5 && (socTrustLevel(nk, a) < 5 || socTrustLevel(nk, b) < 5)) {
    level = 4;
    cap = "trust_level";
  }
  return { level: level, cap: cap };
}

function socRevealOther(ctx: nkruntime.Context, nk: nkruntime.Nakama, payload: string): { me: string; other: string } {
  const me = requireUser(ctx);
  socRequireReady(nk, me);   // B-0: account gate
  const other = socUserIdFrom(parseJson(payload), "with");
  if (other === "" || other === me) {
    throw socError("Unknown player.", 3);
  }
  if (isBlocked(nk, me, other) || !socAreConnected(nk, me, other)) {
    throw socError("Only your connections.", 7);
  }
  return { me: me, other: other };
}

function rpcIdentitySet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = requireUser(ctx);
  socRequireReady(nk, me);   // B-0: a first name is only for revealing to connections
  const name = String(parseJson(payload).first_name || "").replace(/^\s+|\s+$/g, "");
  // Letters (any script), spaces, apostrophes and hyphens; no digits or symbols (no numbers or handles hidden inside).
  if (name.length > 20 || /[0-9@#$%^&*()_+=\[\]{};:"\\|,.<>\/?!~`]/.test(name)) {
    throw socError("Use up to 20 letters.", 3);
  }
  const check = safetyCheck(name, { shieldContacts: true, filter: "strict" });
  if (check.contactHidden || check.masked.length > 0 || check.review.length > 0) {
    throw socError("That name isn't allowed.", 7);
  }
  socWrite(nk, me, "identity", { first_name: name });
  return JSON.stringify({ ok: true });
}

function rpcRevealSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socRevealOther(ctx, nk, payload);
  const want = Number(parseJson(payload).level);
  if (!(want >= 1 && want <= REVEAL_MAX) || Math.floor(want) !== want) {
    throw socError("Pick a level from 1 to 5.", 3);
  }
  socRequireNoBan(nk, p.me, "dating");   // B-11: a dating ban also stops reveals
  const before = socRevealLevel(nk, p.me, p.other).level;
  const mine = Math.max(1, Number(socRevealPair(nk, p.me, p.other).want || 1));
  socUpdate(nk, [{ userId: p.me, key: "reveal", edit: function (v) {
    v.pairs = v.pairs || {};
    const pair = v.pairs[p.other] || {};
    pair.want = want;
    if (want < 5) {
      delete pair.num;   // leaving Level 5 cancels any number-sharing agreement
    }
    v.pairs[p.other] = pair;
  } }]);
  if (want < 5) {
    socEditIfExists(nk, p.other, "reveal", function (v) { if (v.pairs && v.pairs[p.me]) { delete v.pairs[p.me].num; } });
  }
  const now = socRevealLevel(nk, p.me, p.other).level;
  if (want > mine && want > now) {
    socNotify(nk, p.other, "reveal_request", p.me, { level: want });   // asking; lowering is never announced
  }
  return JSON.stringify({ ok: true, level: now, mine: want, pending: want > now, was: before });
}

function rpcRevealGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socRevealOther(ctx, nk, payload);
  const r = socRevealLevel(nk, p.me, p.other);
  const mine = Math.max(1, Number(socRevealPair(nk, p.me, p.other).want || 1));
  const theirs = Math.max(1, Number(socRevealPair(nk, p.other, p.me).want || 1));
  const verifiedBoth = r.level >= 3;
  const out: { [key: string]: any } = {
    level: r.level, mine: mine, theirs_waiting: theirs > mine,   // they asked for more than you agreed to
    unlocked: {
      chat: r.level >= 1, first_name: r.level >= 2, voice_calls: r.level >= 2, photo: r.level >= 3,
      avatar_video: r.level >= 4,
      real_video: r.level >= 4 && verifiedBoth && socTrustLevel(nk, p.me) >= 3 && socTrustLevel(nk, p.other) >= 3,
      numbers: r.level >= 5,
    },
  };
  if (r.cap !== "") {
    out.capped_by = r.cap;
  }
  if (r.level >= 2) {
    const fn = String(socRead(nk, p.other, "identity").first_name || "");
    if (fn !== "") {
      out.first_name = fn;
    }
  }
  if (r.level >= 5 && socNumbersShared(nk, p.me, p.other) && socRevealPair(nk, p.me, p.other).hide !== true) {
    const num = String((socRead(nk, p.other, "shared_numbers") || {})[p.me] || "");
    if (num !== "") {
      out.number = num;
    }
  }
  const num = socRevealPair(nk, p.me, p.other).num;
  if (num && num.state === "asked" && num.by === p.other && socNow() - Number(num.at) < NUM_REQUEST_MS) {
    out.numbers_asked = true;   // they asked to share numbers
  }
  return JSON.stringify(out);
}

// ---------------------------------------------------------------- numbers (PHN-007)

function socNumbersShared(nk: nkruntime.Nakama, a: string, b: string): boolean {
  const pa = socRevealPair(nk, a, b).num;
  const pb = socRevealPair(nk, b, a).num;
  return !!pa && !!pb && pa.state === "agreed" && pb.state === "agreed";
}

function rpcNumbersRequest(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socRevealOther(ctx, nk, payload);
  if (socRevealLevel(nk, p.me, p.other).level < 5) {
    throw socError("Numbers can be shared only at reveal level 5.", 7);
  }
  const now = socNow();
  const mine = socRevealPair(nk, p.me, p.other);
  if (mine.num && (mine.num.state === "agreed" || (mine.num.state === "asked" && now - Number(mine.num.at) < NUM_REQUEST_MS))) {
    throw socError(mine.num.state === "agreed" ? "You both agreed already." : "You've already asked.", 7);
  }
  if (Number(mine.cool || 0) > now) {
    throw socError("You can't ask again yet.", 8);
  }
  const edit = function (v: { [key: string]: any }, other: string) {
    v.pairs = v.pairs || {};
    const pair = v.pairs[other] || { want: 5 };
    pair.num = { state: "asked", by: p.me, at: now };
    v.pairs[other] = pair;
  };
  socUpdate(nk, [
    { userId: p.me, key: "reveal", edit: function (v) {
      edit(v, p.other);
      v.pairs[p.other].cool = now + NUM_REQUEST_MS + NUM_COOLDOWN_MS;   // a "no" (or no answer) → 30 days after it runs out
    } },
    { userId: p.other, key: "reveal", edit: function (v) { edit(v, p.me); } },
  ]);
  socNotify(nk, p.other, "numbers_request", p.me, {});
  return JSON.stringify({ ok: true });
}

function rpcNumbersRespond(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socRevealOther(ctx, nk, payload);
  const num = socRevealPair(nk, p.me, p.other).num;
  const now = socNow();
  if (!num || num.state !== "asked" || num.by !== p.other || now - Number(num.at) >= NUM_REQUEST_MS) {
    throw socError("This request has expired.", 5);
  }
  if (parseJson(payload).accept === true && socRevealLevel(nk, p.me, p.other).level >= 5) {
    socUpdate(nk, [
      { userId: p.me, key: "reveal", edit: function (v) { v.pairs[p.other].num = { state: "agreed", by: p.other, at: now }; } },
      { userId: p.other, key: "reveal", edit: function (v) {
        v.pairs = v.pairs || {};
        v.pairs[p.me] = v.pairs[p.me] || { want: 5 };
        v.pairs[p.me].num = { state: "agreed", by: p.other, at: now };
        delete v.pairs[p.me].cool;
      } },
    ]);
  } else {
    // Silent decline: only my side forgets it; the asker keeps seeing "asked" until it runs out, then waits 30 days.
    socUpdate(nk, [{ userId: p.me, key: "reveal", edit: function (v) { delete v.pairs[p.other].num; } }]);
  }
  return JSON.stringify({ ok: true });
}

function rpcNumbersShare(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socRevealOther(ctx, nk, payload);
  const req = parseJson(payload);
  if (req.confirm !== true) {
    throw socError("Once shared, your number can't be taken back. Confirm to continue.", 3);
  }
  if (socRevealLevel(nk, p.me, p.other).level < 5 || !socNumbersShared(nk, p.me, p.other)) {
    throw socError("You both need to agree first.", 7);
  }
  const number = String(req.number || "").replace(/[\s\-()]/g, "");
  if (!/^\+?[0-9]{10,15}$/.test(number)) {
    throw socError("Enter a phone number with 10 to 15 digits.", 3);
  }
  socUpdate(nk, [{ userId: p.me, key: "shared_numbers", edit: function (v) { v[p.other] = number; } }]);
  return JSON.stringify({ ok: true });
}

function rpcNumbersHide(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const p = socRevealOther(ctx, nk, payload);
  socUpdate(nk, [{ userId: p.me, key: "reveal", edit: function (v) {
    v.pairs = v.pairs || {};
    v.pairs[p.other] = v.pairs[p.other] || { want: 1 };
    v.pairs[p.other].hide = true;
  } }]);
  return JSON.stringify({ ok: true });
}

// Forgets everything revealed between a and b (connection removed or blocked, account deleted).
function socRevealForget(nk: nkruntime.Nakama, a: string, b: string): void {
  socEditIfExists(nk, a, "reveal", function (v) { if (v.pairs) { delete v.pairs[b]; } });
  socEditIfExists(nk, b, "reveal", function (v) { if (v.pairs) { delete v.pairs[a]; } });
  socEditIfExists(nk, a, "shared_numbers", function (v) { delete v[b]; });
  socEditIfExists(nk, b, "shared_numbers", function (v) { delete v[a]; });
}
