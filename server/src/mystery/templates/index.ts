// Every case template the server can build (SYS-M1 AC6). Functions, not constants, so file order in the one
// compiled JS file doesn't matter.

function mysTemplateList(): MysTemplate[] {
  return [mysTplMehraLedger(), mysTplPier4Breakin(), mysTplStoppedClock()];
}

function mysTemplateById(id: string): MysTemplate | null {
  const all = mysTemplateList();
  for (let i = 0; i < all.length; i++) {
    if (all[i].id === id) {
      return all[i];
    }
  }
  return MYS_COMMUNITY_CACHE[id] || null;   // SYS-D8: published community cases, loaded from storage when used
}

// Community templates (SYS-D8) by id, filled by mysCommunityWarm(nk, id) before a build or a case load.
const MYS_COMMUNITY_CACHE: { [id: string]: MysTemplate } = {};
