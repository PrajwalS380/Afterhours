// "Verify to use Dates" (SAF-008, PRO-004, decision D-1197). Lead-owned. SWITCHED OFF until the owner says yes.
//
// Two ways to pass, both off by default:
//   • a provider (selfie liveness + age estimate). Slot only: AH_VERIFY_PROVIDER names it once the owner picks one
//     (it may cost money, D-02). The provider's result arrives through verify_provider_result (servers only). We
//     keep the RESULT, never the selfie (AC3).
//   • manual review (AH_VERIFY_MANUAL=on). The player takes a selfie doing a random gesture (a simple liveness
//     check). A moderator looks at it and passes or fails it. The selfie is deleted the moment it is decided, and
//     in any case within 24 hours (verifySweep). Nothing else keeps it: no logs, no audit copy.
// Passing writes social/verification {selfie: true}, which Agent B's Dating, Reveal and meet-plan gates already read.
//
// RPCs (players):   verify_status → {available, method, state, gesture?, tries_left, retry_tips}
//                   verify_start → {gesture}               (manual only; the gesture is good for 10 minutes)
//                   verify_submit {image}                  (manual only; base64 JPEG, ≤ 300 KB) → {state: "pending"}
//                   verify_withdraw                        deletes a waiting selfie now
// RPCs (moderators): verify_review_list → {items: [{user_id, username, gesture, at, image}]}   oldest first
//                   verify_review_decide {user_id, pass, reason}
// RPC (servers):    verify_provider_result {user_id, pass, band}

const VERIFY = "verify";                  // per-user state, server-read only
const VERIFY_QUEUE = "verify_queue";      // waiting selfies, owned by the system user, key = user id
const VERIFY_KEEP_MS = 24 * 60 * 60 * 1000;
const VERIFY_GESTURE_MS = 10 * 60 * 1000;
const VERIFY_TRIES_PER_DAY = 3;
const VERIFY_MAX_IMAGE = 400000;          // base64 characters (~300 KB of JPEG)
const VERIFY_GESTURES = ["Hold up three fingers", "Touch your left ear", "Give a thumbs up", "Cover one eye with your hand",
  "Make a peace sign", "Point up with one finger", "Touch your chin"];
const VERIFY_REASONS = ["face_not_clear", "gesture_missing", "looks_under_18", "not_a_live_photo", "someone_else"];
const VERIFY_TIPS = ["Face a window or a lamp, not a light behind you.", "Hold the phone at eye level.",
  "Only you in the photo. No filters, masks or sunglasses."];

function verifyManualOn(ctx: nkruntime.Context): boolean {
  return String(ctx.env["AH_VERIFY_MANUAL"] || "") === "on";
}

function verifyProvider(ctx: nkruntime.Context): string {
  return String(ctx.env["AH_VERIFY_PROVIDER"] || "").trim();
}

function verifyRead(nk: nkruntime.Nakama, userId: string): { [key: string]: any } {
  const found = nk.storageRead([{ collection: VERIFY, key: "state", userId: userId }]);
  return found.length > 0 ? socPlain(found[0].value) : {};
}

function verifyWrite(nk: nkruntime.Nakama, userId: string, value: { [key: string]: any }): void {
  nk.storageWrite([{ collection: VERIFY, key: "state", userId: userId, value: value, permissionRead: 0, permissionWrite: 0 }]);
}

function verifyPassed(nk: nkruntime.Nakama, userId: string, method: string, band: string): void {
  socUpdate(nk, [{ userId: userId, key: "verification", edit: function (v) {
    v.selfie = true; v.at = socNow(); v.method = method; v.band = band;
  } }]);
}

