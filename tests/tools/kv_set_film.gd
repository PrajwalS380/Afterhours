extends Node
## A sculpted set in the lane at night (K-54): walks up in the rain, from behind with the cistern, runs, and all six.
## --gold: the five pieces of the Gold Chest instead, each person in others.
## With a gun: kv_living_film.tscn -- --wear rain_coat,rain_hat,rain_boots,rain_cistern
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_set_film.tscn -- [--tier 1]
##   … -- --shots "1.0,a;6.2,b" --out <dir>
## STAGED: nobody can wear it in the night yet, this file puts it on. Lane, rain, lamps and people are the game's own.

const SIX := ["arjun", "meera", "p_ishan", "p_tara", "p_dev", "p_zoya"]
const RAIN := ["rain_coat", "rain_hat", "rain_boots", "rain_cistern"]
const GOLD := [["band_coat", "tyre_boots"], ["net_cape", "copper_helmet", "tyre_boots"], ["oilskin", "copper_helmet", "tiffin_rack", "tyre_boots"], ["band_coat", "copper_helmet", "tyre_boots"],
	["net_cape", "tiffin_rack", "tyre_boots"], ["wool", "copper_helmet", "tyre_boots"]]
const CUTS := [3.6, 7.0, 9.6, 14.6]                  ## s: until then it walks up, is seen from behind, runs, all six

var _n := KvSurviveNight.new()
var _cam := Camera3D.new()
var _all: Array[KvBody] = []
var _s := 0.0
var _x := 15.0
var _at := -1
var _gold := false
var _shots := []
var _out := ""


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	_gold = a.has("gold")
	_out = str(a.get("out", "user://shots"))
	for q: String in str(a.get("shots", "")).split(";", false):
		_shots.append([float(q.get_slice(",", 0)), q.get_slice(",", 1)])
	if not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
	_n.seed_ = 4
	add_child(_n)
	Graphics.set_process(false)
	_n._awake = 20.0
	_n.feel.lids = 0.0
	_n.walker.hold_eye = false
	_n.walker.unseen = false
	_n.walker.rest = false
	_n.walker.look.visible = false
	for o: KvSurvivor in _n.others.values():
		o.visible = false
	for w: String in SIX:
		var b := KvBody.new()
		b.who = w
		b.steps.ground = func(p: Vector3) -> Dictionary: return {"y": _n.lane.plan.level(p.x, p.z), "n": Vector3.UP}
		add_child(b)
		b.wear(GOLD[_all.size()] if _gold else RAIN)
		b.visible = false
		_all.append(b)
	add_child(_cam)
	_cam.fov = 36.0


func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, _n.lane.plan.level(x, z), z)


func _process(dt: float) -> void:
	_s += dt
	var part := 0
	while part < CUTS.size() - 1 and _s > CUTS[part]:
		part += 1
	var new := part != _at
	_at = part
	var t: float = _s - (CUTS[part - 1] if part else 0.0)
	var b := _all[[0, 2, 1, 0][part] if _gold else [0, 0, 1, 0][part]]
	if new:
		for one in _all:
			one.visible = one == b or part == 3
		if part == 2:
			_x = 17.0
		if part == 3:
			for i in 6:
				_all[i].place(_ground(20.4 + (i / 3) * 1.3, ((i % 3) - 1.0) * 0.86 + (i / 3) * 0.43 - 0.2), -PI / 2)
	for one in _all:
		if one.worn:
			one.worn.wet = 0.7
			one.set_wet(0.6)
	if part == 3:
		for one in _all:
			one.move(dt, one.position, -PI / 2, Vector3.ZERO)
		_cam.fov = 40.0
		_cam.global_position = _ground(15.2 + 0.15 * t, 0.0) + Vector3(0, 1.45, 1.8 - 0.75 * t)
		_cam.look_at(_ground(21.3, 0.0) + Vector3(0, 1.0, 0))
	else:
		var v: float = [1.35, 1.35, 5.2][part]
		_x += v * dt
		var at := _ground(_x, 0.10)
		if new:
			b.place(at, PI / 2)
		b.move(dt, at, PI / 2, Vector3(v, 0, 0))
		var turn := 0.0
		match part:
			0:
				turn = 0.55 - 0.16 * t
				_cam.global_position = at + Vector3(cos(turn) * 3.3, 0.75 + 0.22 * t, sin(turn) * 1.5)
				_cam.look_at(at + Vector3(0, 1.0 + 0.06 * t, 0))
			1:
				turn = PI - 0.45 + 0.22 * t
				_cam.global_position = at + Vector3(cos(turn) * (2.1 - 0.2 * t), 1.75, sin(turn) * 1.5)
				_cam.look_at(at + Vector3(0, 1.32, 0))
			2:
				_cam.global_position = at + Vector3(2.2 - 1.6 * t, 0.7, 1.5)
				_cam.look_at(at + Vector3(0, 0.95, 0))
	_cam.make_current()
	if not _shots.is_empty() and _s >= _shots[0][0]:
		var q: Array = _shots.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join(q[1] + ".png"))
		if _shots.is_empty():
			print("FILM DONE")
			get_tree().quit()
	if _s > CUTS[-1]:
		print("FILM DONE")
		get_tree().quit()
