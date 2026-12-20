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
	var shops: Array = []
	for b: Dictionary in buildings:
		if b.get("shop", false):
			shops.append(b)
			continue
		if not by_sector.has(b.sector):
			by_sector[b.sector] = []
		by_sector[b.sector].append(b)
	var brand_i := 0
	var batch := BuildingParts.Batch.new()   # tanks and AC units: one shared model each, instanced (D-1273)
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
					var turn := rng.randf() * TAU
					if sector != "warehouses":   # a godown has a pitched sheet roof (WarehouseRoof, D-1489), not tanks
						batch.put(sector, "roof_tank" if col == TANK else "roof_tank_b", Transform3D(Basis(Vector3.UP, turn), p))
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
					var shift := rng.randf_range(1.6, 2.6) * (1.0 if rng.randf() < 0.5 else -1.0)
					# The window AC unit part by part (FixtureParts "win_ac", D-1252): its body centred on the old box,
					# turned to face out of this side, its brackets into the wall.
					var normal := Vector3(0, 0, -1 if side == "n" else 1) if along_x else Vector3(-1 if side == "w" else 1, 0, 0)
					var yaw := atan2(normal.x, normal.z)
					var face_pt := c + normal * ((d if along_x else w) * 0.5) + (Vector3(shift, 0, 0) if along_x else Vector3(0, 0, shift))
					var turn := Basis(Vector3.UP, yaw)
					batch.put(sector, "win_ac", Transform3D(turn, face_pt + Vector3(0, f * 3.0 + 1.0 + 0.5, 0) + turn * Vector3(-0.38, 0.0, -BuildingParts.FACE)))
		var mi := _finish(st, _paint(), "Detail_" + sector)
		if mi:
			root.add_child(mi)
			added.append(mi)
		if any_glow:
			var gm := _finish(glow, _glow(), "DetailGlow_" + sector)
			if gm:
				root.add_child(gm)
				added.append(gm)
	# The shop-house rows (D-1280): tanks on their roofs only (their windows get AC units from BuildingParts, and
	# their side walls are shared), in the rows' own 100 m groups, from their own seed so nothing above changes.
	var srng := RandomNumberGenerator.new()
	srng.seed = 7771
	for b: Dictionary in shops:
		var c: Vector3 = b.c
		for k in srng.randi_range(0, 2):
			var p := c + Vector3(srng.randf_range(-b.w * 0.3, b.w * 0.3), b.height, srng.randf_range(-b.d * 0.3, b.d * 0.3))
			var blue := srng.randf() < 0.25
			batch.put(b.get("group", b.sector), "roof_tank_b" if blue else "roof_tank", Transform3D(Basis(Vector3.UP, srng.randf() * TAU), p))
	added.append_array(batch.finish(root))
	if lamps.size() > 1:
		var wires := _wires(lamps)
		root.add_child(wires)
		added.append(wires)
	return added


