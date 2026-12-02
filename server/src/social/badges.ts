// Badges and frames on the profile (PRO-008). Decision D-163.
//
//   badges_list → {earned: [{id, at}], shown: [ids], frame, frames_owned: [ids]}
//   The player picks up to 3 EARNED badges and one owned frame to show, with profile_update {badges, frame}.
//
// • Badges are only EARNED by playing (socBadgeGrant): season ranks (Silver and up, B-31), achievements (PRG-004),
//   events. Nothing sells a badge. Ids start with "badge_".
// • Frames are cosmetic: from the store (catalog type "frame", ids "frame_…") or event rewards. A frame is drawn
//   around the avatar and can never use a badge id or a badge-like word (rank names, "season", "champion"), so a paid
//   frame never looks like an earned badge (AC4). The catalog check in socFrameLooksEarned runs in the tests.
// Storage: social/<user>/badges {earned: [{id, at}]}   (last 200)

const BADGES_SHOWN = 3;
const BADGE_WORDS = ["badge", "season", "champion", "bronze", "silver", "gold", "platinum", "diamond", "legend", "rank", "verified"];

function socBadgeGrant(nk: nkruntime.Nakama, userId: string, badgeId: string): boolean {
  if (!/^badge_[a-z0-9_]{1,60}$/.test(badgeId)) {
    return false;
  }
  let fresh = false;
  socUpdate(nk, [{ userId: userId, key: "badges", edit: function (v) {
    const earned: any[] = socIsArray(v.earned) ? v.earned : [];
    fresh = !earned.some(function (b: any) { return b.id === badgeId; });
    if (fresh) {
      earned.push({ id: badgeId, at: socNow() });
    }
    v.earned = earned.slice(-200);
  } }]);
  return fresh;
}

function socBadgesEarned(nk: nkruntime.Nakama, userId: string): string[] {
  return (socRead(nk, userId, "badges").earned || []).map(function (b: any) { return String(b.id); });
}

// True if a frame could be mistaken for an earned badge (AC4).
function socFrameLooksEarned(id: string, name: string): boolean {
  const text = (String(id) + " " + String(name)).toLowerCase();
  return /^badge_/.test(String(id)) || BADGE_WORDS.some(function (w) { return text.indexOf(w) >= 0; });
}

function socFrameCheck(nk: nkruntime.Nakama, me: string, frame: string): string {
  if (frame === "") {
    return "";
  }
  const item = socCatalog(nk).filter(function (it) { return it.id === frame && it.type === "frame"; })[0];
  const owned: string[] = socRead(nk, me, "cosmetics").owned || [];
  if (!/^frame_[a-z0-9_]{1,60}$/.test(frame) || owned.indexOf(frame) < 0 || (item && socFrameLooksEarned(item.id, item.name))) {
    throw socError("You don't own that frame.", 3);
  }
  return frame;
}

function socBadgesCheck(nk: nkruntime.Nakama, me: string, raw: any): string[] {
  if (!socIsArray(raw) || raw.length > BADGES_SHOWN) {
    throw socError("Pick up to 3 badges.", 3);
  }
  const earned = socBadgesEarned(nk, me);
  const out: string[] = [];
  for (let i = 0; i < raw.length; i++) {
    const id = String(raw[i]);
    if (earned.indexOf(id) < 0) {
      throw socError("You haven't earned that badge.", 3);
    }
    if (out.indexOf(id) < 0) {
      out.push(id);
    }
  }
  return out;
}

function rpcBadgesList(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const p = socRead(nk, me, "profile");
  const owned: string[] = socRead(nk, me, "cosmetics").owned || [];
  return JSON.stringify({ earned: socRead(nk, me, "badges").earned || [], shown: socIsArray(p.badges) ? p.badges : [],
    frame: String(p.frame || ""), frames_owned: owned.filter(function (id) { return /^frame_/.test(id); }) });
}

// Season ranks give a badge from Silver up (B-31 tiers), once per season and tier.
function socRankBadge(nk: nkruntime.Nakama, userId: string, season: string, tier: string): void {
  if (tier === "" || tier === "Bronze") {
    return;
  }
  socBadgeGrant(nk, userId, "badge_" + String(season).replace(/[^a-z0-9_]/gi, "").toLowerCase() + "_" + tier.toLowerCase().replace(/[^a-z]/g, "_"));
}

// Moderation (PRG-004 "exploit → revoke"): the badge leaves the earned list and the profile.
function socBadgeRevoke(nk: nkruntime.Nakama, userId: string, badgeId: string): void {
  socUpdate(nk, [{ userId: userId, key: "badges", edit: function (v) {
    v.earned = (socIsArray(v.earned) ? v.earned : []).filter(function (b: any) { return b.id !== badgeId; });
  } }, { userId: userId, key: "profile", edit: function (p) {
    if (socIsArray(p.badges)) {
      p.badges = p.badges.filter(function (b: string) { return b !== badgeId; });
    }
  } }]);
}
