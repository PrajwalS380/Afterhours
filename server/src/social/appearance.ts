// Character record: appearance parameters, privacy and moderation (DR-006). Decisions D-60, D-66, D-100, D-158.
// The selfie never leaves the phone: the server stores PARAMETERS only (AC1).
//
//   appearance_set {record}        → {ok, version, next_face_edit_at, migrated?}
//   appearance_get {user_id?}      → own: {record, next_face_edit_at}; someone else: {record} (render fields only) or
//                                    {found: false}   (blocked either way, or no record)
//   appearance_report {user_id, reason: "impersonation" | "hate"} → {ok}   a moderation item with a record snapshot (AC7)
//   appearance_reset {user_id, reason} (moderators) → {ok}   back to the default preset, logged in the audit (AC8)
//
// Record (version 1; older versions are migrated, AC5):
//   {version, face: {<slider>: -1…1}, skin: {tone 0…1, undertone: warm|neutral|cool, wrinkles 0…1, freckles 0…1,
//    scars: [≤ 3 ids]}, hair: {style, color, density 0…1, facial}, body: {height, fat, muscle, shoulders: 0…1},
//    outfit: {outfit, accessory}, marks: {tattoos: [≤ 5 ids], piercings: [≤ 5 ids]}, source?: selfie | preset}
// • Only these fields; a string that could be image data (long, base64, data: URI) is refused, and the whole
//   record must be under 4 KB (AC1). Every number in range and every id known (AC2); store items must be owned,
//   or come from the free set. Banned ids (remote config `appearance_banned`) can't be saved (AC3).
// • Face and hair: one free change every 7 days. Outfits change any time. NOTHING here costs coins (AC4).
// • Other players get only the render fields (no source flag, no edit times), and only through appearance_get, which
//   respects blocks (AC6; Lead answer, Round 11: no public-read copy). The record is server-only.
// Realism bar (P5): skin undertone, wrinkles, freckles, scars, hair density, body fat and muscle are stored.

const APPEARANCE = "appearance";
const APPEARANCE_VERSION = 1;
const FACE_EDIT_GAP_MS = 7 * 24 * 60 * 60 * 1000;
const APPEARANCE_MAX_BYTES = 4096;
const FACE_SLIDERS = ["face_width", "jaw_width", "jaw_angle", "chin_length", "cheek_height", "cheek_width", "nose_width",
  "nose_length", "nose_bridge", "eye_size", "eye_spacing", "eye_tilt", "brow_height", "brow_thickness", "lip_fullness",
  "mouth_width", "ear_size", "forehead_height"];
const UNDERTONES = ["warm", "neutral", "cool"];
const SCARS = ["scar_cheek", "scar_brow", "scar_lip", "scar_chin", "scar_hand"];
const HAIR_FREE = ["hair_short", "hair_long", "hair_buzz", "hair_bun", "hair_curly", "hair_side_part"];
const HAIR_COLORS = ["black", "dark_brown", "brown", "grey", "white", "henna", "blue_tint"];
const FACIAL = ["none", "stubble", "moustache", "short_beard", "full_beard"];
const OUTFITS_FREE = ["outfit_basic_tee", "outfit_basic_jacket", "outfit_basic_hoodie", "outfit_basic_kurta"];
const ACCESSORIES_FREE = ["", "acc_none"];
const TATTOOS = ["tat_waves", "tat_anchor", "tat_script_night", "tat_rose", "tat_tiger", "tat_lines", "tat_compass"];
const PIERCINGS = ["pier_ear_stud", "pier_ear_ring", "pier_nose_stud", "pier_brow"];
const APPEARANCE_DEFAULT: { [key: string]: any } = {
  version: APPEARANCE_VERSION, face: {}, skin: { tone: 0.5, undertone: "neutral", wrinkles: 0, freckles: 0, scars: [] },
  hair: { style: "hair_short", color: "black", density: 0.7, facial: "none" },
  body: { height: 0.5, fat: 0.4, muscle: 0.4, shoulders: 0.5 }, outfit: { outfit: "outfit_basic_tee", accessory: "" },
  marks: { tattoos: [], piercings: [] },
};

function socLooksLikeImage(v: any): boolean {
  if (typeof v !== "string") {
    return false;
  }
  return v.length > 64 || /^data:/i.test(v) || /^[A-Za-z0-9+\/=]{40,}$/.test(v) || /^\x89PNG|^\xff\xd8/.test(v);
}

