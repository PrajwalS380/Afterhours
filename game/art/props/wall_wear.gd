class_name WallWear
extends RefCounted
## Wear on the Harbour's outside walls at street level (realism pass, D-1221), merged into each sector's building mesh
## (no extra draw calls):
##   • a dark plinth band of damp and grime along the foot of every wall (broken at the doors);
##   • posters from StreetPrint's sheet (C-07, D-3009): pasted over older ones and over the marks of ones that are gone,
##     torn, washed out, a corner here and there curling off the wall; on a street's open end walls also a painted advert.
##     They are one extra surface (one draw) per block;
##   • damp, mossy patches low on the wall beside doors and at some corners (D-1554: they were red-brown paan stains,
##     true to the place, but beside a gunfight a red splash on a wall reads as blood, which the game never shows).
## Shapes 4–8 mm proud of the wall; looks only.

const GRIME := Color(0.09, 0.085, 0.075)
const MOSS := Color(0.1, 0.125, 0.07)


## `gaps`: for a shop-house, where its block's doors and windows are. `ends`: ShopFace.row_ends (which side walls show).
static func add(b: BuildingParts.Batch, bd: Dictionary, doors: Dictionary, rng: RandomNumberGenerator, gaps: Array = [],
		ends := {}) -> void:
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	var faces := [[Vector3(0, 0, d * 0.5), Vector3.BACK, Vector3.RIGHT, w], [Vector3(0, 0, -d * 0.5), Vector3.FORWARD, Vector3.LEFT, w],
		[Vector3(w * 0.5, 0, 0), Vector3.RIGHT, Vector3.FORWARD, d], [Vector3(-w * 0.5, 0, 0), Vector3.LEFT, Vector3.BACK, d]]
	var shop: bool = bd.get("shop", false) and bd.has("front")
	for f: Array in faces:
		var mid: Vector3 = c + (f[0] as Vector3)
		var n: Vector3 = f[1]
		var u: Vector3 = f[2]
		var length: float = f[3]
		var end_wall := false
		if shop and absf((bd.front as Vector3).dot(n)) < 0.5:   # a side wall: most are shared with the next house
			end_wall = ends.has(edge_key(mid))
			if not end_wall:
				continue
		var door := doors.has(Vector3i(mid.round()))
		var face := mid + n * (BuildingParts.FACE + 0.004)
		var sector: String = bd.get("group", bd.sector)   # shop rows draw in 100 m groups (D-1280)
		# Plinth band, broken at the door.
		var spans := [Vector2(-length * 0.5 - 0.15, length * 0.5 + 0.15)]
		if door:
			spans = [Vector2(-length * 0.5 - 0.15, -1.2), Vector2(1.2, length * 0.5 + 0.15)]
		for sp: Vector2 in spans:
			var top := rng.randf_range(0.25, 0.38)
			_quad(b, sector, face + u * sp.x, face + u * sp.y, face + u * sp.y + Vector3(0, top, 0),
				face + u * sp.x + Vector3(0, top * rng.randf_range(0.8, 1.2), 0), n, GRIME)
		if shop:
			_shop_paper(b, sector, face, u, n, length, gaps, end_wall, n.dot(bd.front) > 0.5, rng)
		else:
			# Shopfronts always carry some paper, other walls sometimes: a cluster on one side of the door.
			var room := length * 0.5 - 1.0 - 1.4
			if room > 0.4 and (door or rng.randf() < 0.4):
				var side := -1.0 if rng.randf() < 0.5 else 1.0
				_cluster(b, sector, face, u, n, side * (1.75 + rng.randf_range(0.0, room - 0.35)), minf(room, 1.5), rng)
		# Moss beside the door and at the odd corner.
		var stains := rng.randi_range(1, 3) if door else (1 if rng.randf() < 0.3 else 0)
		for i in stains:
			var t := (1.3 + rng.randf_range(0.0, 1.2)) * (-1.0 if rng.randf() < 0.5 else 1.0) if door \
				else (length * 0.5 - rng.randf_range(0.5, 1.2)) * (-1.0 if rng.randf() < 0.5 else 1.0)
			var at := face + u * t + Vector3(0, rng.randf_range(0.08, 0.6), 0) + n * 0.003
			_splat(b, sector, at, u, n, rng.randf_range(0.06, 0.17), MOSS.lightened(rng.randf_range(-0.1, 0.15)), rng)


static func _quad(b: BuildingParts.Batch, sector: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3,
		col: Color) -> void:
	b.tri(sector, p0, p1, p2, n, col)
	b.tri(sector, p0, p2, p3, n, col)


## The middle of a wall at the ground, to the nearest 10 cm.
static func edge_key(mid: Vector3) -> Vector2i:
	return Vector2i(roundi(mid.x * 10.0), roundi(mid.z * 10.0))


