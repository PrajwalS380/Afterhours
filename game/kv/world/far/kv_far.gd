class_name KvFar
extends Node3D
## The city around the first lane (K-19, chapter 51): nine districts at their true places, the harbour, the open sea, a
## sky with lightning. A draw for each piece of city you look at, four for the rest. Nobody walks here; step by step true streets take its place.
## World: x = east, z = south, 0 = foot of the first lane.

const M := 1000.0 / 67.6                 ## m for one step of the map drawing in chapter 51
const HOME := Vector2(293, 209)
const LAND := 1.5
const SEA := 1.0
## name: [x, y, wide, tall on the map; lowest, highest house; lit windows; cold light; ground]
const PLACES := {
	"fort": [150, 12, 99, 99, 8, 20, 0.10, 0.1, 8.0], "towers": [252, 12, 99, 99, 30, 120, 0.34, 0.65, 7.0],
	"film": [354, 12, 99, 99, 8, 24, 0.16, 0.4, 8.0], "mill": [456, 12, 99, 167, 8, 26, 0.10, 0.2, 13.0],
	"lanes": [252, 114, 99, 99, 7, 17, 0.13, 0.15, 2.4], "market": [354, 114, 99, 65, 5, 16, 0.24, 0.1, 5.0],
	"sagar": [150, 114, 99, 133, 8, 34, 0.17, 0.2, 2.6], "rail": [422, 182, 133, 133, 5, 16, 0.05, 0.5, 9.0],
	"docks": [252, 216, 167, 133, 5, 18, 0.06, 0.4, 2.4],
}
const KEEP_FREE := Rect2(-14, -31, 150, 62)     ## the first lane and its courts
const QUARTER := Rect2(-70, 17, 180, 215)       ## the port quarter: true streets (chapter 63)
const BASIN := Rect2(-330, 17, 312, 215)        ## its harbour: water up to the quay's edge, no city on it
const MOAT := Rect2(-340, -350, 860, 960)       ## open water round our island (O-3): the city stands on other islands
const WIDE_MOAT := Rect2(-340, -640, 1290, 1280)      ## round the big island (chapter 70)
const SHORE := 42.0                       ## m that each district is smaller than its place on the map: water between them all
const CREEK := Rect2(-2300, -78, 2262, 200)      ## from the foot of the lane out to the open sea
const WARM := Color(1.0, 0.66, 0.32)
const COLD := Color(0.70, 0.88, 1.0)
const RED := Color(1.0, 0.16, 0.10)
const GREEN := Color(0.25, 1.0, 0.55)

var quarter := false
var fine := 1.0                          ## 1 normal, 0.6 for weak phones: fewer houses
var haze := 0.00042: set = _set_haze     ## one number, for the fog rule
signal struck(km: float)                 ## a bolt, that far away: thunder comes later

var flash := 0.0: set = _set_flash
var sea := SEA: set = _set_sea           ## metres above low tide. In a flood the harbour rises too (K-21); a hand lower than the lane's own water
var run_out := 0.0                       ## m that it has sunk below low tide (K-40)
var _sea: MeshInstance3D
var houses := 0
var lamps := 0
var _mats: Array[ShaderMaterial] = []
var _bolt := MeshInstance3D.new()
var _light := DirectionalLight3D.new()
var _t := 0.0
var city: Array[MeshInstance3D] = []
var _pieces: Array[Piece] = []            ## the city by directions as seen from home, so only those you look at are drawn
var _to: Piece
const PIECES := 10


class Piece:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_NORMAL] = n
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_COLOR] = c
		arrays[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return m


static func on_map(p: Vector2) -> Vector3:
	return Vector3((p.x - HOME.x) * M, 0, (p.y - HOME.y) * M)


func _ready() -> void:
	name = "Far"
	var noise := FastNoiseLite.new()
	noise.seed = 317
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var img := noise.get_seamless_image(256, 256)
	img.generate_mipmaps()
	var pic := ImageTexture.create_from_image(img)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	_add(ball, "sky").set_shader_parameter("noise", pic)
	var plane := PlaneMesh.new()
	plane.size = Vector2(16000, 16000)
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	plane.center_offset = Vector3(0, SEA, 0)
	_add(plane, "sea").set_shader_parameter("noise", pic)
	_sea = get_child(-1)
	_set_sea(sea)
	_city()
	var skin: ShaderMaterial = null
	for q in _pieces:
		if q.v.is_empty():
			continue
		var n := MeshInstance3D.new()
		n.mesh = q.mesh()
		city.append(n)
		if skin == null:
			skin = _dress_as("city")
			skin.set_shader_parameter("noise", pic)
		n.material_override = skin
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var box := n.mesh.get_aabb()                 # its shader draws far things higher
		n.custom_aabb = AABB(box.position - Vector3(5, 5, 5), box.size * Vector3(1, 1.7, 1) + Vector3(10, 10, 10))
		add_child(n)
	_pieces.clear()
	_add(_lamps(), "lamps")
	_bolt.visible = false
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)
	_light.visible = false
	_light.light_color = Color(0.72, 0.80, 1.0)
	add_child(_light)