// Deletes selfies older than 24 hours (the player can try again). Called by every verify RPC and by game-server
// heartbeats, so it runs even when nobody opens the review queue.
function verifySweep(nk: nkruntime.Nakama): number {
  const now = socNow();
  let removed = 0;
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 20; page++) {
    const res = nk.storageList(SYSTEM_USER, VERIFY_QUEUE, 100, cursor);
    const old = (res.objects || []).filter(function (o) { return now - Number(socPlain(o.value).at || 0) >= VERIFY_KEEP_MS; });
    if (old.length > 0) {
      nk.storageDelete(old.map(function (o) { return { collection: VERIFY_QUEUE, key: o.key, userId: SYSTEM_USER }; }));
      old.forEach(function (o) {
        const st = verifyRead(nk, o.key);
        if (st.state === "pending") {
          st.state = "expired";
          verifyWrite(nk, o.key, st);
        }
      });
      removed += old.length;
    }
    cursor = res.cursor || undefined;
    if (!cursor) {
      break;
    }
  }
  return removed;
}

function verifyTriesLeft(st: { [key: string]: any }): number {
  const now = socNow();
  const recent = (socIsArray(st.tries) ? st.tries : []).filter(function (t: number) { return now - Number(t) < VERIFY_KEEP_MS; });
  return Math.max(0, VERIFY_TRIES_PER_DAY - recent.length);
}

function rpcVerifyStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  verifySweep(nk);
  const st = verifyRead(nk, me);
  const passed = socRead(nk, me, "verification").selfie === true;
  const method = verifyProvider(ctx) !== "" ? "provider" : (verifyManualOn(ctx) ? "manual" : "");
  const fresh = st.gesture && socNow() - Number(st.gesture_at || 0) < VERIFY_GESTURE_MS;
  return JSON.stringify({
    available: method !== "", method: method, state: passed ? "passed" : String(st.state || "none"),
    reason: String(st.reason || ""), gesture: fresh ? String(st.gesture) : "", tries_left: verifyTriesLeft(st), retry_tips: VERIFY_TIPS,
  });
}

function rpcVerifyStart(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  if (!verifyManualOn(ctx)) {
    throw socError("Selfie checks aren't open yet.", 9);
  }
  if (socRead(nk, me, "verification").selfie === true) {
    throw socError("You're already verified.", 9);
  }
  const st = verifyRead(nk, me);
  if (st.state === "pending") {
    throw socError("Your selfie is waiting for a check. We'll tell you soon.", 9);
  }
  if (verifyTriesLeft(st) === 0) {
    throw socError("You've tried 3 times today. Try again tomorrow.", 8);
  }
  st.gesture = VERIFY_GESTURES[Math.floor(Math.random() * VERIFY_GESTURES.length)];
  st.gesture_at = socNow();
  verifyWrite(nk, me, st);
  return JSON.stringify({ gesture: st.gesture });
}

function rpcVerifySubmit(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  if (!verifyManualOn(ctx)) {
    throw socError("Selfie checks aren't open yet.", 9);
  }
  const st = verifyRead(nk, me);
  if (!st.gesture || socNow() - Number(st.gesture_at || 0) >= VERIFY_GESTURE_MS) {
    throw socError("That took too long. Start again for a new gesture.", 9);
  }
  if (verifyTriesLeft(st) === 0) {
    throw socError("You've tried 3 times today. Try again tomorrow.", 8);
  }
  const image = String(parseJson(payload).image || "");
  // A JPEG starts with FF D8 FF, which is "/9j/" in base64.
  if (image.indexOf("/9j/") !== 0 || image.length > VERIFY_MAX_IMAGE || !/^[A-Za-z0-9+/=]+$/.test(image)) {
    throw socError("That photo didn't work. Take it again.", 3);
  }
  const now = socNow();
  nk.storageWrite([{ collection: VERIFY_QUEUE, key: me, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: { at: now, gesture: st.gesture, image: image } }]);
  st.tries = (socIsArray(st.tries) ? st.tries : []).filter(function (t: number) { return now - Number(t) < VERIFY_KEEP_MS; }).concat([now]);
  st.state = "pending";
  st.reason = "";
  delete st.gesture;
  delete st.gesture_at;
  verifyWrite(nk, me, st);
  logger.info("verify_submit: one selfie waiting");   // telemetry: counts only
  return JSON.stringify({ state: "pending" });
}

