// Saved outfits (AVA-008, D-1181). Lead-owned. Three free slots — combat, date, crew — each holding a whole look
// (the avatar recipe code, AVA-010). Kept on the account (AC4), so they appear on a new phone after sign-in.
// Wearing one is the usual profile_update {avatar_id} (one tap in the app, AC3). Looks only: nothing here changes
// gameplay, and there are no paid slots (AC2: if extra slots are ever offered, they are convenience only).
//   outfit_slots_get                → {slots: {combat, date, crew}}   ("" = empty)
//   outfit_slot_save {slot, code}   → {ok, slots}                     code "" empties the slot

const OUTFIT_SLOTS = ["combat", "date", "crew"];
const OUTFIT_CODE_RE = /^[a-z0-9_\-]{0,32}$/;   // the same rule as profile avatar_id

function outfitSlots(nk: nkruntime.Nakama, me: string): { [slot: string]: string } {
  const v = socRead(nk, me, "outfits");
  const out: { [slot: string]: string } = {};
  for (const s of OUTFIT_SLOTS) {
    const code = String((v.slots || {})[s] || "");
    out[s] = OUTFIT_CODE_RE.test(code) ? code : "";
  }
  return out;
}

function rpcOutfitSlotsGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  return JSON.stringify({ slots: outfitSlots(nk, me) });
}

function rpcOutfitSlotSave(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const req = parseJson(payload);
  const slot = String(req.slot || "");
  const code = String(req.code === undefined ? "" : req.code);
  if (OUTFIT_SLOTS.indexOf(slot) < 0) {
    throw socError("Unknown outfit slot.", 3);
  }
  if (!OUTFIT_CODE_RE.test(code)) {
    throw socError("Unknown look.", 3);
  }
  socRateLimit(nk, me, "outfit_save", 120, SOC_DAY_MS, "Too many changes today. Try again tomorrow.");
  socUpdate(nk, [{ userId: me, key: "outfits", edit: function (v) {
    const slots = v.slots && typeof v.slots === "object" ? v.slots : {};
    slots[slot] = code;
    v.slots = slots;
  } }]);
  return JSON.stringify({ ok: true, slots: outfitSlots(nk, me) });
}
