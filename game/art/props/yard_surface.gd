class_name YardSurface
extends RefCounted
## The ground inside each sector, part by part (realism pass, D-1334). Until now everything between the roads was
## one flat sheet of wet ground that mirrored every lamp, so a yard or a square read as an empty black lake.
## What is laid on it now, as an Indian port district's open ground would show it:
##   • cast-concrete slabs: a 6 m grid of dark expansion joints, a few slabs a shade off where they were re-poured;
##   • dry, dusty patches (matte, a little lighter) where the ground is higher and the water ran off;
##   • oil stains (dark and glossy) and, in the warehouse and container yards, the tyre tracks of the trucks;
##   • weeds: a strip of moss and grass at the foot of every wall, with tufts standing in it.
## Looks only: everything is flat on the ground or a few centimetres of grass; nothing collides, so people, cars,
## bots and the game server are unaffected. Kept off every building's floor (the footprints are cut out). One merged
## mesh per quarter-sector (one draw call each), drawn within FAR_M. Medium/High only. The Docks keep their own quay.

const FAR_M := 95.0
const SLAB := 6.0                     ## the slab grid
const GRID := {"market": 3.0}         ## the square is paved in smaller flags
const EDGE := 86.0                    ## open ground runs this far from the sector's centre (shop rows and pavement beyond)
const Y_JOINT := 0.006
const Y_PATCH := 0.004
const Y_STAIN := 0.007
const Y_WEED := 0.008
const JOINT := Color(0.008, 0.008, 0.009)     ## wet joints: dark breaks across the reflections
const DUST := Color(0.075, 0.071, 0.065)      ## damp: these parts are not lit by the wet-ground shader
const REPOUR := Color(0.048, 0.048, 0.047)
const OIL := Color(0.02, 0.02, 0.024)
const TRACK := Color(0.03, 0.029, 0.028)
const MOSS := Color(0.07, 0.09, 0.035)
const GRASS := Color(0.12, 0.17, 0.05)
const DRY_GRASS := Color(0.2, 0.18, 0.09)
## [metallic, roughness] per kind: the high ground drains (less shine), oil and tracks shine, the joints are dull.
const FINISH := {"joint": Vector2(0.0, 0.35), "dust": Vector2(0.0, 0.7), "repour": Vector2(0.0, 0.45),
	"oil": Vector2(0.0, 0.12), "track": Vector2(0.0, 0.3), "weed": Vector2(0.0, 0.85)}
const SKIP := ["docks"]               ## the Docks' quay has its own ground (DocksDressing)
const TRUCK_YARDS := ["warehouses", "containers"]


## `sectors`: {id: centre}. `blocked`: footprints (Rect2 in x, z) to keep clear, e.g. buildings and shop rows.
## `walls`: building footprints whose feet get weeds. Returns the nodes added.
static func add(root: Node3D, sectors: Dictionary, blocked: Array, walls: Array) -> Array:
	var added := []
	var ids: Array = sectors.keys()
	ids.sort()
	for id: String in ids:
		if id in SKIP:
			continue
		var c: Vector3 = sectors[id]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(id) & 0x7fffffff
		var area := Rect2(c.x - EDGE, c.z - EDGE, EDGE * 2.0, EDGE * 2.0)
		var near: Array = []
		for r: Rect2 in blocked:
			if r.intersects(area.grow(1.0)):
				near.append(r.grow(0.15))
		var quarters := {}
		var put := func(p: Vector3) -> SurfaceTool:
			var key := Vector2i(1 if p.x >= c.x else 0, 1 if p.z >= c.z else 0)
			if not quarters.has(key):
				var s := SurfaceTool.new()
				s.begin(Mesh.PRIMITIVE_TRIANGLES)
				quarters[key] = s
			return quarters[key]
		_joints(put, area, near, rng, float(GRID.get(id, SLAB)))
		_patches(put, area, near, rng, id in TRUCK_YARDS)
		if id in TRUCK_YARDS:
			_tracks(put, area, near, rng)
		for r: Rect2 in walls:
			if area.has_point(r.get_center()):
				_weeds(put, r, near, rng)
		var keys := quarters.keys()
		keys.sort()
		for key: Vector2i in keys:
			var centre := Vector3(c.x + (key.x - 0.5) * EDGE, 0.0, c.z + (key.y - 0.5) * EDGE)
			var st: SurfaceTool = quarters[key]
			var mesh := st.commit()
			var mi := MeshInstance3D.new()
			mi.name = "Yard_%s_%d%d" % [id, key.x, key.y]
			mi.mesh = _moved(mesh, -centre)
			mi.position = centre
			mi.material_override = PartKit.shared("solid")
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = FAR_M
			mi.visibility_range_end_margin = 10.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			root.add_child(mi)
			added.append(mi)
	return added


