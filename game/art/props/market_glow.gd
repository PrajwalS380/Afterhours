class_name MarketGlow
extends RefCounted
## The Night Market's own light (D-3008): bulbs that light the goods and canopies of every stall from inside, open shops you
## can look into, pools and mirror images on the wet stone, and steam over the hot food. All of it is worked out in shaders
## on meshes that are drawn anyway or on one sheet each; none of the phone's few real light slots is used. Looks only.

const STALL := preload("res://game/art/shaders/stall_lit.gdshader")
const INSIDE := preload("res://game/art/shaders/shop_inside.gdshader")
const GROUND := preload("res://game/art/shaders/market_ground.gdshader")
const STEAM := preload("res://game/art/shaders/steam.gdshader")
const WARM := Color(1.0, 0.72, 0.4)
const COOL := Color(0.66, 0.86, 1.0)
const HUES := [Color(0.95, 0.34, 0.08), Color(0.95, 0.62, 0.14), Color(0.85, 0.16, 0.36), Color(0.2, 0.6, 0.55)]   ## BazaarParts.lantern_string

static var _lit := {}


## The stall surface lit by lamps at `a` and `b` (the stall's own metres; the same twice = one lamp).
static func stall_material(a: Vector3, b: Vector3, color := WARM, power := 1.0, cloth := false) -> ShaderMaterial:
	var key := "%s %s %s %s %s" % [a, b, color, power, cloth]
	if not _lit.has(key):
		var m := ShaderMaterial.new()
		m.shader = STALL
		m.set_shader_parameter("lamp_a", a)
		m.set_shader_parameter("lamp_b", b)
		m.set_shader_parameter("lamp_color", color)
		m.set_shader_parameter("lamp_power", power)
		if cloth:
			for p: String in ["sway", "sway_box"]:
				m.set_shader_parameter(p, MarketParts.cloth_material().get_shader_parameter(p))
		_lit[key] = m
	return _lit[key]


## Lights every market stall among `nodes` (what BuildingParts.Batch.finish() returned). The stall meshes are shared with
## LAST CALL's market, so they get copies here. Returns how many kinds of stall were lit.
static func light_stalls(nodes: Array) -> int:
	var n := 0
	for g: Node in nodes:
		if not g is MultiMeshInstance3D:
			continue
		var mm := (g as MultiMeshInstance3D).multimesh
		var bazaar := String(g.name).contains("_bz_")
		if not bazaar and not String(g.name).contains("_stall_"):
			continue
		var a := Vector3(-0.8, 1.96, 0.4) if bazaar else MarketParts.bulb_point() - Vector3(0, 0.08, 0)
		var b := Vector3(0.8, 1.96, 0.4) if bazaar else a
		var mesh := mm.mesh.duplicate() as ArrayMesh
		for i in mesh.get_surface_count():
			match mesh.surface_get_name(i):
				"solid":
					mesh.surface_set_material(i, stall_material(a, b))
				"cloth":
					mesh.surface_set_material(i, stall_material(a, b, WARM, 1.0, true))
		mm.mesh = mesh
		n += 1
	return n


## A doorway onto a lit shop at each of `doors` ([Transform3D: +z out to the street, origin on the ground; the number of its
## name in FixtureParts.SIGNS, which says what it sells]), one mesh.
static func open_shops(root: Node3D, doors: Array, w: float, h: float) -> void:
	if doors.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in doors.size():
		var xf: Transform3D = doors[i][0]
		var sells: int = doors[i][1]
		var c := COOL if sells in [0, 2, 3] else Color(1.0, 0.78, 0.5)
		c.a = 0.62 + 0.12 * (i % 3)
		for q: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			st.set_color(c)
			st.set_normal(xf.basis.z)
			st.set_uv(Vector2(q.x * w * 0.5, q.y * h))
			st.set_uv2(Vector2(sells + fmod(i * 0.37 + 0.1, 0.98), w * 0.5))
			st.add_vertex(xf * Vector3(q.x * w * 0.5, q.y * h, 0.03))
	var mi := MeshInstance3D.new()
	mi.name = "OpenShops"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = INSIDE
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## The light on the lane's stone: pools, spill and mirror images (market_ground.gdshader). `stalls`: 18 lamp colours, left
## side then right; `shops`: 24 name-board colours, alpha 1 where the shop is open.
static func ground(root: Node3D, stalls: Array[Color], shops: Array[Color], half: Vector2) -> void:
	var m := ShaderMaterial.new()
	m.shader = GROUND
	m.set_shader_parameter("grain", NightKit.noise(0.1, 256))
	var a := PackedVector3Array()
	for c in stalls:
		a.append(Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("stall_light", a)
	var b := PackedVector4Array()
	for c in shops:
		b.append(Vector4(c.r, c.g, c.b, c.a))
	m.set_shader_parameter("shop_light", b)
	var hues := PackedVector3Array()
	for c: Color in HUES:
		hues.append(Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("lantern_hue", hues)
	m.set_shader_parameter("lanterns", int(Graphics.tier) > 0)
	var p := PlaneMesh.new()
	p.size = half * 2.0
	var mi := NightKit.mesh(root, p, m, Vector3(0, 0.045, 0))
	mi.name = "GroundGlow"


## Steam at each of `spots` ([position, height]), one draw call. Not on the Low tier.
static func steam(root: Node3D, spots: Array) -> void:
	if int(Graphics.tier) == 0:
		return
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.center_offset = Vector3(0, 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = STEAM
	m.set_shader_parameter("grain", NightKit.noise(0.03, 128))
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = spots.size()
	for i in spots.size():
		var h: float = spots[i][1]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * 0.6, h, h * 0.6)), spots[i][0]))
		mm.set_instance_custom_data(i, Color(fmod(i * 0.37, 1.0), 0, 0))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Steam"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 30.0
	root.add_child(mmi)
