// Seeded random numbers for the mystery builder (SYS-M1). Pure functions: no Nakama calls, no Date, no Math.random,
// so the same seed gives the same case in Node tests and in Nakama. Names start with "mys" (one global ES5 file).

// FNV-1a: a short text → an unsigned 32-bit number. Used for seeds (world id + case number) and sub-seeds.
function mysHash(text: string): number {
  let h = 0x811c9dc5;
  const s = String(text);
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i);
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

// mulberry32: a small, fast generator with good spread. Returns a function giving numbers in [0, 1).
function mysRng(seed: number): () => number {
  let a = seed >>> 0;
  return function () {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// A whole number in [0, n).
function mysPick(rng: () => number, n: number): number {
  return Math.floor(rng() * n) % n;
}

// Fisher–Yates shuffle of a copy.
function mysShuffle<T>(rng: () => number, list: T[]): T[] {
  const out = list.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j = mysPick(rng, i + 1);
    const tmp = out[i];
    out[i] = out[j];
    out[j] = tmp;
  }
  return out;
}

// SYS-M1 edge case: "Seeds are hash(worldId, caseNo)". The optional server-only salt keeps seeds unguessable even if
// someone learns the world id and case number.
function mysSeedFor(worldId: string, caseNo: number, salt: string): number {
  return mysHash(String(salt || "") + "|" + String(worldId) + "|" + String(caseNo));
}
