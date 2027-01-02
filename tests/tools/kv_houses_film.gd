extends Node
## The chawl and the godown (K-56) and the tram shed (K-60, --only 2, every other two seconds at a sprint, without a coat; --only 3: up its stairs, a shot from above, down again) and the cinema (W-4, --only 4) and the school (--only 5) in the survival night on the big island, through the real camera: somebody runs through both with
## a gun in hand. Real walking, real walls, real lamps; the way is written down below, the others are kept away, you can't die.
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_houses_film.tscn -- [--tier 1] [--only 1]
##   … -- --only 5 --walks 6       the same way six times, each a little different: one walk alone is right to about 2 points only
##   … -- --shots "1.0,a;2.2,b" --out <dir>        pictures at these seconds
## Prints how near the camera came, and where: chapter 71 wants less than 5 % of the time below 1.2 m.

## house, its places one after the other in the street's metres, the gun/its look. [place, towards]: there one stops and shoots.
const SCENES := [
	["chawl", [Vector3(20, 0, 2.5), Vector3(16, 0, -5), [Vector3(10, 3.6, -8), Vector3(22, 4.9, -4)], [Vector3(5.8, 3.6, 1.1), Vector3(20, 2.4, 3.2)]], "kestrel/lorry"],
	["godown", [Vector3(16, 0, 3.0), [Vector3(20, 0, 12), Vector3(20, 1.4, 27)], [Vector3(22, 4.4, 14), Vector3(13, 0.6, 20)]], "shikra/dusk"],
	["tram_shed", [Vector3(-2, 0, -6.2), Vector3(8, 0, -8.7), [Vector3(20, 0, -8.5), Vector3(30, 1.3, -5)], Vector3(27, 0, -11.5), Vector3(37, 0, -10.5), [Vector3(20, 0, -8.5), Vector3(5, 1.3, -6)]], "kestrel/", "sprints"],
	["tram_shed", [Vector3(-1, 0, -3.2), Vector3(3, 0, -3.2), [Vector3(11, 4.4, -1.6), Vector3(20, 0.5, -10)], Vector3(3, 0, -3.2), Vector3(8, 0, -8.7)], "kestrel/", "slowly"],
	["cinema", [Vector3(12.6, 0, 3), Vector3(12.6, 0, -4), [Vector3(14.5, 0, -12.6), Vector3(15, 4.5, -34)], Vector3(11.2, 0, -24), [Vector3(14.8, 0, -35.8), Vector3(20, 1.3, -20)], Vector3(25.8, 0, -35.4), [Vector3(20.5, 4.6, -15.6), Vector3(10, 1.0, -28)], Vector3(12, 4.6, -15.6)], "kestrel/", "sprints"],
	["school", [Vector3(30, 0, 3.4), [Vector3(24.5, 0, -5.6), Vector3(41.6, 10.6, -13.4)], Vector3(25, 0, -12.9), Vector3(17, 0, -18.2), [Vector3(8.6, 0, -9.8), Vector3(7.4, 3.4, -16.5)], Vector3(11.8, 4.4, -18.2), [Vector3(20.6, 4.4, -12.6), Vector3(26.4, 0.9, -3.4)], Vector3(28.6, 4.4, -17.4)], "kestrel/", "sprints"]]
const SHOOTS_S := 2.6

var _n := KvSurviveNight.new()
var _town := {}
var _scene := 0
var _last := 1
var _way: Array[Vector3] = []
var _stops := {}                           ## place on the way → what one shoots at
var _wait := 0.0
var _stand := -1.0
var _over := false
var _i := 0
var _s := 0.0
var _stuck := 0.0
var _rest := 0.0
var _near := 0
var _where := {}                           ## where it is near: each place of 2 m → [frames, nearest]
var _all := 0
var _shots: Array = []
var _walks := 1
var _walk := 0
var _each: Array = []                      ## of each walk so far: % of the time too near
var _hand := [5.0, 2.6, 0.95, 0.0]         ## how a hand steers: how fast it turns, how far ahead it looks, how far the thumb is out, when it sprints


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurfaces.unpack = true
	KvSurviveNight.level = 6
	KvSurviveNight.opening_wanted = false
	KvGroundPlan.wanted = true
	KvRuinSounds.wait()
	for q: String in str(a.get("shots", "")).split(";", false):
		_shots.append([float(q.get_slice(",", 0)), str(a.get("out", "user://")).path_join(q.get_slice(",", 1) + ".png")])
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
	_lists = a.has("list")
	_walks = int(a.get("walks", 1))
	if a.has("only"):
		_scene = int(a.only)
		_last = _scene
	_begin()


