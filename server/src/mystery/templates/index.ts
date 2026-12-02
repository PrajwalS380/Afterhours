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
  return null;
}