static func _hoarding(root: Node3D, st: SurfaceTool, glow: SurfaceTool, top: Vector3, w: float, brand: Array, yaw: float) -> Array:
	# Part by part (D-1272): a printed flex face on a steel truss with braces, lit from three flood lamps on arms
	# over its top edge (brightest under each lamp, falling off down the face — not a glowing box), and a
	# maintenance walkway with a railing along its foot.
	var width := minf(w * 0.6, 9.0)
	var base := top
	var rot := Basis(Vector3.UP, yaw)
	var steel := Color("2c2e31")
	var rust := Color("4a3426")
	var face_h := 2.0
	var face_y := 3.15                                     # centre of the face above the roof
	var y0 := face_y - face_h * 0.5
	var y1 := face_y + face_h * 0.5
	# Legs and back truss: verticals, top and bottom chords, diagonal braces between them.
	var posts := maxi(2, int(ceil(width / 2.5)) + 1)
	for i in posts:
		var x := -width * 0.5 + width * i / float(posts - 1)
		_prim(st, _box(Vector3(0.1, y1 + 0.1, 0.1)), Transform3D(rot, base + rot * Vector3(x, (y1 + 0.1) * 0.5, 0.45)), steel)
		_prim(st, _box(Vector3(0.08, y0, 0.08)), Transform3D(rot, base + rot * Vector3(x, y0 * 0.5, 0.0)), steel)
		_prim(st, _box(Vector3(0.06, 0.06, 0.5)), Transform3D(rot, base + rot * Vector3(x, y1 - 0.1, 0.22)), steel)
		if i < posts - 1:   # a brace across each bay, rust weeping from its welds
			var bay := width / float(posts - 1)
			var len := sqrt(bay * bay + face_h * face_h)
			var ang := atan2(face_h, bay) * (1.0 if i % 2 == 0 else -1.0)
			_prim(st, _box(Vector3(len, 0.05, 0.05)), Transform3D(rot * Basis(Vector3.BACK, ang),
				base + rot * Vector3(x + bay * 0.5, face_y, 0.45)), rust if i % 3 == 1 else steel)
	for y: float in [y0 + 0.05, y1 - 0.05]:
		_prim(st, _box(Vector3(width + 0.1, 0.08, 0.08)), Transform3D(rot, base + rot * Vector3(0, y, 0.45)), steel)
	# The frame round the face, then the face itself (in the glow mesh), lit from above.
	_prim(st, _box(Vector3(width + 0.3, face_h + 0.3, 0.12)), Transform3D(rot, base + rot * Vector3(0, face_y, 0.06)), steel)
	_lit_face(glow, base, rot, width, face_h, face_y, brand[1])
	# Three flood lamps on arms reaching out over the top edge, their lenses glowing.
	for k in 3:
		var x := (k - 1) * width * 0.33
		_prim(st, _box(Vector3(0.05, 0.05, 1.0)), Transform3D(rot, base + rot * Vector3(x, y1 + 0.2, -0.45)), steel)
		_prim(st, _box(Vector3(0.05, 0.25, 0.05)), Transform3D(rot, base + rot * Vector3(x, y1 + 0.05, 0.0)), steel)
		var head := base + rot * Vector3(x, y1 + 0.16, -0.95)
		var tilt := Basis(Vector3.RIGHT, 0.85)   # aimed back down at the face
		_prim(st, _box(Vector3(0.32, 0.2, 0.12)), Transform3D(rot * tilt, head), Color("1d1f22"))
		_prim(glow, _box(Vector3(0.26, 0.14, 0.02)), Transform3D(rot * tilt, head + rot * (tilt * Vector3(0, 0, 0.065))),
			Color(1.0, 0.92, 0.78))
	# Walkway hung under the face: a grating, posts and a top rail just below the print.
	var wy := y0 - 0.95
	_prim(st, _box(Vector3(width, 0.04, 0.6)), Transform3D(rot, base + rot * Vector3(0, wy, -0.3)), Color("3b3d40"))
	for i in posts:
		var x := -width * 0.5 + width * i / float(posts - 1)
		_prim(st, _box(Vector3(0.04, 0.9, 0.04)), Transform3D(rot, base + rot * Vector3(x, wy + 0.45, -0.58)), steel)
	_prim(st, _box(Vector3(width, 0.04, 0.04)), Transform3D(rot, base + rot * Vector3(0, wy + 0.9, -0.58)), steel)
	_prim(st, _box(Vector3(width, 0.03, 0.03)), Transform3D(rot, base + rot * Vector3(0, wy + 0.45, -0.58)), steel)
	var label := Label3D.new()
	label.name = "Hoarding"
	label.text = brand[0]
	label.font_size = 96
	label.pixel_size = clampf(width / (float(str(brand[0]).length()) * 62.0), 0.006, 0.02)
	label.modulate = Color(0.06, 0.05, 0.06)
	label.outline_size = 0
	label.position = base + rot * Vector3(0, face_y, -0.12)
	label.rotation.y = yaw + PI    # faces the same way as the panel's lit side
	label.double_sided = false
	label.visibility_range_end = DETAIL_M
	root.add_child(label)
	return [label]


