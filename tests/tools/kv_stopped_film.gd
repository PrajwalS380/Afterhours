extends Node
## The Stopped on film (K-34): a scripted player passes them in the rain, stands beside one at 3:17, and then the storm wakes them.
## The night's clock is moved on once, between the rain and 3:17. Everything else is the game.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_stopped_film.tscn -- [--tier 1]

const RAIN_S := 13.0
const HANGS_S := 4.0
const LONG_S := 41.0

var _n := KvSurviveNight.new()
var _s := 0.0
var _moved := false
var _bolts := [0.8, 9.0, RAIN_S + HANGS_S + 0.3, 27.5, 33.0]


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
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
	_n.rules.t = _n.rules.long * KvSurvive.SECOND + 1.0
	_n.rules.step(0.01)
	_n._now.assign(KvSurviveNight.SKY.second)
	_n.flood.stand_at(3.0)
	_n.walker.place(Vector3(22.95, _n.lane.plan.level(22.95, -0.4) + 0.05, -0.40), 1.0)
	var i := 0
	for o: KvSurvivor in _n.others.values():                     # who lives comes down the lane
		o.wear = ["wool", "padded", "tarp", "ferry", "cotton", "cape"][i % 6]
		o.look.wear([o.wear])
		o.place(Vector3(40.0 + i * 4.0, _n.lane.plan.level(40.0 + i * 4.0, 0.0), -0.5 if i % 2 else 0.5), PI / 2)
		i += 1
	for j in 40:
		_n.stopped.update(1.0 / 30, -100.0, Vector3(22.95, 4.5, -0.4))
	_n.walker.eye.first_person = true


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


func _head(k: int, up := 1.5) -> Vector3:
	return KvStopped.way(_n.stopped.people[k], _storm_s(), _n.lane.plan).at + Vector3.UP * up


func _storm_s() -> float:
	return _n.rules.t - _n.rules.long * KvSurvive.STILL - KvSurvive.STILL_S


func _physics_process(_dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 70.0
	var w := _n.walker
	w.eye.first_person = true
	var here := w.body.global_position
	var go := 0.0
	var side := 0.0
	var middle := clampf((0.1 - here.z) * 1.4, -0.5, 0.5)
	var ahead := here + Vector3(8, 1.35, 0.15 * sin(_s) - here.z)
	if _s < 3.4:                                                 # a face, very near
		_look(_head(2, 1.56), 0.08)
	elif _s < 7.6:
		_look(ahead if _s < 4.6 else _head(3, 1.0), 0.05)
		go = 0.45 if here.x < 25.2 else 0.0
		side = middle
	elif _s < RAIN_S:
		_look(ahead, 0.06)
		go = 0.5 if here.x < 29.4 else 0.0
		side = middle
	elif _s < 28.5:                                              # back to the one you passed; it wakes and passes you
		_look(_head(3, 1.35), 0.06)
	elif _s < 31.0:
		_look(_head(4, 1.4), 0.08)
	else:
		_look(ahead if fposmod(_s, 5.5) > 1.4 else Vector3(here.x - 8.0, here.y + 1.1, 0.0), 0.10)
		go = 0.7 if fposmod(_s, 5.5) > 1.4 else 0.0
		side = middle
	w.screen.move = Vector2(side, go)


func _process(dt: float) -> void:
	_s += dt
	if not _bolts.is_empty() and _s > _bolts[0]:
		_bolts.pop_front()
		_n._bolt_in = 0.0
	if not _moved and _s > RAIN_S:
		_moved = true
		_n.rules.t = _n.rules.long * KvSurvive.STILL + KvSurvive.STILL_S - HANGS_S
	if _s > LONG_S:
		print("FILM DONE")
		get_tree().quit()
		set_process(false)
