class_name KvRuinSounds
extends RefCounted
## What things sound like when they break (K-29), made here while the game loads, on another core.

const RATE := 22050
static var _bank := {}
static var _task := -1
static var _collected := false


static func of(what: String) -> AudioStreamWAV:
	return _bank.get(what)


static func make() -> void:
	if _task >= 0:
		return
	_task = WorkerThreadPool.add_task(func() -> void:
		var out := {"tin": blow([[182.0, 0.30, 9.0], [413.0, 0.24, 11.0], [977.0, 0.16, 15.0], [1630.0, 0.10, 22.0]], 0.55, 0.35, 3),
			"clang": blow([[311.0, 0.32, 6.0], [742.0, 0.26, 7.0], [1487.0, 0.18, 10.0], [2310.0, 0.10, 14.0]], 0.7, 0.18, 4),
			"wood": blow([[118.0, 0.55, 17.0], [263.0, 0.30, 24.0], [540.0, 0.14, 34.0]], 0.32, 0.4, 5),
			"brick": blow([[96.0, 0.42, 26.0], [610.0, 0.20, 42.0], [1240.0, 0.13, 55.0]], 0.28, 0.65, 6),
			"tin_flap": flap(), "tin_tear": tear(), "crack": KvShelters.make_crack(), "splinter": splinter(), "grind": grind(), "burst": burst(),
			"rattle": rattle(), "bang": bang(), "hiss": hiss(), "gust": gust(),
			"glass": glass(), "bulb": bulb(), "tinkle": tinkle(), "spit": spit(), "ping": blow([[1980.0, 0.30, 16.0], [3120.0, 0.24, 20.0], [5260.0, 0.14, 26.0]], 0.35, 0.5, 21), "thud": blow([[74.0, 0.40, 40.0], [190.0, 0.18, 60.0]], 0.2, 0.7, 22),
			"howl": howl(), "wave": wave(), "cloth": cloth()}
		_bank = out, true)


## Somebody else waits for it (tests, films).
static func wait() -> void:
	make()
	finish()


## A task nobody ever collects makes the game crash when it closes.
static func finish() -> void:
	if _task >= 0 and not _collected:
		_collected = true
		WorkerThreadPool.wait_for_task_completion(_task)


## One blow: tones that die away, and a crack at the start.
static func blow(tones: Array, long: float, noise: float, seed_: int) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return KvShelters._wav(int(RATE * long), func(i: int) -> float:
		var s := i / float(RATE)
		var out := noise * r.randf_range(-1, 1) * exp(-55.0 * s)
		for t: Array in tones:
			out += t[1] * sin(TAU * t[0] * s) * exp(-t[2] * s)
		return out)


## A pane that comes down: a crack, then splinters that ring one after the other.
static func glass() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var bits := []
	for i in 34:
		bits.append([0.02 + 0.9 * r.randf() * r.randf(), r.randf_range(2300.0, 7800.0), r.randf_range(0.05, 0.16), r.randf_range(22.0, 60.0)])
	return KvShelters._wav(int(RATE * 1.2), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.5 * r.randf_range(-1, 1) * exp(-38.0 * s)
		for b: Array in bits:
			if s > b[0]:
				out += b[2] * sin(TAU * b[1] * (s - b[0])) * exp(-b[3] * (s - b[0]))
		return out)


## A lamp that bursts (K-36): there was no air in it, so it claps, and its thin glass rings high and short.
static func bulb() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var bits := []
	for i in 22:
		bits.append([0.012 + 0.22 * r.randf() * r.randf(), r.randf_range(3400.0, 9200.0), r.randf_range(0.05, 0.14), r.randf_range(45.0, 110.0)])
	return KvShelters._wav(int(RATE * 0.5), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.75 * r.randf_range(-1, 1) * exp(-95.0 * s) + 0.7 * sin(TAU * 210.0 * s * exp(-6.0 * s)) * exp(-42.0 * s)
		for b: Array in bits:
			if s > b[0]:
				out += b[2] * sin(TAU * b[1] * (s - b[0])) * exp(-b[3] * (s - b[0]))
		return out)


## Its pieces on wet stone.
static func tinkle() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 32
	var bits := []
	for i in 16:
		bits.append([0.55 * r.randf() * r.randf(), r.randf_range(4200.0, 9000.0), r.randf_range(0.08, 0.26), r.randf_range(50.0, 130.0)])
	return KvShelters._wav(int(RATE * 0.7), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.0
		for b: Array in bits:
			if s > b[0]:
				out += b[2] * (sin(TAU * b[1] * (s - b[0])) + 0.4 * r.randf_range(-1, 1) * exp(-300.0 * (s - b[0]))) * exp(-b[3] * (s - b[0]))
		return out)


## A bare wire in the rain.
static func spit() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 33
	return KvShelters._wav(int(RATE * 0.16), func(i: int) -> float:
		var s := i / float(RATE)
		return 0.7 * r.randf_range(-1, 1) * (0.35 + 0.65 * maxf(sin(TAU * 100.0 * s), 0.0)) * exp(-22.0 * s))


