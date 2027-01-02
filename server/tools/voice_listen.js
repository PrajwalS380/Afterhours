// Makes a sound file of a reported voice (LB-6). For moderators.
//   node voice_listen.js <file with the answer of kv_voice_evidence, {"parts": [...]}> <out.wav>
// Silence between words stays as long as it was. The steps are those of game/audio/voice_codec.gd.
const fs = require("fs");
const RATE = 12000, FRAME = 480, HEADER = 6;
const STEPS = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253,
  279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871,
  5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767];
const TURN = [-1, -1, -1, -1, 2, 4, 6, 8];
const within = (x, a, b) => Math.max(a, Math.min(b, x));

function frame(p) {
  if (p.length !== HEADER + FRAME / 2 || p[0] !== 1) return null;
  const out = new Int16Array(FRAME);
  let pred = p.readInt16LE(3), at = within(p[5], 0, 88);
  for (let i = 0; i < FRAME; i++) {
    const b = p[HEADER + (i >> 1)], code = i & 1 ? b >> 4 : b & 15, step = STEPS[at];
    const d = (step >> 3) + (code & 4 ? step : 0) + (code & 2 ? step >> 1 : 0) + (code & 1 ? step >> 2 : 0);
    pred = within(code & 8 ? pred - d : pred + d, -32768, 32767);
    at = within(at + TURN[code & 7], 0, 88);
    out[i] = pred;
  }
  return out;
}

// → {samples: Int16Array, pieces, seconds}
function decode(parts) {
  const all = Buffer.concat(parts.map((p) => Buffer.from(p, "base64")));
  const pieces = [];
  let end = 0;
  for (let i = 0; i + 6 <= all.length;) {
    const ms = all.readUInt32LE(i), n = all.readUInt16LE(i + 4);
    const f = frame(all.subarray(i + 6, i + 6 + n));
    i += 6 + n;
    if (!f || ms > 61000) continue;
    // A line that stood still sends much at once: one piece follows the other then. A pause longer than that stays.
    const from = Math.max(end, Math.round(ms * RATE / 1000) - RATE / 5);
    pieces.push([from, f]);
    end = from + FRAME;
  }
  const samples = new Int16Array(end);
  for (const [from, f] of pieces) samples.set(f, from);
  return { samples, pieces: pieces.length, seconds: end / RATE };
}

function wav(samples) {
  const h = Buffer.alloc(44), n = samples.length * 2;
  h.write("RIFF", 0); h.writeUInt32LE(36 + n, 4); h.write("WAVEfmt ", 8); h.writeUInt32LE(16, 16); h.writeUInt16LE(1, 20); h.writeUInt16LE(1, 22);
  h.writeUInt32LE(RATE, 24); h.writeUInt32LE(RATE * 2, 28); h.writeUInt16LE(2, 32); h.writeUInt16LE(16, 34); h.write("data", 36); h.writeUInt32LE(n, 40);
  return Buffer.concat([h, Buffer.from(samples.buffer, samples.byteOffset, n)]);
}

module.exports = { decode, wav };
if (require.main === module) {
  const [from, to] = process.argv.slice(2);
  const r = decode(JSON.parse(fs.readFileSync(from)).parts);
  fs.writeFileSync(to, wav(r.samples));
  console.log(r.seconds.toFixed(1) + " s, " + r.pieces + " pieces");
}