// Walks the whole payload: any image-like string anywhere means refuse.
function socHasImageData(v: any, depth: number): boolean {
  if (depth > 6) {
    return true;
  }
  if (socLooksLikeImage(v)) {
    return true;
  }
  if (v && typeof v === "object") {
    for (const k in v) {
      if (socHasImageData(v[k], depth + 1)) {
        return true;
      }
    }
  }
  return false;
}

// Old records → version 1 (AC5): missing groups take the defaults; version 0 used "skin_tone" and "outfit_id".
function socAppearanceMigrate(raw: { [key: string]: any }): { record: { [key: string]: any }; migrated: boolean } {
  const v = Number(raw.version || 0);
  if (v === APPEARANCE_VERSION) {
    return { record: raw, migrated: false };
  }
  if (v > APPEARANCE_VERSION) {
    throw socError("Please update the app to save this look.", 9);
  }
  const out: { [key: string]: any } = JSON.parse(JSON.stringify(APPEARANCE_DEFAULT));
  for (const group in out) {
    if (raw[group] && typeof raw[group] === "object") {
      out[group] = raw[group];
    }
  }
  if (raw.skin_tone !== undefined) {
    out.skin.tone = raw.skin_tone;
  }
  if (raw.outfit_id !== undefined) {
    out.outfit = { outfit: raw.outfit_id, accessory: "" };
  }
  if (raw.source !== undefined) {
    out.source = raw.source;
  }
  out.version = APPEARANCE_VERSION;
  return { record: out, migrated: true };
}

// A clean, fully checked record, or a coded error (AC1–AC3).
function socAppearanceCheck(nk: nkruntime.Nakama, me: string, raw: any): { [key: string]: any } {
  if (!raw || typeof raw !== "object" || socIsArray(raw)) {
    throw socError("Bad appearance.", 3);
  }
  if (JSON.stringify(raw).length > APPEARANCE_MAX_BYTES || socHasImageData(raw, 0)) {
    throw socError("Only character settings can be saved, never a photo.", 3);
  }
  const bad = function (): any { throw socError("Bad appearance.", 3); };
  const num = function (x: any, lo: number, hi: number): number {
    const n = Number(x);
    return typeof x === "number" && isFinite(n) && n >= lo && n <= hi ? Math.round(n * 1000) / 1000 : bad();
  };
  const pick = function (x: any, list: string[]): string { return list.indexOf(String(x)) >= 0 && typeof x === "string" ? String(x) : bad(); };
  const ids = function (x: any, list: string[], max: number): string[] {
    if (!socIsArray(x) || x.length > max) { return bad(); }
    const out: string[] = [];
    x.forEach(function (i: any) { const s = pick(i, list); if (out.indexOf(s) < 0) { out.push(s); } });
    return out;
  };
  const only = function (o: any, fields: string[]): { [key: string]: any } {
    if (!o || typeof o !== "object" || socIsArray(o)) { return bad(); }
    for (const k in o) { if (fields.indexOf(k) < 0) { bad(); } }
    return o;
  };
  only(raw, ["version", "face", "skin", "hair", "body", "outfit", "marks", "source", "skin_tone", "outfit_id"]);
  const r = socAppearanceMigrate(raw).record;
  const face: { [key: string]: number } = {};
  const f = only(r.face, FACE_SLIDERS);
  FACE_SLIDERS.forEach(function (s) { if (f[s] !== undefined) { face[s] = num(f[s], -1, 1); } });
  const sk = only(r.skin, ["tone", "undertone", "wrinkles", "freckles", "scars"]);
  const hr = only(r.hair, ["style", "color", "density", "facial"]);
  const bd = only(r.body, ["height", "fat", "muscle", "shoulders"]);
  const of = only(r.outfit, ["outfit", "accessory"]);
  const mk = only(r.marks, ["tattoos", "piercings"]);
  // Store items must be owned (AC2); the free set is always fine.
  const owned: string[] = socRead(nk, me, "cosmetics").owned || [];
  const catalog = socCatalog(nk);
  const ofType = function (type: string): string[] { return catalog.filter(function (it) { return it.type === type; }).map(function (it) { return String(it.id); }); };
  const usable = function (x: any, free: string[], type: string): string {
    const id = String(x === undefined ? "" : x);
    if (free.indexOf(id) >= 0) { return id; }
    if (ofType(type).indexOf(id) < 0) { return bad(); }
    if (owned.indexOf(id) < 0) { throw socError("You don't own that item.", 7); }
    return id;
  };
  const out: { [key: string]: any } = {
    version: APPEARANCE_VERSION,
    face: face,
    skin: { tone: num(sk.tone, 0, 1), undertone: pick(sk.undertone, UNDERTONES), wrinkles: num(sk.wrinkles, 0, 1),
      freckles: num(sk.freckles, 0, 1), scars: ids(sk.scars || [], SCARS, 3) },
    hair: { style: usable(hr.style, HAIR_FREE, "hair"), color: pick(hr.color, HAIR_COLORS), density: num(hr.density, 0, 1),
      facial: pick(hr.facial, FACIAL) },
    body: { height: num(bd.height, 0, 1), fat: num(bd.fat, 0, 1), muscle: num(bd.muscle, 0, 1), shoulders: num(bd.shoulders, 0, 1) },
    outfit: { outfit: usable(of.outfit, OUTFITS_FREE, "outfit"), accessory: usable(of.accessory, ACCESSORIES_FREE, "accessory") },
    marks: { tattoos: ids(mk.tattoos || [], TATTOOS, 5), piercings: ids(mk.piercings || [], PIERCINGS, 5) },
  };
  if (r.source !== undefined) {
    out.source = pick(r.source, ["selfie", "preset"]);
  }
  // AC3: banned ids (hate symbols, real brands …), server data from remote config: no client release needed.
  const banned: string[] = (socIsArray(socTuning(nk).appearance_banned) ? socTuning(nk).appearance_banned : []).map(function (x: any) { return String(x); });
  const used = [out.hair.style, out.outfit.outfit, out.outfit.accessory].concat(out.skin.scars, out.marks.tattoos, out.marks.piercings);
  for (let i = 0; i < used.length; i++) {
    if (used[i] !== "" && banned.indexOf(used[i]) >= 0) {
      throw socError("That item can't be used.", 3);
    }
  }
  return out;
}

