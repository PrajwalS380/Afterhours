extends Node
## The box yard and the halls on film (K-38): a scripted player climbs two steel boxes, looks over the yard, warms up in the ferry
## hall, goes past the fish tables and into the net shed. Staged: nobody else is there, you can't die, and the film jumps three times.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_yard_film.tscn -- [--tier 1]

const LONG_S := 80.0
## where to (x, z), what to look at on the way (x, m above the ground there, z), s to stand there, what then: "" go on, "climb" up the ladder before it, "jump" there at once
const GOES := [
	[Vector2(38.0, 103.45), Vector3(36, 3.2, 103.42), 0.0, ""],
	[Vector2(36.9, 103.42), Vector3(30, 3.0, 103.42), 0.0, "climb"],
	[Vector2(33.0, 103.42), Vector3(10, 4.0, 116), 1.8, ""],
	[Vector2(33.4, 103.3), Vector3(62, 3.0, 116), 2.4, ""],
	[Vector2(-3.5, 121.0), Vector3(4, 2.5, 117), 0.0, "jump"],
	[Vector2(0.4, 117.0), Vector3(12, 1.6, 117.5), 0.0, ""],
	[Vector2(5.6, 117.3), Vector3(12, 1.4, 124), 0.6, ""],
	[Vector2(10.8, 123.6), Vector3(15, 1.2, 129), 0.0, ""],
	[Vector2(13.6, 126.7), Vector3(15.6, 1.0, 130), 2.0, ""],
	[Vector2(14.0, 116.0), Vector3(8.0, 1.6, 101), 1.2, ""],
	[Vector2(15.4, 46.5), Vector3(9.0, 1.0, 38), 0.0, "jump"],
	[Vector2(13.6, 41.9), Vector3(11.0, 0.7, 38.6), 0.0, ""],
	[Vector2(13.4, 39.6), Vector3(10.8, 0.6, 38.6), 1.8, ""],
	[Vector2(15.4, 44.4), Vector3(22, 5.0, 60), 1.0, ""],
	[Vector2(-1.2, 172.2), Vector3(6, 1.5, 173), 0.0, "jump"],
	[Vector2(4.6, 172.0), Vector3(12, 1.0, 171), 0.0, ""],
	[Vector2(8.8, 173.0), Vector3(13, 0.9, 170.2), 2.0, ""],
	[Vector2(9.0, 174.6), Vector3(6.2, 1.2, 177.6), 2.4, "end"]]

var _n := KvSurviveNight.new()
var _s := 0.0
var _at := 0
var _stood := 0.0
var _to_go := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 8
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
	_put(Vector2(42.4, 105.6))
	_n.walker.eye.first_person = false      # one sees the climb from behind, the rest with their own eyes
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
	if now[3] == "climb":
		var up: float = KvQuarterPlan.height(_n.lane.plan, 33.0) + 5.1
		w.screen.move = Vector2(0, 0.9)
		w.eye.yaw = lerp_angle(w.eye.yaw, PI * 0.5, 0.2)
		w.eye.pitch = lerpf(w.eye.pitch, 0.35 if here.y < up - 1.2 else -0.1, 0.06)
		_to_go += dt
		if here.y > up - 0.1 and not w.body.is_climbing() and not w.body.is_mantling():
			_next()
		elif _to_go > 14.0:
			print("FILM never got up, ", here)
			_next()
		return
	_look(goal + Vector3(sin(_s * 1.7) * 0.05, cos(_s * 2.3) * 0.04, 0), 0.07)
	if not there:
		_to_go += dt
		if _to_go > 14.0:
			print("FILM stuck at ", here, " on the way to ", now[0])
			_next()
		return
	_stood += dt
	if _stood >= now[2] and now[3] != "end":
		_next()


func _next() -> void:
	print("FILM %.1f at %d %s" % [_s, _at, GOES[_at][0]])
	_at = mini(_at + 1, GOES.size() - 1)
	if _at == 3:
		_n.walker.eye.first_person = true
	_stood = 0.0
	_to_go = 0.0


func _process(dt: float) -> void:
	_s += dt
	if _s > LONG_S or GOES[_at][3] == "end" and _stood > float(GOES[_at][2]):
		print("FILM DONE %.1f" % _s)
		get_tree().quit()
		set_process(false)
