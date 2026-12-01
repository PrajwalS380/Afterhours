// Text safety for chat between players (SAF-004 filter, SAF-005 contact-detail shield, SAF-006 scam
// warning). Pure functions, no Nakama calls, so they are easy to test and reuse in chat hooks later.
// Written for Nakama's ES5 JavaScript runtime: no regex /u flag, no String.includes / Array.from.
//
//   safetyCheck(text, { shieldContacts: true, filter: "standard" })
//     → { text, contactHidden, scam: ["upi", ...], masked: ["slur", ...], review: ["threat", ...] }
//
// The word lists in safety_words.ts are a small starting set: moderators must grow them (English,
// Hinglish, then Hindi), see docs/user-stories/03-safety-moderation.md.

interface SafetyOptions {
  shieldContacts: boolean;               // SAF-005: before Trust Level 5, contact details are hidden
  filter: string;                        // "off" | "standard" | "strict" — the receiver's choice (SAF-004)
}

interface SafetyResult {
  text: string;                          // what the receiver sees
  contactHidden: boolean;
  scam: string[];                        // SAF-006 categories found: money, upi, gift, crypto, loan
  masked: string[];                      // word categories that were masked
  review: string[];                      // reasons to queue the message for moderators (always, any filter)
}

const CONTACT_HIDDEN = "[contact info hidden]";

function safetyCheck(raw: string, opts: SafetyOptions): SafetyResult {
  let text = String(raw || "").substring(0, 2000);
  const result: SafetyResult = { text: text, contactHidden: false, scam: [], masked: [], review: [] };
  if (opts.shieldContacts) {
    const shielded = shieldContacts(text);
    result.contactHidden = shielded !== text;
    text = shielded;
  }
  result.scam = scamSignals(raw);
  const words = filterWords(text, opts.filter);
  result.text = words.text;
  result.masked = words.masked;
  result.review = words.review;
  if (result.scam.length > 0 && result.review.indexOf("scam") < 0) {
    result.review.push("scam");
  }
  return result;
}

// ---------------------------------------------------------------- normalising

// Lower case, common look-alike characters mapped back to letters, Devanagari digits to 0-9.
function normalise(s: string, oneAs?: string): string {
  const map: { [c: string]: string } = { "0": "o", "1": oneAs || "i", "3": "e", "4": "a", "5": "s", "7": "t", "@": "a", "$": "s", "!": "i" };
  let out = "";
  const lower = s.toLowerCase();
  for (let i = 0; i < lower.length; i++) {
    const c = lower.charAt(i);
    out += map[c] !== undefined ? map[c] : c;
  }
  return out;
}

function devanagariDigits(s: string): string {
  let out = "";
  for (let i = 0; i < s.length; i++) {
    const code = s.charCodeAt(i);
    out += code >= 0x0966 && code <= 0x096f ? String(code - 0x0966) : s.charAt(i);
  }
  return out;
}

// Spoken digits in English and Hindi (romanised). Used only inside long digit runs, so ordinary words
// like "do" or "one" in a sentence are never touched.
const DIGIT_WORDS: { [w: string]: string } = {
  zero: "0", oh: "0", one: "1", two: "2", three: "3", four: "4", five: "5", six: "6", seven: "7", eight: "8", nine: "9",
  shunya: "0", ek: "1", do: "2", teen: "3", char: "4", chaar: "4", paanch: "5", panch: "5", chhe: "6", che: "6",
  saat: "7", aath: "8", nau: "9",
};

// ---------------------------------------------------------------- SAF-005 contact shield

