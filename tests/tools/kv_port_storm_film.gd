extends Node
## The great storm in the port quarter (K-41), from inside: along the quay, up Rope Street, through an alley, over the yard's road.
## Staged: the clock is moved to the storm of level 16, a scripted player, the others are sent home, you can't die.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_port_storm_film.tscn -- [--tier 1] [--level 16]

## [s, where from (x, z), where to, what to look at at the end (x, y, z), how fast 0…1]
const PARTS := [
	[11.0, Vector2(-14.6, 66.0), Vector2(-14.0, 84.0), Vector3(-21, 4.0, 100), 0.6],
	[12.0, Vector2(4.0, 78.0), Vector2(38.0, 78.0), Vector3(70, 5.5, 78), 0.95],
	[9.0, Vector2(35.0, 74.0), Vector2(35.0, 50.0), Vector3(35, 7.0, 25), 0.9],
	[11.0, Vector2(50.0, 107.4), Vector2(76.0, 107.4), Vector3(104, 6.0, 107), 0.85],
	[11.0, Vector2(22.0, 176.0), Vector2(21.0, 152.0), Vector3(12, 5.0, 120), 0.8]]

var _n := KvSurviveNight.new()
var _part := -1
var _s := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = int(a.get("level", 16))
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 5
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.screen.enabled = true
	_n._wear("oilskin")
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	_n.walker.eye.first_person = true
	_n.rules.t = _n.rules.long * 0.86
	_n.storm.clock = KvStorm.WAVE_S * 5.0 - 2.0          # the first wave comes after 2 s
	_next()


func _next() -> void:
	_part += 1
	_s = 0.0
	if _part >= PARTS.size():
		print("FILM DONE")
		get_tree().quit()
		return
	var p: Array = PARTS[_part]
	_n.walker.place(Vector3(p[1].x, _n.lane.plan.level(p[1].x, p[1].y) + 0.05, p[1].y), 0.0)
	_look(p[3], 1.0)


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


func _physics_process(dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	_s += dt
	var p: Array = PARTS[_part]
	if _s > p[0]:
		_next()
		return
	_look(p[3] + Vector3(sin(_s * 0.9) * 1.6, sin(_s * 1.4) * 0.3, cos(_s * 0.7) * 1.6), 0.05)
	var w := _n.walker
	var d: Vector2 = p[2] - Vector2(w.body.global_position.x, w.body.global_position.z)
	var turn := w.eye.yaw
	var push := Vector2(d.dot(Vector2(cos(turn), -sin(turn))), d.dot(Vector2(-sin(turn), -cos(turn))))
	w.screen.move = Vector2.ZERO if d.length() < 0.4 else (push * 3.0).limit_length(p[4])
