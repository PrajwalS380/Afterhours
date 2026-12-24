extends Node
## Procedurally generated sounds (UX-001), autoload "SoundBank". No audio files are needed yet:
## gunshots, footsteps, thunder and a rain loop are synthesised once at start-up. Real recorded sounds
## replace these in the art/audio pass — the players that use them won't change.

const RATE := 22050

var gunshot: AudioStreamWAV
var gunshot_far: AudioStreamWAV
## Gunshots (D-1293): three takes near and far, so a burst never repeats one sample. Near: the supersonic crack, the
## muzzle's boom, the action's clack, then the street answering (slapback echoes off the buildings and a long low
## tail). Far: the crack arrives first and thin, the boom rolls in after it, the echoes smear into thunder.
var gunshots: Array[AudioStreamWAV] = []
var gunshots_far: Array[AudioStreamWAV] = []
var footstep_hard: AudioStreamWAV
var footstep_metal: AudioStreamWAV
## Footsteps by surface (D-1290): "hard" (concrete), "metal" (container roofs), "wet" (concrete in the rain), four
## takes each so no two steps in a row sound the same: the heel strikes, then the toe, the sole scuffs.
var footsteps := {}
var thunder: AudioStreamWAV
var rain_loop: AudioStreamWAV
var hit_tick: AudioStreamWAV
## DR-049: the clock-tower bell at midnight. Bell partials (hum, prime, tierce, quint, nominal) with long decays.
var clock_bell: AudioStreamWAV
## DR-049: radio static when the 8 PM briefing comes on.
var radio_crackle: AudioStreamWAV
var traffic_loop: AudioStreamWAV     ## UX-002: distant traffic rumble with slow swells
var music_loop: AudioStreamWAV       ## UX-002: a muffled club beat through walls (never a gameplay cue)
var hum_loop: AudioStreamWAV         ## UX-002: neon sign hum (50 Hz mains and its harmonics)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Quick placeholders now; the real takes are built on a worker thread (about 0.4 s of work on a PC, more on a
	# phone) and swapped in when ready, so start-up is not slower (D-1293).
	gunshot = _make(0.45, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 26.0) * 0.9 + sin(TAU * 55.0 * t) * exp(-t * 14.0) * 0.8)
	gunshot_far = _make(0.9, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 7.0) * 0.35 + sin(TAU * 40.0 * t) * exp(-t * 6.0) * 0.4, true)
	gunshots = [gunshot]
	gunshots_far = [gunshot_far]
	_shots_task = WorkerThreadPool.add_task(_build_shots, true)
	for kind: String in ["hard", "metal", "wet"]:
		var takes: Array[AudioStreamWAV] = []
		for i in 4:
			takes.append(_step(rng, kind))
		footsteps[kind] = takes
	footstep_hard = footsteps.hard[0]
	footstep_metal = footsteps.metal[0]
	hit_tick = _make(0.05, func(t: float) -> float:
		return sin(TAU * 1500.0 * t) * exp(-t * 90.0) * 0.5)
	clock_bell = _make(3.2, func(t: float) -> float:
		var f := 196.0
		var v := sin(TAU * f * 0.5 * t) * exp(-t * 0.9) * 0.30 + sin(TAU * f * t) * exp(-t * 1.4) * 0.30 \
			+ sin(TAU * f * 1.2 * t) * exp(-t * 1.9) * 0.18 + sin(TAU * f * 1.5 * t) * exp(-t * 2.4) * 0.12 \
			+ sin(TAU * f * 2.0 * t) * exp(-t * 3.0) * 0.16 + sin(TAU * f * 2.74 * t) * exp(-t * 6.0) * 0.10
		return v * minf(t * 400.0, 1.0), true)
	radio_crackle = _make(0.6, func(t: float) -> float:
		var pop := 0.9 if rng.randf() < 0.004 else 0.0
		return (rng.randf_range(-1, 1) * 0.22 + pop * rng.randf_range(-1, 1)) * minf(t * 30.0, 1.0) * exp(-t * 3.5))
	var brown := [0.0]
	thunder = _make(2.6, func(t: float) -> float:
		brown[0] = clampf(brown[0] + rng.randf_range(-0.06, 0.06), -1.0, 1.0)
		var env := minf(t * 4.0, 1.0) * exp(-t * 1.3)
		return brown[0] * env * 1.4)
	rain_loop = _make(2.0, func(_t: float) -> float: return rng.randf_range(-1, 1) * 0.16, true)
	rain_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rain_loop.loop_end = int(2.0 * RATE)
	# UX-002 city ambience. Each loop is a whole number of its own cycles, so it repeats without a click.
	var rumble := [0.0]
	traffic_loop = _loop(4.0, func(t: float) -> float:
		rumble[0] = clampf(rumble[0] * 0.995 + rng.randf_range(-0.02, 0.02), -1.0, 1.0)
		var swell := 0.6 + 0.4 * sin(TAU * t / 4.0)       # a car passing far away every few seconds
		return rumble[0] * 2.2 * swell, true)
	music_loop = _loop(2.4, func(t: float) -> float:
		var beat := fmod(t, 0.6)                          # 100 BPM kick, heard through a wall
		var kick := sin(TAU * (45.0 + 60.0 * exp(-beat * 30.0)) * beat) * exp(-beat * 9.0)
		var bar := int(t / 0.6) % 4
		var root: float = [110.0, 110.0, 98.0, 130.0][bar]
		var pad := (sin(TAU * root * t) + 0.5 * sin(TAU * root * 1.5 * t)) * 0.12
		return (kick * 0.7 + pad) * 0.5, true)
	hum_loop = _loop(1.0, func(t: float) -> float:
		return (sin(TAU * 50.0 * t) * 0.5 + sin(TAU * 100.0 * t) * 0.3 + sin(TAU * 150.0 * t) * 0.12) * 0.35 \
			+ rng.randf_range(-1, 1) * 0.01)