func _begin() -> void:
	var q: Array = SCENES[_scene]
	_town = KvTowns.all().filter(func(t: Dictionary) -> bool: return KvTowns.KINDS[t.kind].houses.values().has(q[0]))[0]
	_way = _through(q[0], q[1])
	if q.size() > 3:
		_n.walker.look.wear([])
	_i = 1
	_stand = -1.0
	_over = false
	_rest = 0.0
	var d := _way[1] - _way[0]
	_n.walker.place(_way[0] + Vector3.UP * 0.05, atan2(-d.x, -d.z))
	_n.walker.eye.first_person = false
	_n.walker.eye.yaw = atan2(-d.x, -d.z)
	_n.walker.eye.pitch = -0.10
	var gun: String = q[2].get_slice("/", 0)
	_n._take_in_hand("me", gun, KvGuns.KINDS[gun].holds, 60)
	print("FILM %.1f %s, %d points" % [_s, q[0], _way.size()])


## From place to place, as a computer player would go, in the world's metres.
func _through(house: String, of: Array) -> Array[Vector3]:
	var by := of.map(func(q: Variant) -> Vector3: return q[0] if q is Array else q)
	_stops = {}
	var w := KvStreet.ways(house)
	var net := AStar3D.new()
	for i in w.points.size():
		net.add_point(i, w.points[i][0])
	for l: Array in w.links:
		if l[2] in ["walk", "door", "stair"]:
			net.connect_points(l[0], l[1], not l[3])
	var near := func(p: Vector3) -> int:
		var best := -1
		for i: int in w.points.size():
			if absf(w.points[i][0].y - p.y) < 0.5 and (best < 0 or w.points[i][0].distance_to(p) < w.points[best][0].distance_to(p)):
				best = i
		return best
	var out: Array[Vector3] = []
	for k in by.size() - 1:
		for p: Vector3 in net.get_point_path(near.call(by[k]), near.call(by[k + 1])):
			if out.is_empty() or out[-1].distance_to(_town.at * p) > 0.3:
				out.append(_town.at * p)
		if of[k + 1] is Array:
			_stops[out.size() - 1] = _town.at * (of[k + 1][1] as Vector3)
	return out


## The place so many m ahead on the way.
func _ahead(from: Vector3, much: float) -> Vector3:
	var at := from
	for k in range(_i, _way.size()):
		var d := at.distance_to(_way[k])
		if d >= much:
			return at.lerp(_way[k], much / d)
		much -= d
		at = _way[k]
	return at


