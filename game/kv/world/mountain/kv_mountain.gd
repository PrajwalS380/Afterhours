class_name KvMountain
extends Node3D
## A mountain of 500 by 500 m, made from a plan of ways (K-43, tools/kv/mountain/mountain.py): body, look and where its floors are.
##   var m := KvMountain.make("bear"); add_child(m)          body and look, the same on the server and on every phone
##   KvMountain.plan("bear").ways.long                       [[x, y, z, half as wide, kind], …], a point every 2 m
##   KvMountain.snow_at("bear", x, y, z)                     0 none … 1 deep
##   KvMountain.floor_at("bear", x, y, z)                    height of the way's floor there, INF: no way passes
## In metres from its middle: x to the right, y up, z towards whoever comes. Tiles of 62.5 m; the engine takes fewer faces further away.

const DIR := "res://game/kv/world/mountain/"
const SIDE := 8
const TILE := 62.5
const HALF := 250.0
const REACH := 2.2                       ## m beside a floor that it still has a say in the height, as in mountain.py

static var _plans := {}
static var _legs := {}
static var _near := {}                   ## name → {cell of 16 m → legs that pass there}
static var _skins := {}

var called := ""
var body := StaticBody3D.new()
var tiles := {}                          ## number → MeshInstance3D


static func names() -> PackedStringArray:
	return ["bear", "needle"]


static func plan(n: String) -> Dictionary:
	if not _plans.has(n):
		_plans[n] = JSON.parse_string(FileAccess.get_file_as_string(DIR + "plans/%s.json" % n))
	return _plans[n]


static func tile(n: String, i: int) -> String:
	return DIR + "stone/%s_%d.res" % [n, i]


static func make(n: String, layer := 1) -> KvMountain:
	var m := KvMountain.new()
	m.called = n
	m.name = "Mountain"
	m.body.name = "body"
	m.body.collision_layer = layer
	m.add_child(m.body)
	for i in SIDE * SIDE:
		if not ResourceLoader.exists(tile(n, i)):
			continue
		var stone: ArrayMesh = load(tile(n, i))
		var c := CollisionShape3D.new()
		c.shape = stone.create_trimesh_shape()
		(c.shape as ConcavePolygonShape3D).backface_collision = true
		m.body.add_child(c)
		var l := MeshInstance3D.new()
		l.name = "stone_%d" % i
		l.mesh = stone
		l.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if DisplayServer.get_name() != "headless":
			l.material_override = skin(n)
		m.add_child(l)
		m.tiles[i] = l
	return m


static func skin(n: String) -> ShaderMaterial:
	if not _skins.has(n):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/kv/world/mountain/kv_mountain.gdshader")
		m.set_shader_parameter("form_tex", KvSurfaces._picture("res://game/kv/world/rock/rock_form.webp"))
		m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
		var s: Dictionary = plan(n).stone
		var a := deg_to_rad(s.dip)
		var w := deg_to_rad(s.to)
		m.set_shader_parameter("across", Vector3(sin(a) * cos(w), cos(a), sin(a) * sin(w)))
		m.set_shader_parameter("bed", s.bed)
		m.set_shader_parameter("warm", s.warm)
		_skins[n] = m
	return _skins[n]


## The same sum as carve.py's blend(), so mesh, server and computer players agree.
static func floor_at(n: String, x: float, y: float, z: float) -> float:
	var sum := 0.0
	var much := 0.0
	var room: float = plan(n).room
	var on := false
	for l: Array in _passing(n, x, z):
		var ab := Vector2(l[1].x - l[0].x, l[1].z - l[0].z)
		var from := Vector2(x - l[0].x, z - l[0].z)
		var t := clampf(from.dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
		var side := from.distance_to(ab * t)
		var h := lerpf(l[0].y, l[1].y, t)
		if side < l[2] + REACH and y - h < l[3] + 0.6 and y - h > -1.7:
			var w: float = ((1.0 - side / (l[2] + REACH)) / (side * side + 0.02)) ** 2
			on = on or side < l[2] + room
			sum += w * h
			much += w
	if not on or in_gap(n, x, y, z):
		return INF
	return sum / much


## How much snow lies there, 0 none … 1 deep. Under stone there is none.
static func snow_at(n: String, x: float, y: float, z: float) -> float:
	for l: Array in _passing(n, x, z):
		if l[3] < 3.0 and y < maxf(l[0].y, l[1].y) + 2.0 and y > minf(l[0].y, l[1].y) - 1.0:
			return 0.0
	var m: Array = plan(n).snow
	var i := clampf((x + HALF) / 4.0, 0.0, m.size() - 1.001)
	var k := clampf((z + HALF) / 4.0, 0.0, m.size() - 1.001)
	var at := func(a: int, b: int) -> float: return (m[a] as String).unicode_at(b) - 48
	var a := lerpf(at.call(int(i), int(k)), at.call(int(i), int(k) + 1), fposmod(k, 1.0))
	var b := lerpf(at.call(int(i) + 1, int(k)), at.call(int(i) + 1, int(k) + 1), fposmod(k, 1.0))
	return lerpf(a, b, fposmod(i, 1.0)) / 9.0


## Is this over one of its gaps?
static func in_gap(n: String, x: float, y: float, z: float) -> bool:
	for g: Array in plan(n).gaps:            # middle x, y, z; the way across x, z; half its width; half as wide as the way
		if absf(y - g[1]) < 3.0:
			var d := Vector2(x - g[0], z - g[2])
			var on := Vector2(g[3], g[4])
			if absf(d.dot(on)) < g[5] and absf(d.dot(on.orthogonal())) < g[6]:
				return true
	return false


static func _passing(n: String, x: float, z: float) -> Array:
	if not _legs.has(n):
		_legs[n] = []
		_near[n] = {}
		for l: Array in plan(n).legs:
			var a := Vector3(l[0][0], l[0][1], l[0][2])
			var b := Vector3(l[1][0], l[1][1], l[1][2])
			var leg := [a, b, l[2], l[3]]
			_legs[n].append(leg)
			var far: float = l[2] + REACH
			for i in range(floori((minf(a.x, b.x) - far) / 16.0), floori((maxf(a.x, b.x) + far) / 16.0) + 1):
				for k in range(floori((minf(a.z, b.z) - far) / 16.0), floori((maxf(a.z, b.z) + far) / 16.0) + 1):
					var key := Vector2i(i, k)
					if not _near[n].has(key):
						_near[n][key] = []
					_near[n][key].append(leg)
	return _near[n].get(Vector2i(floori(x / 16.0), floori(z / 16.0)), [])
