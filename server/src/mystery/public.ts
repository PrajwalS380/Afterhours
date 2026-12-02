// What may leave the server about a case (SYS-M1 step 6, AC5). Clients and match servers only ever get these
// shapes; the truth, the rules, the seed and which clues are red herrings stay on the server.
//
//   mysPublicCase(template, caseId, lang) → {caseId, templateId, title, story,
//                                            slots: [{id, label, candidates: [{id, name}]}]}   (the suspect sheet)
//   mysPublicClue(clue, lang)             → {clueId, kind, text}         (only for clues the player has earned)
//   mysClueDrops(case)                    → [{clueId, kind, spawnTag}]   (for the match server, SYS-M3; no text)

function mysLang(lang: string): string {
  return MYS_LANGS.indexOf(lang) >= 0 ? lang : "en";
}

function mysPublicCase(t: MysTemplate, caseId: string, lang: string): { [key: string]: any } {
  const l = mysLang(lang);
  return {
    caseId: caseId,
    templateId: t.id,
    title: (t.title as any)[l],
    story: (t.story as any)[l],
    slots: t.slots.map(function (s) {
      return { id: s.id, label: (s.label as any)[l], candidates: s.candidates.map(function (c) { return { id: c.id, name: (c.name as any)[l] }; }) };
    }),
  };
}

function mysPublicClue(c: MysClue, lang: string): { clueId: string; kind: string; text: string } {
  return { clueId: c.clueId, kind: c.kind, text: c.text[mysLang(lang)] };
}

function mysClueDrops(c: MysCase): { clueId: string; kind: string; spawnTag: string }[] {
  return c.clues.map(function (x) { return { clueId: x.clueId, kind: x.kind, spawnTag: x.spawnTag }; });
}
