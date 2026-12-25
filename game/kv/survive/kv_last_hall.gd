class_name KvLastHall
extends Node3D
## The last shelter of a night (chapter 58, S-05): who may come in, the bell, the call. How it looks: KvBoatHall (K-30) in
## the lane, KvPortHall in the port quarter. The boat hall always stands there, with its doors shut when another is open.

const RATE := 22050

static var _bank := {}

var plan: KvLanePlan
var rules: KvSurvive
var boat := KvBoatHall.new()
var look: Node3D = boat                 ## tonight's
var _bell := AudioStreamPlayer3D.new()
var _bell_in := INF


func _ready() -> void:
	if _bank.is_empty():
		_bank = {"bell": make_bell()}
	boat.setup(plan, rules.places)
	add_child(boat)
	if plan.last == "rock":
		look = KvRock.new()
		look.setup(plan, rules, rules.places)
		add_child(look)
	elif away():
		look = KvPortHall.new()
		look.setup(plan, plan.last, rules.places)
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


## Is it another one than the boat hall tonight?
func away() -> bool:
	return plan.last != "boat"


## Can one get in at all by now? The rock has to be up first.
func ready_() -> bool:
	return plan.last != "rock" or look.ready_()


func inside(p: Vector3) -> bool:
	if plan.last == "rock":
		return look.ready_() and Vector2(p.x, p.z).distance_to(KvRockPlan.AT) < KvRockPlan.FLAT - 0.2 and p.y > look.top() - 0.8
	if away():
		var h: Dictionary = look.house
		return p.x > h.x0 + 0.7 and p.x < h.x1 - 0.7 and p.z > h.z0 + 0.7 and p.z < h.z1 - 0.7 and p.y > look.floor_ - 0.6 and p.y < look.floor_ + 4.0
	return p.x > 78.6 and p.x < 95.4 and p.z > KvLanePlan.HALF + 2.3 and p.z < KvLanePlan.HALF + 13.6 and p.y < look.floor_ + 7.0


## A place to go to: before the gate, or through it.
func spot(may_go_in: bool, rng: RandomNumberGenerator) -> Vector2:
	if plan.last == "rock":
		if may_go_in:
			return Vector2(KvRockPlan.AT.x + rng.randf_range(-1.5, -3.0), -KvRockPlan.AT.y + rng.randf_range(-2.0, 2.0))
		return Vector2(rng.randf_range(-14.0, -2.0), -KvRockPlan.AT.y + (rng.randf_range(6.0, 20.0)) * (1.0 if rng.randf() < 0.5 else -1.0))
	if away():
		var out := -1.8 if may_go_in else rng.randf_range(2.2, 6.0)
		var d: Vector3 = look.door(rng.randi(), out)
		var beside := 0.3 if may_go_in else 3.5
		return Vector2(d.x + rng.randf_range(-0.3, 0.3), -(d.z + rng.randf_range(-beside, beside)))
	if may_go_in:
		return Vector2(87.0 + rng.randf_range(-0.8, 0.8), -(KvLanePlan.HALF + 4.0))
	return Vector2(rng.randf_range(80, 95), rng.randf_range(-0.9, 1.0))


## Round the fire: 25 places.
func seat(i: int) -> Vector2:
	var s := KvBoatHall.seat(i)
	if away():
		var f: Vector3 = look.fire_at()
		return Vector2(f.x + s.x - KvBoatHall.FIRE.x, -(f.z + s.y - KvBoatHall.FIRE.y))
	return Vector2(s.x, -(KvLanePlan.HALF + s.y))


func fire_at() -> Vector3:
	return look.fire_at()


## The way in as one sees it from the fire.
func gate_at() -> Vector3:
	var f := fire_at()
	return look.door(0, 0.0) + Vector3(0, 1.35, 0) if away() else Vector3(f.x, f.y + 1.35, KvLanePlan.HALF + 2.0)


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
