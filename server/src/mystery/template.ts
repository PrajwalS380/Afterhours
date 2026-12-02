// Case templates (SYS-M1): the story, the slots (WHO, WHERE, WHEN, HOW …), the candidates for each slot, the clue
// kinds (the objects clues are found in) and the red herrings. Templates are data, written as TypeScript objects in
// templates/*.ts (the server is compiled into one JS file, so it can't load .json files; see the status file).
// All player text comes in three languages: en, hi (Hindi), hinglish.

interface MysText {
  en: string;
  hi: string;
  hinglish: string;
}

interface MysCandidate {
  id: string;
  name: MysText;
}

interface MysSlot {
  id: string;                        // "WHO", "WHERE", "WHEN", "HOW"
  label: MysText;                    // the row name on the suspect sheet
  candidates: MysCandidate[];
  // Clause text for a rule about this slot; "{list}" becomes "Rafiq or Dev". No full stop (sentences are built).
  clause: { in: MysText; notin: MysText };
}

interface MysKind {
  id: string;                        // document, phone, key, footage, witness
  lead: MysText;                     // "From a torn ledger page:"
  spawnTags: string[];               // places the match server may put it (SYS-M3)
}

interface MysTemplate {
  id: string;
  version: number;                   // bump on every edit: a live case keeps the version it was built with
  title: MysText;
  story: MysText;
  minClues: number;                  // R3: fewer clues than this never leave one answer (default 3)
  realClues: number;                 // clues that carry rules (at least minClues + 1, so losing one is survivable)
  maxHerrings: number;               // 0–2 true-but-useless clues added on top
  slots: MysSlot[];
  kinds: MysKind[];
  herrings: { kind: string; text: MysText }[];
}

const MYS_LANGS = ["en", "hi", "hinglish"];
const MYS_MAX_COMBOS = 10000;

function mysTextProblems(t: any, where: string, needList: boolean): string[] {
  const out: string[] = [];
  if (!t || typeof t !== "object") {
    return [where + ": missing text"];
  }
  for (let i = 0; i < MYS_LANGS.length; i++) {
    const s = t[MYS_LANGS[i]];
    if (typeof s !== "string" || s.trim() === "") {
      out.push(where + ": missing " + MYS_LANGS[i]);
    } else if (needList && s.indexOf("{list}") < 0) {
      out.push(where + ": " + MYS_LANGS[i] + " has no {list}");
    }
  }
  return out;
}

// Every problem found, or [] when the template is usable. A template with problems is never built.
function mysValidateTemplate(t: MysTemplate): string[] {
  let out: string[] = [];
  if (!t || typeof t !== "object") {
    return ["not a template"];
  }
  if (!/^[a-z0-9_]{1,40}$/.test(String(t.id))) {
    out.push("bad id");
  }
  if (!(t.version >= 1) || Math.floor(t.version) !== t.version) {
    out.push("bad version");
  }
  out = out.concat(mysTextProblems(t.title, "title", false), mysTextProblems(t.story, "story", false));
  if (!(t.minClues >= 2) || !(t.realClues >= t.minClues + 1) || t.realClues > 8) {
    out.push("clue counts: need 2 <= minClues and minClues + 1 <= realClues <= 8");
  }
  if (!(t.maxHerrings >= 0 && t.maxHerrings <= 2)) {
    out.push("maxHerrings must be 0-2");
  }
  const slots = t.slots || [];
  if (slots.length < 2 || slots.length > 6) {
    out.push("need 2-6 slots");
  }
  const slotIds: string[] = [];
  const names: string[] = [];
  let size = 1;
  for (let i = 0; i < slots.length; i++) {
    const s = slots[i];
    if (!/^[A-Z]{2,10}$/.test(String(s.id)) || slotIds.indexOf(s.id) >= 0) {
      out.push("bad or repeated slot id " + s.id);
    }
    slotIds.push(s.id);
    out = out.concat(mysTextProblems(s.label, s.id + " label", false),
      mysTextProblems(s.clause && s.clause.in, s.id + " clause.in", true),
      mysTextProblems(s.clause && s.clause.notin, s.id + " clause.notin", true));
    const cands = s.candidates || [];
    if (cands.length < 3 || cands.length > 12) {
      out.push(s.id + ": need 3-12 candidates (too few can't hide the answer)");
    }
    const ids: string[] = [];
    for (let j = 0; j < cands.length; j++) {
      if (!/^[a-z0-9_]{1,30}$/.test(String(cands[j].id)) || ids.indexOf(cands[j].id) >= 0) {
        out.push(s.id + ": bad or repeated candidate id " + cands[j].id);
      }
      ids.push(cands[j].id);
      out = out.concat(mysTextProblems(cands[j].name, s.id + "." + cands[j].id, false));
      if (cands[j].name && cands[j].name.en) {
        names.push(cands[j].name.en.toLowerCase());
      }
    }
    size *= Math.max(cands.length, 1);
  }
  if (size > MYS_MAX_COMBOS) {
    out.push("too many answers to check (" + size + " > " + MYS_MAX_COMBOS + ")");
  }
  const kinds = t.kinds || [];
  const kindIds: string[] = [];
  if (kinds.length < 1) {
    out.push("need at least one clue kind");
  }
  for (let i = 0; i < kinds.length; i++) {
    if (!/^[a-z0-9_]{1,30}$/.test(String(kinds[i].id)) || kindIds.indexOf(kinds[i].id) >= 0) {
      out.push("bad or repeated kind " + kinds[i].id);
    }
    kindIds.push(kinds[i].id);
    out = out.concat(mysTextProblems(kinds[i].lead, "kind " + kinds[i].id, false));
    const tags = kinds[i].spawnTags || [];
    if (tags.length < 1 || tags.some(function (x) { return !/^[a-z0-9_]{1,40}$/.test(String(x)); })) {
      out.push("kind " + kinds[i].id + ": bad spawnTags");
    }
  }
  const herrings = t.herrings || [];
  if (herrings.length < t.maxHerrings) {
    out.push("fewer herrings than maxHerrings");
  }
  for (let i = 0; i < herrings.length; i++) {
    if (kindIds.indexOf(herrings[i].kind) < 0) {
      out.push("herring " + i + ": unknown kind");
    }
    out = out.concat(mysTextProblems(herrings[i].text, "herring " + i, false));
    const en = herrings[i].text && herrings[i].text.en ? herrings[i].text.en.toLowerCase() : "";
    // A red herring must say nothing about the answer, so it may not name any candidate.
    for (let j = 0; j < names.length; j++) {
      if (en.indexOf(names[j]) >= 0) {
        out.push("herring " + i + " names a candidate (" + names[j] + ")");
      }
    }
  }
  return out;
}
