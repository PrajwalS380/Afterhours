// Saved outfits (AVA-008, D-1158). Lead-owned.
//
//   outfits_get                       → {slots, outfits: [{slot, name, code}]}   (empty slots are left out)
//   outfits_set {slot, name, code}    → {ok, outfits}     (code "" empties the slot)
//
// Rules:
//   • 3 slots for every player, free (AC1). Extra slots, if ever offered, would only raise OUTFIT_SLOTS for that
//     player: convenience, never an advantage (AC2). Nothing here is for sale.
//   • An outfit is clothes only (the app's outfit code: "o1-" + one base-36 letter per clothing choice). It never
//     touches body, face, hitbox or gameplay. Unknown choices are shown by the app as the starter item.
//   • Kept on the account (storage `outfits/slots`, readable only by the owner), so they follow you to a new phone (AC4).
//   • Names: ≤ 24 characters, contact details hidden and bad words masked (strict), like other player text.

const OUTFIT_SLOTS = 3;
const OUTFIT_NAME_MAX = 24;
const OUTFIT_CODE_RE = /^o1-[0-9a-z]{4,24}$/;

function outfitsRead(nk: nkruntime.Nakama, userId: string): { [slot: string]: { name: string; code: string } } {
  const got = nk.storageRead([{ collection: "outfits", key: "slots", userId: userId }]);
  const out: { [slot: string]: { name: string; code: string } } = {};
  if (got.length > 0 && got[0].value) {
    const v: any = got[0].value;
    for (let i = 0; i < OUTFIT_SLOTS; i++) {
      const s = v[String(i)];
      if (s && typeof s.code === "string" && OUTFIT_CODE_RE.test(s.code)) {
        out[String(i)] = { name: String(s.name || ""), code: String(s.code) };
      }
    }
  }
  return out;
}

function outfitsList(slots: { [slot: string]: { name: string; code: string } }): any[] {
  const list: any[] = [];
  for (let i = 0; i < OUTFIT_SLOTS; i++) {
    const s = slots[String(i)];
    if (s) {
      list.push({ slot: i, name: s.name, code: s.code });
    }
  }
  return list;
}

function rpcOutfitsGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) {
    throw new Error("sign in first");
  }
  return JSON.stringify({ slots: OUTFIT_SLOTS, outfits: outfitsList(outfitsRead(nk, ctx.userId)) });
}

function rpcOutfitsSet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) {
    throw new Error("sign in first");
  }
  let req: any = {};
  try {
    req = JSON.parse(payload || "{}");
  } catch (e) {
    throw new Error("bad request");
  }
  if (!req || typeof req !== "object") {
    throw new Error("bad request");
  }
  const slot = Math.floor(Number(req.slot));
  if (!(slot >= 0 && slot < OUTFIT_SLOTS)) {
    throw new Error("That outfit slot doesn't exist.");
  }
  const code = String(req.code || "");
  if (code !== "" && !OUTFIT_CODE_RE.test(code)) {
    throw new Error("That outfit can't be saved.");
  }
  const slots = outfitsRead(nk, ctx.userId);
  if (code === "") {
    delete slots[String(slot)];
  } else {
    let name = String(req.name || "").replace(/\s+/g, " ").trim().substring(0, OUTFIT_NAME_MAX);
    if (name !== "") {
      name = safetyCheck(name, { shieldContacts: true, filter: "strict" }).text.substring(0, OUTFIT_NAME_MAX);
    }
    slots[String(slot)] = { name: name === "" ? "Outfit " + (slot + 1) : name, code: code };
  }
  nk.storageWrite([{ collection: "outfits", key: "slots", userId: ctx.userId, value: slots, permissionRead: 1, permissionWrite: 0 }]);
  return JSON.stringify({ ok: true, outfits: outfitsList(slots) });
}
