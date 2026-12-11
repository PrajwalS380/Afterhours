class_name HarbourDetail
extends RefCounted
## The Harbour's lived-in detail (LC-002 / SYS-W4 realism pass, D-1196): what makes an Indian port district read
## as real from the street — black plastic water tanks on the roofs, AC units under the upper windows, a lit
## hoarding with a fictional brand on one roof per sector, and overhead wires sagging between the street lamps.
## Looks only, on Medium/High: nothing here collides, nothing sits on a roof people can reach, nothing is on the
## ground, so cover, loot, bots and the match sims are unchanged. One mesh per sector (plus its lit panels and the
## hoarding's words), drawn only within DETAIL_M; the wires are one mesh for the whole map.

const DETAIL_M := 150.0
## Fictional brands only (no real trademarks).
const BRANDS := [["CHAI CHAKRA", Color("ffb347")], ["RAAT RANI MOBILES", Color("ff4fa3")], ["NEELA COLA", Color("4fc3ff")],
	["KALAPUR TIMES", Color("f2f2f2")], ["SODIUM BAY TILES", Color("ffd166")], ["DOCKSIDE GOLD LOANS", Color("ffd700")],
	["MOONLIGHT TAILORS", Color("b48cff")], ["PORT PHARMA", Color("6dff9a")], ["HARBOUR CABLE NET", Color("ff6b4f")]]
const TANK := Color("15171a")
const TANK_BLUE := Color("1f4c8a")
const AC := Color("b9bcbf")


## `buildings`: {sector, c, w, d, height, roof_access} from HarbourMap._building. `lamps`: pole foot positions in
## the order they were placed. Returns the nodes added (for tests).
static func add(root: Node3D, buildings: Array, lamps: Array[Vector3]) -> Array:
	var added: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7770
	var by_sector := {}
	for b: Dictionary in buildings:
		if not by_sector.has(b.sector):
			by_sector[b.sector] = []
		by_sector[b.sector].append(b)
	var brand_i := 0
	for sector in by_sector:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var glow := SurfaceTool.new()
		glow.begin(Mesh.PRIMITIVE_TRIANGLES)
		var any_glow := false
		var hoarding_done := false
		for b: Dictionary in by_sector[sector]:
			var c: Vector3 = b.c
			var w: float = b.w
			var d: float = b.d
			var h: float = b.height
			if not b.roof_access:
				# Water tanks on the roof: one to three, black (most) or blue, on little stands.
				for k in rng.randi_range(1, 3):
					var p := c + Vector3(rng.randf_range(-w * 0.35, w * 0.35), h, rng.randf_range(-d * 0.35, d * 0.35))
					var col := TANK if rng.randf() < 0.75 else TANK_BLUE
					_prim(st, _cyl(0.65, 1.3), Transform3D(Basis(), p + Vector3(0, 0.95, 0)), col)
					_prim(st, _box(Vector3(1.4, 0.3, 1.4)), Transform3D(Basis(), p + Vector3(0, 0.15, 0)), Color("3a3a3c"))
				if not hoarding_done:
					hoarding_done = true
					var brand: Array = BRANDS[brand_i % BRANDS.size()]
					brand_i += 1
					var to_mid := HarbourMap.sector_center(sector) - c
					to_mid.y = 0.0
					var yaw := atan2(-to_mid.x, -to_mid.z) if to_mid.length() > 1.0 else 0.0   # lit side to the sector
					added.append_array(_hoarding(root, st, glow, c + Vector3(0, h, 0), minf(w, d), brand, yaw))
					any_glow = true
			# AC units under some upper-floor windows (windows are mid-wall on every side; floors are 3 m).
			var floors := int(round(h / 3.0))
			for f in range(1, floors):
				for side in ["n", "s", "e", "w"]:
					if rng.randf() < 0.45:
						continue
					var along_x: bool = side == "n" or side == "s"
					var out := Vector3(0, 0, (-d if side == "n" else d) * 0.5 + (-0.3 if side == "n" else 0.3)) if along_x \
						else Vector3((-w if side == "w" else w) * 0.5 + (-0.3 if side == "w" else 0.3), 0, 0)
					var shift := rng.randf_range(1.6, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0)
					var p := c + out + (Vector3(shift, 0, 0) if along_x else Vector3(0, 0, shift)) + Vector3(0, f * 3.0 + 0.7, 0)
					var size := Vector3(0.85, 0.55, 0.32) if along_x else Vector3(0.32, 0.55, 0.85)
					_prim(st, _box(size), Transform3D(Basis(), p), AC)
		var mi := _finish(st, _paint(), "Detail_" + sector)
		if mi:
			root.add_child(mi)
			added.append(mi)
		if any_glow:
			var gm := _finish(glow, _glow(), "DetailGlow_" + sector)
			if gm:
				root.add_child(gm)
				added.append(gm)
	if lamps.size() > 1:
		var wires := _wires(lamps)
		root.add_child(wires)
		added.append(wires)
	return added