## SYS-C1 (D-1182): the Drift's sounds, made on first use (most sessions never hear them):
## {rumble: deep ground roar loop, siren: a slow rising-falling wail loop (one cycle per 4 s), rubble: falling stone}.
var _drift := {}


func drift_sounds() -> Dictionary:
	if not _drift.is_empty():
		return _drift
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var deep := [0.0, 0.0]
	var rumble := _loop(4.0, func(t: float) -> float:
		deep[0] = clampf(deep[0] * 0.998 + rng.randf_range(-0.03, 0.03), -1.0, 1.0)   # brown noise: the ground
		deep[1] = deep[1] * 0.9 + deep[0] * 0.1                                      # and lower still
		return (deep[1] * 3.0 + sin(TAU * 31.0 * t) * 0.15) * (0.75 + 0.25 * sin(TAU * t / 2.0)), true)
	var phase := [0.0]
	var siren := _loop(4.0, func(t: float) -> float:
		var f := 430.0 + 260.0 * (0.5 - 0.5 * cos(TAU * t / 4.0))                     # up and down once every 4 s
		phase[0] += TAU * f / RATE
		return (sin(phase[0]) * 0.5 + sin(phase[0] * 2.0) * 0.12) * 0.45, true)
	var rubble := _make(2.6, func(t: float) -> float:
		var hits := 0.0
		for k in 6:
			var at := 0.05 + k * 0.33 + 0.07 * sin(k * 3.1)
			if t > at:
				hits += rng.randf_range(-1, 1) * exp(-(t - at) * (9.0 + k)) * (1.0 - k * 0.12)
		return hits * 0.7 + rng.randf_range(-1, 1) * 0.15 * exp(-t * 1.2), true)
	_drift = {"rumble": rumble, "siren": siren, "rubble": rubble}
	return _drift


## SYS-W11 (D-1185): the train ride, made on first use: {run: wheels rolling with the ta-dum ta-dum of the rail
## joints (a 2.4 s loop), horn: two-tone, doors: a hiss and a clunk}.
var _train := {}


