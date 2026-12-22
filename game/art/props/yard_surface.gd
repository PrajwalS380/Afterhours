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
	"oil": Vector2(0.0, 0.12), "track": Vector2(0.0, 0.3), "weed": Vector2(0.0, 0.85), "glass": Vector2(0.0, 0.05)}
const Y_WASTE := 0.009
## D-1475: how much is dropped on each sector's open ground, and how far out from its centre.
const WASTE := {"market": [380, 40.0], "nightclub": [240, 45.0], "fish_market": [220, 60.0], "warehouses": [160, 70.0],
	"containers": [160, 70.0], "apartments": [150, 60.0], "metro": [150, 60.0], "rooftops": [120, 60.0]}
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
		_waste(put, id, c, near, rng)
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


## What people leave on the ground (D-1475), by sector, flat on the slabs (no draw calls of its own: it goes into the
## quarter meshes): everywhere paper scraps and crumpled balls, plastic wrappers, bottle caps, cigarette ends, dead
## leaves; the Market Square's ring of stalls drops banana leaves, cabbage leaves, onion skins, marigold petals,
## flattened cardboard and broken crate slats; the Nightclub's car park plastic cups, flyers and broken glass; the
## Fish Market blue net scraps, polystyrene crumbs and rubber bands; the truck yards cut packing straps, splinters
## and rope ends.
static func _waste(put: Callable, id: String, c: Vector3, near: Array, rng: RandomNumberGenerator) -> void:
	var spec: Array = WASTE.get(id, [100, 60.0])
	var n: int = spec[0]
	var reach: float = spec[1]
	for i in n:
		var p := Vector3.ZERO
		if id == "market" and i % 3 != 0:      # thick round the stalls (a ring 32 m out)
			var a := rng.randf_range(0.0, TAU)
			var r := 32.0 + rng.randf_range(-4.0, 5.0)
			p = c + Vector3(cos(a) * r, 0.0, sin(a) * r)
		else:
			p = c + Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
		if _hits(Rect2(p.x - 0.4, p.z - 0.4, 0.8, 0.8), near):
			continue
		p.y = Y_WASTE + rng.randf_range(0.0, 0.002)
		var yaw := rng.randf_range(0.0, TAU)
		var roll := rng.randf()
		match id:
			"market":
				if roll < 0.2:
					_banana_leaf(put, p, yaw, rng)
				elif roll < 0.35:
					_shape(put, p, yaw, _round(0.07, 0.9, rng), Color(0.13, 0.22, 0.06).darkened(rng.randf_range(0.0, 0.3)), "weed")
				elif roll < 0.47:
					for k in 3:
						_shape(put, p + Vector3(rng.randf_range(-0.08, 0.08), 0.0002 * k, rng.randf_range(-0.08, 0.08)),
							rng.randf_range(0.0, TAU), _round(0.02, 0.5, rng), Color(0.38, 0.22, 0.1), "dust")
				elif roll < 0.58:
					for k in 6:
						_shape(put, p + Vector3(rng.randf_range(-0.12, 0.12), 0.0002 * k, rng.randf_range(-0.12, 0.12)),
							rng.randf_range(0.0, TAU), _round(0.012, 0.7, rng), Color(0.75, 0.32, 0.02), "weed")
				elif roll < 0.68:
					var w := rng.randf_range(0.25, 0.5)
					var h := rng.randf_range(0.2, 0.4)
					_shape(put, p, yaw, PackedVector2Array([Vector2(-w, -h), Vector2(w, -h * 0.9), Vector2(w * 0.95, h),
						Vector2(-w, h * 0.95)]), Color(0.22, 0.15, 0.08), "dust")
					_shape(put, p + Vector3(0, 0.0005, 0), yaw, PackedVector2Array([Vector2(-w, -0.01), Vector2(w, -0.01),
						Vector2(w, 0.01), Vector2(-w, 0.01)]), Color(0.15, 0.1, 0.05), "dust")   # the fold
				elif roll < 0.78:   # slats off a broken crate: lying apart, roughly the same way, a nail at each end
					var side := Vector3(-sin(yaw), 0.0, cos(yaw))
					for k in 2:
						var l := rng.randf_range(0.12, 0.26)
						var q := p + side * (k * rng.randf_range(0.12, 0.3)) + Vector3(0, 0.0004 * k, 0)
						var turn := yaw + rng.randf_range(-0.25, 0.25)
						_shape(put, q, turn, PackedVector2Array([Vector2(-l, -0.028), Vector2(l, -0.028), Vector2(l * 0.94, 0.028),
							Vector2(-l, 0.028)]), Color(0.25, 0.17, 0.09).darkened(rng.randf_range(0.0, 0.25)), "dust")
						for e: float in [-1.0, 1.0]:
							var nail := q + Basis(Vector3.UP, turn) * Vector3(e * (l - 0.03), 0.0003, 0.0)
							_shape(put, nail, 0.0, _round(0.005, 1.0, rng), Color(0.1, 0.09, 0.08), "track")
				else:
					_litter_bit(put, p, yaw, roll, rng)
			"nightclub":
				if roll < 0.2:
					_shape(put, p, yaw, _round(0.04, 1.0, rng), Color(0.6, 0.6, 0.62), "dust")          # a crushed cup
					_shape(put, p + Vector3(0, 0.0005, 0), yaw, _round(0.028, 1.0, rng), Color(0.42, 0.42, 0.44), "dust")
				elif roll < 0.35:
					var fc: Color = [Color(0.6, 0.05, 0.3), Color(0.05, 0.3, 0.55), Color(0.65, 0.5, 0.05)][rng.randi() % 3]
					_shape(put, p, yaw, PackedVector2Array([Vector2(-0.07, -0.1), Vector2(0.07, -0.1), Vector2(0.07, 0.1),
						Vector2(-0.07, 0.1)]), fc, "dust")
				elif roll < 0.5:
					for k in rng.randi_range(4, 8):
						var q := p + Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.15, 0.15))
						var g := rng.randf_range(0.008, 0.02)
						_shape(put, q, rng.randf_range(0.0, TAU), PackedVector2Array([Vector2(0, g), Vector2(g * 0.8, -g * 0.6),
							Vector2(-g * 0.7, -g * 0.4)]), Color(0.3, 0.42, 0.32), "glass")
				elif roll < 0.75:
					for k in rng.randi_range(2, 5):                                                     # cigarette ends
						var q := p + Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
						_litter_bit(put, q, rng.randf_range(0.0, TAU), 0.85, rng)
				else:
					_litter_bit(put, p, yaw, roll, rng)
			"fish_market":
				if roll < 0.25:
					for k in 4:
						var q := p + Vector3(rng.randf_range(-0.12, 0.12), 0.0003 * k, rng.randf_range(-0.12, 0.12))
						_strip_at(put, q, rng.randf_range(0.0, TAU), rng.randf_range(0.08, 0.2), 0.004, Color(0.05, 0.18, 0.4))
				elif roll < 0.45:
					for k in rng.randi_range(3, 7):
						var q := p + Vector3(rng.randf_range(-0.1, 0.1), 0.0, rng.randf_range(-0.1, 0.1))
						_shape(put, q, rng.randf_range(0.0, TAU), _round(0.012, 0.8, rng), Color(0.55, 0.56, 0.55), "dust")
				elif roll < 0.6:
					_shape(put, p, yaw, _ring(0.025, 0.003), Color(0.45, 0.12, 0.1), "dust")
				else:
					_litter_bit(put, p, yaw, roll, rng)
			"warehouses", "containers":
				if roll < 0.3:
					var sc: Color = [Color(0.05, 0.12, 0.35), Color(0.5, 0.38, 0.02), Color(0.06, 0.06, 0.06)][rng.randi() % 3]
					var l := rng.randf_range(0.4, 1.1)
					var bend := rng.randf_range(-0.4, 0.4)
					var a := p
					for k in 4:                                                                       # a cut strap, curling
						var b := a + Vector3(cos(yaw + bend * k), 0.0, sin(yaw + bend * k)) * l * 0.25
						_strip(put, a, b, 0.008, sc, "dust")
						a = b
				elif roll < 0.5:
					for k in rng.randi_range(2, 4):
						var q := p + Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
						_strip_at(put, q, rng.randf_range(0.0, TAU), rng.randf_range(0.05, 0.18), 0.008, Color(0.28, 0.2, 0.11))
				elif roll < 0.6:
					_strip_at(put, p, yaw, rng.randf_range(0.15, 0.35), 0.006, Color(0.34, 0.3, 0.2))     # rope end
				else:
					_litter_bit(put, p, yaw, roll, rng)
			_:
				_litter_bit(put, p, yaw, roll, rng)