## The printed face as a grid, each vertex as bright as the three lamps above make it: a pool of light under each,
## falling off down the face and toward its ends, a little grime streaked down from the top edge (D-1272).
static func _lit_face(glow: SurfaceTool, base: Vector3, rot: Basis, width: float, face_h: float, face_y: float, col: Color) -> void:
	var nx := 18
	var ny := 8
	var n := rot * Vector3(0, 0, -1)
	var pts := []
	for j in ny + 1:
		var row := []
		for i in nx + 1:
			var x := -width * 0.5 + width * i / float(nx)
			var down := face_h * j / float(ny)        # metres down from the top edge
			var lit := 0.0
			for k in 3:
				var dx := (x - (k - 1) * width * 0.33) / (width * 0.2)
				lit += exp(-dx * dx) * exp(-down * 0.55)
			var grime := 0.9 + 0.1 * sin(x * 7.3 + j) * (1.0 - down / face_h)
			var b := clampf(0.28 + 0.62 * lit, 0.0, 1.0) * grime
			row.append([base + rot * Vector3(x, face_y + face_h * 0.5 - down, -0.08), Color(col.r * b, col.g * b, col.b * b) * 0.7])
		pts.append(row)
	for j in ny:
		for i in nx:
			var q: Array = [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			for t: Array in [[q[0], q[2], q[1]], [q[0], q[3], q[2]]]:
				for v: Array in t:
					glow.set_color(v[1])
					glow.set_normal(n)
					glow.add_vertex(v[0])


## Overhead wires between neighbouring lamp poles: three power lines 6.4–7 m up and, under them, a slacker bundle of
## cable-TV and internet lines with a spare coil hung at one pole (D-1257). One mesh of lines. They swing a little in
## the wind in their shader (UV.x = how free the point is: 0 at a pole, 1 mid-span), more in the rain.
static func _wires(lamps: Array[Vector3]) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for pair in wire_spans(lamps):
		var a: Vector3 = pair[0]
		var b: Vector3 = pair[1]
		var cables: Array = []   # [height, sag, sideways offset]
		for k in 3:
			cables.append([6.4 + k * 0.28, 0.9 + k * 0.15, 0.0])
		for k in 4:
			cables.append([6.25 - k * 0.04, 0.9 + k * 0.06, (k - 1.5) * 0.04])   # lowest point stays over 4.5 m
		var side := (b - a).cross(Vector3.UP).normalized()
		var phase := fposmod(a.x * 0.37 + b.z * 0.61, TAU)   # each span swings on its own
		var slack := clampf(a.distance_to(b) / 34.0, 0.8, 1.5)   # longer spans hang lower
		for c: Array in cables:
			var off := Vector3(0, c[0], 0) + side * float(c[2])
			var prev := a + off
			for s in range(1, 13):
				var t := s / 12.0
				var p := a.lerp(b, t) + off - Vector3(0, sin(t * PI) * float(c[1]) * slack, 0)
				_wire_seg(st, prev, p, sin((s - 1) / 12.0 * PI), sin(t * PI), phase)
				prev = p
		# A spare coil of cable hung on the pole under the bundle.
		var coil := a + Vector3(0, 5.5, 0) + side * 0.12
		var last := coil + Vector3(0.18, 0, 0)
		for s in range(1, 17):
			var ang := s / 16.0 * TAU
			var p := coil + Vector3(cos(ang) * 0.18, -0.16 - sin(ang) * 0.16, 0).rotated(Vector3.UP, atan2(side.x, side.z))
			_wire_seg(st, last, p, 0.0, 0.0, 0.0)
			last = p
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/wire_sway.gdshader")
	var mi := MeshInstance3D.new()
	mi.name = "Wires"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The pole pairs that wires run between (D-1511): poles on the same side of a road (in line, under 65 m apart),
## as the lines run along an Indian street, and a service drop across the road at every third diagonal neighbour
## (under 40 m). Wiring every zig-zag pair stacked a band of cables across the road at each span.
static func wire_spans(lamps: Array[Vector3]) -> Array:
	var pairs: Array = []
	var cross := 0
	for i in lamps.size():
		for j in range(i + 1, lamps.size()):
			var d := lamps[j] - lamps[i]
			var dist := d.length()
			var in_line := absf(d.x) < 1.0 or absf(d.z) < 1.0
			if in_line and dist < 65.0:
				pairs.append([lamps[i], lamps[j]])
			elif not in_line and dist < 40.0:
				if cross % 3 == 0:
					pairs.append([lamps[i], lamps[j]])
				cross += 1
	return pairs


static func _wire_seg(st: SurfaceTool, a: Vector3, b: Vector3, free_a: float, free_b: float, phase: float) -> void:
	st.set_uv(Vector2(free_a, phase))
	st.add_vertex(a)
	st.set_uv(Vector2(free_b, phase))
	st.add_vertex(b)


static func _finish(st: SurfaceTool, mat: Material, name: String) -> MeshInstance3D:
	var arrays := st.commit_to_arrays()
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null or (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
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