func train_sounds() -> Dictionary:
	if not _train.is_empty():
		return _train
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var low := [0.0]
	var run := _loop(2.4, func(t: float) -> float:
		low[0] = low[0] * 0.97 + rng.randf_range(-1, 1) * 0.03
		var roll: float = low[0] * 2.2 + sin(TAU * 47.0 * t) * 0.05
		var clack := 0.0
		for at in [0.1, 0.24, 1.3, 1.44]:                     # two bogies over one joint, twice per loop
			if t > at:
				clack += sin(TAU * 180.0 * (t - at)) * exp(-(t - at) * 40.0) * 0.55
		return roll + clack, true)
	var horn := _make(1.6, func(t: float) -> float:
		var f := 330.0 if t < 0.7 else 277.0
		var env := minf(1.0, t * 20.0) * (1.0 if t < 1.45 else (1.6 - t) / 0.15)
		return (sin(TAU * f * t) * 0.4 + sin(TAU * f * 2.0 * t) * 0.18 + sin(TAU * f * 3.0 * t) * 0.08) * env * 0.7)
	var doors := _make(1.2, func(t: float) -> float:
		var hiss := rng.randf_range(-1, 1) * 0.25 * exp(-t * 2.5)
		var clunk := sin(TAU * 70.0 * (t - 0.9)) * exp(-(t - 0.9) * 18.0) * 0.8 if t > 0.9 else 0.0
		return hiss + clunk, true)
	_train = {"run": run, "horn": horn, "doors": doors}
	return _train


func _loop(seconds: float, fn: Callable, smooth := false) -> AudioStreamWAV:
	var s := _make(seconds, fn, smooth)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(seconds * RATE)
	return s


var _shots_task := -1


## The worker's job: three takes near and far, handed back to the main thread.
func _build_shots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1193
	var near: Array[AudioStreamWAV] = []
	var far: Array[AudioStreamWAV] = []
	for i in 3:
		near.append(_shot(rng, false))
		far.append(_shot(rng, true))
	_set_shots.call_deferred(near, far)


func _set_shots(near: Array[AudioStreamWAV], far: Array[AudioStreamWAV]) -> void:
	gunshots = near
	gunshots_far = far
	gunshot = near[0]
	gunshot_far = far[0]


## Waits for the gunshot takes (tests and tools): true once they are in.
func shots_ready() -> bool:
	if _shots_task >= 0 and WorkerThreadPool.is_task_completed(_shots_task):
		WorkerThreadPool.wait_for_task_completion(_shots_task)
		_shots_task = -1
	return _shots_task < 0 and gunshots.size() == 3


func _exit_tree() -> void:
	if _shots_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_shots_task)


## One take of a gunshot (D-1293), `far` as heard from over 60 m away.
func _shot(rng: RandomNumberGenerator, far: bool) -> AudioStreamWAV:
	var boom_f := rng.randf_range(48.0, 62.0)
	var echoes: Array = []                              # [delay s, strength]: walls across the street, then further
	for i in 4:
		echoes.append([rng.randf_range(0.07, 0.11) + i * rng.randf_range(0.07, 0.13), rng.randf_range(0.25, 0.4) / (1.0 + i * 0.6)])
	var lp := [0.0, 0.0]                               # a low-passed noise (the boom's body), a slower one (the tail)
	var gap := rng.randf_range(0.12, 0.2) if far else 0.0   # far away, the boom lags the crack
	var seconds := 1.6 if far else 1.1
	return _make(seconds, func(t: float) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp[0] = float(lp[0]) * 0.7 + n * 0.3
		lp[1] = float(lp[1]) * 0.97 + n * 0.03
		var v := 0.0
		# The crack: a very short, bright N-wave (near) or a thin tick (far).
		if t < 0.004:
			v += (1.0 - t / 0.002) * (0.35 if far else 1.0)
		v += n * exp(-t * (220.0 if not far else 400.0)) * (0.7 if not far else 0.2)
		# The boom: a thump of low tone and dull noise.
		var tb := t - gap
		if tb > 0.0:
			var body := sin(TAU * boom_f * tb) * exp(-tb * (16.0 if not far else 6.0)) + float(lp[0]) * exp(-tb * (30.0 if not far else 9.0)) * 1.4
			v += body * (0.8 if not far else 0.55) * minf(tb * (2000.0 if not far else 200.0), 1.0)
		if not far and t > 0.03 and t < 0.06:
			v += sin(TAU * 2400.0 * t) * exp(-(t - 0.03) * 220.0) * 0.18     # the action's clack
		# The street answering: slapback echoes (a dulled copy of the boom) and a long low tail.
		for e: Array in echoes:
			var te: float = t - gap - float(e[0])
			if te > 0.0:
				v += float(lp[0]) * exp(-te * 22.0) * float(e[1]) * (1.4 if far else 1.0)
		if t > gap:
			v += float(lp[1]) * 6.0 * exp(-(t - gap) * (3.5 if not far else 2.2)) * (0.35 if not far else 0.5)
		return v * 0.62)


