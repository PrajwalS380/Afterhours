extends Node
## Film of the two rooms (K-50): the ferry fills and sails (12.5 s), then the Armoury (20 s).
##   xvfb-run -a godot --path . --resolution 1280x576 --fixed-fps 30 --write-movie film.avi res://tests/tools/kv_rooms_film.tscn -- [--tier 1] [--from 12.5]
## Staged: the people walk their ways by this script, the shots at the range are aimed by it. Light, places, targets and
## numbers are as in the game.

const WHO := ["p_ishan", "p_zoya", "arjun", "p_tara", "p_dev", "meera"]
const COATS := ["wool", "oilskin", "ferry", "cotton", "padded", "cape", "poncho"]
const GUNS := ["kestrel", "", "shotgun", "", "bagula", "rifle", ""]
const FERRY_S := 12.5
const ALL_S := 33.0
## at, look at, degrees at the start and at the end: from, to, …
const CUTS := [[12.5, 16.5, Vector3(0.2, 1.65, 27.2), Vector3(0.0, 1.7, 0.0), 60.0, Vector3(0.1, 1.62, 20.5), Vector3(0.0, 1.5, 0.0), 58.0],
	[16.5, 20.0, Vector3(0.9, 1.62, 13.4), Vector3(2.5, 0.9, 11.6), 48.0, Vector3(0.9, 1.52, 11.2), Vector3(2.5, 0.9, 9.4), 48.0],
	[20.0, 23.0, Vector3(6.3, 1.7, 16.6), Vector3(9.9, 1.6, 12.0), 56.0, Vector3(6.3, 1.7, 13.0), Vector3(9.9, 1.6, 8.6), 56.0],
	[23.0, 28.6, Vector3(0.35, 1.86, 1.75), Vector3(-1.6, 1.35, -14.0), 50.0, Vector3(0.25, 1.84, 1.55), Vector3(-1.4, 1.35, -14.0), 46.0],
	[28.6, 33.0, Vector3(-2.0, 1.45, -11.6), Vector3(-3.6, 1.15, -15.0), 44.0, Vector3(-2.7, 1.35, -12.1), Vector3(-3.6, 1.15, -15.0), 44.0]]
## s, target, height over its feet
const SHOTS := [[24.2, 1, 1.25], [25.0, 1, 1.68], [25.9, 0, 1.2], [26.6, -1, 0.0], [27.5, 2, 1.68], [29.5, 0, 1.2], [30.5, 0, 1.68]]

var _s := 0.0
var _tier := 1
var _deck: KvFerryDeck
var _hall: KvArmoury
var _guns: KvGuns
var _me: KvBody
var _cam: Camera3D
var _env := WorldEnvironment.new()
var _crowd: Array[KvBody] = []
var _shot := 0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	_tier = int(a.get("tier", 1))
	Graphics.force_tier(_tier)
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	add_child(_env)
	_s = float(a.get("from", 0.0))
	while _shot < SHOTS.size() and SHOTS[_shot][0] < _s:
		_shot += 1
	if _s < FERRY_S:
		_env.environment = KvFerryDeck.environment()
		_deck = KvFerryDeck.new()
		add_child(_deck)
		for i in 14:
			var b := _person(WHO[i % WHO.size()], COATS[i % COATS.size()], GUNS[i % GUNS.size()])
			_crowd.append(b)
			var at := _way(i, 0.0)
			b.place(at, 0.0)
			b.look_at_point = KvFerryDeck.EYES.room[0]


func _person(who: String, coat: String, gun: String) -> KvBody:
	var b := KvBody.new()
	b.who = who
	add_child(b)
	KvWorn.prepare(b)
	b.wear([coat])
	b.hold(gun)
	return b


## Through the gate to their spot: the first five are there already.
func _way(i: int, t: float) -> Vector3:
	var to := KvFerryDeck.stand(i).origin
	if i < 5:
		return to
	var gate := Vector3(4.3, 0, -0.4)
	var all := gate.distance_to(to)
	return gate.move_toward(to, clampf((t - 0.0) * 1.35 - (i - 9) * 1.0, -0.0, all))


func _process(dt: float) -> void:
	_s += dt
	if _deck and _s >= FERRY_S:
		_deck.queue_free()
		_deck = null
		for b in _crowd:
			b.queue_free()
		_crowd.clear()
	if _s >= FERRY_S and _hall == null:
		_enter()
	if _deck:
		_sail(dt)
	else:
		_stand(dt)
	if _s >= ALL_S:
		print("FILM DONE")
		get_tree().quit()


