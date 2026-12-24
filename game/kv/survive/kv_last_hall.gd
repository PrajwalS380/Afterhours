class_name KvLastHall
extends Node3D
## The last shelter of the lane (chapter 58, S-05): who may come in, the bell, the call. How it looks, its three doors,
## the fire and the lamps on the crane are KvBoatHall (K-30).

const RATE := 22050

static var _bank := {}

var plan: KvLanePlan
var rules: KvSurvive
var look := KvBoatHall.new()
var _bell := AudioStreamPlayer3D.new()
var _bell_in := INF


func _ready() -> void:
	if _bank.is_empty():
		_bank = {"bell": make_bell()}
	look.setup(plan, rules.places)
	add_child(look)
	_bell.bus = KvSound.WORLD
	_bell.stream = _bank.bell
	_bell.unit_size = 30.0
	_bell.max_distance = 400.0
	_bell.position = look.tip()
	add_child(_bell)
	rules.wave.connect(_wave)


func _wave(what: String) -> void:
	match what:
		"bell":
			look.call_out(true)
			_bell_in = 0.0
		"still": _bell_in = INF
		"storm":
			_bell_in = 1.0
			look.open(true)
		"call": _bell_in = 0.0
		"closed":
			_bell_in = INF
			look.open(false)


func inside(p: Vector3) -> bool:
	return p.x > 78.6 and p.x < 95.4 and p.z > KvLanePlan.HALF + 2.3 and p.z < KvLanePlan.HALF + 13.6 and p.y < look.floor_ + 7.0


## A place to go to: before the gate, or through it.
func spot(may_go_in: bool, rng: RandomNumberGenerator) -> Vector2:
	if may_go_in:
		return Vector2(87.0 + rng.randf_range(-0.8, 0.8), -(KvLanePlan.HALF + 4.0))
	return Vector2(rng.randf_range(80, 95), rng.randf_range(-0.9, 1.0))


## Round the fire: 25 places.
func seat(i: int) -> Vector2:
	var s := KvBoatHall.seat(i)
	return Vector2(s.x, -(KvLanePlan.HALF + s.y))


func fire_at() -> Vector3:
	return look.fire_at()


func _process(dt: float) -> void:
	look.light_up(rules.taken)               # also when somebody gives a place back
	_bell_in -= dt
	if _bell_in <= 0.0:
		_bell_in = 4.2 if not rules.called else 1.6
		_bell.play()


## A ship's bell, cracked once and still loud.
static func make_bell() -> AudioStreamWAV:
	return KvShelters._wav(int(RATE * 3.6), func(i: int) -> float:
		var s := i / float(RATE)
		var out := 0.0
		for p: Array in [[1.0, 0.40, 0.9], [2.01, 0.26, 1.4], [2.42, 0.22, 1.8], [2.99, 0.14, 2.4], [4.1, 0.09, 3.6], [0.5, 0.20, 0.7]]:
			out += p[1] * sin(TAU * 392.0 * p[0] * s) * exp(-p[2] * s)
		return out * smoothstep(0.0, 0.003, s))