## Many small blows at `times`: [s, how loud, pitch]
static func _many(long: float, times: Array, seed_: int, extra: Callable) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return KvShelters._wav(int(RATE * long), func(i: int) -> float:
		var s := i / float(RATE)
		var out: float = extra.call(s, r)
		for t: Array in times:
			var u: float = s - t[0]
			if u > 0.0 and u < 0.35:
				out += t[1] * (0.5 * sin(TAU * t[2] * u) * exp(-24.0 * u) + 0.35 * sin(TAU * t[2] * 2.7 * u) * exp(-34.0 * u) + 0.4 * r.randf_range(-1, 1) * exp(-70.0 * u))
		return out)


static func _spread(n: int, long: float, seed_: int, loud: Vector2, pitch: Vector2) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var out := []
	for i in n:
		out.append([r.randf() * long * 0.85, r.randf_range(loud.x, loud.y), r.randf_range(pitch.x, pitch.y)])
	return out


static func flap() -> AudioStreamWAV:
	var hum := func(s: float, _r: RandomNumberGenerator) -> float:
		return 0.10 * sin(TAU * 143.0 * s + 5.0 * sin(TAU * 19.0 * s)) * (0.5 + 0.5 * sin(TAU * 1.4 * s)) * sin(PI * s / 1.5)
	return _many(1.5, _spread(15, 1.5, 11, Vector2(0.10, 0.45), Vector2(210, 620)), 11, hum)


static func tear() -> AudioStreamWAV:
	var low := [0.0]
	var shriek := func(s: float, r: RandomNumberGenerator) -> float:
		low[0] += (r.randf_range(-1, 1) - low[0]) * 0.10
		var f := 560.0 + 260.0 * sin(s * 5.0) + 340.0 * s
		return 1.2 * low[0] * exp(-1.0 * s) + 0.20 * sin(TAU * f * s + 6.0 * sin(TAU * 71.0 * s)) * smoothstep(0.0, 0.05, s) * smoothstep(1.5, 0.5, s)
	return _many(2.4, _spread(20, 2.0, 12, Vector2(0.25, 0.9), Vector2(130, 480)), 12, shriek)


static func splinter() -> AudioStreamWAV:
	var low := [0.0]
	var fall := func(s: float, r: RandomNumberGenerator) -> float:
		low[0] += (r.randf_range(-1, 1) - low[0]) * 0.05
		return 2.6 * low[0] * (exp(-14.0 * s) + smoothstep(0.35, 0.55, s) * exp(-2.2 * (s - 0.4))) + 0.5 * sin(TAU * 52.0 * s) * smoothstep(0.38, 0.45, s) * exp(-5.0 * maxf(s - 0.42, 0.0))
	return _many(2.4, _spread(24, 1.9, 13, Vector2(0.2, 0.8), Vector2(110, 520)), 13, fall)


static func grind() -> AudioStreamWAV:
	var low := [0.0, 0.0]
	return KvShelters._wav(int(RATE * 1.6), func(i: int) -> float:
		var s := i / float(RATE)
		var r := fposmod(sin(i * 12.9898) * 43758.5453, 1.0) * 2.0 - 1.0
		low[0] += (r - low[0]) * 0.09
		low[1] += (low[0] - low[1]) * 0.03
		var stick := pow(0.5 + 0.5 * sin(TAU * (7.0 + 3.0 * sin(s * 4.0)) * s), 3.0)
		return clampf((1.5 * (low[0] - low[1]) * stick + 0.22 * sin(TAU * 61.0 * s) * stick) * sin(PI * s / 1.6), -1, 1))


static func burst() -> AudioStreamWAV:
	var low := [0.0, 0.0]
	var roar := func(s: float, r: RandomNumberGenerator) -> float:
		var n := r.randf_range(-1, 1)
		low[0] += (n - low[0]) * 0.22
		low[1] += (n - low[1]) * 0.04
		return 0.50 * low[0] * smoothstep(0.0, 0.2, s) * exp(-0.75 * s) + 2.2 * low[1] * exp(-1.5 * s) + 0.75 * sin(TAU * (43.0 + 26.0 * exp(-20.0 * s)) * s) * exp(-4.0 * s)
	return _many(3.2, _spread(26, 1.6, 14, Vector2(0.15, 0.6), Vector2(90, 700)), 14, roar)


static func rattle() -> AudioStreamWAV:
	var times := []
	for k in 13:
		times.append([0.08 + 0.085 * k + 0.02 * sin(k * 3.0), 0.55 * sin(PI * (k + 0.5) / 13.0), 190.0 + 40.0 * (k % 3)])
	return _many(1.4, times, 15, func(_s: float, _r: RandomNumberGenerator) -> float: return 0.0)


