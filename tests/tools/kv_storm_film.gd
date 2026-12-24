extends Node
## The great storm on film (K-31): the last seconds of 3:17, then it lands. A scripted player runs from the harbour up the lane.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_storm_film.tscn -- [--tier 1] [--from 9] [--calm 1: steady rain, the same run]

const HANGS_S := 3.0
const TURNS_S := 6.0

var _n := KvSurviveNight.new()
var _s := 0.0
var _goes := 9.0
var _part := 0
var _calm := false
var _long := 34.0
var _yaw := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_calm = a.has("calm")
	_goes = float(a.get("from", 10.0))
	_long = float(a.get("long", 32.0))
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
	_n.walker.place(Vector3(_goes, _n.lane.plan.level(_goes, 0.1) + 0.05, 0.1), -PI / 2)
	var i := 0
	for o: KvSurvivor in _n.others.values():
		o.wear = ["wool", "padded", "tarp", "ferry", "cotton", "cape"][i % 6]
		o.look.wear([o.wear])
		o.place(Vector3(20.0 + i * 4.0, _n.lane.plan.level(20.0 + i * 4.0, 0.0), -0.8 if i % 2 else 0.8), -PI / 2)
		i += 1


func _physics_process(_dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 70.0
	var w := _n.walker
	if _part < 2 and not _calm:                                  # you look at the sea, and everything hangs still
		w.eye.yaw = PI / 2
		w.eye.pitch = 0.06
		return
	var here := w.body.global_position
	_yaw = w.eye.yaw
	w.eye.pitch = 0.04 + 0.05 * sin(_s * 0.6)
	if _s < TURNS_S and not _calm:                               # the wave comes in: you step back, then you run
		w.eye.yaw = PI / 2
		w.eye.pitch = 0.06
		w.screen.move = Vector2(0, 0.0 if _s < 2.5 else -0.8)
	else:
		w.eye.yaw = lerp_angle(_yaw, -PI / 2 + 0.10 * sin(_s * 0.8), 0.25)
		w.screen.move = Vector2(clampf((0.15 - here.z) * 1.4, -0.5, 0.5), 1.0)


func _process(dt: float) -> void:
	_s += dt
	if _calm:
		_part = 2
		_n.rules.phase = "second"
	elif _part == 0:
		_part = 1
		_n.rules.t = _n.rules.long * KvSurvive.STILL + KvSurvive.STILL_S - HANGS_S
	elif _part == 1 and _n.rules.phase == "storm":
		_part = 2
		_s = 0.0
		_n._bolt_in = 0.2
		_n.storm.clock = KvStorm.WAVE_S * 3.0 - 0.7
	if _s > _long:
		print("FILM DONE")
		get_tree().quit()
		set_process(false)