## Paper on a shop-house: in the free stretches between its doors and windows, and on an open end wall an advert or two
## or three clusters.
static func _shop_paper(b: BuildingParts.Batch, sector: String, face: Vector3, u: Vector3, n: Vector3, length: float,
		gaps: Array, end_wall: bool, front: bool, rng: RandomNumberGenerator) -> void:
	if end_wall:
		var clear := length * 0.5 - 1.35             # the meter board and the pipes stand beyond this (ShopFace._end_wall)
		if rng.randf() < 0.55:
			var w := 4.4
			var t := rng.randf_range(-0.5, 0.5)
			b.paper(sector, face + u * t + Vector3(0, 1.62, 0), u, n, Vector2(w, w * 0.5), StreetPrint.ad_uv(rng.randi() % StreetPrint.ADS),
				Color(rng.randf(), 0.6, 0.0))
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var from := w * 0.5 + 0.15 + side * t        # the advert's edge on that side
			if rng.randf() < 0.6 and clear - from > 0.45:
				_cluster(b, sector, face, u, n, side * (from + clear) * 0.5, minf(clear - from, 0.9), rng)
		else:
			for k in rng.randi_range(1, 2):
				_cluster(b, sector, face, u, n, rng.randf_range(0.8, maxf(0.8, clear - 0.8)) * (1.0 if k == 0 else -1.0), 1.6, rng)
		return
	if rng.randf() > (0.8 if front else 0.35):
		return
	# free stretches of the wall, 0.3 m clear of the corner pillars and of every door and window
	var cuts: Array[Vector2] = []
	if front:                                        # the meter box hangs at this end (ShopFace)
		cuts.append(Vector2(-length * 0.5, -length * 0.5 + 0.9))
	for g: Vector3 in gaps:
		var d := g - face
		if absf(d.dot(n)) < 0.5 and absf(d.dot(u)) < length * 0.5:
			cuts.append(Vector2(d.dot(u) - 1.32, d.dot(u) + 1.32))
	cuts.sort()
	var from := -length * 0.5 + 0.3
	var best := Vector2.ZERO
	for c in cuts + [Vector2(length * 0.5 - 0.3, INF)]:
		if c.x - from > best.y - best.x:
			best = Vector2(from, c.x)
		from = maxf(from, c.y)
	if best.y - best.x > 0.4:
		_cluster(b, sector, face, u, n, (best.x + best.y) * 0.5, best.y - best.x, rng)


## Two to five sheets around `t` metres along the wall within `room` metres: what is left of old ones first, then the
## newer ones over them. Never the same sheet twice in one cluster.
static func _cluster(b: BuildingParts.Batch, sector: String, face: Vector3, u: Vector3, n: Vector3, t: float, room: float,
		rng: RandomNumberGenerator) -> void:
	var first := rng.randi() % StreetPrint.POSTERS
	var step: int = [1, 3, 7, 9][rng.randi() % 4]
	var count := clampi(int(room / 0.36) + rng.randi_range(0, 1), 1, 5)
	var lift := 0.0
	for k in 1 + int(room > 0.9):
		var w := minf(rng.randf_range(0.35, 0.6), room)
		var at := face + u * (t + rng.randf_range(-0.5, 0.5) * (room - w)) + Vector3(0, rng.randf_range(1.2, 1.75), 0)
		b.paper(sector, at, u, n, Vector2(w, w * 1.25), Rect2(), Color(rng.randf(), 0.35, 0.0))
	for k in count:
		var i := (first + k * step) % StreetPrint.POSTERS
		var size := StreetPrint.poster_size(i) * rng.randf_range(0.92, 1.05)
		if size.x > room:
			size *= room / size.x
		var span := room - size.x
		var x := t + (span * ((k + 0.5) / count - 0.5) if count > 1 else 0.0) + rng.randf_range(-0.06, 0.06)
		var y := rng.randf_range(1.25, 1.72)
		lift += 0.0015
		var tilt := rng.randf_range(-0.05, 0.05)
		var along := (u + Vector3.UP * tilt).normalized()
		var torn := maxf(0.0, rng.randf_range(-0.25, 0.75))
		var corner := rng.randi() % 4
		var curl := rng.randf_range(0.04, 0.09) if torn < 0.12 and rng.randf() < 0.6 else 0.0
		var at := face + u * x + Vector3(0, y, 0) + n * lift
		if curl > 0.0:                                   # the shade behind the corner that has come away
			var c := Vector2(0.5 if corner in [1, 2] else -0.5, 0.5 if corner < 2 else -0.5) * size * 0.72
			b.paper(sector, at + u * c.x + Vector3(0, c.y - 0.02, 0) - n * 0.001, u, n, size * 0.42, Rect2(), Color(0, 0.9, 0))
		b.paper(sector, at, along, n, size, StreetPrint.poster_uv(i), Color(rng.randf(), 0.0, torn), curl, corner)


static func _splat(b: BuildingParts.Batch, sector: String, at: Vector3, u: Vector3, n: Vector3, r: float, col: Color,
		rng: RandomNumberGenerator) -> void:
	var outline := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		var rr := r * (rng.randf_range(0.55, 1.0) if i % 2 == 0 else rng.randf_range(0.3, 0.6))
		outline.append(Vector2(cos(a) * rr, sin(a) * rr * 0.8 - (0.4 * r if sin(a) < -0.5 else 0.0)))   # it runs down
	_poly(b, sector, at, u, n, outline, col)


static func _poly(b: BuildingParts.Batch, sector: String, at: Vector3, u: Vector3, n: Vector3, outline: PackedVector2Array,
		col: Color) -> void:
	var tris := Geometry2D.triangulate_polygon(outline)
	for i in range(0, tris.size(), 3):
		var p := []
		for j in 3:
			var q: Vector2 = outline[tris[i + j]]
			p.append(at + u * q.x + Vector3.UP * q.y)
		b.tri(sector, p[0], p[1], p[2], n, col)
