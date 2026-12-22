class_name WallWear
extends RefCounted
## Wear on the Harbour's outside walls at street level (realism pass, D-1221), merged into each sector's building mesh
## (no extra draw calls):
##   • a dark plinth band of damp and grime along the foot of every wall (broken at the doors);
##   • torn paper posters, layered, with abstract printed blocks (no text, no brands), on shopfronts and some walls;
##   • damp, mossy patches low on the wall beside doors and at some corners (D-1554: they were red-brown paan stains,
##     true to the place, but beside a gunfight a red splash on a wall reads as blood, which the game never shows).
## Flat shapes 4–8 mm proud of the wall; looks only.

const PAPER := [Color(0.92, 0.85, 0.45), Color(0.9, 0.55, 0.62), Color(0.9, 0.9, 0.86), Color(0.55, 0.75, 0.88),
	Color(0.95, 0.62, 0.3)]
const INK := [Color(0.7, 0.12, 0.1), Color(0.1, 0.18, 0.45), Color(0.12, 0.12, 0.12), Color(0.1, 0.45, 0.2)]
const GRIME := Color(0.09, 0.085, 0.075)
const MOSS := Color(0.1, 0.125, 0.07)


static func add(b: BuildingParts.Batch, bd: Dictionary, doors: Dictionary, rng: RandomNumberGenerator) -> void:
	var c: Vector3 = bd.c
	var w: float = bd.w
	var d: float = bd.d
	var faces := [[Vector3(0, 0, d * 0.5), Vector3.BACK, Vector3.RIGHT, w], [Vector3(0, 0, -d * 0.5), Vector3.FORWARD, Vector3.LEFT, w],
		[Vector3(w * 0.5, 0, 0), Vector3.RIGHT, Vector3.FORWARD, d], [Vector3(-w * 0.5, 0, 0), Vector3.LEFT, Vector3.BACK, d]]
	for f: Array in faces:
		var mid: Vector3 = c + (f[0] as Vector3)
		var n: Vector3 = f[1]
		var u: Vector3 = f[2]
		var length: float = f[3]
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
		# Posters: shopfronts always, other walls sometimes.
		var count := rng.randi_range(1, 3) if door or rng.randf() < 0.4 else 0
		for i in count:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			var room := length * 0.5 - 1.0 - 1.4
			if room <= 0.4:
				continue
			var t := side * (1.4 + rng.randf_range(0.0, room))
			var y := rng.randf_range(1.15, 1.8)
			for layer in rng.randi_range(1, 2):
				var pw := rng.randf_range(0.34, 0.55)
				var ph := pw * rng.randf_range(1.25, 1.5)
				var at := face + u * (t + rng.randf_range(-0.12, 0.12)) + Vector3(0, y + rng.randf_range(-0.1, 0.1), 0) + n * (0.002 * layer)
				_poster(b, sector, at, u, n, pw, ph, rng)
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


## A torn paper poster centred at `at`: a jagged outline, and two printed blocks on it.
static func _poster(b: BuildingParts.Batch, sector: String, at: Vector3, u: Vector3, n: Vector3, pw: float, ph: float,
		rng: RandomNumberGenerator) -> void:
	var outline := PackedVector2Array()
	var hw := pw * 0.5
	var hh := ph * 0.5
	var torn_corner := rng.randi_range(0, 3)
	var corners := [Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh)]
	for i in 4:
		var a: Vector2 = corners[i]
		var e: Vector2 = corners[(i + 1) % 4]
		for s in 4:
			var p := a.lerp(e, s / 4.0)
			if i == torn_corner and s > 0:
				p = p.lerp(Vector2.ZERO, rng.randf_range(0.1, 0.35))   # a strip torn away
			p += Vector2(rng.randf_range(-0.012, 0.012), rng.randf_range(-0.012, 0.012))
			outline.append(p)
	_poly(b, sector, at, u, n, outline, PAPER[rng.randi() % PAPER.size()])
	for k in 2:
		var bw := pw * rng.randf_range(0.3, 0.7)
		var bh := ph * rng.randf_range(0.1, 0.3)
		var cx := rng.randf_range(-hw + bw * 0.5 + 0.03, hw - bw * 0.5 - 0.03)
		var cy := (hh * 0.45) if k == 0 else rng.randf_range(-hh * 0.6, hh * 0.1)
		var block := PackedVector2Array([Vector2(cx - bw * 0.5, cy - bh * 0.5), Vector2(cx + bw * 0.5, cy - bh * 0.5),
			Vector2(cx + bw * 0.5, cy + bh * 0.5), Vector2(cx - bw * 0.5, cy + bh * 0.5)])
		_poly(b, sector, at + n * 0.001, u, n, block, INK[rng.randi() % INK.size()])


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
