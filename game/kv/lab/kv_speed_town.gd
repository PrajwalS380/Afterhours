class_name KvSpeedTown
extends Node3D
## The street of the speed test: 60 houses on both sides of a lane of 240 m, built in code. Each house has three versions by
## distance with the triangles and draws of chapter 46. Then loose things are added until the picture holds what the class
## has to carry, so every phone is measured with the same load. Ugly on purpose; only the cost is right.

const HOUSES := 60
const PLOT := 8.0
const LENGTH := HOUSES * 0.5 * PLOT
const WIDTH := 3.2
const NEAR := 8.0
const MIDDLE := 45.0
const SPARE_THINGS := 420

var kind := ""
var camera: Camera3D
var _houses: Node3D
var _things: Array[MeshInstance3D] = []
var _things_on := 0
var _thing_side := 4
var _lamps: Array[OmniLight3D] = []
var _rain: Array[MultiMeshInstance3D] = []
var _moon: DirectionalLight3D
var _walls: Array[ShaderMaterial] = []
var _x := 0.0
var _tune := 0
var _load := ""
var _kept := {}                        ## load → [things, sides], so a load looks the same each time it comes back


func _ready() -> void:
	_materials()
	camera = Camera3D.new()
	camera.fov = 65
	camera.far = 300
	add_child(camera)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.03, 0.045, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.25, 0.33, 0.45)
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.05, 0.07, 0.1)
	e.fog_density = 0.012
	env.environment = e
	add_child(env)
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color(0.6, 0.72, 1.0)
	_moon.light_energy = 0.25
	_moon.rotation_degrees = Vector3(-52, 28, 0)
	_moon.directional_shadow_max_distance = 40.0
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(_moon)
	for i in 12:
		var l := OmniLight3D.new()
		l.omni_range = 6.0
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.light_energy = 2.4
		l.light_color = Color(1.0, 0.72, 0.42) if i % 3 else Color(0.8, 0.95, 1.0)
		add_child(l)
		_lamps.append(l)
	var q := QuadMesh.new()
	q.size = Vector2(0.008, 0.45)
	for i in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		mm.instance_count = 700
		mm.custom_aabb = AABB(Vector3.ONE * -20, Vector3.ONE * 40)
		var r := MultiMeshInstance3D.new()
		r.multimesh = mm
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://game/kv/lab/kv_speed_rain.gdshader")
		mat.set_shader_parameter("reach", 3.0 + i * 4.0)
		r.material_override = mat
		camera.add_child(r)
		_rain.append(r)
	for i in SPARE_THINGS:
		var t := MeshInstance3D.new()
		t.visible = false
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
		_things.append(t)


## Builds the houses of a class. `on` = what is switched on besides the houses: "all" or a list like "lamps,rain".
## `whole_game`: this load also carries the people's and the screen's share.
func load_class(name_: String, on: String, whole_game := false) -> void:
	var c: Dictionary = KvSpeedPlan.CLASSES[name_]
	if kind != name_:
		kind = name_
		if _houses:
			_houses.free()
		_houses = Node3D.new()
		add_child(_houses)
		_build(c)
	if _load != "" and settled():
		_kept[_load] = [_things_on, _thing_side]
	_load = name_ + ("+" if whole_game else "")
	var had: Array = _kept.get(_load, [0, 4])
	_things_on = had[0]
	_thing_side = had[1]
	_put_things()
	var has := func(what: String) -> bool: return on == "all" or what in on.split(",")
	for i in _lamps.size():
		_lamps[i].visible = has.call("lamps") and i < int(c.lamps)
		_lamps[i].shadow_enabled = has.call("shadow") and i == 0
	_moon.shadow_enabled = has.call("shadow")
	for i in _rain.size():
		_rain[i].visible = has.call("rain") and i < int(c.rain)
	_tune = 0