func _physics_process(dt: float) -> void:
	_n.rules.people.me.life = 100.0
	_n.walker.needs.warmth = 80.0
	var w := _n.walker
	var here := w.body.global_position
	if _stand >= 0.0:
		_shoot(dt)
		return
	if _stops.has(_i) and Vector2(_way[_i].x - here.x, _way[_i].z - here.z).length() < 0.5:
		_stand = 0.0
		return
	while _i < _way.size() - 1 and not _stops.has(_i) and Vector2(_way[_i].x - here.x, _way[_i].z - here.z).length() < 0.45:
		_i += 1
		_stuck = 0.0
	var to := Vector2(_way[_i].x - here.x, _way[_i].z - here.z)
	var there := _over or _i == _way.size() - 1 and to.length() < 0.5
	_rest += dt if there else 0.0
	_stuck += dt
	if _stuck > 5.0 and not there:
		print("FILM stuck at ", _town.at.affine_inverse() * here, " on the way to ", _town.at.affine_inverse() * _way[_i])
		_stuck = 0.0
		w.place(_way[_i] + Vector3.UP * 0.05, w.eye.yaw)
	var e := w.eye
	if not there:
		var f := _ahead(here, _hand[1]) - here
		var turn := wrapf(atan2(-f.x, -f.z) - e.yaw, -PI, PI)
		e.yaw += clampf(turn * _hand[0], -2.8, 2.8) * dt                          # as a thumb turns it
		e.pitch = lerpf(e.pitch, clampf(atan2(f.y, Vector2(f.x, f.z).length()) * 0.6 - 0.10, -0.45, 0.30), 1.0 - exp(-4.0 * dt))
	else:
		e.yaw += 0.5 * sin(_rest * 1.6) * dt
	var push := Vector2(to.dot(Vector2(cos(e.yaw), -sin(e.yaw))), to.dot(Vector2(-sin(e.yaw), -cos(e.yaw))))
	w.screen.move = Vector2.ZERO if there else push.normalized() * _hand[2]
	w.screen.sprinting = SCENES[_scene].size() > 3 and SCENES[_scene][3] == "sprints" and not there and fmod(_s + _hand[3], 4.0) > 2.0
	_all += 1
	var far := e.global_position.distance_to(here + Vector3.UP * 1.5)
	if far < 1.2:
		_near += 1
		var at := "%s %s" % [SCENES[_scene][0], (_town.at.affine_inverse() * here).snapped(Vector3(2, 1, 2))]
		var was: Array = _where.get(at, [0, 9.0, here, here])
		_where[at] = [was[0] + 1, far, here, e.global_position] if far < was[1] else [was[0] + 1, was[1], was[2], was[3]]
	if there and _rest > 1.6:
		if _walk < _walks - 1:
			_walk += 1
			_each.append(100.0 * _near / _all)
			_near = 0
			_all = 0
			var r := RandomNumberGenerator.new()
			r.seed = _walk * 7
			_hand = [r.randf_range(3.5, 7.0), r.randf_range(1.9, 3.4), r.randf_range(0.8, 1.0), r.randf_range(0.0, 4.0)]
			_begin()
		elif _scene < _last:
			_scene += 1
			_begin()
		else:
			var worst := _where.keys()
			worst.sort_custom(func(x: String, y: String) -> bool: return _where[x][0] > _where[y][0])
			for x: String in worst.slice(0, 6):
				print("NEAR at %s: %.1f s, nearest %.2f m, somebody at %s, the camera at %s" % [x, _where[x][0] / 30.0, _where[x][1], _where[x][2].snappedf(0.01), _where[x][3].snappedf(0.01)])
			_each.append(100.0 * _near / _all)
			var mean: float = _each.reduce(func(x: float, y: float) -> float: return x + y) / _each.size()
			print("FILM DONE %.1f s, camera nearer than 1.2 m in %.1f %%%s" % [_s, mean, "" if _each.size() < 2 else " on average of " + str(_each.map(func(x: float) -> float: return snappedf(x, 0.1)))])
			set_physics_process(false)
			get_tree().quit()


## Stands, brings the gun up, fires two bursts, goes on.
func _shoot(dt: float) -> void:
	_stand += dt
	var w := _n.walker
	var g := _n.fists.gun
	w.screen.move = Vector2.ZERO
	var d: Vector3 = _stops[_i] - w.eye.global_position
	w.eye.yaw = lerp_angle(w.eye.yaw, atan2(-d.x, -d.z), 1.0 - exp(-7.0 * dt))
	w.eye.pitch = lerpf(w.eye.pitch, atan2(d.y, Vector2(d.x, d.z).length()), 1.0 - exp(-7.0 * dt))
	_wait -= dt
	if g and _wait <= 0.0 and (_stand > 0.7 and _stand < 1.15 or _stand > 1.5 and _stand < 1.95):
		_wait = maxf(float(g.numbers().every), 0.05)
		_n._pull()
	if _stand > SHOOTS_S:
		_stand = -1.0
		_stops.erase(_i)
		_over = _i == _way.size() - 1


var _said := 0.0
var _lists := false

## --list 1: where the camera is, and where the head and the feet are in the picture (0 top, 1 bottom)
func _say() -> void:
	var e := _n.walker.eye
	var at: Vector3 = _town.at.affine_inverse() * _n.walker.body.global_position
	var high := get_viewport().get_visible_rect().size.y
	var head := e.unproject_position(_n.walker.look.bone_at("head")).y / high
	var feet := e.unproject_position(_n.walker.body.global_position).y / high
	print("  %4.1f s at %5.1f %4.1f %5.1f  pitch %4.0f far %.2f room %.2f hall %.2f duck %.2f points %.2f tight %.2f  head %.2f feet %.2f" % [_s, at.x, at.y, at.z, rad_to_deg(e.pitch), e._far, e._room, e._hall, e._duck, e._points, e._tight, head, feet])


func _process(dt: float) -> void:
	_s += dt
	if _s - _said > 0.25 and _lists:
		_said = _s
		_say()
	var g := _n.fists.gun
	var look: String = SCENES[_scene][2].get_slice("/", 1)
	if g and g.look.held and look != "" and g.look.held.shape.wears == null:
		KvGunLook.dress(g.look.held, look)
	if not _shots.is_empty() and _s >= _shots[0][0]:
		var p: Array = _shots.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(p[1])