## One piece of everyday litter, picked by `roll`.
static func _litter_bit(put: Callable, p: Vector3, yaw: float, roll: float, rng: RandomNumberGenerator) -> void:
	var r := fmod(roll * 7.31, 1.0)
	if r < 0.3:
		var paper: Color = [Color(0.45, 0.44, 0.42), Color(0.38, 0.35, 0.28), Color(0.3, 0.3, 0.29)][rng.randi() % 3]
		var pw := rng.randf_range(0.05, 0.14)
		var ph := rng.randf_range(0.04, 0.1)
		_shape(put, p, yaw, PackedVector2Array([Vector2(-pw, -ph), Vector2(pw, -ph * 0.8), Vector2(pw * 0.9, ph),
			Vector2(-pw * 0.7, ph * 0.9)]), paper, "dust")
	elif r < 0.5:
		var wrap: Color = [Color(0.06, 0.16, 0.45), Color(0.5, 0.1, 0.25), Color(0.45, 0.45, 0.45), Color(0.5, 0.38, 0.05)][rng.randi() % 4]
		_shape(put, p, yaw, _round(rng.randf_range(0.05, 0.12), 0.6, rng), wrap, "oil")
	elif r < 0.65:
		_shape(put, p, 0.0, _round(0.013, 1.0, rng), [Color(0.45, 0.06, 0.05), Color(0.4, 0.4, 0.42)][rng.randi() % 2], "track")
	elif r < 0.85:
		_shape(put, p, yaw, PackedVector2Array([Vector2(-0.016, -0.004), Vector2(0.0, -0.004), Vector2(0.0, 0.004),
			Vector2(-0.016, 0.004)]), Color(0.5, 0.28, 0.1), "dust")
		_shape(put, p, yaw, PackedVector2Array([Vector2(0.0, -0.004), Vector2(0.02, -0.004), Vector2(0.02, 0.004),
			Vector2(0.0, 0.004)]), Color(0.55, 0.55, 0.53), "dust")
	else:
		for k in rng.randi_range(2, 4):
			var leaf := Color(0.2, 0.13, 0.05).lerp(Color(0.14, 0.17, 0.05), rng.randf())
			var l := rng.randf_range(0.04, 0.08)
			_shape(put, p + Vector3(rng.randf_range(-0.1, 0.1), 0.0003 * k, rng.randf_range(-0.1, 0.1)), rng.randf_range(0.0, TAU),
				PackedVector2Array([Vector2(-l, 0), Vector2(0, l * 0.35), Vector2(l, 0), Vector2(0, -l * 0.35)]), leaf, "weed")


## A banana leaf thrown down at a stall: a long blade torn into strips along its ribs, the midrib paler.
static func _banana_leaf(put: Callable, p: Vector3, yaw: float, rng: RandomNumberGenerator) -> void:
	var l := rng.randf_range(0.45, 0.8)
	var w := l * 0.22
	var green := Color(0.1, 0.2, 0.05).darkened(rng.randf_range(0.0, 0.35))
	var tears := rng.randi_range(2, 4)
	for t in tears:                                    # the blade, torn across into separate strips
		var x0 := -l * 0.5 + l * t / tears + 0.01
		var x1 := -l * 0.5 + l * (t + 1) / tears - 0.01
		for side: float in [-1.0, 1.0]:
			var taper0 := 1.0 - pow(absf(x0 / (l * 0.5)), 3.0)
			var taper1 := 1.0 - pow(absf(x1 / (l * 0.5)), 3.0)
			_shape(put, p, yaw, PackedVector2Array([Vector2(x0, 0.006 * side), Vector2(x1, 0.006 * side),
				Vector2(x1, w * taper1 * side), Vector2(x0, w * taper0 * side)]), green.lightened(0.04 * t), "weed")
	_shape(put, p + Vector3(0, 0.0006, 0), yaw, PackedVector2Array([Vector2(-l * 0.5, -0.008), Vector2(l * 0.5, -0.004),
		Vector2(l * 0.5, 0.004), Vector2(-l * 0.5, 0.008)]), Color(0.28, 0.3, 0.12), "weed")


## A flat polygon on the ground at `p`, turned by `yaw`.
static func _shape(put: Callable, p: Vector3, yaw: float, outline: PackedVector2Array, col: Color, kind: String) -> void:
	var tris := Geometry2D.triangulate_polygon(outline)
	if tris.is_empty():
		return
	var st: SurfaceTool = put.call(p)
	var bs := Basis(Vector3.UP, yaw)
	for i in range(0, tris.size(), 3):
		var q := []
		for j in 3:
			var v: Vector2 = outline[tris[i + j]]
			q.append(p + bs * Vector3(v.x, 0.0, v.y))
		var tri := [q[0], q[2], q[1]] if ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[2] as Vector3) - (q[0] as Vector3)).y > 0.0 else q
		for v: Vector3 in tri:
			_vert(st, v, Vector3.UP, col, kind)


## A ragged round outline `r` across, squashed to `squash` one way.
static func _round(r: float, squash: float, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		var ang := TAU * i / 8.0
		out.append(Vector2(cos(ang), sin(ang) * squash) * r * rng.randf_range(0.7, 1.0))
	return out


## A thin flat ring (a rubber band), outer radius `r`, band `t` wide, as one closed outline with a slit.
static func _ring(r: float, t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 11:
		var ang := 0.1 + (TAU - 0.2) * i / 10.0
		out.append(Vector2(cos(ang), sin(ang)) * r)
	for i in 11:
		var ang := TAU - 0.1 - (TAU - 0.2) * i / 10.0
		out.append(Vector2(cos(ang), sin(ang)) * (r - t))
	return out


## A short flat strip centred at `p`, `l` long and `hw` half wide, turned by `yaw`.
static func _strip_at(put: Callable, p: Vector3, yaw: float, l: float, hw: float, col: Color) -> void:
	var d := Vector3(cos(yaw), 0.0, sin(yaw)) * l * 0.5
	_strip(put, p - d, p + d, hw, col, "dust")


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
