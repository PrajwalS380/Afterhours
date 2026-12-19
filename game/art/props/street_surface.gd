class_name StreetSurface
extends RefCounted
## The Harbour's road surface, part by part (realism pass, D-1220): what you see at your feet on an Indian street.
##   • kerbs along both road edges, in 1 m stones painted black and yellow, with gaps at the crossings;
##   • road markings: solid white edge lines, a broken centre line, zebra crossings and stop lines at every junction;
##   • asphalt repair patches, darker and slightly raised;
##   • manhole covers (cast-iron ring, cross ribs, a pattern of studs, two lift holes) in the lanes;
##   • storm-drain grates (frame and bars) at the kerb;
##   • the pavement (D-1286): a covered drain along the kerb (concrete slabs with gaps, lift holes, now and then one
##     missing over the dark channel), then grey concrete pavers in basket weave (drawn by part_finish: joints, worn
##     bevels, odd shades, missing blocks, water in the joints when it rains) with red borders and a red band every
##     5 m, up to the shop fronts. At the crossings the east–west pavements take the corners.
## Looks only: nothing collides and nothing is taller than the kerb (12 cm), so people, cars and bots are unaffected.
## Kerbs, lines and patches are merged per 100 m of road (one draw call each, drawn within FAR_M); manholes and
## grates are two instanced meshes for the whole map. Medium/High only.

const FAR_M := 100.0
const ROADS := [-100.0, 100.0]          ## the road lines, both ways (HarbourMap._roads)
const HALF_W := 7.0                     ## half the road's width
const START := -300.0
const CHUNK := 100.0
const Y := 0.024                        ## paint sits on the road (top at 0.02)
const KERB_H := 0.12
const KERB_W := 0.3
const WHITE := Color(0.86, 0.86, 0.82)
const YELLOW := Color(0.85, 0.66, 0.12)
const KERB_DARK := Color(0.08, 0.08, 0.08)
const PATCH := Color(0.07, 0.07, 0.075)
const MATTE := Vector4(0.0, 0.55, 0.0, 0.25)      ## metallic, roughness, clear coat, grain (PartKit finish)
const DRAIN_IN := 7.3                   ## the drain's slabs from the kerb's back …
const PAVE_IN := 7.8                    ## … to the pavers (on the 20 cm block grid: the roads are at ±100)
const PAVE_OUT := 11.0                  ## the shop fronts' line
const PAVER_Y := 0.014
const SLAB_Y := 0.03
const PAVER := Color(0.3, 0.295, 0.285)
const PAVER_RED := Color(0.33, 0.16, 0.125)
const SLAB := Color(0.34, 0.335, 0.32)