function shieldContacts(text: string): string {
  let t = devanagariDigits(text);
  // Links and messenger shortcuts.
  t = t.replace(/\b(https?:\/\/|www\.)\S+/gi, CONTACT_HIDDEN);
  t = t.replace(/\b(t\.me|wa\.me|instagram\.com|snapchat\.com|facebook\.com|fb\.com|telegram\.me)\/\S*/gi, CONTACT_HIDDEN);
  // Emails, also written out: name (at) site (dot) com.
  t = t.replace(/[a-z0-9._%+\-]+\s*(@|\(at\)|\[at\]|\s+at\s+)\s*[a-z0-9\-]+(\s*(\.|\(dot\)|\[dot\]|\s+dot\s+)\s*[a-z]{2,})+/gi, CONTACT_HIDDEN);
  // UPI ids: name@bank.
  t = t.replace(/\b[a-z0-9._\-]{2,}@[a-z]{2,}\b/gi, CONTACT_HIDDEN);
  // Social handles: "insta: rahul_99", "my snap is xyz", "telegram - @abc", or a bare @handle.
  // Only when it really looks like a handle: after "id"/":"/"-", with an @, or containing digits . or _
  // ("my insta is rahul_99"), so "telegram is slow" stays as it is.
  const P = "(insta|instagram|ig|snap|snapchat|sc|telegram|tg|whatsapp|whats app|wa|fb|facebook|discord|twitter|x)";
  const LONG = "(insta|instagram|snap|snapchat|telegram|whatsapp|whats app|facebook|discord|twitter)";
  t = t.replace(new RegExp("\\b" + P + "\\s*(id|handle|username)\\s*(is|hai|:|-|=)?\\s*@?[a-z0-9._]{3,}", "gi"), CONTACT_HIDDEN);
  t = t.replace(new RegExp("\\b" + P + "\\s*(:|-|=)\\s*@?[a-z0-9._]{3,}", "gi"), CONTACT_HIDDEN);
  t = t.replace(new RegExp("\\b" + P + "\\s*(is|hai|pe|par|on)?\\s*@[a-z0-9._]{3,}", "gi"), CONTACT_HIDDEN);
  t = t.replace(new RegExp("\\b" + LONG + "\\s*(is|hai|pe|par|on)?\\s*[a-z]*[0-9._][a-z0-9._]{2,}", "gi"), CONTACT_HIDDEN);
  t = t.replace(/(^|\s)@[a-z0-9._]{3,}/gi, "$1" + CONTACT_HIDDEN);
  return hidePhoneNumbers(t);
}

