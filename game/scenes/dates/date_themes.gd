class_name DateThemes
extends RefCounted
## Date-spot themes (ECO-008, D-1187): optional, cosmetic-only decorations a player can bring to a date spot.
## The person who sends the invite picks one they own; the date carries it, so both people see the same place
## (AC3). Every spot is complete without a theme (AC2) and a theme changes nothing but the look (AC1): no seats,
## cards, chat, safety controls or walkable space change. The other person is never asked or nudged to buy
## anything (AC4): the date shows only the theme's name, with no store link.
## Each theme is batched (MultiMesh / one mesh per material) and adds at most one real light.

const THEMES := {
	"theme_lanterns": {"name": "Paper lanterns", "color": Color(1.0, 0.62, 0.3)},
	"theme_marigold": {"name": "Marigold and diyas", "color": Color(1.0, 0.68, 0.12)},
	"theme_neon_rain": {"name": "Neon rain", "color": Color(1.0, 0.25, 0.65)},
}


static func valid(id: String) -> String:
	return id if THEMES.has(id) else ""


static func label(id: String) -> String:
	return str(THEMES[id].name) if THEMES.has(id) else ""


## The themes in a list of owned item ids (store_list → owned), in a fixed order.
static func owned(ids: Array) -> Array:
	var out := []
	for id in THEMES:
		if ids.has(id):
			out.append(id)
	return out


## Decorates the spot. Returns the node holding the decorations (null for no theme).
static func apply(root: Node3D, spot: String, theme: String) -> Node3D:
	if valid(theme) == "":
		return null
	var node := Node3D.new()
	node.name = "Theme_" + theme
	root.add_child(node)
	var h: Vector2 = DateSpots.half(spot)
	var high := 2.7
	if spot == "ferris_wheel":
		h = Vector2(0.95, 0.75)                # inside the cabin
		high = 1.95
	var corners := [Vector3(-h.x, high, -h.y), Vector3(h.x, high, -h.y), Vector3(h.x, high, h.y), Vector3(-h.x, high, h.y)]
	match theme:
		"theme_lanterns":
			_lanterns(node, corners, spot == "ferris_wheel")
		"theme_marigold":
			_marigold(node, corners, h, spot == "ferris_wheel")
		"theme_neon_rain":
			_neon(node, corners, h, spot == "ferris_wheel")
	var light := OmniLight3D.new()
	light.name = "ThemeLight"
	light.light_color = THEMES[theme].color
	light.light_energy = 0.35 if spot == "ferris_wheel" else 0.8
	light.omni_range = 3.0 if spot == "ferris_wheel" else maxf(h.x, h.y) * 1.4
	light.position = Vector3(0, high - 0.4, 0)
	node.add_child(light)
	return node


## Strings of round paper lanterns, warm and soft, along every edge.
static func _lanterns(node: Node3D, corners: Array, small: bool) -> void:
	var pts := []
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var n := maxi(2, int(a.distance_to(b) / (0.6 if small else 1.6)))
		for k in n:
			var t := (k + 0.5) / n
			pts.append(a.lerp(b, t) - Vector3(0, sin(t * PI) * (0.12 if small else 0.45), 0))
	var lantern := SphereMesh.new()
	lantern.radius = 0.08 if small else 0.18
	lantern.height = lantern.radius * 2.6
	lantern.radial_segments = 10
	lantern.rings = 5
	var cols := [Color(0.95, 0.38, 0.12), Color(1.0, 0.62, 0.22), Color(0.85, 0.16, 0.14)]
	_multi(node, "Lanterns", lantern, _tint_glow(1.0), pts, cols)
	_strings(node, corners, small)


## Marigold garlands looping between the corners, with small clay diya lamps along the ground.
static func _marigold(node: Node3D, corners: Array, h: Vector2, small: bool) -> void:
	var pts := []
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var loops := maxi(1, int(a.distance_to(b) / (0.9 if small else 2.4)))
		var n := loops * (8 if small else 14)
		for k in n:
			var t := float(k) / n
			var lt := fposmod(t * loops, 1.0)
			pts.append(a.lerp(b, t) - Vector3(0, sin(lt * PI) * (0.18 if small else 0.6), 0))
	var flower := SphereMesh.new()
	flower.radius = 0.035 if small else 0.07
	flower.height = flower.radius * 2.0
	flower.radial_segments = 8
	flower.rings = 4
	var mat := NightKit.paint(Color(1, 1, 1), 0.85)
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.16, 0.02)
	_multi(node, "Marigolds", flower, mat, pts, [Color(1.0, 0.55, 0.05), Color(1.0, 0.75, 0.1)])
	var diyas := []
	var step := 0.5 if small else 1.4
	var x := -h.x + step * 0.5
	while x < h.x:
		for z in [-h.y + 0.15, h.y - 0.15]:
			diyas.append(Vector3(x, 0.05, z))
		x += step
	var flame := SphereMesh.new()
	flame.radius = 0.025 if small else 0.045
	flame.height = flame.radius * 3.0
	flame.radial_segments = 6
	flame.rings = 3
	_multi(node, "Diyas", flame, _tint_glow(1.6), diyas, [Color(1.0, 0.62, 0.2)])


## Pink and cyan neon tubes along the top edges, and a cool wash below them.
static func _neon(node: Node3D, corners: Array, h: Vector2, small: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var c := Color(1.0, 0.2, 0.6) if i % 2 == 0 else Color(0.2, 0.9, 1.0)
		var mid := (a + b) * 0.5
		var len := a.distance_to(b)
		var size := Vector3(len, 0.04, 0.04) if i % 2 == 0 else Vector3(0.04, 0.04, len)
		Train._box(st, mid - Vector3(0, 0.05, 0), size, c * 1.25)
		Train._box(st, mid - Vector3(0, 0.22 if not small else 0.12, 0), size, c * 0.85)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.name = "Neon"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)


static func _strings(node: Node3D, corners: Array, small: bool) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var n := 10
		for k in n:
			var t0 := float(k) / n
			var t1 := float(k + 1) / n
			var sag := 0.12 if small else 0.45
			var p0 := a.lerp(b, t0) - Vector3(0, sin(t0 * PI) * sag, 0)
			var p1 := a.lerp(b, t1) - Vector3(0, sin(t1 * PI) * sag, 0)
			var mid := (p0 + p1) * 0.5
			var d := p1 - p0
			var size := Vector3(absf(d.x) + 0.01, absf(d.y) + 0.01, absf(d.z) + 0.01)
			Train._box(st, mid + Vector3(0, 0.25 if not small else 0.1, 0), size, Color(0.05, 0.05, 0.05))
	var m := NightKit.paint(Color(1, 1, 1), 0.9)
	m.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.name = "Strings"
	mi.mesh = st.commit()
	mi.material_override = m
	node.add_child(mi)


## Unshaded and lit by each instance's own colour (brighter than 1 so it blooms).
static func _tint_glow(boost: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(boost, boost, boost)
	return m


static func _multi(node: Node3D, n: String, mesh: Mesh, mat: Material, pts: Array, cols: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
		mm.set_instance_color(i, cols[i % cols.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = n
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mmi)