## The slab joints: lines every SLAB metres both ways, cut around everything blocked; a few re-poured slabs.
static func _joints(put: Callable, area: Rect2, near: Array, rng: RandomNumberGenerator, slab: float) -> void:
	var hw := 0.022
	var first_x := ceilf(area.position.x / slab) * slab
	var first_z := ceilf(area.position.y / slab) * slab
	var x := first_x
	while x < area.end.x:
		for run: Vector2 in _free_runs(area.position.y, area.end.y, x, hw, near, false):
			_strip(put, Vector3(x, Y_JOINT, run.x), Vector3(x, Y_JOINT, run.y), hw, JOINT, "joint")
		x += slab
	var z := first_z
	while z < area.end.y:
		for run: Vector2 in _free_runs(area.position.x, area.end.x, z, hw, near, true):
			_strip(put, Vector3(run.x, Y_JOINT, z), Vector3(run.y, Y_JOINT, z), hw, JOINT, "joint")
		z += slab
	for i in 26:   # re-poured slabs: one whole slab a shade darker and smoother than its neighbours
		var sx := first_x + slab * rng.randi_range(0, int(area.size.x / slab) - 2)
		var sz := first_z + slab * rng.randi_range(0, int(area.size.y / slab) - 2)
		var r := Rect2(sx + hw, sz + hw, slab - hw * 2.0, slab - hw * 2.0)
		if _hits(r, near):
			continue
		var col := REPOUR.lerp(DUST, rng.randf_range(0.0, 0.35))
		_quad(put, [Vector3(r.position.x, Y_PATCH, r.position.y), Vector3(r.end.x, Y_PATCH, r.position.y),
			Vector3(r.end.x, Y_PATCH, r.end.y), Vector3(r.position.x, Y_PATCH, r.end.y)], col, "repour")


## Dry dusty patches and oil stains, as lumpy flat blobs in the open.
static func _patches(put: Callable, area: Rect2, near: Array, rng: RandomNumberGenerator, yard: bool) -> void:
	for i in 34:
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), Y_PATCH + 0.0005 * (i % 3), rng.randf_range(area.position.y, area.end.y))
		var r := rng.randf_range(2.5, 7.5)
		if _hits(Rect2(p.x - r, p.z - r, r * 2.0, r * 2.0), near):
			continue
		_blob(put, p, r, rng.randf_range(0.45, 0.8), rng, DUST.darkened(rng.randf_range(0.0, 0.25)), "dust")
	for i in (40 if yard else 18):
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), Y_STAIN, rng.randf_range(area.position.y, area.end.y))
		var r := rng.randf_range(0.25, 0.9)
		if _hits(Rect2(p.x - r, p.z - r, r * 2.0, r * 2.0), near):
			continue
		_blob(put, p, r, rng.randf_range(0.5, 0.9), rng, OIL, "oil")
		if rng.randf() < 0.5:   # drips beside the main stain
			for k in rng.randi_range(2, 4):
				var q := p + Vector3(rng.randf_range(-1.2, 1.2), 0.0002, rng.randf_range(-1.2, 1.2)) * r * 1.4
				_blob(put, q, r * rng.randf_range(0.08, 0.2), 0.7, rng, OIL, "oil")