function rpcVerifyWithdraw(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  verifyForget(nk, me);
  return JSON.stringify({ ok: true });
}

// Removes everything this feature holds about a player (withdraw, account deletion).
function verifyForget(nk: nkruntime.Nakama, userId: string): void {
  nk.storageDelete([{ collection: VERIFY_QUEUE, key: userId, userId: SYSTEM_USER }, { collection: VERIFY, key: "state", userId: userId }]);
}

function rpcVerifyReviewList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  verifySweep(nk);
  const res = nk.storageList(SYSTEM_USER, VERIFY_QUEUE, 100, undefined);
  const rows = (res.objects || []).map(function (o) { const v = socPlain(o.value); return { user_id: o.key, at: Number(v.at || 0), gesture: String(v.gesture || ""), image: String(v.image || "") }; });
  rows.sort(function (a, b) { return a.at - b.at; });
  const items = rows.slice(0, 10);
  const profiles = socProfiles(nk, items.map(function (r) { return r.user_id; }));
  return JSON.stringify({ items: items.map(function (r) {
    return { user_id: r.user_id, username: String((profiles[r.user_id] || {}).username || ""), at: r.at, gesture: r.gesture, image: r.image,
      keep_hours_left: Math.max(0, Math.ceil((VERIFY_KEEP_MS - (socNow() - r.at)) / 3600000)) };
  }), waiting: rows.length });
}

function rpcVerifyReviewDecide(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const user = socUserIdFrom(req, "user_id");
  const pass = req.pass === true;
  const reason = String(req.reason || "");
  if (user === "" || (!pass && VERIFY_REASONS.indexOf(reason) < 0)) {
    throw socError("Pick the player and, for a fail, a reason.", 3);
  }
  if (user === admin) {
    throw socError("Someone else has to check your own selfie.", 3);
  }
  const found = nk.storageRead([{ collection: VERIFY_QUEUE, key: user, userId: SYSTEM_USER }]);
  if (found.length === 0) {
    throw socError("That selfie is gone (decided or older than 24 hours).", 5);
  }
  // Delete first: whatever happens next, the photo is not kept.
  nk.storageDelete([{ collection: VERIFY_QUEUE, key: user, userId: SYSTEM_USER }]);
  const st = verifyRead(nk, user);
  st.state = pass ? "passed" : "failed";
  st.reason = pass ? "" : reason;
  st.decided_at = socNow();
  verifyWrite(nk, user, st);
  if (pass) {
    verifyPassed(nk, user, "manual", "18_plus");
  }
  socAudit(nk, admin, "verify_decide", { target: user, pass: pass, reason: st.reason });   // no photo in the audit
  return JSON.stringify({ ok: true });
}

// The provider slot (servers only: the HTTP key, never a player). Off until AH_VERIFY_PROVIDER is set.
function rpcVerifyProviderResult(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (ctx.userId) {
    throw Error("Servers only.");
  }
  if (verifyProvider(ctx) === "") {
    throw socError("No verification provider is set up.", 9);
  }
  const req = parseJson(payload);
  const user = socUserIdFrom(req, "user_id");
  const band = String(req.band || "");
  if (user === "" || ["18_24", "25_plus", "under_18", "unknown"].indexOf(band) < 0) {
    throw socError("Bad result.", 3);
  }
  const st = verifyRead(nk, user);
  const pass = req.pass === true && band !== "under_18" && band !== "unknown";
  st.state = pass ? "passed" : "failed";   // the app then offers manual review, when it is on
  st.reason = pass ? "" : "provider_" + band;
  st.decided_at = socNow();
  verifyWrite(nk, user, st);
  if (pass) {
    verifyPassed(nk, user, "provider", band);
  }
  return JSON.stringify({ ok: true });
}