// What other players may see (AC6): the look only.
function socAppearanceRender(r: { [key: string]: any }): { [key: string]: any } {
  return { version: r.version, face: r.face, skin: r.skin, hair: r.hair, body: r.body, outfit: r.outfit, marks: r.marks };
}

function socAppearanceSave(nk: nkruntime.Nakama, me: string, record: { [key: string]: any }, meta: { [key: string]: any }): void {
  const full: { [key: string]: any } = JSON.parse(JSON.stringify(record));
  for (const k in meta) {
    full[k] = meta[k];
  }
  // Lead answer (Round 11): no public-read copy; other players get looks only through appearance_get (blocks respected).
  nk.storageWrite([{ collection: APPEARANCE, key: "current", userId: me, value: full, permissionRead: 0, permissionWrite: 0 }]);
  nk.storageDelete([{ collection: APPEARANCE, key: "render", userId: me }]);   // an older public copy, if any
}

function socAppearanceRead(nk: nkruntime.Nakama, userId: string): { [key: string]: any } | null {
  const got = nk.storageRead([{ collection: APPEARANCE, key: "current", userId: userId }]);
  return got.length > 0 ? socPlain(got[0].value) : null;
}

function rpcAppearanceSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRateLimit(nk, me, "appearance_set", 30, 60 * 60 * 1000, "Too many changes. Wait a moment.");
  let req: { [key: string]: any };
  try {
    req = parseJson(payload);
  } catch (e) {
    throw socError("Only character settings can be saved, never a photo.", 3);
  }
  let record: { [key: string]: any };
  try {
    record = socAppearanceCheck(nk, me, req.record);
  } catch (e) {
    logger.info("appearance rejected");          // telemetry: rejected values (no ids, no values)
    throw e;
  }
  const migrated = Number((req.record || {}).version || 0) !== APPEARANCE_VERSION;
  const now = socNow();
  const old = socAppearanceRead(nk, me);
  let lastFace = old ? Number(old.faceEditAt || 0) : 0;
  if (old) {
    const faceHair = function (r: any) { return JSON.stringify([r.face, r.skin, r.hair]); };
    if (faceHair(old) !== faceHair(record)) {
      if (now - lastFace < FACE_EDIT_GAP_MS && !old.resetByModerator) {
        throw socError("You can change your face and hair again on " + new Date(lastFace + FACE_EDIT_GAP_MS).toISOString().substring(0, 10) + ".", 8);
      }
      lastFace = now;                             // AC4: one free face/hair change per 7 days; never sold
      logger.info("appearance face edit");        // telemetry: re-edit rate
    }
  } else {
    lastFace = now;
  }
  socAppearanceSave(nk, me, record, { faceEditAt: lastFace, updatedAt: now });
  if (record.source) {
    logger.info("appearance saved source=" + record.source);   // telemetry: selfie vs preset (client flag)
  }
  const out: { [key: string]: any } = { ok: true, version: APPEARANCE_VERSION, next_face_edit_at: lastFace + FACE_EDIT_GAP_MS };
  if (migrated) {
    out.migrated = true;
  }
  return JSON.stringify(out);
}

function rpcAppearanceGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const target = socUserIdFrom(parseJson(payload), "user_id") || me;
  const r = socAppearanceRead(nk, target);
  if (target === me) {
    return JSON.stringify({ record: r ? socAppearanceView(nk, r) : null,
      next_face_edit_at: r ? Number(r.faceEditAt || 0) + FACE_EDIT_GAP_MS : 0 });
  }
  if (!r || isBlocked(nk, me, target)) {
    return JSON.stringify({ found: false });
  }
  return JSON.stringify({ record: socAppearanceRender(socAppearanceView(nk, r)) });
}

// Items later removed from the store are drawn as the closest default (edge case).
function socAppearanceView(nk: nkruntime.Nakama, r: { [key: string]: any }): { [key: string]: any } {
  const out = JSON.parse(JSON.stringify(r));
  const ids = socCatalog(nk).map(function (it) { return String(it.id); });
  if (OUTFITS_FREE.indexOf(out.outfit.outfit) < 0 && ids.indexOf(out.outfit.outfit) < 0) { out.outfit.outfit = APPEARANCE_DEFAULT.outfit.outfit; }
  if (ACCESSORIES_FREE.indexOf(out.outfit.accessory) < 0 && ids.indexOf(out.outfit.accessory) < 0) { out.outfit.accessory = ""; }
  if (HAIR_FREE.indexOf(out.hair.style) < 0 && ids.indexOf(out.hair.style) < 0) { out.hair.style = APPEARANCE_DEFAULT.hair.style; }
  delete out.faceEditAt;
  delete out.updatedAt;
  delete out.resetByModerator;
  return out;
}

function rpcAppearanceReport(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  socRequireReady(nk, me);
  const req = parseJson(payload);
  const target = socUserIdFrom(req, "user_id");
  const reason = String(req.reason || "");
  if (target === "" || target === me || ["impersonation", "hate"].indexOf(reason) < 0) {
    throw socError("Bad request.", 3);
  }
  socRateLimit(nk, me, "appearance_report", 10, SOC_DAY_MS, "You've sent a lot of reports today. Our team is on it — try again tomorrow.");
  const r = socAppearanceRead(nk, target);
  if (!r) {
    throw socError("Unknown player.", 3);
  }
  const id = nk.uuidv4();
  nk.storageWrite([{ collection: REPORTS, key: id, userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0, value: {
    id: id, reporter: me, target: target, category: "look_" + reason, priority: reason === "hate" ? "high" : "normal",
    matchId: "", note: "Character look", source: "appearance", createdAt: socNow(), status: "open",
    snapshot: socAppearanceRender(r),            // AC7: what the look was when reported
  } }]);
  logger.info("appearance reported reason=" + reason);   // telemetry: reports on looks (no ids)
  return JSON.stringify({ ok: true });
}

function rpcAppearanceReset(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const admin = socRequireAdmin(ctx, nk);
  const req = parseJson(payload);
  const target = socUserIdFrom(req, "user_id");
  const reason = String(req.reason || "").substring(0, 200);
  if (target === "" || reason.trim() === "") {
    throw socError("Bad request.", 3);
  }
  const old = socAppearanceRead(nk, target);
  // Back to the default preset; the player may build a new look right away (a reset never costs their weekly edit).
  socAppearanceSave(nk, target, APPEARANCE_DEFAULT, { faceEditAt: old ? Number(old.faceEditAt || 0) : 0, updatedAt: socNow(), resetByModerator: true });
  socAudit(nk, admin, "appearance_reset", { target: target, reason: reason });   // AC8: logged
  return JSON.stringify({ ok: true });
}