## Runs up and down the lane. Lamps stand still; the nearest ones are the real ones.
func walk(dt: float, speed := 3.4) -> void:
	if kind == "":
		return
	_x = fposmod(_x + dt * speed, LENGTH - 70.0)
	var x := 10.0 + _x
	camera.position = Vector3(x, 1.65 + sin(_x * 3.6) * 0.03, sin(_x * 0.21) * 0.5)
	camera.basis = Basis.looking_at(Vector3(1.0, -0.03, sin(_x * 0.13) * 0.12))
	var n: int = KvSpeedPlan.CLASSES[kind].lamps
	for i in n:                                      # one lamp every 4 m, on alternating sides
		var k := floorf(x / 4.0) + i
		_lamps[i].position = Vector3(k * 4.0, 3.1, (WIDTH * 0.5 - 0.35) * (1.0 if int(k) % 2 else -1.0))
	for i in _things_on:                             # things keep their place in the lane until they're behind you, then come again in front
		var t := _things[i]
		var place := i * 0.618034
		t.position.x = x + 2.0 + fposmod(i * 7.13 - x, 34.0)
		t.position.z = (WIDTH * 0.5 - 0.3 - fposmod(place, 1.0) * 0.4) * (1.0 if i % 2 else -1.0)
		t.position.y = 0.15 + fposmod(place * 5.0, 1.0) * 2.4


## True once the load had enough frames to settle, also on a slow phone.
func settled() -> bool:
	return _tune >= 30


## Called in every frame at the start of a stage: adds or takes away things until draws and triangles are right.
func tune(tris_k: float, draws: int) -> void:
	_tune += 1
	if _tune < 4 or _tune % 3 != 0:
		return
	var has_draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var has_tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0
	if has_draws == 0:
		return                                        # no picture (tests without a screen)
	_things_on = clampi(_things_on + draws - has_draws, 0, SPARE_THINGS)
	var left := maxf(tris_k - has_tris, 0.0)
	var now := _thing_side * _thing_side * 12.0 / 1000.0
	if _things_on > 0:                                # a thing is a cube whose sides are divided `_thing_side` times
		_thing_side = clampi(roundi(sqrt(maxf(now + (tris_k - has_tris) / _things_on, 0.012) * 1000.0 / 12.0)), 1, 60)
	elif left > 0.0:
		_things_on = 1
	_put_things()


func _put_things() -> void:
	var mesh := []
	for v in 4:                                       # four different things, so the engine can't join them all into one draw
		mesh.append(_cube(0.2 + v * 0.06, _thing_side))
	for i in _things.size():
		_things[i].visible = i < _things_on
		if i < _things_on:
			_things[i].mesh = mesh[i % 4]
			_things[i].material_override = _walls[(i / 4) % _walls.size()]


func _build(c: Dictionary) -> void:
	var near := _panels(c.near[0] * 1000, c.near[1])
	var middle := _panels(c.middle[0] * 1000, c.middle[1])
	var far := _far_row()
	for i in HOUSES:
		var h := Node3D.new()
		h.position = Vector3(floorf(i * 0.5) * PLOT + PLOT * 0.5, 0, (WIDTH * 0.5) * (1.0 if i % 2 else -1.0))
		h.rotation.y = PI if i % 2 else 0.0           # the front looks at the lane
		_houses.add_child(h)
		var tall := 0.8 + 0.35 * fposmod(i * 0.618034, 1.0)
		_version(h, near, 0.0, NEAR + PLOT * 0.5, i, tall)
		_version(h, middle, NEAR + PLOT * 0.5, MIDDLE, i, tall)
		var block := MeshInstance3D.new()             # the shadow comes from one simple block, not from the fine front
		var b := BoxMesh.new()
		b.size = Vector3(PLOT, 9.0 * tall, 8.0)
		block.mesh = b
		block.position = Vector3(0, 4.5 * tall, -4.1)
		block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		h.add_child(block)
	for i in HOUSES / 10:                             # far away, five houses of one side are one piece
		var f := MeshInstance3D.new()
		f.mesh = far
		f.position = Vector3(PLOT * 5.0 * (floorf(i * 0.5) + 0.5), 0, WIDTH * 0.5 * (1.0 if i % 2 else -1.0))
		f.rotation.y = PI if i % 2 else 0.0
		f.material_override = _walls[i % _walls.size()]
		f.visibility_range_begin = MIDDLE
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_houses.add_child(f)
	for i in int(LENGTH / 8.0):                       # the lane in pieces of 8 m (chapter 52)
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(8.0, WIDTH)
		p.subdivide_width = 24
		p.subdivide_depth = 10
		m.mesh = p
		m.position = Vector3(i * 8.0 + 4.0, 0, 0)
		m.material_override = _walls[0]
		m.visibility_range_end = 100.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_houses.add_child(m)


func _version(h: Node3D, panels: Array, from: float, to: float, i: int, tall: float) -> void:
	for k in panels.size():
		var m := MeshInstance3D.new()
		m.mesh = panels[k]
		m.scale.y = tall
		m.material_override = _walls[(i + k) % _walls.size()]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_begin = from
		m.visibility_range_end = to
		h.add_child(m)


