class_name KvFarShot
extends Node3D
## A far shot among houses (AD-3). You hear it from where the sound gets through: dull when houses stand between, and a
## moment later each front that sees both of you gives it back. KvShots calls `heard`.

const SPEED := 343.0
const FROM := 24.0                       ## m: nearer, the gun and its own tail say enough
const VOICES := 8
const LOOKS := 10                        ## ways in which a front is looked for
const REACH := 55.0
const MOST := 3                          ## fronts that answer one shot
const AGAIN := 0.35                      ## s: a burst gets one answer, and keeps what was found for it
const DULL_HZ := 1100.0

var _voices: Array[AudioStreamPlayer3D] = []
var _later := []                         ## [player, s]
var _known := {}                         ## who → {t, at, shut}
var _t := 0.0
var _turn := 0


func _ready() -> void:
	for i in VOICES:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.GUNS
		v.unit_size = 26.0
		v.max_distance = 260.0
		v.attenuation_filter_cutoff_hz = 20500.0      # the distance is in the sound itself
		add_child(v)
		_voices.append(v)


## Somebody far away has fired. Gives back 0…1: how much stands between you. `loud` as KvGuns.KINDS has it.
func heard(who: String, at: Vector3, ear: Vector3, loud: float) -> float:
	var d := at.distance_to(ear)
	if d < FROM or not is_inside_tree():
		return 0.0
	var was: Dictionary = _known.get(who, {})
	if not was.is_empty() and _t - was.t < AGAIN and (was.at as Vector3).distance_to(at) < 4.0:
		return was.shut
	var space := get_world_3d().direct_space_state
	var shut := 0.0 if _sees(space, ear, at) else 1.0
	_known[who] = {"t": _t, "at": at, "shut": shut}
	var near := smoothstep(FROM, FROM + 30.0, d)
	for e: Dictionary in fronts(space, at, ear):
		_play(e, d, loud, shut, near)
	return shut


## The fronts that answer: [{at, far: m of the way round}], the shortest way first.
static func fronts(space: PhysicsDirectSpaceState3D, at: Vector3, ear: Vector3) -> Array:
	var out := []
	var d := at.distance_to(ear)
	for i in LOOKS:
		var a := TAU * i / LOOKS
		var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(ear, ear + Vector3(sin(a), 0.06, cos(a)) * REACH, 1))
		if h.is_empty() or absf(h.normal.y) > 0.4:
			continue
		var p: Vector3 = h.position + h.normal * 0.15
		var far := ear.distance_to(p) + p.distance_to(at)
		if far - d < 6.0 or (h.normal as Vector3).dot(at - p) <= 0.0:      # too soon after it to be an answer, or it looks away
			continue
		if _sees(space, p, at) or _sees(space, p + Vector3.UP * 7.0, at + Vector3.UP * 7.0):      # over the roofs counts too
			out.append({"at": p, "far": far})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.far < y.far)
	var some := []
	for e: Dictionary in out:
		if some.size() < MOST and some.all(func(s: Dictionary) -> bool: return s.at.distance_to(e.at) > 7.0):
			some.append(e)
	return some


static func _sees(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	return h.is_empty() or (h.position as Vector3).distance_to(b) < 0.6


func _play(e: Dictionary, d: float, loud: float, shut: float, near: float) -> void:
	var v: AudioStreamPlayer3D = null
	for i in VOICES:                         # a free one, or none: nothing is cut off with a click
		_turn = (_turn + 1) % VOICES
		if not _voices[_turn].playing and not _later.any(func(l: Array) -> bool: return l[0] == _voices[_turn]):
			v = _voices[_turn]
			break
	if v == null:
		return
	var kind := "near" if e.far < 55.0 else "far" if e.far < 110.0 else "deep"
	v.stream = KvGrounds.sound("answer_%s_%d" % [kind, randi() % 2])
	v.pitch_scale = randf_range(0.90, 1.10)
	v.volume_db = linear_to_db(maxf(near * d / e.far, 0.01)) + 3.0 * loud - (7.0 if shut < 0.5 else 3.0)      # beside a dull shot the echo is what you hear
	v.global_position = e.at
	_later.append([v, maxf(float(e.far) - 6.0, 0.0) / SPEED])


func _process(dt: float) -> void:
	_t += dt
	for l: Array in _later.duplicate():
		l[1] -= dt
		if l[1] <= 0.0:
			_later.erase(l)
			l[0].play()