## A hoarding on a roof: two steel legs, a frame, a lit panel and the brand's name.
## `yaw` turns it so its lit side faces the middle of the sector, where people are.
static func _hoarding(root: Node3D, st: SurfaceTool, glow: SurfaceTool, top: Vector3, w: float, brand: Array, yaw: float) -> Array:
	var width := minf(w * 0.6, 9.0)
	var base := top
	var rot := Basis(Vector3.UP, yaw)
	var steel := Color("2c2e31")
	for x in [-width * 0.35, width * 0.35]:
		_prim(st, _box(Vector3(0.18, 2.0, 0.18)), Transform3D(rot, base + rot * Vector3(x, 1.0, 0)), steel)
	_prim(st, _box(Vector3(width + 0.3, 2.3, 0.2)), Transform3D(rot, base + rot * Vector3(0, 3.15, 0.05)), steel)
	_prim(glow, _box(Vector3(width, 2.0, 0.05)), Transform3D(rot, base + rot * Vector3(0, 3.15, -0.08)), brand[1])
	var label := Label3D.new()
	label.name = "Hoarding"
	label.text = brand[0]
	label.font_size = 96
	label.pixel_size = clampf(width / (float(str(brand[0]).length()) * 62.0), 0.006, 0.02)
	label.modulate = Color(0.06, 0.05, 0.06)
	label.outline_size = 0
	label.position = base + rot * Vector3(0, 3.15, -0.12)
	label.rotation.y = yaw + PI    # faces the same way as the panel's lit side
	label.double_sided = false
	label.visibility_range_end = DETAIL_M
	root.add_child(label)
	return [label]


## Overhead wires between neighbouring lamp poles: three lines, sagging, 6.4–7 m up. One mesh of lines.
static func _wires(lamps: Array[Vector3]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var pairs: Array = []
	for i in lamps.size():
		for j in range(i + 1, lamps.size()):
			if lamps[i].distance_to(lamps[j]) < 40.0:   # neighbours along a road (they zig-zag across it)
				pairs.append([lamps[i], lamps[j]])
	for pair in pairs:
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		for k in 3:
			var off := Vector3(0, 6.4 + k * 0.28, 0)
			var sag := 0.9 + k * 0.15
			var prev := a + off
			for s in range(1, 13):
				var t := s / 12.0
				var p := a.lerp(b, t) + off - Vector3(0, sin(t * PI) * sag, 0)
				st.add_vertex(prev)
				st.add_vertex(p)
				prev = p
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.03, 0.03, 0.035)
	var mi := MeshInstance3D.new()
	mi.name = "Wires"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _finish(st: SurfaceTool, mat: Material, name: String) -> MeshInstance3D:
	var arrays := st.commit_to_arrays()
	if (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = DETAIL_M
	mi.visibility_range_end_margin = 10.0
	return mi


static func _prim(st: SurfaceTool, m: PrimitiveMesh, xf: Transform3D, col: Color) -> void:
	var arrays := m.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		st.set_color(col)
		st.set_normal(xf.basis * normals[i])
		st.add_vertex(xf * verts[i])


static func _paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.7
	return m


static func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()   # unshaded and bright: the panel is lit from inside (MultiMesh-style colours)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(1.6, 1.6, 1.6)
	return m


static func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r * 1.04
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	return c


static func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b
