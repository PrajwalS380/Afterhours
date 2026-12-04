extends Node
## Procedurally generated sounds (UX-001), autoload "SoundBank". No audio files are needed yet:
## gunshots, footsteps, thunder and a rain loop are synthesised once at start-up. Real recorded sounds
## replace these in the art/audio pass — the players that use them won't change.

const RATE := 22050

var gunshot: AudioStreamWAV
var gunshot_far: AudioStreamWAV
var footstep_hard: AudioStreamWAV
var footstep_metal: AudioStreamWAV
var thunder: AudioStreamWAV
var rain_loop: AudioStreamWAV
var hit_tick: AudioStreamWAV
## DR-049: the clock-tower bell at midnight. Bell partials (hum, prime, tierce, quint, nominal) with long decays.
var clock_bell: AudioStreamWAV
## DR-049: radio static when the 8 PM briefing comes on.
var radio_crackle: AudioStreamWAV


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	gunshot = _make(0.45, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 26.0) * 0.9 + sin(TAU * 55.0 * t) * exp(-t * 14.0) * 0.8)
	gunshot_far = _make(0.9, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 7.0) * 0.35 + sin(TAU * 40.0 * t) * exp(-t * 6.0) * 0.4, true)
	footstep_hard = _make(0.09, func(t: float) -> float:
		return rng.randf_range(-1, 1) * exp(-t * 70.0) * 0.6, true)
	footstep_metal = _make(0.16, func(t: float) -> float:
		return (rng.randf_range(-1, 1) * 0.4 + sin(TAU * 820.0 * t) * 0.5) * exp(-t * 35.0))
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
