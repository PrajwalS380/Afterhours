extends Node
## Cover that breaks, on film (K-33): somebody shoots at you from up the lane, then you shoot back and try what stands there.
## Staged: the first five shots go to places we chose, and you can't die. Your own shots are the game's: its gun, its spread, its walls.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_cover_film.tscn -- [--tier 1]

const LONG_S := 38.0
## s, to where: your wall, close by your head
const AT_YOU := [[0.5, Vector3(26.05, 1.62, -1.6)], [1.35, Vector3(26.0, 1.50, -1.6)], [2.3, Vector3(25.6, 1.25, -1.6)], [3.05, Vector3(25.68, 1.35, -1.6)], [4.0, Vector3(26.3, 1.1, -1.6)]]
## from s on: the gun, where to go, what to look at (metres above the street there), from when to shoot, how often, aim over the sights
const DOES := [
	[0.0, "revolver", Vector2(24.3, -0.75), Vector3(27.0, 1.45, -1.5), 99.0, 0.0, false],
	[4.6, "revolver", Vector2(24.3, -0.55), Vector3(27.35, 1.55, 1.55), 5.5, 0.5, true],
	[9.2, "shotgun", Vector2(25.0, 0.55), Vector3(25.7, 1.45, -1.65), 10.2, 0.9, false],
	[13.2, "shotgun", Vector2(27.6, 0.3), Vector3(28.2, 1.35, 1.7), 14.6, 0.9, false],
	[17.5, "revolver", Vector2(30.6, 0.7), Vector3(31.55, 1.95, -1.8), 19.4, 1.5, true],
	[23.6, "revolver", Vector2(27.6, 0.0), Vector3(30.0, 2.95, 0.0), 25.4, 0.55, true],
	[29.6, "shotgun", Vector2(30.4, -0.6), Vector3(31.6, 1.45, 1.7), 31.4, 0.9, false],
	[35.0, "shotgun", Vector2(30.6, -0.2), Vector3(31.5, 0.5, 1.6), 99.0, 1.0, false]]

var _n := KvSurviveNight.new()
var _s := 0.0
var _shots := 0
var _at := 0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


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
	_n.rules.phase = "first"
	_n.rules.wave.emit("first")
	_n._others_go(false)
	_n.stopped.new_night(0, 0)
	_n.walker.place(Vector3(24.3, _n.lane.plan.level(24.3, -0.75) + 0.05, -0.75), -1.3)
	_n.walker.eye.first_person = true
	for id: String in ["N3", "N4", "S3", "S4", "N5"]:
		_n.cover.skins.all_of(id)
	_rng.seed = 4
	_n._take_in_hand("me", "revolver", 6, 20)
	_look(_place(DOES[0][3]), 1.0)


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
		if _n.fists.arm != DOES[_at][1]:
			_n._take_in_hand("me", DOES[_at][1], 6 if DOES[_at][1] == "revolver" else 2, 20)
	var now: Array = DOES[_at]
	var g := _n.fists.gun
	if g:
		g.spare = 20
		if _s < now[4] - 0.7 and g.rounds < int(g.numbers().holds):  # the film has no time for loading
			g.rounds = g.numbers().holds
		g.aiming = now[6] and _s > float(now[4]) - 0.8
	var here := w.body.global_position
	var to := Vector2(now[2].x - here.x, now[2].y - here.z)
	var turn := w.eye.yaw
	var ahead := Vector2(-sin(turn), -cos(turn))
	var right := Vector2(cos(turn), -sin(turn))
	w.screen.move = Vector2(to.dot(right), to.dot(ahead)).limit_length(0.55) if to.length() > 0.12 else Vector2.ZERO
	var aim := _place(now[3]) + Vector3(sin(_s * 1.7) * 0.10, cos(_s * 2.3) * 0.07, 0)
	_look(aim, 0.09)
	_wait -= dt
	if g and _s >= now[4] and _wait <= 0.0 and g.loading == "":
		_wait = now[5]
		_n._pull()
	if _shots < AT_YOU.size() and _s >= AT_YOU[_shots][0]:
		var from := _place(Vector3(41.0, 1.35, 0.9))
		var goal := _place(AT_YOU[_shots][1])
		var way := from.direction_to(goal)
		_n.guns.fire("rifle", from, way, KvGuns.trace(_n.get_world_3d().direct_space_state, from, way, [], "x"), w.eye.global_position)
		_shots += 1


func _process(dt: float) -> void:
	_s += dt
	if _s > LONG_S:
		print("FILM DONE holes ", _n.cover.holes)
		get_tree().quit()
		set_process(false)
