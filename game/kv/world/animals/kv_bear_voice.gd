class_name KvBearVoice
extends RefCounted
## The White Bear's sounds (K-45), made by numbers: KvBearVoice.sound("roar") → AudioStreamWAV, kept after the first time.
##   breath: one breath out of a big chest; sniff: three short ones in; growl: far down in its throat; roar; huff: the warning
##   through its nose; step: 450 kg on snow; run: the same at a gallop; claws: over ice or stone
## When they sound is the Lead's (S-18): KvBear.breathes, .steps and .hits say the moments.

const ALL := ["breath", "sniff", "growl", "roar", "huff", "step", "run", "claws"]
const RATE := 22050

static var _kept := {}


static func sound(n: String) -> AudioStreamWAV:
	if not _kept.has(n):
		_kept[n] = _made(n)
	return _kept[n]


## A throat: pulses that are never quite even, through a mouth of three hollows. `s` long, `pitch` Hz from … to, `open` the hollows.
static func _throat(s: float, pitch: Vector2, open: Vector3, rough: float, air: float, loud: Callable, seed_: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := PackedFloat32Array()
	out.resize(int(s * RATE))
	var hollows := [[open.x, 0.10, 0.0, 0.0], [open.y, 0.13, 0.0, 0.0], [open.z, 0.16, 0.0, 0.0]]
	var phase := 0.0
	var own := 1.0
	var pulse := 1.0
	var slow := 0.0
	var soft := 0.0
	for i in out.size():
		var t := i / float(RATE)
		var k := t / s
		slow = lerpf(slow, r.randf_range(-1.0, 1.0), 0.0009)
		phase += lerpf(pitch.x, pitch.y, sin(PI * k)) * own * (1.0 + slow * 1.6) / RATE
		if phase >= 1.0:
			phase -= 1.0
			own = 1.0 + r.randf_range(-rough, rough)               # that makes a growl of a hum
			pulse = r.randf_range(1.0 - 1.4 * rough, 1.0)
		var folds := pulse * (exp(-phase * 9.0) - 0.11)
		soft = lerpf(soft, r.randf_range(-1.0, 1.0), 0.45)
		var x: float = folds + soft * air * (0.35 + 0.65 * exp(-phase * 4.0))
		var y := 0.0
		for j in 3:
			var h: Array = hollows[j]
			var f: float = 2.0 * sin(PI * h[0] * (1.0 + 0.10 * sin(PI * k)) / RATE)
			h[2] += f * (x - h[2] * 0.0 - h[3] - h[1] * 2.0 * h[2])
			h[3] += f * h[2]
			y += h[2] * [1.0, 0.75, 0.40][j]
		out[i] = tanh(y * 1.5) * float(loud.call(t))
	return out


## Air through a wide or a narrow opening.
static func _air(s: float, low: float, high: float, loud: Callable, seed_: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := PackedFloat32Array()
	out.resize(int(s * RATE))
	var a := 0.0
	var b := 0.0
	var ka := 1.0 - exp(-TAU * high / RATE)
	var kb := 1.0 - exp(-TAU * low / RATE)
	for i in out.size():
		a = lerpf(a, r.randf_range(-1.0, 1.0), ka)
		b = lerpf(b, a, kb)
		out[i] = (a - b) * float(loud.call(i / float(RATE)))
	return out


static func _bump(t: float, from: float, to: float, sharp := 0.25) -> float:
	var k := (t - from) / (to - from)
	return smoothstep(0.0, sharp, k) * (1.0 - smoothstep(sharp, 1.0, k)) if k > 0.0 and k < 1.0 else 0.0


## A paw on snow: the weight, the crust that gives way, grains that go on settling.
static func _paw(heavy: float, long: float, seed_: int) -> PackedFloat32Array:
	var grains := _air(long, 900.0, 5200.0, func(t: float) -> float: return 0.55 * _bump(t, 0.0, long * 0.75, 0.12), seed_)
	var r := RandomNumberGenerator.new()
	r.seed = seed_ + 1
	var crack := 0.0
	for i in grains.size():
		var t := i / float(RATE)
		if r.randf() < 0.012 * exp(-t * 9.0):
			crack = r.randf_range(0.4, 1.0)
		crack *= 0.965
		grains[i] = grains[i] * (0.4 + crack) + heavy * sin(TAU * (62.0 * t - 60.0 * t * t)) * exp(-t * 17.0) * smoothstep(0.0, 0.006, t)
	return grains


static func _made(n: String) -> AudioStreamWAV:
	var x: PackedFloat32Array
	match n:
		"breath":
			x = _air(1.5, 180.0, 900.0, func(t: float) -> float: return _bump(t, 0.0, 1.45, 0.22), 11)
			var under := _throat(1.5, Vector2(34, 30), Vector3(210, 520, 1300), 0.35, 0.5, func(t: float) -> float: return 0.12 * _bump(t, 0.05, 1.1, 0.3), 12)
			for i in x.size():
				x[i] += under[i]
		"sniff":
			x = _air(1.0, 700.0, 3200.0, func(t: float) -> float: return _bump(t, 0.02, 0.24, 0.5) + 0.8 * _bump(t, 0.33, 0.53, 0.5) + 0.9 * _bump(t, 0.62, 0.92, 0.55), 13)
		"growl":
			x = _throat(2.4, Vector2(33, 41), Vector3(170, 430, 1150), 0.30, 0.30, func(t: float) -> float: return _bump(t, 0.0, 2.4, 0.35), 14)
		"roar":
			x = _throat(2.2, Vector2(48, 84), Vector3(330, 760, 1750), 0.34, 0.75, func(t: float) -> float: return smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(1.1, 2.15, t)), 15)
		"huff":
			x = _air(0.55, 220.0, 1700.0, func(t: float) -> float: return _bump(t, 0.0, 0.5, 0.10), 16)
			var low := _throat(0.55, Vector2(52, 44), Vector3(240, 600, 1400), 0.3, 0.6, func(t: float) -> float: return 0.4 * _bump(t, 0.0, 0.4, 0.12), 17)
			for i in x.size():
				x[i] += low[i]
		"step":
			x = _paw(0.8, 0.50, 18)
		"run":
			x = _paw(1.5, 0.34, 20)
		"claws":
			x = _air(0.30, 2200.0, 7000.0, func(t: float) -> float:
				var s := 0.0
				for q: float in [0.0, 0.018, 0.031, 0.052, 0.070]:
					s += exp(-(t - q) * 60.0) if t >= q else 0.0
				return s, 22)
	return _wav(x)


static func _wav(x: PackedFloat32Array) -> AudioStreamWAV:
	var most := 0.001
	for v in x:
		most = maxf(most, absf(v))
	var b := PackedByteArray()
	b.resize(x.size() * 2)
	for i in x.size():
		b.encode_s16(i * 2, int(x[i] / most * 0.89 * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w
