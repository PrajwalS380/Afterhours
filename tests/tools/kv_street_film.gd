extends Node3D
## 20 s of the proof street (K-55): by day through the merchant's yard door and up the stairs, in the rain under the canopy,
## at night in the shop. A person of the game walks a given way over the houses' real blocks; the camera follows at 2.3 m.
##   … res://tests/tools/kv_street_film.tscn -- [--only 1]
## STAGED: nobody plays here, the way is written down below.

const SCENES := [
	{"hour": "day", "long": 7.6, "who": "p_ishan", "way": [[-8.0, 3.2, 4.6], [-1.3, 2.2, 4.6], [-1.25, -6.6, 4.4], [0.2, -6.95, 3.8], [3.9, -7.0, 3.4], [5.0, -9.1, 3.4], [10.2, -9.1, 3.2], [12.2, -6.9, 2.4], [15.3, -6.9, 2.0], [16.4, -7.6, 2.0]]},
	{"hour": "rain", "long": 6.2, "who": "p_dev", "way": [[17.0, 2.6, 4.6], [9.0, 3.2, 4.6], [6.4, 3.0, 4.4], [3.4, 2.3, 4.0], [2.6, 0.4, 3.2], [2.6, -1.8, 2.6], [3.4, -2.05, 1.8]]},
	{"hour": "night", "long": 7.4, "who": "p_ishan", "way": [[1.5, 3.6, 4.4], [10.8, 3.4, 4.4], [13.9, 1.6, 3.6], [14.4, -0.4, 3.0], [14.3, -2.3, 1.6], [13.9, -2.6, 0.8]], "aim": [11.6, 1.5, 3.0], "from": 4.9}]

## The second street (K-56, --street 1): by day out of the street into the chawl's yard and through a broken wall, along a gallery
## to the balcony, through the godown and up to its planks; at night out of it again. The ways are its own (ways()).
const SCENES2 := [
	{"hour": "day", "long": 6.5, "who": "p_ishan", "house": "chawl", "pace": 4.5, "by": [Vector3(20, 0, 2.5), Vector3(16, 0, -5), Vector3(5, 0, -5), Vector3(5, 0, -12), Vector3(12, 0, -12)]},
	{"hour": "day", "long": 5.5, "who": "p_zoya", "house": "chawl", "pace": 4.5, "by": [Vector3(22, 3.6, -8.0), Vector3(10, 3.6, -8.0), Vector3(5, 3.6, -3), Vector3(5, 3.6, 1)]},
	{"hour": "day", "long": 9.0, "who": "p_dev", "house": "godown", "pace": 4.5, "by": [Vector3(16, 0, 3.0), Vector3(20, 0, 12), Vector3(22, 0, 20), Vector3(22, 4.4, 14), Vector3(8, 4.4, 18)]},
	{"hour": "night", "long": 5.0, "who": "p_zoya", "house": "godown", "pace": 3.4, "by": [Vector3(28, 0, 11), Vector3(16, 0, 12), Vector3(16, 0, 2)]},
]

## The tram shed (K-60, --street 2): in by the gate and through a tram to the one on jacks; in the rain up to the gallery and along it; at night through the workshops and up to where the drivers ate, and out again past the second tram.
const SCENES3 := [
	{"hour": "day", "long": 8.0, "who": "p_ishan", "house": "tram_shed", "pace": 4.5, "by": [Vector3(-2, 0, -6.2), Vector3(8, 0, -8.7), Vector3(20, 0, -8.5), Vector3(27, 0, -11.5), Vector3(37, 0, -10.5)]},
	{"hour": "rain", "long": 7.5, "who": "p_zoya", "house": "tram_shed", "pace": 4.5, "by": [Vector3(3, 0, -3.2), Vector3(11, 4.4, -1.6), Vector3(20, 4.4, -1.9), Vector3(30, 4.4, -1.8), Vector3(36, 4.4, -2)]},
	{"hour": "night", "long": 7.0, "who": "p_dev", "house": "tram_shed", "pace": 4.5, "by": [Vector3(22, 0, -21), Vector3(16, 0, -19), Vector3(12.3, 0, -21.5), Vector3(5, 4.4, -21.8), Vector3(7, 4.4, -19.2)]},
	{"hour": "night", "long": 6.0, "who": "p_ishan", "house": "tram_shed", "pace": 4.5, "by": [Vector3(24, 0, -11.5), Vector3(13, 0, -9), Vector3(5, 0, -9), Vector3(-2, 0, -11.5)]},
]