## Five houses side by side as one simple piece, 160 triangles each.
func _far_row() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_sheet(st, Vector3(-PLOT * 2.5, 0, 0), Vector3(PLOT * 5, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1), 40, 9)
	_sheet(st, Vector3(-PLOT * 2.5, 9, 0), Vector3(PLOT * 5, 0, 0), Vector3(0, 0.6, -8), Vector3(0, 1, 0), 10, 4)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## One house cut into `parts` pieces with `tris` triangles together: front with deep windows, two sides, roof.
func _panels(tris: int, parts: int) -> Array:
	var out := []
	var each := maxi(tris / parts, 8)
	for p in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if parts == 1:
			_sheet(st, Vector3(-PLOT * 0.5, 0, 0), Vector3(PLOT, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1), 6, 6)
			_sheet(st, Vector3(-PLOT * 0.5, 9, 0), Vector3(PLOT, 0, 0), Vector3(0, 0.6, -8), Vector3(0, 1, 0), 2, 2)
		else:
			var share := float(p) / parts
			var n := maxi(int(sqrt(each / 2.0)), 2)
			if share < 0.7:                           # the front, in upright strips
				var strips := ceili(parts * 0.7)
				_sheet(st, Vector3(-PLOT * 0.5 + PLOT * p / strips, 0, 0), Vector3(PLOT / strips, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1), n, n)
			elif p == parts - 1:
				_sheet(st, Vector3(-PLOT * 0.5, 9, 0), Vector3(PLOT, 0, 0), Vector3(0, 0.6, -8), Vector3(0, 1, 0), n, n)
			else:
				var s := 1.0 if p % 2 else -1.0
				_sheet(st, Vector3(s * PLOT * 0.5, 0, -4.0 + 4.0 * s), Vector3(0, 0, -8.0 * s), Vector3(0, 9, 0), Vector3(s, 0, 0), n, n)
		st.generate_normals()
		st.generate_tangents()
		out.append(st.commit())
	return out


## A wall of `n` × `m` squares with a relief: bricks, and windows set 12 cm back.
func _sheet(st: SurfaceTool, at: Vector3, u: Vector3, v: Vector3, out: Vector3, n: int, m: int) -> void:
	var point := func(i: int, j: int) -> void:
		var a := float(i) / n
		var b := float(j) / m
		var p := at + u * a + v * b
		var w := Vector2(p.x - p.z, p.y)
		var deep := 0.0
		if absf(out.z) > 0.5 and fposmod(w.x, 2.6) > 1.5 and fposmod(w.y, 3.0) > 1.0 and fposmod(w.y, 3.0) < 2.3:
			deep = -0.12
		deep += sin(w.x * 27.0) * sin(w.y * 40.0) * 0.004
		st.set_uv(w)
		st.add_vertex(p + out * deep)
	for i in n:
		for j in m:
			for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				point.call(i + q.x, j + q.y)


func _cube(size: float, side: int) -> ArrayMesh:
	var b := BoxMesh.new()
	b.size = Vector3(size, size * 1.3, size)
	b.subdivide_width = side - 1
	b.subdivide_height = side - 1
	b.subdivide_depth = side - 1
	var a := ArrayMesh.new()
	a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.get_mesh_arrays())
	return a


## Pictures of the real sizes (chapter 48), drawn by rule.
func _materials() -> void:
	var small := _picture(512, 0.03, false)
	var light := _picture(256, 0.02, false)
	for i in 6:
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/kv/lab/kv_speed_wall.gdshader")
		m.set_shader_parameter("large", _picture(1024, 0.004 + i * 0.002, false, i))
		m.set_shader_parameter("large_normal", _picture(1024, 0.006 + i * 0.002, true, i))
		m.set_shader_parameter("small", small)
		m.set_shader_parameter("stored_light", light)
		m.set_shader_parameter("paint", [Color(0.42, 0.4, 0.36), Color(0.2, 0.36, 0.42), Color(0.55, 0.3, 0.2), Color(0.5, 0.45, 0.3), Color(0.3, 0.42, 0.3), Color(0.6, 0.57, 0.5)][i])
		_walls.append(m)


func _picture(size: int, frequency: float, normal: bool, seed_ := 7) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_
	n.frequency = frequency
	n.fractal_octaves = 5
	var img := n.get_seamless_image(size, size)
	if normal:
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(6.0)
	img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps(normal)
	return ImageTexture.create_from_image(img)