func _add(what: Mesh, shader: String) -> ShaderMaterial:
	var m := _dress_as(shader)
	var n := MeshInstance3D.new()
	n.mesh = what
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-9000, -100, -9000), Vector3(18000, 6000, 18000))
	add_child(n)
	return m


func _dress_as(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/kv/world/far/kv_far_%s.gdshader" % shader)
	_mats.append(m)
	return m


## Something else that stands far out (K-40): a material that hears of haze, lightning and time as the city does.
func dress(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	m.set_shader_parameter("noise", _mats[0].get_shader_parameter("noise"))
	m.set_shader_parameter("haze", haze)
	KvFog.join(m)
	_mats.append(m)
	return m


func _process(dt: float) -> void:
	_t = fmod(_t + dt, 7200.0)
	for m in _mats:
		m.set_shader_parameter("now", _t)
	var cam := get_viewport().get_camera_3d()
	if cam and quarter:
		var seen := KvSeen.from(cam.global_position, KvSeen.level if global_position == Vector3.ZERO else Callable())
		for i in city.size():
			city[i].visible = KvSeen.has(seen, "city %d" % i)


func _set_haze(v: float) -> void:
	haze = v
	for m in _mats:
		m.set_shader_parameter("haze", v)


func _set_sea(v: float) -> void:
	sea = v
	if _sea:
		_sea.position.y = maxf(v - SEA - 0.12, 0.0) - run_out


func _set_flash(v: float) -> void:
	flash = v
	for m in _mats:
		m.set_shader_parameter("flash", v)
	_light.visible = v > 0.01
	_light.light_energy = 1.5 * v


## Lightning in a direction. `calm`: a slow glow, no flicker (never faster than 3 a second for anybody).
func lightning(way: Vector3, km := 1.6, calm := false) -> void:
	struck.emit(km)
	way = (way * Vector3(1, 0, 1)).normalized()
	for m in _mats:
		m.set_shader_parameter("bolt_way", way)
	_light.look_at_from_position(way * 10.0 + Vector3.UP * 7.0, Vector3.ZERO)
	_draw_bolt(way, km)
	_bolt.visible = true
	var t := create_tween()
	if calm:
		t.tween_property(self, "flash", 0.45, 0.7)
		t.tween_property(self, "flash", 0.0, 1.6)
		t.parallel().tween_callback(func() -> void: _bolt.visible = false).set_delay(0.8)
		return
	flash = 1.0
	t.tween_property(self, "flash", 0.25, 0.16)
	t.tween_property(self, "flash", 0.25, 0.20)
	t.tween_property(self, "flash", 0.70, 0.04)
	t.tween_callback(func() -> void: _bolt.visible = false).set_delay(0.10)
	t.tween_property(self, "flash", 0.0, 0.7)


## A crooked ribbon from the clouds to the water, with side arms.
func _draw_bolt(way: Vector3, km: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 317 + int(_t)
	var side := way.cross(Vector3.UP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := way * km * 1000.0
	var arms := [[foot + Vector3.UP * 900.0, foot, 7.0, 22]]
	while not arms.is_empty():
		var a: Array = arms.pop_back()
		var p: Vector3 = a[0]
		var steps: int = a[3]
		var wide: float = a[2]
		for k in steps:
			var to: Vector3 = (a[0] as Vector3).lerp(a[1], float(k + 1) / steps) + side * rng.randf_range(-26, 26) * minf(wide / 4.0, 1.0)
			var w := side * wide * 0.5 * (1.0 - 0.5 * float(k) / steps)
			for q: Vector3 in [p - w, p + w, to + w, p - w, to + w, to - w]:
				st.add_vertex(q)
			if wide > 5.0 and rng.randf() < 0.28 and k > 2:
				arms.append([to, to + side * rng.randf_range(-1, 1) * 260.0 + Vector3.DOWN * rng.randf_range(90, 240), 2.6, 7])
			p = to
	_bolt.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = Color(2.2, 2.4, 3.0)
	_bolt.material_override = m


# ---------------------------------------------------------------- the houses

func _city() -> void:
	for k in PIECES:
		_pieces.append(Piece.new())
	var rng := RandomNumberGenerator.new()
	rng.seed = 1947
	for id: String in PLACES:
		var p: Array = PLACES[id]
		var a := on_map(Vector2(p[0], p[1])) + Vector3(SHORE, 0, SHORE)
		var b := on_map(Vector2(p[0] + p[2], p[1] + p[3])) - Vector3(SHORE, 0, SHORE)
		for part: Array in ([[a, Vector3(b.x, 0, CREEK.position.y)], [Vector3(CREEK.end.x, 0, CREEK.position.y), b], [Vector3(a.x, 0, CREEK.end.y), Vector3(minf(b.x, CREEK.end.x), 0, b.z)]] if a.x < CREEK.end.x and a.z < CREEK.end.y and b.z > CREEK.position.y else [[a, b]]):
			if part[1].x > part[0].x and part[1].z > part[0].z:
				_dry(part[0], part[1])
		_fill(id, a, b, rng)
	# the rock of the Old Fort, and the clock tower on it with four dials
	var fort := on_map(Vector2(201, 61))
	for k in 5:
		_box(fort + Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-60, 60)), Vector2(330 - k * 38, 260 - k * 30), LAND, 14.0 + 6.0 * k, 0.0, 0.0, rng.randf(), 9.0)
	_box(fort, Vector2(15, 15), 36.0, 92.0, 0.02, 0.0, 0.3, 4.0)
	_box(fort, Vector2(18, 18), 92.0, 95.0, 0.0, 0.0, 0.4, 4.0)
	_box(fort, Vector2(10, 10), 95.0, 102.0, 0.0, 0.0, 0.4, 4.0)
	# nine high towers, and the mills' chimneys, and the cranes of the port
	var t := on_map(Vector2(303, 61))
	for k in 9:
		var h: float = [180, 142, 165, 128, 171, 118, 154, 135, 148][k]
		var at := t + Vector3((k - 4) * 105.0 + rng.randf_range(-30, 30), 0, rng.randf_range(-320, 320))
		_box(at, Vector2(rng.randf_range(28, 44), rng.randf_range(28, 40)), 6.0, h, 0.42, 0.8, rng.randf(), 11.0)
		_box(at, Vector2(12, 12), h, h + 9.0, 0.0, 0.0, 0.5, 9.0)
	var mill := on_map(Vector2(505, 95))
	for k in 11:
		_box(mill + Vector3(rng.randf_range(-600, 600), 0, rng.randf_range(-1000, 1000)), Vector2(5, 5), 10.0, rng.randf_range(48, 70), 0.0, 0.0, 0.2, 9.0)
	for k in 9:
		_crane(on_map(Vector2(272 + k * 15, 262)) + Vector3(0, 0, rng.randf_range(-40, 40)))


## Houses stand close together near us and wider apart, but bigger, where nobody can count them.
func _fill(id: String, a: Vector3, b: Vector3, rng: RandomNumberGenerator) -> void:
	var p: Array = PLACES[id]
	var z := a.z
	while z < b.z:
		var row := 0.0
		var x := a.x
		while x < b.x:
			var far := Vector2(maxf(absf(x - 60.0) - 60.0, 0.0), z).length()
			var step := (15.0 + far * 0.045) / fine
			row = step if row == 0.0 else minf(row, step)
			var at := Vector3(x + step * 0.5 + rng.randf_range(-0.12, 0.12) * step, 0, z + rng.randf_range(0.35, 0.65) * step)
			var size := Vector2(step * rng.randf_range(0.68, 0.92), step * rng.randf_range(0.66, 0.90))
			x += step
			var here := Rect2(at.x - size.x / 2, at.z - size.y / 2, size.x, size.y)
			if CREEK.intersects(here) or moat().intersects(here):
				continue
			if rng.randf() < (0.45 if id in ["docks", "rail"] else 0.10):
				continue
			var ground: float = lerpf(2.4, 5.0, clampf(at.x / 120.0, 0.0, 1.0)) if id == "lanes" else p[8]
			var h := ground + lerpf(p[4], p[5], pow(rng.randf(), 1.9 if id == "towers" else 1.3))
			var lit: float = p[6] * (0.0 if rng.randf() < 0.3 else 1.4)
			_box(at, size, 0.0, h, lit, p[7], rng.randf(), 3.2 * maxf(1.0, far / 380.0), far < 260.0)
			if far < 300.0 and rng.randf() < 0.6:        # tanks and stairheads on the roofs near by
				var s := rng.randf_range(1.6, 3.2)
				_box(at + Vector3(rng.randf_range(-0.25, 0.25) * size.x, 0, rng.randf_range(-0.25, 0.25) * size.y), Vector2(s, s), h, h + rng.randf_range(1.4, 2.6), 0.0, 0.0, rng.randf(), 9.0, true)
		z += maxf(row, 15.0)


func moat() -> Rect2:
	return WIDE_MOAT if quarter and KvGroundPlan.wanted else MOAT


func _taken(at: Vector3) -> bool:
	return moat().has_point(Vector2(at.x, at.z))


## Ground between two corners, but none where the sea lies round our island.
func _dry(a: Vector3, b: Vector3) -> void:
	var all := Rect2(a.x, a.z, b.x - a.x, b.z - a.z)
	var hole := all.intersection(moat())
	if not hole.has_area():
		_ground(a, b, LAND)
		return
	for r: Rect2 in [Rect2(all.position, Vector2(all.size.x, hole.position.y - all.position.y)), Rect2(all.position.x, hole.end.y, all.size.x, all.end.y - hole.end.y),
		Rect2(all.position.x, hole.position.y, hole.position.x - all.position.x, hole.size.y), Rect2(hole.end.x, hole.position.y, all.end.x - hole.end.x, hole.size.y)]:
		if r.has_area():
			_ground(Vector3(r.position.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), LAND)


func _crane(at: Vector3) -> void:
	for x: float in [-9.0, 9.0]:
		_box(at + Vector3(x, 0, 0), Vector2(2, 2), LAND, 34.0, 0.0, 0.0, 0.3, 9.0)
	_box(at, Vector2(22, 5), 34.0, 38.0, 0.0, 0.0, 0.3, 9.0)
	_box(at + Vector3(18, 0, 0), Vector2(74, 2.4), 40.0, 42.5, 0.0, 0.0, 0.3, 9.0)
	_box(at, Vector2(2, 2), 38.0, 55.0, 0.0, 0.0, 0.3, 9.0)


func _ground(a: Vector3, b: Vector3, y: float) -> void:
	_to = _towards((a + b) * 0.5)
	_face(Vector3(a.x, y, a.z), Vector3(b.x - a.x, 0, 0), Vector3(0, 0, b.z - a.z), Vector3.UP, Vector2(9, 0), Color(0.3, 0, 1))


## A house. Far away only the sides that look at us are made.
func _box(at: Vector3, size: Vector2, y0: float, y1: float, lit: float, cold: float, own: float, cell: float, all := false) -> void:
	houses += 1
	_to = _towards(at)
	var a := Vector3(at.x - size.x / 2, y0, at.z - size.y / 2)
	var b := Vector3(at.x + size.x / 2, y1, at.z + size.y / 2)
	var up := Vector3(0, y1 - y0, 0)
	var c := Color(own, cold, 0)
	var u := Vector2(cell, lit)
	if all or at.x < 60.0:
		_face(Vector3(b.x, a.y, a.z), Vector3(0, 0, b.z - a.z), up, Vector3.RIGHT, u, c)
	if all or at.x >= 60.0:
		_face(Vector3(a.x, a.y, a.z), Vector3(0, 0, b.z - a.z), up, Vector3.LEFT, u, c)
	if all or at.z < 0.0:
		_face(Vector3(a.x, a.y, b.z), Vector3(b.x - a.x, 0, 0), up, Vector3.BACK, u, c)
	if all or at.z >= 0.0:
		_face(Vector3(a.x, a.y, a.z), Vector3(b.x - a.x, 0, 0), up, Vector3.FORWARD, u, c)
	if y1 < 40.0:
		_face(Vector3(a.x, b.y, a.z), Vector3(b.x - a.x, 0, 0), Vector3(0, 0, b.z - a.z), Vector3.UP, Vector2(9, 0), c)


func _face(at: Vector3, along: Vector3, up: Vector3, out: Vector3, uv2: Vector2, c: Color) -> void:
	var k := _to.v.size()
	_to.v.append_array([at, at + along, at + along + up, at + up])
	_to.uv.append_array([Vector2.ZERO, Vector2(along.length(), 0), Vector2(along.length(), up.length()), Vector2(0, up.length())])
	for q in 4:
		_to.n.append(out)
		_to.uv2.append(uv2)
		_to.c.append(c)
	if along.cross(up).dot(out) > 0.0:       # clockwise seen from outside
		_to.i.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	else:
		_to.i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Where home is the middle of the island: the city lies around it.
func _towards(p: Vector3) -> Piece:
	var middle := moat().get_center()
	return _pieces[clampi(floori((atan2(p.z - middle.y, p.x - middle.x) / TAU + 0.5) * PIECES), 0, PIECES - 1)]


# ---------------------------------------------------------------- the lamps

func _lamps() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60
	var all := []                             # [at, colour, custom]
	var stand := Color(0, 0, 1, 0)
	for id: String in PLACES:                 # street lamps in lines
		var p: Array = PLACES[id]
		for line in 3:
			var y: float = p[1] + p[3] * (0.2 + 0.3 * line)
			for k in 7:
				var at := on_map(Vector2(p[0] + p[2] * (k + 0.5) / 7.0, y + rng.randf_range(-2, 2)))
				if not _taken(at):
					all.append([at + Vector3.UP * (minf(float(p[5]), 40.0) + float(p[8]) + 1.5), (COLD if rng.randf() < p[7] else WARM) * rng.randf_range(0.25, 0.7), stand])
	for k in 34:                              # the sea road, a long string of lamps, and its cars
		all.append([on_map(Vector2(151, 114 + k * 3.9)) + Vector3.UP * 13.0, WARM * 0.9, stand])
	for k in 14:
		all.append([on_map(Vector2(150.4, 116)) + Vector3.UP * 4.0, Color(COLD * 0.8 if k % 2 else RED * 0.6, float(k) / 14.0), Color(0, 128 * M, 150.0 + k * 7, 1)])
	for k in 4:                               # tram line 1: four lamps behind each other
		all.append([on_map(Vector2(165, 176)) + Vector3.UP * 14.0, Color(Color(1.0, 0.86, 0.55), k * 0.0022), Color(380 * M, -60 * M, 1500, 1)])
	for k in 9:                               # ships: a mast lamp, green and red
		var at := on_map(Vector2(rng.randf_range(20, 135), rng.randf_range(60, 380)))
		all.append([at + Vector3.UP * 16.0, Color(COLD * 0.7, rng.randf()), Color(rng.randf_range(-300, 300), 200, 900, 1)])
		all.append([at + Vector3(14, 6, 0), Color((RED if k % 2 else GREEN) * 0.7, rng.randf()), Color(0, 0, 900, 1)])
	var t := on_map(Vector2(303, 61))
	for k in 9:                               # red lights on the towers
		all.append([t + Vector3((k - 4) * 105.0, [180, 142, 165, 128, 171, 118, 154, 135, 148][k] + 10.0, 0), RED, Color(0, 0, 1, 2)])
	for k in 26:                              # both quays of the creek, and small boats at their ropes
		var x := CREEK.end.x - 12.0 - pow(k, 1.45) * 11.0
		if _taken(Vector3(x, 0, 0)):
			continue
		all.append([Vector3(x, 6.5, CREEK.position.y - 3.0 if k % 2 else CREEK.end.y + 3.0), (WARM if k % 5 else COLD) * rng.randf_range(0.4, 0.8), stand])
		if k % 3 == 0:
			all.append([Vector3(x - 9.0, 3.2, rng.randf_range(CREEK.position.y + 15.0, CREEK.end.y - 15.0)), (WARM if k % 2 else GREEN) * 0.45, stand])
	var fort := on_map(Vector2(201, 61))
	for s: Vector3 in [Vector3(9, 86, 0), Vector3(0, 86, 9)]:     # the dials that look at us
		all.append([fort + s, Color(1.0, 0.86, 0.6) * 2.2, stand])
	for k in 9:
		all.append([on_map(Vector2(272 + k * 15, 262)) + Vector3.UP * 56.0, RED * 0.8, Color(0, 0, 1, 2)])
	all.append([on_map(Vector2(246, 250)) + Vector3.UP * 24.0, GREEN, Color(0, 0, 1, 3)])
	for l: Array in all.duplicate():          # and their light on the creek below
		var p: Vector3 = l[0]
		if l[2].a == 0.0 and p.x > CREEK.position.x and p.x < CREEK.end.x and p.z > CREEK.position.y - 40.0 and p.z < CREEK.end.y + 40.0:
			all.append([Vector3(p.x, SEA + 0.3, clampf(p.z, CREEK.position.y + 4.0, CREEK.end.y - 4.0)), l[1], Color(0, 0, 0, 4)])
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var way := PackedVector2Array()
	var c := PackedColorArray()
	var own := PackedFloat32Array()
	var idx := PackedInt32Array()
	for l: Array in all:
		var k := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(l[0])
			uv.append(q)
			way.append(Vector2(l[2].r, l[2].g))
			c.append(Color(l[1].r, l[1].g, l[1].b))
			own.append_array([maxf(l[2].b, 1.0), l[2].a, 1.0, l[1].a])
		idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	lamps = all.size()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = way
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_CUSTOM0] = own
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh
