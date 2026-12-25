extends Node
## The ship breaks through the quay (K-39), on film from three places; a run each: --place 1 to 4.
## 1: before its bow. 2: beside the crane, as its side goes by. 3: where its side bursts.
## 4: a later night (level 18, clear and open to all): over the ladder, across the deck, down into the hold and out.
## Staged: a scripted player, nobody else is there, you can't die.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_ship_film.tscn -- --place 1 [--tier 1]

## [from s of the night, to s, the way: [until s, where to (x, z), what to look at (x, y, z)]]
const PLACES := [
	[13.0, 38.0, Vector2(-9.0, 119.0), [
		[20.0, Vector2(-9.4, 118.0), Vector3(-34, 5.5, 158)], [25.0, Vector2(-9.0, 114.0), Vector3(-25, 6.0, 138)],
		[29.6, Vector2(-7.4, 112.5), Vector3(-18, 5.5, 124)], [99.0, Vector2(-5.0, 110.0), Vector3(-15.5, 4.2, 122)]]],
	[27.0, 39.0, Vector2(-9.6, 152.0), [
		[31.0, Vector2(-9.4, 151.0), Vector3(-17, 6.4, 134)], [35.0, Vector2(-9.0, 154.0), Vector3(-19, 6.6, 146)], [99.0, Vector2(-8.6, 156.0), Vector3(-18, 7.0, 172)]]],
	[37.0, 52.0, Vector2(-8.0, 173.0), [
		[41.0, Vector2(-8.4, 171.0), Vector3(-18, 7.0, 186)], [44.0, Vector2(-10.0, 167.0), Vector3(-18, 5.0, 163)], [99.0, Vector2(-11.0, 165.0), Vector3(-18.5, 4.4, 161.5)]]],
	[20.0, 95.0, Vector2(-10.0, 176.0), []]]
## and then, on board (--place 4, a later night): where to, what to look at, s to stand there, how: "" walk, "up" and "down" the ladders
const ABOARD := [
	[Vector2(-15.4, 172.5), Vector3(-18.0, 5.5, 172.5), 0.0, ""], [Vector2(-19.4, 172.5), Vector3(-24, 8.0, 172.5), 0.0, "up"],
	[Vector2(-19.8, 174.5), Vector3(-24, 11.0, 200), 1.2, ""], [Vector2(-20.0, 179.8), Vector3(-23, 8.4, 160), 0.6, ""],
	[Vector2(-25.2, 180.0), Vector3(-29, 8.6, 180), 0.0, ""], [Vector2(-29.0, 180.0), Vector3(-29, 8.6, 176), 0.0, ""], [Vector2(-28.7, 178.6), Vector3(-26, 8.0, 178.6), 0.0, ""],
	[Vector2(-28.0, 178.6), Vector3(-30, 5.0, 178.6), 0.0, "down"], [Vector2(-25.4, 174.0), Vector3(-24, 5.0, 150), 1.6, ""],
	[Vector2(-23.0, 166.0), Vector3(-19, 4.6, 161), 0.0, ""], [Vector2(-19.6, 161.5), Vector3(-8, 4.4, 158), 0.8, ""], [Vector2(-14.0, 161.5), Vector3(0, 4.4, 152), 1.0, ""]]

var _n := KvSurviveNight.new()
var _p: Array
var _s := 0.0
var _at := -1
var _stood := 0.0
var _took := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	_p = PLACES[int(a.get("place", 1)) - 1]
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 18 if _p[3].is_empty() else KvShipPlan.COMES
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
	_n.rules.t = _p[0]
	_n.walker.place(Vector3(_p[2].x, _n.lane.plan.level(_p[2].x, _p[2].y) + 0.05, _p[2].y), 0.0)
	_look(_p[3][0][2] if _p[3] else Vector3(-18, 6.0, 172.5), 1.0)


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


## Stick towards a point, whatever one looks at. True when there.
func _go(to: Vector2, hard := 1.0) -> bool:
	var w := _n.walker
	var d := to - Vector2(w.body.global_position.x, w.body.global_position.z)
	var turn := w.eye.yaw
	var push := Vector2(d.dot(Vector2(cos(turn), -sin(turn))), d.dot(Vector2(-sin(turn), -cos(turn))))
	w.screen.move = Vector2.ZERO if d.length() < 0.3 else (push * 3.0).limit_length(hard)
	return d.length() < 0.3


func _physics_process(dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var t := _n.rules.t
	if _at < 0:
		for w: Array in _p[3]:
			if t < w[0]:
				_look(w[2], 0.045)
				_go(w[1], 0.6)
				return
		_at = 0
	if _at >= ABOARD.size():
		return
	var now: Array = ABOARD[_at]
	var body := _n.walker.body
	_took += dt
	_n.walker.eye.first_person = now[3] == ""     # one sees the climbing from behind, the rest with their own eyes
	if now[3] == "up":
		_n.walker.eye.yaw = lerp_angle(_n.walker.eye.yaw, PI * 0.5, 0.2)
		var on := body.global_position.y > KvShipPlan.deck(_n.lane.plan, -18.5) - 0.3 and not body.is_climbing() and not body.is_mantling()
		_n.walker.eye.pitch = lerpf(_n.walker.eye.pitch, -0.05 if on else 0.45, 0.06)
		_n.walker.screen.move = Vector2(0, 0.9)
		if on and body.global_position.x < -19.0:
			_next()
	elif now[3] == "down":
		if not body.is_climbing() and body.global_position.y > 7.5:
			_n.walker.eye.yaw = lerp_angle(_n.walker.eye.yaw, -PI * 0.5, 0.2)
			_n.walker.eye.pitch = lerpf(_n.walker.eye.pitch, -0.35, 0.1)
			_n.walker.screen.move = Vector2.ZERO
			if _took > 0.7 and int(_took * 30.0) % 20 == 0:
				_n.walker.leap()
		else:
			_n.walker.eye.pitch = lerpf(_n.walker.eye.pitch, -0.10, 0.05)
			_n.walker.eye.yaw = lerp_angle(_n.walker.eye.yaw, PI * 0.5, 0.1)
			_n.walker.screen.move = Vector2(0, -0.9) if body.is_climbing() else Vector2.ZERO
			if not body.is_climbing() and body.global_position.y < 3.7:
				_next()
	else:
		_look(now[1] + Vector3(sin(_s * 1.7) * 0.05, cos(_s * 2.3) * 0.04, 0), 0.07)
		if _go(now[0], 0.95):
			_stood += dt
			if _stood >= now[2]:
				_next()
	if _took > 16.0:
		print("FILM stuck at ", body.global_position, " on the way to ", now)
		_next()


func _next() -> void:
	print("FILM %.1f at %d, t %.1f, %s" % [_s, _at, _n.rules.t, _n.walker.body.global_position])
	_at += 1
	_stood = 0.0
	_took = 0.0


func _process(dt: float) -> void:
	_s += dt
	if _n.rules.t > _p[1] or _at >= ABOARD.size():
		print("FILM DONE %.1f" % _s)
		get_tree().quit()
		set_process(false)