## Truck tyre tracks: pairs of glossy dark bands on gentle curves across the yard, broken where something stands.
static func _tracks(put: Callable, area: Rect2, near: Array, rng: RandomNumberGenerator) -> void:
	for t in 5:
		var start := Vector2(rng.randf_range(area.position.x + 10.0, area.end.x - 10.0), rng.randf_range(area.position.y + 10.0, area.end.y - 10.0))
		var heading := rng.randf_range(0.0, TAU)
		var turn := rng.randf_range(-0.012, 0.012)
		var gauge := 1.9
		var prev := start
		for s in 70:
			heading += turn
			var dir := Vector2(cos(heading), sin(heading))
			var next := prev + dir * 1.0
			if not area.has_point(next):
				break
			var side := Vector2(-dir.y, dir.x) * gauge * 0.5
			for k: float in [-1.0, 1.0]:
				var a := prev + side * k
				var b := next + side * k
				if _hits(Rect2(minf(a.x, b.x) - 0.2, minf(a.y, b.y) - 0.2, absf(b.x - a.x) + 0.4, absf(b.y - a.y) + 0.4), near):
					continue
				var fade := clampf(1.0 - absf(float(s) - 35.0) / 40.0, 0.0, 1.0)
				_strip(put, Vector3(a.x, Y_STAIN - 0.001, a.y), Vector3(b.x, Y_STAIN - 0.001, b.y), 0.13,
					TRACK.lerp(DUST.darkened(0.5), 1.0 - fade), "track")
			prev = next


## Weeds at the foot of a wall: a broken mossy strip round the footprint, with tufts of grass standing in it.
static func _weeds(put: Callable, r: Rect2, near: Array, rng: RandomNumberGenerator) -> void:
	var o := r.grow(0.02)
	var sides := [[Vector2(o.position.x, o.position.y), Vector2(o.end.x, o.position.y), Vector2(0, -1)],
		[Vector2(o.end.x, o.position.y), Vector2(o.end.x, o.end.y), Vector2(1, 0)],
		[Vector2(o.end.x, o.end.y), Vector2(o.position.x, o.end.y), Vector2(0, 1)],
		[Vector2(o.position.x, o.end.y), Vector2(o.position.x, o.position.y), Vector2(-1, 0)]]
	for sd: Array in sides:
		var a: Vector2 = sd[0]
		var b: Vector2 = sd[1]
		var out: Vector2 = sd[2]
		var length := a.distance_to(b)
		var dir := (b - a) / length
		var s := rng.randf_range(0.0, 2.0)
		while s < length - 0.5:
			var run := rng.randf_range(0.8, 3.5)
			var e := minf(s + run, length - 0.2)
			var depth := rng.randf_range(0.12, 0.32)
			var p0 := a + dir * s
			var p1 := a + dir * e
			var mid := (p0 + p1) * 0.5 + out * depth
			if not _hits(Rect2(minf(p0.x, p1.x) - 0.05, minf(p0.y, p1.y) - 0.05, absf(p1.x - p0.x) + 0.1, absf(p1.y - p0.y) + 0.1).expand(mid), _others(near, r)):
				var col := MOSS.lerp(DRY_GRASS, rng.randf_range(0.0, 0.6)).darkened(rng.randf_range(0.0, 0.3))
				_quad(put, [Vector3(p0.x, Y_WEED, p0.y), Vector3(p1.x, Y_WEED, p1.y),
					Vector3(p1.x + out.x * depth * 0.6, Y_WEED, p1.y + out.y * depth * 0.6),
					Vector3(p0.x + out.x * depth, Y_WEED, p0.y + out.y * depth)], col, "weed")
				var tufts := int((e - s) * rng.randf_range(0.6, 1.6))
				for k in tufts:
					var q := a + dir * rng.randf_range(s, e) + out * rng.randf_range(0.03, depth * 0.8)
					_tuft(put, Vector3(q.x, 0.0, q.y), rng)
			s = e + rng.randf_range(0.6, 4.0)


## A tuft of grass: a few thin blades leaning out, both faces drawn.
static func _tuft(put: Callable, p: Vector3, rng: RandomNumberGenerator) -> void:
	var blades := rng.randi_range(3, 6)
	var base_col := GRASS.lerp(DRY_GRASS, rng.randf_range(0.0, 0.7))
	for i in blades:
		var ang := rng.randf_range(0.0, TAU)
		var lean := Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(0.02, 0.07)
		var h := rng.randf_range(0.06, 0.2)
		var w := Vector3(-sin(ang), 0, cos(ang)) * rng.randf_range(0.006, 0.012)
		var foot := p + Vector3(rng.randf_range(-0.03, 0.03), 0.0, rng.randf_range(-0.03, 0.03))
		var tip := foot + lean + Vector3(0, h, 0)
		var n := (w.cross(tip - foot)).normalized()
		var col := base_col.darkened(rng.randf_range(0.0, 0.35))
		var st: SurfaceTool = put.call(foot)
		for face: float in [1.0, -1.0]:
			var pts := [foot - w, foot + w, tip] if face > 0.0 else [foot + w, foot - w, tip]
			for q: Vector3 in pts:
				_vert(st, q, n * face, col.lightened(0.15) if q == tip else col, "weed")


