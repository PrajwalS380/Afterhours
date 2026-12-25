class_name KvSound
extends Node
## Rain as you hear it where you stand: open sky, below a roof, inside. And the one tick that stays when all else stops.
## All sounds of the world go through the bus KvWorld, so 3:17 can silence them together.

const WORLD := "KvWorld"
const GUNS := "KvGuns"                    ## parts of the world, each with its own loudness (KvPrefs)
const RAIN := "KvRain"
const REST := "KvRest"
const PARTS := [GUNS, RAIN, REST]

var walls := 0.0                          ## 0…1 around you
var roof := 0.0                           ## 0…1 above you
var rain := 1.0                           ## 0…1
var hush := 0.0: set = _set_hush          ## 1 = nothing at all
var _rain := AudioStreamPlayer.new()
var _tick := AudioStreamPlayer.new()
var _land := AudioStreamPlayer.new()
var _low: AudioEffectLowPassFilter


static func bus(name_: String) -> int:
	var i := AudioServer.get_bus_index(name_)
	if i < 0:
		if name_ in PARTS:
			bus(WORLD)                       # first: a bus can only speak into one before it
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name_)
		AudioServer.set_bus_send(i, WORLD if name_ in PARTS else "Master")
	return i


func _ready() -> void:
	var world := bus(WORLD)
	if AudioServer.get_bus_effect_count(world) == 0:
		AudioServer.add_bus_effect(world, AudioEffectLowPassFilter.new())
		var limit := AudioEffectHardLimiter.new()      # thunder, wave, wind and rain at once would crackle (K-31)
		limit.ceiling_db = -2.0
		AudioServer.add_bus_effect(world, limit)
	_low = AudioServer.get_bus_effect(world, 0)
	_low.cutoff_hz = 9000.0
	_rain.stream = SoundBank.rain_loop
	bus(RAIN)
	_rain.bus = RAIN
	_rain.volume_db = -60.0
	add_child(_rain)
	_rain.play()
	_tick.stream = tick_sound()
	add_child(_tick)
	_land.stream = land_sound()
	_land.bus = RAIN
	add_child(_land)
	hush = 0.0
	KvPrefs.sound()


func _exit_tree() -> void:
	hush = 0.0                               # never leave the phone silent behind us
	if _low:
		_low.cutoff_hz = 20000.0


func _process(dt: float) -> void:
	var inside := roof * lerpf(0.45, 1.0, walls)
	_low.cutoff_hz = lerpf(_low.cutoff_hz, lerpf(9000.0, 900.0, inside), 1.0 - exp(-3.0 * dt))
	var db := linear_to_db(maxf(loud(rain) * lerpf(0.42, 0.16, inside), 0.0001))
	_rain.volume_db = lerpf(_rain.volume_db, db, 1.0 - exp(-3.0 * dt))


## How loud so much rain is: three times the rain is not three times the noise, so that in a great storm you still hear feet.
static func loud(much: float) -> float:
	return minf(much, 0.60 * sqrt(maxf(much, 0.0)))


## The end of 3:17: a minute of rain that hung in the air lands at once. Nothing in the night is louder.
func land() -> void:
	if not is_inside_tree() or rain < 0.05:
		return
	_rain.volume_db = -40.0                  # while the drops still fall, nearly nothing
	_land.volume_db = linear_to_db(clampf(rain, 0.2, 1.0)) + lerpf(6.0, 1.0, roof)
	_land.play()
	Haptics.buzz(120, 0.8)


## Drops reach the ground from 0.15 s on, most of them at 0.8 s. Then it runs off.
static func land_sound() -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * 2.8)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var low := 0.0
	var deep := 0.0
	for i in n:
		var t := float(i) / rate
		var s := rng.randf_range(-1.0, 1.0)
		low += (s - low) * 0.32
		deep += (s - deep) * 0.035
		var many := smoothstep(0.12, 0.80, t) * smoothstep(0.12, 0.80, t) if t < 0.80 else exp(-(t - 0.80) * 3.1)
		var drops := s * 2.2 if rng.randf() < 0.05 * many else 0.0
		var v := many * (0.85 * low + 2.4 * deep) + 0.5 * drops * many
		v *= 1.0 - smoothstep(2.3, 2.8, t)
		data.encode_s16(i * 2, int(tanh(v * 1.3) * 31000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


func tick() -> void:
	_tick.play()


func _set_hush(v: float) -> void:
	hush = clampf(v, 0.0, 1.0)
	var i := AudioServer.get_bus_index(WORLD)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(1.0 - hush, 0.0001)))
		AudioServer.set_bus_mute(i, hush >= 1.0)


## A small wheel falls on its tooth: two dry knocks, wood below. Made here, 0.12 s.
static func tick_sound() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(int(rate * 0.12) * 2)
	for i in data.size() >> 1:
		var t := float(i) / rate
		var v := 0.0
		for k: Array in [[0.0, 0.8], [0.021, 0.45]]:
			var s: float = t - k[0]
			if s >= 0.0:
				v += k[1] * (sin(TAU * 3150.0 * s) * exp(-s * 420.0) + 0.6 * sin(TAU * 1240.0 * s) * exp(-s * 190.0) + 0.5 * sin(TAU * 310.0 * s) * exp(-s * 70.0))
		data.encode_s16(i * 2, int(clampf(v * 0.55, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
