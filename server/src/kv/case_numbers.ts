// KV-30.1: case numbers that never repeat (docs/kaalvansh/bible/29-detailed-design.md, 29.1).
// A counter goes in, a mixed number below n comes out. Two counters can never give the same number.

/** A keyed hash that returns a whole number from 0 to 2^32-1. On the server: kvHasher(nk, secret). */
type KvHash = (text: string) => number;

function kvHasher(nk: nkruntime.Nakama, secret: string): KvHash {
  return function (text: string): number {
    const b = new Uint8Array(nk.hmacSha256Hash(text, secret));
    return ((b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]) >>> 0;
  };
}

function kvMix(k: number, n: number, epoch: number, hash: KvHash): number {
  if (!(k >= 0 && k < n) || Math.floor(k) !== k) throw new Error("kvMix: number outside its range");
  const a = Math.ceil(Math.sqrt(n));
  let x = k;
  do {
    let left = Math.floor(x / a);
    let right = x % a;
    for (let r = 0; r < 6; r++) {
      const next = (left + hash("case|" + epoch + "|" + r + "|" + right)) % a;
      left = right;
      right = next;
    }
    x = left * a + right;
  } while (x >= n);
  return x;
}

/** Cuts one number into picks, one from each list. */
function kvPicks(x: number, sizes: number[]): number[] {
  const out: number[] = [];
  for (let i = 0; i < sizes.length; i++) {
    out.push(x % sizes[i]);
    x = Math.floor(x / sizes[i]);
  }
  return out;
}
