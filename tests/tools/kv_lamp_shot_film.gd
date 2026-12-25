extends Node
## Lamps that are shot out, on film (K-36): somebody shoots the lamp beside you, then you shoot others and walk on in the dark.
## Staged: the first shot goes to a place we chose, nobody else is there, and you can't die. Your own shots are the game's:
## its gun and its spread, so some miss, and then you shoot again.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_lamp_shot_film.tscn -- [--tier 1]

const LONG_S := 34.0
## from s on: where to go, which lamp to look at (0: the point after it, m above the street), from when to shoot
const DOES := [
	[0.0, Vector2(21.0, -0.3), 6, Vector3.ZERO, 99.0],
	[2.9, Vector2(21.6, -0.3), 4, Vector3.ZERO, 4.4],
	[6.2, Vector2(31.0, 0.3), 9, Vector3.ZERO, 9.6],
	[12.2, Vector2(38.6, 0.3), 10, Vector3.ZERO, 15.6],
	[18.6, Vector2(44.6, -0.9), 0, Vector3(47.5, 0.6, -2.2), 99.0],
	[22.4, Vector2(45.3, -1.3), 0, Vector3(46.4, 0.0, -2.4), 99.0],
	[25.6, Vector2(48.4, 0.2), 12, Vector3.ZERO, 27.6],
	[30.6, Vector2(50.4, 0.0), 0, Vector3(62.0, 2.0, 0.0), 99.0]]

var _n := KvSurviveNight.new()
var _s := 0.0
var _shots := 0
var _at := 0
var _wait := 0.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	_n.seed_ = 2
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
	_n.walker.place(Vector3(20.4, _n.lane.plan.level(20.4, -0.3) + 0.05, -0.3), -1.3)
	_n.walker.eye.first_person = true
	_n._take_in_hand("me", "revolver", 6, 20)
	_look(_goal(DOES[0]), 1.0)


func _goal(d: Array) -> Vector3:
	if d[2] == 0:
		return _place(d[3])
	return KvLampGlass.middle(_n.lane.plan, d[2]) + (_n.lane.lights.look.moved().get(d[2], Vector3.ZERO) as Vector3)


func _place(p: Vector3) -> Vector3:
	return Vector3(p.x, _n.lane.plan.level(p.x, 0.0) + p.y, p.z)


func _look(to: Vector3, k: float) -> void:
	var e := _n.walker.eye
	var d := to - e.global_position
	e.yaw = lerp_angle(e.yaw, atan2(-d.x, -d.z), k)
	e.pitch = lerpf(e.pitch, atan2(d.y, Vector2(d.x, d.z).length()), k)


func _physics_process(dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	w.eye.first_person = true
	while _at + 1 < DOES.size() and _s >= DOES[_at + 1][0]:
		_at += 1
		_wait = 0.0
	var now: Array = DOES[_at]
	var lamp := "lane/lamp/%d" % now[2]
	var done: bool = lamp in _n.lane.lights.gone()
	var g := _n.fists.gun
	if g:
		g.spare = 20
		if _s < now[4] - 0.7 and g.rounds < int(g.numbers().holds):  # the film has no time for loading
			g.rounds = g.numbers().holds
		g.aiming = _s > float(now[4]) - 0.9 and not done
	var here := w.body.global_position
	var to := Vector2(now[1].x - here.x, now[1].y - here.z)
	var turn := w.eye.yaw
	var ahead := Vector2(-sin(turn), -cos(turn))
	var right := Vector2(cos(turn), -sin(turn))
	w.screen.move = Vector2(to.dot(right), to.dot(ahead)).limit_length(0.8) if to.length() > 0.15 else Vector2.ZERO
	var steady := 0.25 if g and g.aiming else 1.0
	_look(_goal(now) + Vector3(sin(_s * 1.7) * 0.10, cos(_s * 2.3) * 0.07, 0) * steady, 0.09)
	_wait -= dt
	if g and _s >= now[4] and _wait <= 0.0 and g.loading == "" and not done:
		_wait = 0.8
		_n._pull()
		print("SHOT %.1f %s" % [_s, lamp])
	if _shots == 0 and _s >= 1.3:
		_shots = 1
		var from := _place(Vector3(38.0, 1.4, 0.5))
		var goal := _goal(DOES[0])
		_n.guns.fire("rifle", from, from.direction_to(goal), KvGuns.trace(_n.get_world_3d().direct_space_state, from, from.direction_to(goal), [], "x"), w.eye.global_position)


func _process(dt: float) -> void:
	_s += dt
	if _s > LONG_S:
		print("FILM DONE out ", _n.lane.lights.gone())
		get_tree().quit()
		set_process(false)
