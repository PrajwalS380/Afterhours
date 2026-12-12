class_name VoiceCodec
extends RefCounted
## Voice packets for calls (PHN-004, D-1199): 12 kHz mono, IMA ADPCM (4 bits a sample, about 48 kbit/s), one packet
## every 40 ms. Each packet carries its own starting state, so a lost packet never garbles the next one.
## Packet: [version 1][seq u16 LE][predictor s16 LE][step index u8][240 bytes: two samples a byte, low nibble first]

const RATE := 12000
const FRAME := 480                      ## samples per packet (40 ms)
const HEADER := 6
const VERSION := 1

const STEPS := [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80,
	88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724,
	796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428,
	4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385,
	24623, 27086, 29794, 32767]
const INDEX_STEP := [-1, -1, -1, -1, 2, 4, 6, 8]

var _pred := 0
var _index := 0


## One packet from FRAME samples (-1..1). The encoder keeps its state between packets for a smooth sound.
func encode(samples: PackedFloat32Array, seq: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(HEADER + FRAME / 2)
	out[0] = VERSION
	out.encode_u16(1, seq & 0xffff)
	out.encode_s16(3, _pred)
	out[5] = _index
	var pred := _pred
	var index := _index
	for i in FRAME:
		var s := clampi(roundi((samples[i] if i < samples.size() else 0.0) * 32767.0), -32768, 32767)
		var step: int = STEPS[index]
		var diff := s - pred
		var code := 0
		if diff < 0:
			code = 8
			diff = -diff
		var delta := step >> 3
		if diff >= step:
			code |= 4
			diff -= step
			delta += step
		if diff >= step >> 1:
			code |= 2
			diff -= step >> 1
			delta += step >> 1
		if diff >= step >> 2:
			code |= 1
			delta += step >> 2
		pred = clampi(pred - delta if code & 8 else pred + delta, -32768, 32767)
		index = clampi(index + int(INDEX_STEP[code & 7]), 0, 88)
		var at := HEADER + (i >> 1)
		out[at] = out[at] | (code << 4 if i & 1 else code)
	_pred = pred
	_index = index
	return out


## FRAME samples from a packet, or an empty array for a broken one.
static func decode(packet: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	if packet.size() != HEADER + FRAME / 2 or packet[0] != VERSION:
		return out
	out.resize(FRAME)
	var pred := packet.decode_s16(3)
	var index := clampi(packet[5], 0, 88)
	for i in FRAME:
		var b := packet[HEADER + (i >> 1)]
		var code := (b >> 4) & 15 if i & 1 else b & 15
		var step: int = STEPS[index]
		var delta := step >> 3
		if code & 4:
			delta += step
		if code & 2:
			delta += step >> 1
		if code & 1:
			delta += step >> 2
		pred = clampi(pred - delta if code & 8 else pred + delta, -32768, 32767)
		index = clampi(index + int(INDEX_STEP[code & 7]), 0, 88)
		out[i] = pred / 32768.0
	return out


static func seq_of(packet: PackedByteArray) -> int:
	return packet.decode_u16(1) if packet.size() >= HEADER else -1


## Loudness (RMS) of a frame, for the "only send when someone speaks" gate.
static func rms(samples: PackedFloat32Array) -> float:
	if samples.is_empty():
		return 0.0
	var sum := 0.0
	for s in samples:
		sum += s * s
	return sqrt(sum / samples.size())


## Turns stereo frames at `from_rate` into mono samples at RATE. `state` keeps the fractional position between calls.
static func to_mono_12k(frames: PackedVector2Array, from_rate: float, state: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var ratio := from_rate / RATE
	var pos: float = state.get("pos", 0.0)
	var acc: float = state.get("acc", 0.0)
	var n: int = state.get("n", 0)
	for f in frames:
		acc += (f.x + f.y) * 0.5
		n += 1
		pos += 1.0
		if pos >= ratio:
			pos -= ratio
			out.append(acc / n)   # a box average: cheap and enough to stop aliasing hiss
			acc = 0.0
			n = 0
	state["pos"] = pos
	state["acc"] = acc
	state["n"] = n
	return out