## One take of a footstep on `kind` (D-1290). A heel strike (a dull thud and the click of the sole), the toe a few
## hundredths of a second later, a short scuff; a steel roof rings in a few modes and rattles; in the rain each strike
## also splashes, with a few droplets after.
func _step(rng: RandomNumberGenerator, kind: String) -> AudioStreamWAV:
	var gap := rng.randf_range(0.055, 0.085)          # heel to toe
	var thud_f := rng.randf_range(85.0, 120.0)
	var heel := rng.randf_range(0.75, 1.0)
	var toe := rng.randf_range(0.35, 0.55)
	var scuff := rng.randf_range(0.1, 0.25)
	var modes := [310.0, 720.0, 1180.0, 1730.0]
	for i in modes.size():
		modes[i] = float(modes[i]) * rng.randf_range(0.95, 1.05)
	var drops: Array = []
	for i in rng.randi_range(2, 4):
		drops.append([rng.randf_range(0.05, 0.2), rng.randf_range(900.0, 1800.0)])
	var lp := [0.0, 0.0]                               # low-passed noise (a rubber sole is dull), the splash's last sample
	var seconds := 0.32 if kind == "metal" else (0.28 if kind == "wet" else 0.18)
	return _make(seconds, func(t: float) -> float:
		var n := rng.randf_range(-1.0, 1.0)
		lp[0] = lp[0] * 0.55 + n * 0.45
		var v := 0.0
		for hit: Array in [[0.0, heel], [gap, toe]]:
			var dt: float = t - float(hit[0])
			if dt < 0.0:
				continue
			var amp: float = hit[1]
			v += sin(TAU * thud_f * dt) * exp(-dt * 45.0) * 0.55 * amp     # the thud through the body
			v += lp[0] * exp(-dt * 160.0) * 0.6 * amp                       # the sole's click
			if kind == "metal":
				for m in modes.size():
					v += sin(TAU * float(modes[m]) * dt) * exp(-dt * (9.0 + m * 6.0)) * 0.22 * amp / (1.0 + m * 0.5)
				v += n * exp(-dt * 40.0) * 0.12 * amp * (0.5 + 0.5 * sin(TAU * 37.0 * dt))   # the sheet rattles
			if kind == "wet":
				var hp: float = n - float(lp[1])                                       # bright, hissy water
				v += hp * exp(-dt * 28.0) * 0.32 * amp
		lp[1] = n
		var ds := t - gap * 0.5
		if ds > 0.0:
			v += lp[0] * exp(-ds * 30.0) * scuff * minf(ds * 200.0, 1.0)    # the scuff as the foot rolls
		if kind == "wet":
			for d: Array in drops:
				var dd: float = t - float(d[0])
				if dd > 0.0 and dd < 0.03:
					v += sin(TAU * (float(d[1]) + 9000.0 * dd) * dd) * exp(-dd * 120.0) * 0.18
		return v * 0.8)


## Builds a mono 16-bit sound from a function of time. `smooth` = simple low-pass (duller sound).
func _make(seconds: float, fn: Callable, smooth := false) -> AudioStreamWAV:
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	var prev := 0.0
	for i in n:
		var v: float = fn.call(float(i) / RATE)
		if smooth:
			v = prev * 0.6 + v * 0.4
			prev = v
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s