static func bang() -> AudioStreamWAV:
	var low := [0.0]
	var wind_ := func(s: float, r: RandomNumberGenerator) -> float:
		low[0] += (r.randf_range(-1, 1) - low[0]) * (0.05 + 0.05 * sin(s * 2.0))
		return 1.5 * low[0] * smoothstep(0.1, 0.6, s) * smoothstep(2.8, 1.4, s) + 0.9 * sin(TAU * (58.0 + 40.0 * exp(-30.0 * s)) * s) * exp(-7.0 * s)
	return _many(2.8, [[0.0, 0.9, 170.0], [0.02, 0.7, 330.0], [0.17, 1.0, 120.0], [0.19, 0.5, 410.0], [0.88, 0.3, 150.0], [1.62, 0.25, 180.0]], 16, wind_)


static func hiss() -> AudioStreamWAV:
	var low := [0.0]
	return KvShelters._wav(int(RATE * 1.3), func(i: int) -> float:
		var s := i / float(RATE)
		var r := fposmod(sin(i * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0
		low[0] += (r - low[0]) * 0.5
		var out := 0.0
		for a: Array in [[0.0, 0.5, 9.0], [0.31, 0.8, 5.0], [0.78, 0.4, 7.0]]:
			var u: float = s - a[0]
			if u > 0.0:
				out += a[1] * exp(-a[2] * u) * minf(u * 60.0, 1.0)
		return 0.45 * (r - low[0]) * out)


static func gust() -> AudioStreamWAV:
	var low := [0.0, 0.0]
	var blow_ := func(s: float, r: RandomNumberGenerator) -> float:
		var n := r.randf_range(-1, 1)
		low[0] += (n - low[0]) * (0.03 + 0.16 * exp(-3.0 * s))
		return 2.0 * low[0] * smoothstep(0.0, 0.05, s) * exp(-1.6 * s) + 0.35 * sin(TAU * 71.0 * s + 2.0 * sin(TAU * 9.0 * s)) * exp(-2.4 * s)
	return _many(2.4, [[0.02, 0.5, 240.0], [0.35, 0.5, 520.0], [0.44, 0.4, 700.0], [0.71, 0.35, 460.0]], 17, blow_)


## The great storm between houses (K-31): two voices of the wind that never settle. A loop of 7 s.
static func howl() -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var a := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var long := 7.0
	return KvShelters._wav(int(RATE * long), func(i: int) -> float:
		var s := i / float(RATE)
		var n := r.randf_range(-1, 1)
		a[0] += (n - a[0]) * 0.20
		a[5] += (n - a[5]) * 0.018
		var bend := 0.5 + 0.5 * sin(TAU * s * 2.0 / long + 0.9 * sin(TAU * s / long))
		var f := 2.0 * sin(PI * (240.0 + 210.0 * bend) / RATE)
		a[1] += f * a[2]
		a[2] += f * (a[0] - a[1] - 0.07 * a[2])
		var f2 := 2.0 * sin(PI * (610.0 + 330.0 * bend * bend) / RATE)
		a[3] += f2 * a[4]
		a[4] += f2 * (a[0] - a[3] - 0.05 * a[4])
		return clampf((0.50 * a[1] + 0.22 * a[3] * bend + 1.6 * a[5] + 0.10 * a[0]) * smoothstep(0.0, 0.08, s) * smoothstep(long, long - 0.08, s), -1, 1), true)


## A wave that hits the harbour's edge: the blow, the water in the air, and all of it falling on stone.
static func wave() -> AudioStreamWAV:
	var low := [0.0, 0.0]
	return _many(3.4, _spread(18, 2.4, 33, Vector2(0.03, 0.12), Vector2(300, 900)), 33, func(s: float, r: RandomNumberGenerator) -> float:
		var n := r.randf_range(-1, 1)
		low[0] += (n - low[0]) * 0.028
		low[1] += (n - low[1]) * 0.35
		return 2.4 * low[0] * smoothstep(0.0, 0.05, s) * exp(-1.9 * s) + 0.8 * sin(TAU * (38.0 + 20.0 * exp(-9.0 * s)) * s) * exp(-4.5 * s) + 0.55 * low[1] * (0.4 * exp(-5.0 * s) + smoothstep(0.35, 0.95, s) * exp(-1.7 * maxf(s - 0.9, 0.0))))


## Wet cloth beaten by the wind.
static func cloth() -> AudioStreamWAV:
	var hits := []
	for k in 7:
		hits.append([0.03 + 0.105 * k + 0.02 * sin(k * 5.0), 0.4 + 0.3 * sin(k * 2.3), 74.0 + 22.0 * (k % 3)])
	var low := [0.0]
	return _many(1.0, hits, 34, func(s: float, r: RandomNumberGenerator) -> float:
		low[0] += (r.randf_range(-1, 1) - low[0]) * 0.16
		return 0.9 * low[0] * pow(0.5 + 0.5 * sin(TAU * 9.4 * s), 4.0) * sin(PI * minf(s, 1.0)))