// Finds runs of 8 or more digits, even split up by spaces, dots, dashes or brackets, or written as words
// ("nine eight seven …", "nau aath saat …"), and hides each run.
function hidePhoneNumbers(text: string): string {
  // Long digit runs glued to letters ("call9876543210", "9876543210pls") are split off first.
  text = text.replace(/([a-z][.:=#\-]*)(?=[0-9][0-9\s().\-\/_+]{6,}[0-9])/gi, "$1 ").replace(/([0-9]{8,})(?=[a-z])/gi, "$1 ");
  const tokens = text.split(/(\s+)/);   // keeps the spaces as their own tokens
  const digitOf = function (tok: string): string {
    const w = tok.toLowerCase().replace(/[^a-z0-9]/g, "");
    if (/^[0-9]+$/.test(w)) {
      return w;
    }
    if (DIGIT_WORDS[w] !== undefined) {
      return DIGIT_WORDS[w];
    }
    const mixed = tok.replace(/[\s().\-\/_+]/g, "");
    return /^[0-9]+$/.test(mixed) ? mixed : "";
  };
  const out: string[] = [];
  let i = 0;
  while (i < tokens.length) {
    if (/^\s+$/.test(tokens[i]) || tokens[i] === "") {
      out.push(tokens[i]);
      i++;
      continue;
    }
    // Grow a run of digit-like tokens (allowing pure punctuation between them).
    let j = i;
    let digits = "";
    let last = i - 1;
    while (j < tokens.length) {
      const tok = tokens[j];
      if (/^\s+$/.test(tok) || tok === "") { j++; continue; }
      const d = digitOf(tok);
      if (d !== "") { digits += d; last = j; j++; continue; }
      if (/^[().\-\/_+]+$/.test(tok)) { j++; continue; }
      break;
    }
    if (digits.length >= 8 && last >= i) {
      out.push(CONTACT_HIDDEN);
      i = last + 1;
    } else {
      out.push(tokens[i]);
      i++;
    }
  }
  return out.join("");
}

// ---------------------------------------------------------------- SAF-006 scam signals

const SCAM_TERMS: { [cat: string]: string[] } = {
  money: ["money", "paisa", "paise", "paisay", "cash", "rupees", "rs", "inr", "rupaye", "fund", "funds"],
  upi: ["upi", "gpay", "google pay", "phonepe", "phone pe", "paytm", "bhim", "qr code", "scan and pay"],
  gift: ["gift card", "giftcard", "voucher", "recharge", "redeem code", "amazon card", "google play card"],
  crypto: ["crypto", "bitcoin", "btc", "usdt", "ethereum", "binance", "trading profit", "double your money", "investment plan"],
  loan: ["loan", "udhaar", "udhar", "borrow", "lend me"],
};
const ASK_TERMS = ["send", "bhejo", "bhej do", "bhejdo", "pay", "transfer", "need", "chahiye", "de do", "dedo", "help me",
  "lend", "invest", "kar do", "karo", "urgent", "emergency", "please", "plz", "return", "wapas"];

function scamSignals(raw: string): string[] {
  const t = " " + normaliseSpaces(String(raw || "").toLowerCase()) + " ";
  const found: string[] = [];
  let asks = false;
  for (let i = 0; i < ASK_TERMS.length; i++) {
    if (hasPhrase(t, ASK_TERMS[i])) { asks = true; break; }
  }
  const rupee = t.indexOf("₹") >= 0 || /\brs\.?\s*[0-9]/.test(t);
  for (const cat in SCAM_TERMS) {
    const terms = SCAM_TERMS[cat];
    for (let i = 0; i < terms.length; i++) {
      if (hasPhrase(t, terms[i])) {
        // Money words alone are normal talk ("I lost money in that match"); flag them with an ask.
        if (cat === "money" && !asks) { continue; }
        found.push(cat);
        break;
      }
    }
  }
  if (rupee && asks && found.indexOf("money") < 0) {
    found.push("money");
  }
  // Crypto/gift/upi/loan talk is only a warning when it comes with an ask, except blatant phrases.
  const blatant = hasPhrase(t, "double your money") || hasPhrase(t, "investment plan");
  return asks || blatant ? found : [];
}

function normaliseSpaces(s: string): string {
  return s.replace(/[^a-z0-9₹\s]/g, " ").replace(/\s+/g, " ");
}

function hasPhrase(padded: string, phrase: string): boolean {
  return padded.indexOf(" " + phrase + " ") >= 0;
}

// ---------------------------------------------------------------- SAF-004 word filter

function filterWords(text: string, level: string): { text: string; masked: string[]; review: string[] } {
  const masked: string[] = [];
  const review: string[] = [];
  const cats: string[] = level === "strict" ? ["slur", "threat", "sexual", "profanity"]
    : level === "off" ? [] : ["slur", "threat", "sexual"];
  // Threats and sexual harassment are always sent for review, whatever the receiver's filter.
  const reviewCats = ["threat", "sexual"];
  const parts = text.split(/(\s+)/);
  // Join spelled-out words ("f u c k") back together for matching.
  const keys = parts.map(function (p) { return collapse(normalise(p).replace(/[^a-z]/g, "")); });
  // "1" can stand for i or l ("s1ut"): single words are also checked with the l reading.
  const keysL = parts.map(function (p) { return collapse(normalise(p, "l").replace(/[^a-z]/g, "")); });
  for (let i = 0; i < parts.length; i++) {
    if (keys[i] === "") { continue; }
    let joined = keys[i];
    let end = i;
    if (keys[i].length === 1) {
      let j = i + 1;
      while (j < parts.length && (keys[j] === "" ? /^\s+$/.test(parts[j]) : keys[j].length === 1)) {
        if (keys[j] !== "") { joined += keys[j]; end = j; }
        j++;
      }
    }
    let cat = wordCategory(joined);
    if (cat === "" && end === i) { cat = wordCategory(keysL[i]); }
    if (cat === "") { continue; }
    if (reviewCats.indexOf(cat) >= 0 && review.indexOf(cat) < 0) { review.push(cat); }
    if (cats.indexOf(cat) >= 0) {
      for (let k = i; k <= end; k++) {
        if (keys[k] !== "") { parts[k] = stars(parts[k]); }
      }
      if (masked.indexOf(cat) < 0) { masked.push(cat); }
    }
    i = end;
  }
  // Multi-word threats ("i will kill you") are matched on the whole message.
  // Checked on the plain text (keeps numbers like "16") and on the look-alike-normalised text ("k1ll").
  const plain = " " + normaliseSpaces(text.toLowerCase()) + " ";
  const whole = " " + normaliseSpaces(normalise(text)) + " ";
  for (let p = 0; p < SAFETY_PHRASES.length; p++) {
    const entry = SAFETY_PHRASES[p];
    if ((hasPhrase(plain, entry[0]) || hasPhrase(whole, entry[0])) && review.indexOf(entry[1]) < 0) { review.push(entry[1]); }
  }
  return { text: parts.join(""), masked: masked, review: review };
}

function wordCategory(word: string): string {
  for (const cat in SAFETY_WORDS) {
    const list = SAFETY_WORDS[cat];
    for (let i = 0; i < list.length; i++) {
      if (word === collapse(list[i])) { return cat; }
    }
  }
  return "";
}

// "fuuuuck" → "fuck", "biiitch" → "bitch" (runs of the same letter become one; the lists get the same).
function collapse(w: string): string {
  return w.replace(/([a-z])\1+/g, "$1");
}

function stars(w: string): string {
  let s = "";
  for (let i = 0; i < w.length; i++) { s += /[\s]/.test(w.charAt(i)) ? w.charAt(i) : "*"; }
  return s;
}
