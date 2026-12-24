extends Node
## The way into the last shelter (K-30), real play: 3:17 ends, the storm breaks, the doors open, you run up the lane, sit
## down at the fire, and the doors fall shut.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_hall_film.tscn -- [--tier 1] [--from 47] [--side]      (--side: in by the yard)

const WAY := [Vector2(60, 0.2), Vector2(74, -0.2), Vector2(85.6, -0.5), Vector2(87.0, 0.9), Vector2(87.0, 4.6), Vector2(88.0, 5.6), Vector2(89.4, 7.6)]
const YARD := [Vector2(90, -0.3), Vector2(99.0, 0.0), Vector2(99.4, 3.6), Vector2(98.2, 6.9), Vector2(96.6, 7.2), Vector2(93.0, 7.4), Vector2(90.0, 8.0)]

var _n := KvSurviveNight.new()
var _t := 0.0
var _i := 0
var _way: Array
var _yaw := -PI / 2
var _ended := -1.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	_n.seed_ = 4
	add_child(_n)
	Graphics.set_process(false)
	_way = YARD if a.has("side") else WAY
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.screen.enabled = true
	_n._wear("oilskin")
	_n.walker.needs.warmth = 55.0
	var x := float(a.get("from", 82 if a.has("side") else 47))
	_n.walker.place(Vector3(x, _n.lane.plan.street(x) + 0.05, 0.3), _yaw)
	var i := 0
	for o: KvSurvivor in _n.others.values():
		var at := x + 15.0 + i * 2.3
		o.place(Vector3(at, _n.lane.plan.street(at) + 0.05, 0.9 * (1 if i % 2 else -1)), 0.0)
		o.wear = "wool" if i % 3 else "oilskin"
		o.look.put_on(KvClothes.DYE[o.wear])
		o.want = ""
		o.kind = "careful" if i < 8 else "chaos"             # who goes in early
		i += 1
	_n.rules.t = _n.rules.long * KvSurvive.BELL + 0.1
	_n.rules.step(0.01)
	_n.rules.t = _n.rules.long * KvSurvive.STILL + KvSurvive.STILL_S - 2.4
	for k in 60:
		_n._process(0.5)


func _physics_process(dt: float) -> void:
	_t += dt
	var w := _n.walker
	if _n.rules.people.me.state == "up":
		_n.rules.people.me.life = 100.0
	if _n._end > 12.2 or _t > 75.0:
		print("FILM DONE at %.1f s, taken %d" % [_t, _n.rules.taken])
		get_tree().quit()
		return
	if _n._end > 0.0:
		return
	if _n.rules.people.me.state == "in" and _ended < 0.0:
		_ended = _t
	if _ended > 0.0 and _t > _ended + 3.5 and _n.rules.phase == "storm":
		_n.rules.t = maxf(_n.rules.t, _n.rules.long - 2.0)
	var at := Vector2(w.body.global_position.x, w.body.global_position.z)
	if _i < _way.size() and at.distance_to(_way[_i]) < 0.6:
		_i += 1
	var goal := Vector2(87.0, 9.8)
	if _i < _way.size():
		goal = _way[_i]
	var to := goal - at
	_yaw = lerp_angle(_yaw, atan2(-to.x, -to.y), 1.0 - exp(-4.0 * dt))
	w.eye.yaw = _yaw
	w.eye.pitch = lerpf(0.20, 0.0, clampf((at.x - 50.0) / 25.0, 0.0, 1.0)) if _i < 3 else 0.0
	w.screen.move = Vector2(0, 1.0 if _i < _way.size() and _t > 0.8 else 0.0)