func _sail(dt: float) -> void:
	for i in _crowd.size():
		var was := _way(i, _s - dt)
		var at := _way(i, _s)
		var v := (at - was) / maxf(dt, 0.001)
		_crowd[i].visible = i < 5 or at.distance_to(Vector3(4.3, 0, -0.4)) > 0.05
		_crowd[i].move(dt, at, atan2(v.x, v.z) if v.length() > 0.2 else KvFerryDeck.facing(i), v)
	if _s > 3.4 and _deck.left < 0.0:
		_deck.cast_off()
	if _s < 7.4:
		_deck.see("room")
		_deck.lens.position += Vector3(sin(_s * 0.3) * 0.25, 0.0, minf(_s, 8.0) * 0.07)
	elif _s < 9.6:
		_deck.see("away")
	else:
		_deck.lens.fov = 52.0
		_deck.lens.look_at_from_position(Vector3(-12.0 - (_s - 9.6) * 0.6, 1.2, -15.0), Vector3(0, 2.4, 3.0))


func _enter() -> void:
	_env.environment = KvArmoury.environment()
	_hall = KvArmoury.new()
	add_child(_hall)
	_hall.lay_all()
	for i in 3:
		_hall.lay("living/%d" % i, KvGunLook.nest("cloudburst", i))
	_guns = KvGuns.new()
	add_child(_guns)
	_me = _person("p_ishan", "wool", "kestrel")
	_me.place(Vector3(-0.7, 0, 0.12), PI)
	var z := _person("p_zoya", "oilskin", "")
	z.place(Vector3(-1.35, 0, 15.6), -PI / 2 - 0.2)
	_crowd.append(z)
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.far = 200.0
	add_child(_cam)
	_cam.make_current()


func _stand(dt: float) -> void:
	_hall.go(_s)
	for c: Array in CUTS:
		if _s >= c[0] and _s < c[1]:
			var k: float = smoothstep(0.0, 1.0, (_s - c[0]) / (c[1] - c[0])) * 0.5 + (_s - c[0]) / (c[1] - c[0]) * 0.5
			_cam.fov = lerpf(c[4], c[7], k)
			_cam.look_at_from_position((c[2] as Vector3).lerp(c[5], k), (c[3] as Vector3).lerp(c[6], k))
	_hall.look_from(_cam.position, _tier)
	_crowd[0].move(dt, Vector3(-1.35, 0, 15.6), -PI / 2 - 0.2, Vector3.ZERO)
	_me.aim = move_toward(_me.aim, 1.0 if _s > 23.2 else 0.0, dt * 2.5)
	var next: Array = SHOTS[mini(_shot, SHOTS.size() - 1)]
	var from := Vector3(-0.6, 1.5, -0.35)
	var to: Vector3 = KvPlates.at(0) if next[1] < 0 else (KvArmouryPlan.straw_at(next[1], next[0])[0] as Vector3) + Vector3(0, next[2], 0)
	_me.aim_way = _me.aim_way.slerp((to - from).normalized(), minf(dt * 8.0, 1.0)) if _me.aim_way.dot(to - from) > 0.0 else (to - from).normalized()
	_me.held_way = _me.aim_way if _me.aim > 0.3 else Vector3.ZERO
	_me.move(dt, Vector3(-0.7, 0, 0.12), PI, Vector3.ZERO)
	if _shot < SHOTS.size() and _s >= next[0]:
		_shot += 1
		var held := _me.find_children("*", "KvGunShape", true, false)
		if held:
			from = (held[0] as KvGunShape).global_transform * KvGunShape.numbers("kestrel").muzzle
		var way := (to - from).normalized()
		var hit := KvGuns.trace(get_viewport().world_3d.direct_space_state, from, way, _hall.people(), "", 120.0)
		var p := _hall.plate(from, hit.at)
		if p >= 0:
			hit.at = KvPlates.at(p)
			hit.wall = false
			hit.far = from.distance_to(hit.at)
			_hall.hit("plate/%d" % p, hit.at, way, "body", 0.0)
		elif hit.who != "":
			_hall.hit(hit.who, hit.at, way, hit.part, KvGuns.hurts("kestrel", hit.part, hit.far))
		_guns.fire("kestrel", from, way, hit, _cam.position)
