extends Node
## Five shelters fail (K-29), real play with the real rules, only the waiting between the signs is cut short.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_ruin_film.tscn -- [--tier 1] [--only S3]

## shelter, where you stand, the way you look (yaw, pitch), your way out once it broke, s you stay, s after the break
const SCENES := [
	["S3", Vector2(21.5, 2.45), -1.95, 0.10, [Vector2(23.4, 2.1), Vector2(23.8, 0.2), Vector2(27.0, 0.0)], 2.2, 6.4],
	["S1", Vector2(10.6, -0.4), 2.25, 0.06, [Vector2(13.0, 0.0)], 2.4, 5.4],
	["S2", Vector2(13.4, 2.3), 1.62, -0.06, [Vector2(11.4, 2.3), Vector2(10.9, 0.2), Vector2(13.0, 0.0)], 3.0, 7.0],
	["N5", Vector2(36.9, -2.35), 0.78, -0.10, [Vector2(34.4, -2.4), Vector2(34.2, -0.2), Vector2(36.0, 0.0)], 2.6, 6.0],
	["N6", Vector2(56.6, -3.7), -2.55, -0.02, [Vector2(57.6, -2.9), Vector2(58.05, -1.8), Vector2(58.1, 0.0), Vector2(61.0, 0.0)], 2.6, 7.0],
]

var _n := KvSurviveNight.new()
var _scenes: Array = SCENES
var _k := -1
var _s := 0.0
var _broke := -1.0
var _i := 0
var _yaw := 0.0
var _all := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	if a.has("only"):
		_scenes = SCENES.filter(func(q: Array) -> bool: return q[0] == a.only)
	_n.seed_ = 4
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.screen.enabled = true
	_n._wear("oilskin")
	for s: KvSurvive.Shelter in _n.rules.shelters.values():
		s.fails_at = INF
	_n.rules.t = _n.rules.long * KvSurvive.SECOND
	for k in 60:
		_n._process(0.5)
	_next()


func _next() -> void:
	_k += 1
	_s = 0.0
	_i = 0
	_broke = -1.0
	if _k >= _scenes.size():
		print("FILM DONE at %.1f s" % _all)
		get_tree().quit()
		return
	var q: Array = _scenes[_k]
	_yaw = q[2]
	_n.walker.place(Vector3(q[1].x, _n.lane.plan.level(q[1].x, q[1].y) + 0.05, q[1].y), _yaw)
	_n.rules.shelters[q[0]].fails_at = _n.rules.t + 12.6         # the first two signs at once, the third soon


func _physics_process(dt: float) -> void:
	_s += dt
	_all += dt
	if _k >= _scenes.size():
		return
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = maxf(_n.walker.needs.warmth, 50.0)
	var q: Array = _scenes[_k]
	var h: KvSurvive.Shelter = _n.rules.shelters[q[0]]
	if h.stands and _s > 0.7 + q[5]:
		h.fails_at = minf(h.fails_at, _n.rules.t)
	if not h.stands and _broke < 0.0:
		_broke = _s
	var w := _n.walker
	var go := Vector2.ZERO
	if _broke > 0.0 and _s > _broke + 1.7 and _i < q[4].size():
		var at := Vector2(w.body.global_position.x, w.body.global_position.z)
		var to: Vector2 = q[4][_i] - at
		if to.length() < 0.5:
			_i += 1
		_yaw = lerp_angle(_yaw, atan2(-to.x, -to.y), 1.0 - exp(-3.5 * dt))
		go = Vector2(0, 1.0)
	w.eye.yaw = _yaw
	w.eye.pitch = q[3]
	w.screen.move = go
	if _broke > 0.0 and _s > _broke + q[6]:
		_next()