## The cinema (W-4, --street 3): at night through the foyer and down the carpet to the screen; behind it and up to the bridge; by day round the balcony; in the rain in under the big roof.
const SCENES4 := [
	{"hour": "night", "long": 9.5, "who": "p_ishan", "house": "cinema", "pace": 4.8, "by": [Vector3(11.5, 0, 9), Vector3(12.5, 0, -3), Vector3(15, 0, -9.6), Vector3(11.1, 0, -13), Vector3(11.1, 0, -30)]},
	{"hour": "night", "long": 8.0, "who": "p_zoya", "house": "cinema", "pace": 4.5, "by": [Vector3(17, 0, -30.8), Vector3(14, 0, -38), Vector3(5, 0, -35.6), Vector3(1.5, 4.6, -43), Vector3(9, 4.6, -41), Vector3(20, 4.6, -41)]},
	{"hour": "day", "long": 7.5, "who": "p_dev", "house": "cinema", "pace": 4.5, "by": [Vector3(5.5, 4.6, -7), Vector3(5.5, 4.6, -11), Vector3(1.8, 4.6, -17), Vector3(1.8, 4.6, -33)]},
	{"hour": "rain", "long": 6.0, "who": "p_zoya", "house": "cinema", "pace": 4.5, "by": [Vector3(-4, 0, 9), Vector3(17.4, 0, 1.5), Vector3(17.4, 0, -4), Vector3(25, 0, -5)]},
]

var street: KvStreet
var scenes: Array = SCENES
var of := 0
var air := preload("res://tests/tools/kv_street_air.gd").new()
var cam := Camera3D.new()
var body: KvBody
var at := Vector3.ZERO
var turn := 0.0
var v := 0.0
var look := 0.0                            ## the way the camera looks
var eyes := 1.0
var s := 0
var t := 0.0
var leg := 1
var solid := []
var rain := AudioStreamPlayer.new()
var feet: Array[AudioStreamPlayer] = []
var steps := 0
var near_wall := 0


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.force_tier(1)                               # a slow test machine would switch shadows off on the way
	get_viewport().use_debanding = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	of = int(a.get("street", 0))
	street = KvStreet.new(true, of)
	solid = KvStreet.blocks(of)
	if of > 0:
		scenes = [SCENES2, SCENES3, SCENES4][of - 1].duplicate(true)
		for q: Dictionary in scenes:
			q.way = _through(q)
	add_child(street)
	add_child(air)
	add_child(cam)
	cam.near = 0.05
	cam.far = 300.0
	cam.make_current()
	KvStepSound._make_all()
	for i in 4:
		feet.append(AudioStreamPlayer.new())
		add_child(feet[i])
	rain.stream = KvRainSound.loop("tin")
	rain.volume_db = -60.0
	add_child(rain)
	rain.play()
	s = int(a.get("only", 0))
	_scene()


## Through its house from place to place, as a computer player would go: [x, z, pace, y]
func _through(q: Dictionary) -> Array:
	var w := KvStreet.ways(q.house)
	var n := AStar3D.new()
	for i in w.points.size():
		n.add_point(i, w.points[i][0])
	for l: Array in w.links:
		if l[2] in ["walk", "door", "stair"]:
			n.connect_points(l[0], l[1], not l[3])
	var near := func(p: Vector3) -> int:
		var best := 0
		for i in w.points.size():
			if absf(w.points[i][0].y - p.y) < 0.5 and (absf(w.points[best][0].y - p.y) > 0.5 or w.points[i][0].distance_to(p) < w.points[best][0].distance_to(p)):
				best = i
		return best
	var out := []
	for k in q.by.size() - 1:
		for p in n.get_point_path(near.call(q.by[k]), near.call(q.by[k + 1])):
			if out.is_empty() or Vector2(out[-1][0] - p.x, out[-1][1] - p.z).length() > 0.3:
				out.append([p.x, p.z, q.pace, p.y])
	print("WAY ", q.hour, " ", out.size(), " points")
	return out


func _scene() -> void:
	var q: Dictionary = scenes[s]
	if body:
		body.queue_free()
	t = 0.0
	leg = 1
	v = q.way[0][2]
	street.hour(q.hour)
	air.hour(q.hour)
	air.falls(self, q.hour, of)
	at = Vector3(q.way[0][0], q.way[0][3] if q.way[0].size() > 3 else 0.0, q.way[0][1])
	at.y = _ground(at + Vector3.UP * 0.3).y
	var to := Vector3(q.way[1][0], 0, q.way[1][1]) - at
	turn = atan2(to.x, to.z)
	look = turn
	body = KvBody.new()
	body.who = q.who
	body.steps.ground = _ground
	add_child(body)
	body.place(at, turn)
	body.wear([])
	body.hold("rifle")
	body.steps.stepped.connect(_step)
	eyes = KvStreet.eyes(at + Vector3.UP * 2.0, of)


## The highest block under a point: stairs, floors, the street.
func _ground(p: Vector3) -> Dictionary:
	var y := 0.0
	for b: Array in solid:
		var d: Vector3 = (p - b[0]).abs() - b[1] * 0.5
		var top: float = b[0].y + b[1].y * 0.5
		if d.x < 0.0 and d.z < 0.0 and top < p.y + 0.45 and top > y and b[2] != "rail":
			y = top
	return {"y": y, "n": Vector3.UP}


func _step(_foot: int, spot: Vector3, weight: float) -> void:
	var kind := "wet_stone" if scenes[s].hour == "rain" else "wood" if spot.y > 3.0 else "stone"
	if not KvStepSound._bank.has(kind):
		kind = KvStepSound._bank.keys()[0]
	var p := feet[steps % feet.size()]
	p.stream = KvStepSound._bank[kind][steps % KvStepSound._bank[kind].size()]
	p.volume_db = linear_to_db(clampf(weight, 0.3, 1.2)) - 2.0
	p.play()
	steps += 1