## `end_z` is where the north–south roads stop (the shoreline). Returns the nodes added.
static func add(root: Node3D, end_z: float) -> Array:
	var chunks := {}                   ## key → SurfaceTool
	var manholes: Array[Transform3D] = []
	var grates: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 4410
	for ns in [true, false]:
		for line: float in ROADS:
			var length := (end_z if ns else 300.0) - START
			var to_world := func(along: float, across: float, y: float) -> Vector3:
				return Vector3(line + across, y, along) if ns else Vector3(along, y, line + across)
			var yaw := 0.0 if ns else PI * 0.5
			var a := START
			while a < START + length - 0.01:
				var key := "%s_%d_%d" % ["ns" if ns else "ew", int(line), int(floor((a - START) / CHUNK))]
				if not chunks.has(key):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					chunks[key] = st
				var st: SurfaceTool = chunks[key]
				var seg_end := minf(a + CHUNK, START + length)
				_segment(st, to_world, a, seg_end, rng)
				_pavement(st, to_world, a, seg_end, rng, ns)
				for along in range(int(a) + 20, int(seg_end), 60):
					if not _near_junction(along, 9.0):
						manholes.append(Transform3D(Basis(Vector3.UP, yaw), to_world.call(float(along), 2.6 * (1.0 if along % 120 == 20 else -1.0), 0.02)))
				for along in range(int(a) + 12, int(seg_end), 30):
					if not _near_junction(along, 9.0):
						for side: float in [-1.0, 1.0]:
							grates.append(Transform3D(Basis(Vector3.UP, yaw + (PI if side < 0 else 0.0)),
								to_world.call(float(along), side * (HALF_W - 0.32), 0.02)))
				a = seg_end
	var added := []
	var keys := chunks.keys()
	keys.sort()
	for key: String in keys:
		var st: SurfaceTool = chunks[key]
		st.index()
		var mi := MeshInstance3D.new()
		mi.name = "Street_" + key
		mi.mesh = st.commit()
		mi.material_override = PartKit.shared("solid")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = FAR_M
		mi.visibility_range_end_margin = 10.0
		root.add_child(mi)
		added.append(mi)
	for pair in [["Manholes", "manhole", manholes], ["DrainGrates", "grate", grates]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = unit_mesh(pair[1])
		var xfs: Array = pair[2]
		mm.instance_count = xfs.size()
		for i in xfs.size():
			mm.set_instance_transform(i, xfs[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = pair[0]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_meta("count", xfs.size())
		root.add_child(mmi)
		added.append(mmi)
	return added


static func _near_junction(along: float, margin: float) -> bool:
	for j: float in ROADS:
		if absf(along - j) < HALF_W + margin:
			return true
	return false


## Kerbs, lines and patches for one stretch of road from `a` to `b` (along it).
static func _segment(st: SurfaceTool, w: Callable, a: float, b: float, rng: RandomNumberGenerator) -> void:
	# Kerbs: 1 m stones, black and yellow, both sides; a gap through every junction (with the corner).
	for i in range(int(a), int(b)):
		var s0 := float(i) + 0.02
		var s1 := float(i) + 0.98
		if _near_junction(s0, 1.5) or _near_junction(s1, 1.5):
			continue
		var col := YELLOW if i % 2 == 0 else KERB_DARK
		for side: float in [-1.0, 1.0]:
			var inner := side * HALF_W
			var outer := side * (HALF_W + KERB_W)
			_box_top(st, w, s0, s1, inner, outer, 0.0, KERB_H, col, side)
	# Edge lines (solid), broken centre line.
	var runs := _open_runs(a, b, 1.0)
	for r: Vector2 in runs:
		for side: float in [-1.0, 1.0]:
			_flat(st, w, r.x, r.y, side * 6.55 - 0.06, side * 6.55 + 0.06, WHITE)
		var s := ceilf(r.x / 7.5) * 7.5
		while s + 3.0 <= r.y:
			_flat(st, w, s, s + 3.0, -0.06, 0.06, WHITE)
			s += 7.5
	# Zebra crossing and stop line before each junction this stretch reaches.
	for j: float in ROADS:
		for dir: float in [-1.0, 1.0]:
			var z0 := j + dir * (HALF_W + 1.5)
			var z1 := j + dir * (HALF_W + 4.5)
			var lo := minf(z0, z1)
			var hi := maxf(z0, z1)
			if lo < a or hi > b:
				continue
			var x := -6.0
			while x < 6.0:
				_flat(st, w, lo, hi, x, x + 0.5, WHITE)
				x += 1.0
			var stop := j + dir * (HALF_W + 5.4)
			_flat(st, w, stop - 0.15, stop + 0.15, 0.0 if dir > 0 else -6.4, 6.4 if dir > 0 else 0.0, WHITE)
	# Repair patches: two or three per stretch, darker asphalt, roughly cut.
	for k in rng.randi_range(2, 3):
		var at := rng.randf_range(a + 3.0, b - 3.0)
		if _near_junction(at, 5.0):
			continue
		var across := rng.randf_range(-5.0, 5.0)
		var lw := rng.randf_range(0.8, 2.2)
		var ll := rng.randf_range(1.0, 3.5)
		_flat(st, w, at, at + ll, across, across + lw, PATCH, Y - 0.003)
	_litter(st, w, a, b, rng)


## The pavement on both sides of one stretch (D-1286): drain slabs, then pavers to the shop line.
static func _pavement(st: SurfaceTool, w: Callable, a: float, b: float, rng: RandomNumberGenerator, ns: bool) -> void:
	var runs := _open_runs(a, b, (PAVE_OUT - HALF_W) if ns else (DRAIN_IN - HALF_W))
	for r: Vector2 in runs:
		for side: float in [-1.0, 1.0]:
			# Drain covers: 90 cm slabs, a finger's gap between (the dark channel under them shows through), two lift
			# holes on some; one in fifty is missing.
			_flat(st, w, r.x, r.y, side * DRAIN_IN, side * PAVE_IN, Color(0.04, 0.04, 0.045), 0.004)
			var s0 := r.x
			while s0 < r.y - 0.2:
				var s1 := minf(s0 + 0.9, r.y)
				var c0 := side * DRAIN_IN
				var c1 := side * PAVE_IN
				if rng.randf() >= 0.02:
					var col := SLAB * rng.randf_range(0.82, 1.06)
					var y := SLAB_Y + rng.randf_range(-0.006, 0.004)
					var g0 := s0 + 0.012
					var g1 := s1 - 0.012
					_flat(st, w, g0, g1, c0, c1 - side * 0.01, col, y)
					if rng.randf() < 0.2:
						var mid := (c0 + c1) * 0.5
						for k: float in [0.25, 0.65]:
							var hs := g0 + (g1 - g0) * k
							_flat(st, w, hs - 0.02, hs + 0.02, mid - 0.025, mid + 0.025, Color(0.03, 0.03, 0.03), y + 0.0008)
				s0 = s1
			# Pavers: a red border two blocks wide on both edges, a red band across every 5 m.
			_uv = Vector2(-1.0, 0.2)
			var inner := side * PAVE_IN
			var outer := side * PAVE_OUT
			var lo := minf(inner, outer)
			var hi := maxf(inner, outer)
			_flat(st, w, r.x, r.y, lo, lo + 0.4, PAVER_RED, PAVER_Y)
			_flat(st, w, r.x, r.y, hi - 0.4, hi, PAVER_RED, PAVER_Y)
			var cut := r.x
			var band := ceilf(r.x / 5.0) * 5.0
			while cut < r.y:
				var stop := minf(band, r.y)
				if stop - cut > 0.01:
					_flat(st, w, cut, stop, lo + 0.4, hi - 0.4, PAVER, PAVER_Y)
				if band + 0.4 <= r.y:
					_flat(st, w, band, band + 0.4, lo + 0.4, hi - 0.4, PAVER_RED, PAVER_Y)
				elif band < r.y:
					_flat(st, w, band, r.y, lo + 0.4, hi - 0.4, PAVER, PAVER_Y)
				cut = band + 0.4
				band += 5.0
			_uv = Vector2(MATTE.z, MATTE.w)


## Litter in the gutters and on the pavement (D-1221): leaves in drifts, paper scraps and crumpled balls, plastic
## wrappers, cigarette ends, bottle caps. Flat (or a few cm), merged into the stretch's mesh: no extra draw calls.
static func _litter(st: SurfaceTool, w: Callable, a: float, b: float, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		var s := a + rng.randf_range(0.0, 1.0)
		while s < b - 0.5:
			s += rng.randf_range(0.6, 2.4)
			if _near_junction(s, 1.0):
				continue
			var gutter := rng.randf() < 0.6
			var across := side * (rng.randf_range(6.62, 6.95) if gutter else rng.randf_range(7.95, 9.5))
			var y := (0.0215 if gutter else PAVER_Y + 0.0015) + rng.randf_range(0.0, 0.0015)
			var p: Vector3 = w.call(s, across, y)
			var yaw := rng.randf_range(0.0, TAU)
			var roll := rng.randf()
			if roll < 0.35:
				for k in rng.randi_range(2, 3):
					var leaf := Color(0.32, 0.22, 0.08).lerp(Color(0.25, 0.3, 0.1), rng.randf()).darkened(rng.randf_range(0.0, 0.3))
					var q := p + Vector3(rng.randf_range(-0.12, 0.12), 0.0003 * k, rng.randf_range(-0.12, 0.12))
					var l := rng.randf_range(0.04, 0.08)
					_shape(st, q, rng.randf_range(0.0, TAU), PackedVector2Array([Vector2(-l, 0), Vector2(0, l * 0.35),
						Vector2(l, 0), Vector2(0, -l * 0.35)]), leaf)
			elif roll < 0.6:
				var paper: Color = [Color(0.85, 0.84, 0.8), Color(0.75, 0.72, 0.62), Color(0.6, 0.6, 0.58)][rng.randi() % 3]
				if rng.randf() < 0.5:
					var pw := rng.randf_range(0.06, 0.16)
					var ph := rng.randf_range(0.05, 0.12)
					_shape(st, p, yaw, PackedVector2Array([Vector2(-pw, -ph), Vector2(pw, -ph * 0.8), Vector2(pw * 0.9, ph),
						Vector2(-pw * 0.7, ph * 0.9)]), paper)
				else:
					_crumple(st, p, rng.randf_range(0.025, 0.045), paper)
			elif roll < 0.8:
				var wrap: Color = [Color(0.1, 0.3, 0.75), Color(0.85, 0.2, 0.45), Color(0.9, 0.9, 0.9), Color(0.05, 0.05, 0.05),
					Color(0.9, 0.7, 0.1)][rng.randi() % 5]
				var outline := PackedVector2Array()
				var r := rng.randf_range(0.06, 0.16)
				for i in 7:
					var ang := TAU * i / 7.0
					outline.append(Vector2(cos(ang), sin(ang) * 0.6) * r * rng.randf_range(0.6, 1.0))
				_shape(st, p, yaw, outline, wrap)
			elif roll < 0.9:
				_shape(st, p, yaw, PackedVector2Array([Vector2(-0.016, -0.004), Vector2(0.0, -0.004), Vector2(0.0, 0.004),
					Vector2(-0.016, 0.004)]), Color(0.85, 0.5, 0.2))
				_shape(st, p, yaw, PackedVector2Array([Vector2(0.0, -0.004), Vector2(0.02, -0.004), Vector2(0.02, 0.004),
					Vector2(0.0, 0.004)]), Color(0.92, 0.92, 0.9))
			else:
				var cap := PackedVector2Array()
				for i in 8:
					cap.append(Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * 0.014)
				_shape(st, p + Vector3(0, 0.002, 0), 0.0, cap, [Color(0.75, 0.1, 0.1), Color(0.7, 0.7, 0.72)][rng.randi() % 2])


## A flat shape lying on the ground at `p`, turned by `yaw`.
static func _shape(st: SurfaceTool, p: Vector3, yaw: float, outline: PackedVector2Array, col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(outline)
	var bs := Basis(Vector3.UP, yaw)
	for i in range(0, tris.size(), 3):
		var q := []
		for j in 3:
			var v: Vector2 = outline[tris[i + j]]
			q.append(p + bs * Vector3(v.x, 0.0, v.y))
		_tri(st, q[0], q[1], q[2], Vector3.UP, col)


## A crumpled paper ball: a low, lumpy pyramid.
static func _crumple(st: SurfaceTool, p: Vector3, r: float, col: Color) -> void:
	var top := p + Vector3(0, r * 1.2, 0)
	var ring := []
	for i in 5:
		var ang := TAU * i / 5.0
		ring.append(p + Vector3(cos(ang) * r, r * 0.3, sin(ang) * r))
	for i in 5:
		var a2: Vector3 = ring[i]
		var b2: Vector3 = ring[(i + 1) % 5]
		var n := (b2 - a2).cross(top - a2).normalized()
		if n.dot((a2 + b2) * 0.5 - p) < 0.0:
			n = -n
		_tri(st, a2, b2, top, n, col.darkened(0.05 * i))
		var n2 := (a2 - p).normalized() + Vector3.DOWN * 0.3
		_tri(st, a2, b2, p + ((a2 + b2) * 0.5 - p) * 0.9 - Vector3(0, r * 0.3, 0), n2.normalized(), col.darkened(0.1))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3, col: Color) -> void:
	var pts := [a, c, b] if (b - a).cross(c - a).dot(n) > 0.0 else [a, b, c]
	for q: Vector3 in pts:
		_vert(st, q, n, col)


## Lengths of road between a and b that are not inside a junction (with `margin` past its edge).
static func _open_runs(a: float, b: float, margin: float) -> Array:
	var cuts := [a]
	for j: float in ROADS:
		var lo := j - HALF_W - margin
		var hi := j + HALF_W + margin
		if hi > a and lo < b:
			cuts.append(maxf(lo, a))
			cuts.append(minf(hi, b))
	cuts.append(b)
	var runs := []
	for i in range(0, cuts.size(), 2):
		if cuts[i + 1] - cuts[i] > 0.5:
			runs.append(Vector2(cuts[i], cuts[i + 1]))
	return runs


static var _uv := Vector2(MATTE.z, MATTE.w)   ## (−1, grain) while laying pavers (part_finish draws the blocks)


static func _vert(st: SurfaceTool, p: Vector3, n: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_uv(_uv)
	st.set_uv2(Vector2(MATTE.x, MATTE.y))
	st.set_normal(n)
	st.add_vertex(p)


## A quad (p0..p3 in order around it), front face toward `n`.
static func _quad(st: SurfaceTool, p: Array, n: Vector3, col: Color) -> void:
	var face := ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	var order := [0, 2, 1, 0, 3, 2] if face.dot(n) > 0.0 else [0, 1, 2, 0, 2, 3]
	for i in order:
		_vert(st, p[i], n, col)


static func _flat(st: SurfaceTool, w: Callable, s0: float, s1: float, c0: float, c1: float, col: Color, y := Y) -> void:
	_quad(st, [w.call(s0, c0, y), w.call(s1, c0, y), w.call(s1, c1, y), w.call(s0, c1, y)], Vector3.UP, col)


## A kerb stone: top, road face and the two ends (the pavement side is buried in the ground's level).
static func _box_top(st: SurfaceTool, w: Callable, s0: float, s1: float, c_in: float, c_out: float, y0: float,
		y1: float, col: Color, side: float) -> void:
	_quad(st, [w.call(s0, c_in, y1), w.call(s1, c_in, y1), w.call(s1, c_out, y1), w.call(s0, c_out, y1)], Vector3.UP, col)
	var road_n: Vector3 = (w.call(0.0, -side, 0.0) as Vector3) - (w.call(0.0, 0.0, 0.0) as Vector3)
	_quad(st, [w.call(s0, c_in, y0), w.call(s1, c_in, y0), w.call(s1, c_in, y1), w.call(s0, c_in, y1)], road_n, col.darkened(0.1))
	var back: Vector3 = (w.call(-1.0, 0.0, 0.0) as Vector3) - (w.call(0.0, 0.0, 0.0) as Vector3)
	_quad(st, [w.call(s0, c_in, y0), w.call(s0, c_out, y0), w.call(s0, c_out, y1), w.call(s0, c_in, y1)], back, col.darkened(0.15))
	_quad(st, [w.call(s1, c_in, y0), w.call(s1, c_out, y0), w.call(s1, c_out, y1), w.call(s1, c_in, y1)], -back, col.darkened(0.15))
	_quad(st, [w.call(s0, c_out, y0), w.call(s1, c_out, y0), w.call(s1, c_out, y1), w.call(s0, c_out, y1)], -road_n, col.darkened(0.2))


static var _meshes := {}


static func unit_mesh(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var k := PartKit.new(false)
	var iron := Color(0.16, 0.16, 0.17)
	if id == "manhole":
		k.annulus("cast", iron.darkened(0.2), Vector3(0, 0.006, 0), Vector3.UP, 0.33, 0.4, 0.012, 28)   # frame
		k.cyl("cast", iron, Vector3(0, 0.0, 0), Vector3(0, 0.01, 0), 0.325, -1.0, 28)
		k.torus("cast", iron.lightened(0.1), Vector3(0, 0.01, 0), Vector3.UP, 0.27, 0.008, 28, 4)
		k.torus("cast", iron.lightened(0.1), Vector3(0, 0.01, 0), Vector3.UP, 0.14, 0.008, 20, 4)
		for i in 4:
			var a := PI * 0.25 * i
			k.box("cast", iron.lightened(0.1), Vector3(0, 0.012, 0), Vector3(0.62, 0.008, 0.02), Basis(Vector3.UP, a))
		for r: float in [0.075, 0.205]:
			for i in 8:
				var a := TAU * (i + 0.5) / 8.0
				k.box("cast", iron.lightened(0.05), Vector3(cos(a) * r, 0.012, sin(a) * r), Vector3(0.03, 0.006, 0.03))
		for sx: float in [-0.22, 0.22]:
			k.cyl("rubber", Color(0.02, 0.02, 0.02), Vector3(sx, 0.009, 0.0), Vector3(sx, 0.0102, 0.0), 0.02, -1.0, 8)
	else:
		k.box("cast", iron.darkened(0.2), Vector3(0, 0.006, -0.42), Vector3(0.5, 0.012, 0.04))
		k.box("cast", iron.darkened(0.2), Vector3(0, 0.006, 0.42), Vector3(0.5, 0.012, 0.04))
		k.box("cast", iron.darkened(0.2), Vector3(-0.23, 0.006, 0), Vector3(0.04, 0.012, 0.8))
		k.box("cast", iron.darkened(0.2), Vector3(0.23, 0.006, 0), Vector3(0.04, 0.012, 0.8))
		k.box("rubber", Color(0.01, 0.01, 0.01), Vector3(0, 0.001, 0), Vector3(0.42, 0.002, 0.8))   # the dark drain
		for i in 9:
			k.box("cast", iron, Vector3(-0.18 + i * 0.045, 0.008, 0), Vector3(0.018, 0.012, 0.8))
	var tmp := Node3D.new()
	var mi: MeshInstance3D = k.commit(tmp, "U", FAR_M)[0]
	var mesh := mi.mesh as ArrayMesh
	tmp.free()
	_meshes[id] = mesh
	return mesh