## A flat irregular blob: `r` across, squashed by `squash` along a random direction.
static func _blob(put: Callable, p: Vector3, r: float, squash: float, rng: RandomNumberGenerator, col: Color, kind: String) -> void:
	var st: SurfaceTool = put.call(p)
	var n := 11
	var yaw := rng.randf_range(0.0, TAU)
	var pts: Array[Vector3] = []
	for i in n:
		var ang := TAU * i / n
		var k := r * rng.randf_range(0.6, 1.0)
		var v := Vector2(cos(ang) * k, sin(ang) * k * squash).rotated(yaw)
		pts.append(p + Vector3(v.x, 0.0, v.y))
	var mid_col := col.darkened(0.06) if kind == "oil" else col
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var tri := [p, b, a] if (b - p).cross(a - p).y > 0.0 else [p, a, b]
		for q: Vector3 in tri:
			_vert(st, q, Vector3.UP, mid_col if q == p else col, kind)


## A flat band from a to b, `hw` half wide, lying on the ground.
static func _strip(put: Callable, a: Vector3, b: Vector3, hw: float, col: Color, kind: String) -> void:
	var d := b - a
	d.y = 0.0
	if d.length() < 0.01:
		return
	var s := Vector3(-d.z, 0.0, d.x).normalized() * hw
	_quad(put, [a - s, b - s, b + s, a + s], col, kind)


static func _quad(put: Callable, p: Array, col: Color, kind: String) -> void:
	var st: SurfaceTool = put.call(((p[0] as Vector3) + (p[2] as Vector3)) * 0.5)
	var face := ((p[1] as Vector3) - (p[0] as Vector3)).cross((p[2] as Vector3) - (p[0] as Vector3))
	var order := [0, 2, 1, 0, 3, 2] if face.y > 0.0 else [0, 1, 2, 0, 2, 3]
	for i in order:
		_vert(st, p[i], Vector3.UP, col, kind)


static func _vert(st: SurfaceTool, p: Vector3, n: Vector3, col: Color, kind: String) -> void:
	var f: Vector2 = FINISH[kind]
	st.set_color(col)
	st.set_uv(Vector2(0.0, 0.3))          # no clear coat, a little grain (PartKit finish)
	st.set_uv2(f)
	st.set_normal(n)
	st.add_vertex(p)


## Spans of [lo, hi] along a line (at `fixed` across it, `hw` half wide) that miss every blocked rect.
static func _free_runs(lo: float, hi: float, fixed: float, hw: float, near: Array, along_x: bool) -> Array:
	var cuts: Array[Vector2] = []
	for r: Rect2 in near:
		var a0 := r.position.y if along_x else r.position.x
		var a1 := r.end.y if along_x else r.end.x
		if fixed + hw < a0 or fixed - hw > a1:
			continue
		cuts.append(Vector2(r.position.x, r.end.x) if along_x else Vector2(r.position.y, r.end.y))
	cuts.sort_custom(func(u: Vector2, v: Vector2) -> bool: return u.x < v.x)
	var runs := []
	var at := lo
	for cut: Vector2 in cuts:
		if cut.x > at + 0.3:
			runs.append(Vector2(at, minf(cut.x, hi)))
		at = maxf(at, cut.y)
		if at >= hi:
			break
	if hi - at > 0.3:
		runs.append(Vector2(at, hi))
	return runs


static func _hits(r: Rect2, near: Array) -> bool:
	for b: Rect2 in near:
		if b.intersects(r):
			return true
	return false


static func _others(near: Array, own: Rect2) -> Array:
	var out := []
	for b: Rect2 in near:
		if not b.grow(-0.15).is_equal_approx(own):
			out.append(b)
	return out


static func _moved(mesh: ArrayMesh, by: Vector3) -> ArrayMesh:
	if mesh.get_surface_count() == 0:
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i] += by
	arrays[Mesh.ARRAY_VERTEX] = verts
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