func _process(dt: float) -> void:
	var q: Dictionary = scenes[s]
	t += dt
	if t > q.long:
		print("SCENE %s: %d steps, %d frames inside a block" % [q.hour, steps, near_wall])
		s += 1
		if s >= scenes.size() or preload("res://game/core/cmdline.gd").current().has("only"):
			print("FILM DONE")
			get_tree().quit()
			set_process(false)
			return
		_scene()
		q = scenes[s]
	# the way
	var want := 0.0
	var to := Vector3.ZERO
	if leg < q.way.size():
		to = Vector3(q.way[leg][0], 0, q.way[leg][1]) - Vector3(at.x, 0, at.z)
		want = q.way[leg][2]
		if to.length() < 0.45:
			leg += 1
	v = move_toward(v, want, dt * 6.0)
	var aims: bool = q.has("aim") and t > q.from
	if to.length() > 0.05:
		turn = lerp_angle(turn, atan2(to.x, to.z), 1.0 - exp(-dt * (9.0 if of == 0 else 14.0)))
	if aims:
		var w := Vector3(q.aim[0], q.aim[1], q.aim[2]) - at - Vector3.UP * 1.3
		turn = lerp_angle(turn, atan2(w.x, w.z), 1.0 - exp(-dt * 6.0))
		body.aim_way = w.normalized()
		body.aim = move_toward(body.aim, 1.0, dt * 4.0)
	body.crouch = move_toward(body.crouch, 0.45 if aims else 0.0, dt * 3.0)
	var vel := Vector3(sin(turn), 0, cos(turn)) * v
	var on := at + vel * dt
	if at.y - _ground(on + Vector3.UP * 0.1).y > 0.7:      # a rail stands there, as for a body of the game
		vel = Vector3.ZERO
		on = at
	at = on
	at.y = lerpf(at.y, _ground(at + Vector3.UP * 0.1).y, 1.0 - exp(-dt * 14.0))
	body.move(dt, at, turn, vel)
	for b: Array in solid:
		var d: Vector3 = (at + Vector3.UP * 0.9 - b[0]).abs() - b[1] * 0.5
		if d.x < 0.15 and d.z < 0.15 and d.y < 0.3 and b[2] != "step":
			near_wall += 1
			if near_wall % 10 == 1:
				print("IN ", b[2], " at ", at, " t ", t)
			break
	# the camera: behind the right shoulder, never through a wall
	look = lerp_angle(look, turn, 1.0 - exp(-dt * (2.6 if t > 0.1 else 60.0)))
	var way := Vector3(sin(look), 0, cos(look))
	var side := Vector3(-way.z, 0, way.x)
	var head := at + Vector3.UP * (1.62 - body.crouch * 0.25)
	var back := head + side * 0.55 + Vector3.UP * 0.16 - way * 2.3
	var free := 1.0
	for k in 23:
		if _inside(head.lerp(back, (k + 1) / 23.0)):
			free = k / 23.0
			break
	cam.position = head.lerp(back, maxf(free - 0.06, 0.12))
	cam.look_at(head + way * 6.0 + side * 0.3 - Vector3.UP * 0.35)
	cam.fov = 66.0
	if preload("res://game/core/cmdline.gd").current().has("tell") and t > 3.6 and t < 4.4:
		print("CAM ", cam.position, " to ", head + way * 6.0, " room ", street.room(cam.position).slice(0, 1), " sees ground ", street._names.find("street:ground/0") in street.seen(cam.position).map(func(q: float) -> int: return int(q)), " ", street._names.find("street:ground/1") in street.seen(cam.position).map(func(q: float) -> int: return int(q)), " t ", snappedf(t, 0.01))
	eyes = lerpf(eyes, KvStreet.eyes(cam.position, of), 1.0 - exp(-dt * 3.0))
	air.env.tonemap_exposure = KvStreet.HOURS[q.hour].shown * (eyes if q.hour != "night" else 1.0)
	air.env.ambient_light_energy = lerpf(0.55 if q.hour == "day" else 1.1, 0.12 if q.hour == "day" else 0.4, clampf((eyes - 1.0) / 2.0, 0.0, 1.0))
	var day: Color = KvStreet.HOURS[q.hour].sky
	air.env.ambient_light_color = day.linear_to_srgb().lerp(Color(1.0, 0.95, 0.86) * day.linear_to_srgb().get_luminance(), clampf((eyes - 1.0) / 2.0, 0.0, 1.0))
	rain.volume_db = lerpf(rain.volume_db, (-9.0 if eyes < 1.5 else -15.0) if q.hour == "rain" else -60.0, 0.2)


func _inside(p: Vector3) -> bool:
	for b: Array in solid:
		var d: Vector3 = (p - b[0]).abs() - b[1] * 0.5
		if d.x < 0.1 and d.y < 0.1 and d.z < 0.1 and b[2] not in ["rail", "post"]:
			return true
	return false
