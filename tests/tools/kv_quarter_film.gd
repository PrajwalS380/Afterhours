extends Node
## The port quarter on film (K-37): a scripted player walks up Rope Street in the snow, looks into the workshops, puts out a street
## lamp and ends in the front street. Staged: nobody else is there, you can't die, and the film jumps once, from Rope Street to the front street.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_quarter_film.tscn -- [--tier 1]

const LONG_S := 75.0
## where to (x, z), what to look at on the way (x, m above the floor there, z), s to stand there, what then: "" go on, "shot", "jump" there at once
const GOES := [
	[Vector2(34.5, 78.4), Vector3(48, 2.2, 79.5), 0.0, ""],
	[Vector2(38.6, 79.2), Vector3(39.5, 1.7, 88), 0.2, ""],
	[Vector2(39.0, 82.4), Vector3(42.5, 1.9, 89), 0.0, ""],
	[Vector2(40.4, 86.0), Vector3(44.6, 1.2, 88.4), 1.8, ""],
	[Vector2(39.6, 86.4), Vector3(35.4, 1.3, 88.6), 1.4, ""],
	[Vector2(39.0, 82.0), Vector3(39.4, 1.6, 74), 0.0, ""],
	[Vector2(39.7, 78.0), Vector3(39.8, 1.5, 70), 0.0, ""],
	[Vector2(39.8, 73.6), Vector3(40.5, 1.4, 68), 0.0, ""],
	[Vector2(40.2, 71.4), Vector3(37.0, 1.3, 65), 1.6, ""],
	[Vector2(40.2, 71.8), Vector3(45.0, 0.8, 70.5), 1.2, ""],
	[Vector2(39.8, 74.0), Vector3(39.8, 1.6, 80), 0.0, ""],
	[Vector2(39.9, 78.2), Vector3(36, 5.5, 76.4), 0.3, "shot"],
	[Vector2(43.0, 78.4), Vector3(66, 2.4, 78), 0.6, ""],
	[Vector2(66.6, 78.2), Vector3(67.5, 1.6, 70), 0.0, ""],
	[Vector2(67.5, 73.4), Vector3(73, 1.0, 69), 0.0, ""],
	[Vector2(68.4, 70.8), Vector3(73.4, 0.9, 68.6), 1.8, ""],
	[Vector2(67.5, 74.0), Vector3(70, 1.6, 82), 0.0, ""],
	[Vector2(69.6, 78.6), Vector3(70, 1.5, 88), 0.0, ""],
	[Vector2(70.0, 82.6), Vector3(68, 1.1, 88), 0.0, ""],
	[Vector2(70.6, 85.0), Vector3(67, 1.1, 88.6), 2.2, ""],
	[Vector2(24.0, 37.6), Vector3(60, 2.6, 38.4), 0.0, "jump"],
	[Vector2(38.0, 37.2), Vector3(62, 2.4, 38.6), 0.0, ""],
	[Vector2(47.0, 37.6), Vector3(75, 3.2, 37.5), 2.5, "end"]]

var _n := KvSurviveNight.new()
var _s := 0.0
var _at := 0
var _stood := 0.0
var _wait := 0.0
var _to_go := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 6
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
	_put(Vector2(30.5, 78.3))
	_n.walker.eye.first_person = true
	_look(_goal(GOES[0]), 1.0)


func _put(at: Vector2) -> void:
	_n.walker.place(Vector3(at.x, _n.lane.plan.level(at.x, at.y) + 0.05, at.y), _n.walker.eye.yaw)


func _goal(d: Array) -> Vector3:
	var p: Vector3 = d[1]
	return Vector3(p.x, _n.lane.plan.level(p.x, p.z) + p.y, p.z)


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


func _physics_process(dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	var now: Array = GOES[_at]
	var here := w.body.global_position
	var to := Vector2(now[0].x - here.x, now[0].y - here.z)
	if now[3] == "jump":
		_put(now[0])
		_look(_goal(now), 1.0)
		_next()
		return
	var turn := w.eye.yaw
	var push := Vector2(to.dot(Vector2(cos(turn), -sin(turn))), to.dot(Vector2(-sin(turn), -cos(turn))))
	var there := to.length() < 0.35
	w.screen.move = Vector2.ZERO if there else (push * 3.0).limit_length(0.95)
	var goal := _goal(now)
	if now[3] == "shot":
		goal = KvLampGlass.middle(_n.lane.plan, KvQuarterLamps.FROM + 1)
	var g := _n.fists.gun
	var steady := 0.2 if g and g.aiming else 1.0
	_look(goal + Vector3(sin(_s * 1.7) * 0.05, cos(_s * 2.3) * 0.04, 0) * steady, 0.07)
	if not there:
		_to_go += dt
		if _to_go > 14.0:
			print("FILM stuck at ", here, " on the way to ", now[0])
			_next()
		return
	_stood += dt
	if now[3] == "shot":
		if g == null:
			_n._take_in_hand("me", "revolver", 6, 20)
			_wait = 1.1
			return
		var done: bool = "quarter/lamp/1" in _n.lane.lights.gone()
		g.aiming = not done
		_wait -= dt
		if not done and _wait <= 0.0:
			_wait = 0.8
			_n._pull()
			print("SHOT %.1f" % _s)
		if not done and _stood < 9.0:
			return
		if done and _wait > -1.0:
			return
	if _stood >= now[2] and now[3] != "end":
		_next()


func _next() -> void:
	print("FILM %.1f at %d %s" % [_s, _at, GOES[_at][0]])
	_at = mini(_at + 1, GOES.size() - 1)
	_stood = 0.0
	_to_go = 0.0


func _process(dt: float) -> void:
	_s += dt
	if _s > LONG_S or GOES[_at][3] == "end" and _stood > float(GOES[_at][2]):
		print("FILM DONE %.1f lamps out %s" % [_s, _n.lane.lights.gone()])
		get_tree().quit()
		set_process(false)
