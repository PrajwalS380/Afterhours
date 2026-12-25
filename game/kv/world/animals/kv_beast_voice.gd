class_name KvBeastVoice
extends RefCounted
## The sounds of wolves and the snow leopard (K-46), made by numbers: KvBeastVoice.sound("howl1") → AudioStreamWAV, kept after the first time.
##   howl0 … howl3: four wolves, no two at the same height, so a pack is a chord that never quite fits; growl, snarl, snap: teeth;
##   yelp: hit; pant: running; step, run: 40 kg on snow; yowl: a snow leopard cannot roar, it cries; hiss; thump: it lands
## When they sound is the Lead's (S-18): KvBeast.steps, .hits and .doing say the moments.

const ALL := ["howl0", "howl1", "howl2", "howl3", "growl", "snarl", "snap", "yelp", "pant", "step", "run", "yowl", "hiss", "thump"]
const RATE := KvBearVoice.RATE
## [Hz at the start, at its height, at its end, s it takes to rise, s it lasts]
const HOWLS := [[290.0, 520.0, 330.0, 0.55, 3.6], [340.0, 612.0, 410.0, 0.35, 3.1], [250.0, 437.0, 270.0, 0.75, 4.0], [400.0, 705.0, 455.0, 0.30, 2.6]]

static var _kept := {}


static func sound(n: String) -> AudioStreamWAV:
	if not _kept.has(n):
		_kept[n] = KvBearVoice._wav(_made(n))
	return _kept[n]


## A voice that sings: overtones, louder near the hollows of its mouth. `pitch`, `loud`, `open` (0 lips nearly shut … 1): of seconds.
static func _song(s: float, pitch: Callable, loud: Callable, open: Callable, air: float, seed_: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := PackedFloat32Array()
	out.resize(int(s * RATE))
	var turn := 0.0
	var slow := 0.0
	var breath := 0.0
	var parts := PackedFloat32Array()
	parts.resize(9)
	var hz := 0.0
	for i in out.size():
		var t := i / float(RATE)
		slow = lerpf(slow, r.randf_range(-1.0, 1.0), 0.0007)
		if i % 32 == 0:                                     # its mouth moves slowly
			hz = pitch.call(t)
			var o: float = open.call(t)
			for h in 9:
				var f := hz * (h + 1)
				var one := f / lerpf(430.0, 760.0, o) - 1.0
				var two := f / lerpf(900.0, 1500.0, o) - 1.0
				parts[h] = (exp(-one * one * 6.0) + 0.35 * o * exp(-two * two * 14.0) + 0.05) / (1.0 + 0.55 * h)
		turn = fposmod(turn + hz * (1.0 + slow * 0.55) / RATE, 1.0)
		breath = lerpf(breath, r.randf_range(-1.0, 1.0), 0.22)
		var x := breath * air
		for h in 9:
			x += parts[h] * sin(TAU * turn * (h + 1))
		out[i] = x * float(loud.call(t))
	return out


static func _howl(which: int) -> PackedFloat32Array:
	var w: Array = HOWLS[which]
	var s: float = w[4]
	var breaks := s * (0.42 + 0.07 * which)                         # the voice tips over once and goes on lower
	return _song(s, func(t: float) -> float:
		var up := lerpf(w[0], w[1], smoothstep(0.0, w[3], t))
		var on := lerpf(up, w[1] * 0.93, smoothstep(breaks, breaks + 0.05, t))
		return lerpf(on, w[2], smoothstep(s * 0.66, s, t)) * (1.0 + 0.006 * sin(TAU * 5.2 * t) * smoothstep(0.6, 1.4, t)),
		func(t: float) -> float: return smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(s * 0.62, s * 0.99, t)) * (0.85 + 0.15 * sin(t * 2.1 + which)),
		func(t: float) -> float: return 0.25 + 0.45 * smoothstep(0.1, 0.7, t) * (1.0 - smoothstep(s * 0.6, s, t)), 0.05, 60 + which)


static func _made(n: String) -> PackedFloat32Array:
	var b := KvBearVoice._bump
	match n:
		"howl0", "howl1", "howl2", "howl3":
			return _howl(int(n.right(1)))
		"growl":
			return KvBearVoice._throat(2.0, Vector2(58, 71), Vector3(310, 820, 2100), 0.28, 0.35, func(t: float) -> float: return b.call(t, 0.0, 2.0, 0.35), 41)
		"snarl":
			return KvBearVoice._throat(1.1, Vector2(82, 128), Vector3(520, 1350, 2900), 0.36, 0.85, func(t: float) -> float: return b.call(t, 0.0, 1.1, 0.15), 42)
		"snap":                                                      # jaws shut on nothing
			return KvBearVoice._air(0.26, 900.0, 5200.0, func(t: float) -> float: return exp(-t * 95.0) + 0.45 * exp(-maxf(t - 0.014, 0.0) * 120.0) * float(t > 0.014) + 0.06 * exp(-t * 16.0), 43)
		"yelp":
			return _song(0.42, func(t: float) -> float: return lerpf(720.0, 1180.0, smoothstep(0.0, 0.07, t)) - 720.0 * smoothstep(0.10, 0.42, t),
				func(t: float) -> float: return b.call(t, 0.0, 0.42, 0.10), func(_t: float) -> float: return 0.9, 0.22, 44)
		"pant":
			return KvBearVoice._air(0.84, 500.0, 2600.0, func(t: float) -> float: return b.call(t, 0.0, 0.24, 0.35) + 0.55 * b.call(t, 0.25, 0.42, 0.4) + 0.95 * b.call(t, 0.42, 0.66, 0.35) + 0.5 * b.call(t, 0.67, 0.84, 0.4), 45)
		"step":
			return KvBearVoice._paw(0.14, 0.30, 46)
		"run":
			return KvBearVoice._paw(0.45, 0.26, 47)
		"yowl":
			var sings := _song(1.7, func(t: float) -> float: return lerpf(330.0, 545.0, smoothstep(0.0, 0.55, t)) - 230.0 * smoothstep(0.8, 1.7, t),
				func(t: float) -> float: return b.call(t, 0.0, 1.7, 0.35), func(t: float) -> float: return smoothstep(0.1, 0.6, t), 0.18, 48)
			var rough := KvBearVoice._throat(1.7, Vector2(110, 150), Vector3(620, 1300, 2600), 0.30, 0.6, func(t: float) -> float: return 0.55 * b.call(t, 0.1, 1.6, 0.4), 49)
			for i in sings.size():
				sings[i] += rough[i]
			return sings
		"hiss":
			return KvBearVoice._air(0.9, 1500.0, 7500.0, func(t: float) -> float: return b.call(t, 0.0, 0.9, 0.12), 50)
		"thump":
			return KvBearVoice._paw(2.2, 0.40, 51)
	return PackedFloat32Array()
