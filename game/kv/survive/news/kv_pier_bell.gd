class_name KvPierBell
extends Node3D
## Level 9 (S-16): an old buoy bell under the long pier rings by itself, three strokes at a time. Before the storm it is only
## a sound in the fog. In the storm the Stopped turn round and go to it: while it rings, the upper lane is yours.
## All from the clock of the night: no word between server and phones.

signal rang(at: Vector3)

const LEVEL := 9
const AT := Vector3(-14.0, 0.0, 2.0)
const FAR := 220.0                       ## m: every one of the Stopped hears it
const STROKES := 3
const STROKE_S := 4.0
const EARLY_S := [75.0, 110.0]           ## between two times before the storm
const LATE_S := [26.0, 38.0]             ## and in it

static var _sound: AudioStreamWAV

var rules: KvSurvive
var strokes: PackedFloat32Array = []     ## s of the night, rising
var _next := -1
var _bell := AudioStreamPlayer3D.new()


static func tonight(level: int) -> bool:
	return level == LEVEL


func setup(plan: KvLanePlan, rules_: KvSurvive, seed_: int) -> void:
	rules = rules_
	position = Vector3(AT.x, plan.data.foot - 0.6, AT.z)
	strokes = times(rules.long, seed_)


static func times(long: float, seed_: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 17 + 9
	var out := PackedFloat32Array()
	var still := long * KvSurvive.STILL
	var storm := still + KvSurvive.STILL_S
	var t := long * KvSurvive.FIRST * 0.5
	while t < long:
		if t + STROKES * STROKE_S > still and t < storm:
			t = storm + 14.0                 # nothing rings while time stands; and first they have to get up
			continue
		for i in STROKES:
			out.append(t + i * STROKE_S)
		var gap: Array = LATE_S if t >= storm else EARLY_S
		t += STROKES * STROKE_S + rng.randf_range(gap[0], gap[1])
	return out


func _ready() -> void:
	name = "PierBell"
	if _sound == null:
		_sound = make()
	_bell.stream = _sound
	_bell.bus = KvSound.WORLD
	_bell.unit_size = 34.0
	_bell.max_distance = 420.0
	add_child(_bell)


func _physics_process(_dt: float) -> void:
	if _next < 0:                            # whoever comes later doesn't hear all that was
		_next = strokes.bsearch(rules.t)
	while _next < strokes.size() and rules.t >= strokes[_next]:
		_next += 1
		_bell.pitch_scale = 1.0 if _next % STROKES else 0.985
		_bell.play()
		rang.emit(global_position)


## Bronze, half under water: a low stroke whose tones swim against each other.
static func make() -> AudioStreamWAV:
	return KvShelters._wav(KvShelters.RATE * 4, func(i: int) -> float:
		var s := i / float(KvShelters.RATE)
		var out := 0.0
		for a: Array in [[98.0, 0.34, 0.7], [98.9, 0.22, 0.75], [196.5, 0.20, 1.1], [233.4, 0.16, 1.5], [294.0, 0.10, 2.2], [402.0, 0.07, 3.4], [611.0, 0.05, 6.0]]:
			out += a[1] * sin(TAU * a[0] * s) * exp(-a[2] * s)
		return out * smoothstep(0.0, 0.004, s) * smoothstep(4.0, 3.2, s) * (1.0 + 0.12 * sin(TAU * 1.3 * s)))
