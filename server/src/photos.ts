// Photo reveal storage (TRU-007, decision D-1198). Lead-owned. SWITCHED OFF until AH_PHOTOS=on (owner's yes).
//
// One real photo per player, shown only at Reveal Level 3 (both selfie-verified, connected, not blocked: Agent B's
// socRevealLevel decides) and only after a moderator approved it (AC2). Stored in Nakama's own database (no extra
// service, ₹0): one JPEG of at most ~300 KB per player, readable only by the server. The app's viewer blocks
// screenshots (AC3). Access is checked on every view, so lowering the level or blocking hides it at once (AC4);
// deleting the photo or the account removes it.
//
// RPCs (players):    photo_status → {available, state: none|pending|approved|rejected, reason, has_approved}
//                    photo_upload {image}  (base64 JPEG; needs selfie verification) → {state: "pending"}
//                    photo_delete          deletes both the waiting and the approved photo
//                    photo_view {user_id}  → {image}   only at Reveal Level 3
// RPCs (moderators): photo_review_list → {items: [{user_id, username, at, image}], waiting}
//                    photo_review_decide {user_id, approve, reason}

const PHOTOS = "photos";               // per-user: "pending" and "approved" ({at, image}), server-read only
const PHOTO_QUEUE = "photo_queue";     // system-owned index of waiting photos, key = user id
const PHOTO_MAX_IMAGE = 400000;        // base64 characters (~300 KB of JPEG)
const PHOTO_REVIEW_WAIT_MS = 7 * 24 * 60 * 60 * 1000;   // a photo nobody reviewed in 7 days is deleted (the player can resend)
const PHOTO_UPLOADS_PER_DAY = 3;
const PHOTO_REASONS = ["not_you", "face_not_clear", "nudity_or_sexual", "other_people", "text_or_contact_details"];

function photosOn(ctx: nkruntime.Context): boolean {
  return String(ctx.env["AH_PHOTOS"] || "") === "on";
}

function photoRead(nk: nkruntime.Nakama, userId: string, key: string): { [key: string]: any } {
  const found = nk.storageRead([{ collection: PHOTOS, key: key, userId: userId }]);
  return found.length > 0 ? socPlain(found[0].value) : {};
}

function photoWrite(nk: nkruntime.Nakama, userId: string, key: string, value: { [key: string]: any }): void {
  nk.storageWrite([{ collection: PHOTOS, key: key, userId: userId, value: value, permissionRead: 0, permissionWrite: 0 }]);
}

// Removes everything this feature holds about a player (their own delete, account deletion).
function photosForget(nk: nkruntime.Nakama, userId: string): void {
  nk.storageDelete([{ collection: PHOTOS, key: "pending", userId: userId }, { collection: PHOTOS, key: "approved", userId: userId },
    { collection: PHOTOS, key: "state", userId: userId }, { collection: PHOTO_QUEUE, key: userId, userId: SYSTEM_USER }]);
}

function photoSweep(nk: nkruntime.Nakama): void {
  const now = socNow();
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 20; page++) {
    const res = nk.storageList(SYSTEM_USER, PHOTO_QUEUE, 100, cursor);
    (res.objects || []).forEach(function (o) {
      if (now - Number(socPlain(o.value).at || 0) >= PHOTO_REVIEW_WAIT_MS) {
        nk.storageDelete([{ collection: PHOTO_QUEUE, key: o.key, userId: SYSTEM_USER }, { collection: PHOTOS, key: "pending", userId: o.key }]);
        const st = photoRead(nk, o.key, "state");
        st.state = "none";
        photoWrite(nk, o.key, "state", st);
      }
    });
    cursor = res.cursor || undefined;
    if (!cursor) {
      break;
    }
  }
}

function rpcPhotoStatus(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  photoSweep(nk);
  const st = photoRead(nk, me, "state");
  const approved = nk.storageRead([{ collection: PHOTOS, key: "approved", userId: me }]).length > 0;
  return JSON.stringify({ available: photosOn(ctx), state: String(st.state || (approved ? "approved" : "none")), reason: String(st.reason || ""),
    has_approved: approved, verified: socRead(nk, me, "verification").selfie === true });
}

function rpcPhotoUpload(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  if (!photosOn(ctx)) {
    throw socError("Photos aren't open yet.", 9);
  }
  if (socRead(nk, me, "verification").selfie !== true) {
    throw socError("Photos need a selfie check first.", 9);   // AC1
  }
  const image = String(parseJson(payload).image || "");
  if (image.indexOf("/9j/") !== 0 || image.length > PHOTO_MAX_IMAGE || !/^[A-Za-z0-9+/=]+$/.test(image)) {
    throw socError("That photo didn't work. Try another.", 3);
  }
  const now = socNow();
  const st = photoRead(nk, me, "state");
  const tries = (socIsArray(st.uploads) ? st.uploads : []).filter(function (t: number) { return now - Number(t) < SOC_DAY_MS; });
  if (tries.length >= PHOTO_UPLOADS_PER_DAY) {
    throw socError("You've sent 3 photos today. Try again tomorrow.", 8);
  }
  photoWrite(nk, me, "pending", { at: now, image: image });
  nk.storageWrite([{ collection: PHOTO_QUEUE, key: me, userId: SYSTEM_USER, value: { at: now }, permissionRead: 0, permissionWrite: 0 }]);
  st.uploads = tries.concat([now]);
  st.state = "pending";
  st.reason = "";
  photoWrite(nk, me, "state", st);
  logger.info("photo_upload: one photo waiting");   // telemetry: counts only
  return JSON.stringify({ state: "pending" });
}

function rpcPhotoDelete(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  photosForget(nk, socMe(ctx, nk));
  return JSON.stringify({ ok: true });
}

function rpcPhotoView(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (!photosOn(ctx)) {
    throw socError("Photos aren't open yet.", 9);
  }
  const other = socUserIdFrom(parseJson(payload), "user_id");
  // AC1 + AC4: checked on every view. Level 3 needs both verified, connected and not blocked.
  if (other === "" || other === me || socRevealLevel(nk, me, other).level < 3) {
    throw socError("Photos open at Level 3, when you both choose it.", 7);
  }
  const photo = photoRead(nk, other, "approved");
  if (!photo.image) {
    throw socError("They haven't shared a photo yet.", 5);
  }
  return JSON.stringify({ image: String(photo.image), at: Number(photo.at || 0) });
}

function rpcPhotoReviewList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  socRequireAdmin(ctx, nk);
  photoSweep(nk);
  const res = nk.storageList(SYSTEM_USER, PHOTO_QUEUE, 100, undefined);
  const rows = (res.objects || []).map(function (o) { return { user_id: o.key, at: Number(socPlain(o.value).at || 0) }; });
  rows.sort(function (a, b) { return a.at - b.at; });
  const top = rows.slice(0, 10);
  const profiles = socProfiles(nk, top.map(function (r) { return r.user_id; }));
  return JSON.stringify({ waiting: rows.length, items: top.map(function (r) {
    return { user_id: r.user_id, username: String((profiles[r.user_id] || {}).username || ""), at: r.at,
      image: String(photoRead(nk, r.user_id, "pending").image || "") };
  }) });
}

function rpcPhotoReviewDecide(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const user = socUserIdFrom(req, "user_id");
  const approve = req.approve === true;
  const reason = String(req.reason || "");
  if (user === "" || (!approve && PHOTO_REASONS.indexOf(reason) < 0)) {
    throw socError("Pick the player and, for a rejection, a reason.", 3);
  }
  if (user === admin) {
    throw socError("Someone else has to check your own photo.", 3);
  }
  const pending = photoRead(nk, user, "pending");
  if (!pending.image) {
    throw socError("That photo is gone.", 5);
  }
  nk.storageDelete([{ collection: PHOTOS, key: "pending", userId: user }, { collection: PHOTO_QUEUE, key: user, userId: SYSTEM_USER }]);
  if (approve) {
    photoWrite(nk, user, "approved", { at: socNow(), image: pending.image });   // replaces the older approved photo
  }
  const st = photoRead(nk, user, "state");
  st.state = approve ? "approved" : "rejected";
  st.reason = approve ? "" : reason;
  photoWrite(nk, user, "state", st);
  socAudit(nk, admin, "photo_decide", { target: user, approve: approve, reason: st.reason });   // no photo in the audit
  return JSON.stringify({ ok: true });
}
