class_name KvCrateShapes
extends RefCounted
## Crates in three sizes, dry from a store room or wet from the sea (K-35). The lid is a drawing of its own; it turns at the
## back edge. Its boards, nails, iron bands, rope handles, weed and shells are made here.
##   KvCrateShapes.body(KvCrateShapes.LARGE, true), .lid(…)

enum { SMALL, MIDDLE, LARGE }
const SIZES: Array[Vector3] = [Vector3(0.54, 0.32, 0.38), Vector3(0.78, 0.44, 0.48), Vector3(1.16, 0.54, 0.60)]
const WOOD := Color(0.23, 0.155, 0.085, 0.85)
const SOAKED := Color(0.345, 0.300, 0.235, 0.62)         ## weeks in salt water: grey, dark and shining
const IRON := Color(0.10, 0.075, 0.06, 0.5)
const RUSTY := Color(0.17, 0.085, 0.045, 0.85)
const ROPE := Color(0.33, 0.27, 0.17, 0.95)
const WEED: Array[Color] = [Color(0.17, 0.195, 0.075, 0.24), Color(0.25, 0.205, 0.075, 0.26), Color(0.115, 0.155, 0.085, 0.22)]

static var _made := {}


static func body(size: int, sea := false) -> ArrayMesh:
	return _of(size, sea)[0]


static func lid(size: int, sea := false) -> ArrayMesh:
	return _of(size, sea)[1]


## What the things lie on. Nobody sees it before the lid moves (K-65): it has more triangles than all the rest.
static func straw(size: int, sea := false) -> ArrayMesh:
	return _of(size, sea)[2]


## All six are made once, while a night loads.
static func _of(size: int, sea: bool) -> Array:
	var key := size * 2 + int(sea)
	if not _made.has(key):
		var lies := KvBuild.new()
		_made[key] = [_body(size, sea, lies), _lid(size, sea), lies.mesh(KvThings.material())]
	return _made[key]


static func _tone(sea: bool, rng: RandomNumberGenerator, low := 0.82, high := 1.18) -> Color:
	var from := SOAKED if sea else WOOD
	var c := from * rng.randf_range(low, high)
	c.a = from.a
	return c


static func _body(size: int, sea: bool, lies: KvBuild) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4 + size * 10 + int(sea)
	var b := KvBuild.new()
	var s := SIZES[size]
	var rows: int = [3, 4, 5][size]
	var up := s.y / rows
	for side: float in [-1.0, 1.0]:
		for k in rows:                       # boards, none quite like the next
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			var c := _tone(sea, rng)
			var y := up * (k + 0.5)
			var lean := Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.006, 0.006)), Vector3.ZERO)
			var z := side * (s.z / 2 - 0.009)
			if sea and size > SMALL and side > 0.0 and k == rows - 2:      # one has a piece knocked out of it: two ends, and splinters
				var gap := s.x * 0.10
				for e: float in [-1.0, 1.0]:
					var long := s.x / 2 - gap - 0.002
					b.box(KvBuild.at(Vector3(e * (gap + long / 2) + s.x * 0.06, y, z)) * lean, Vector3(long - s.x * 0.12 * (1.0 if e > 0.0 else -1.0) * 0.5, up - 0.007, 0.018), c)
				b.box(KvBuild.at(Vector3(s.x * 0.06, y, z - 0.03)), Vector3(gap * 2.2, up, 0.004), Color(0.012, 0.010, 0.008, 1.0))
				for i in 5:
					b.box(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.10, 0.10)), Vector3(s.x * 0.06 + (gap - 0.010) * (1.0 if i % 2 else -1.0), y + (i - 2) * up * 0.17, z)), Vector3(rng.randf_range(0.03, 0.07), up * 0.13, 0.012), c.lightened(0.10))
			else:
				b.box(KvBuild.at(Vector3(0, y, z)) * lean, Vector3(s.x - 0.004, up - 0.007, 0.018), c)
			b.box(KvBuild.at(Vector3(side * (s.x / 2 - 0.009), y, 0)), Vector3(0.018, up - 0.007, s.z - 0.038), c.darkened(0.1))
		var posts: Array = [-1.0, 1.0] if size < LARGE else [-1.0, 0.0, 1.0]
		for e: float in posts:               # posts, with nails
			var x := e * (s.x / 2 - 0.045)
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			b.box(KvBuild.at(Vector3(x, s.y / 2 - 0.002, side * (s.z / 2 + 0.008))), Vector3(0.075, s.y - 0.006, 0.017), _tone(sea, rng, 1.0, 1.25))
			b.uv2 = Vector2(KvBuild.METAL, 0)
			for k in rows:
				b.box(KvBuild.at(Vector3(x + 0.016 * (k % 2 * 2 - 1), up * (k + 0.5), side * (s.z / 2 + 0.017))), Vector3(0.007, 0.007, 0.003), IRON)
				if sea:                      # iron bleeds down the wet wood
					b.uv2 = Vector2(KvBuild.WOOD, 0)
					b.box(KvBuild.at(Vector3(x + 0.016 * (k % 2 * 2 - 1), up * (k + 0.5) - 0.022, side * (s.z / 2 + 0.0168))), Vector3(0.005, 0.040, 0.0006), RUSTY.darkened(0.25))
					b.uv2 = Vector2(KvBuild.METAL, 0)
	if size == LARGE:                        # two iron bands go round it
		b.uv2 = Vector2(KvBuild.RUST, 0)
		for x: float in [-s.x * 0.25, s.x * 0.25]:
			for side: float in [-1.0, 1.0]:
				b.box(KvBuild.at(Vector3(x, s.y / 2, side * (s.z / 2 + 0.002))), Vector3(0.034, s.y - 0.004, 0.004), RUSTY)
	if size > SMALL:                         # a loop of rope at each end to carry it by
		b.uv2 = Vector2(KvBuild.CLOTH, 0)
		for e: float in [-1.0, 1.0]:
			var line := []
			for i in 9:
				var a := PI * i / 8.0
				line.append(Vector3(e * (s.x / 2 + 0.006 + 0.030 * sin(a)), s.y * 0.70 - 0.075 * sin(a), 0.085 * cos(a)))
			b.rod(line, 0.009, ROPE.darkened(0.55 if sea else 0.0), 6)
			for z: float in [-0.085, 0.085]:
				b.box(KvBuild.at(Vector3(e * (s.x / 2 + 0.006), s.y * 0.70, z)), Vector3(0.022, 0.026, 0.026), ROPE.darkened(0.6 if sea else 0.15))
	_arrows(b, s, sea)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.box(KvBuild.at(Vector3(0, 0.012, 0)), Vector3(s.x - 0.04, 0.018, s.z - 0.04), WOOD.darkened(0.45))
	lies.uv2 = b.uv2
	for i in int(210 * s.x * s.z):           # straw, as high as the things lie
		var a := rng.randf() * TAU
		lies.box(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)), Vector3(rng.randf_range(-0.5, 0.5) * (s.x - 0.24), s.y - 0.10 + rng.randf_range(-0.02, 0.012), rng.randf_range(-0.5, 0.5) * (s.z - 0.22))),
			Vector3(0.006, 0.004, rng.randf_range(0.10, 0.20)), Color(0.42, 0.32, 0.13, 0.95) * rng.randf_range(0.7, 1.1) * (Color(0.72, 0.70, 0.66) if sea else Color.WHITE))
	b.box(KvBuild.at(Vector3(0, s.y - 0.125, 0)), Vector3(s.x - 0.04, 0.01, s.z - 0.04), Color(0.24, 0.175, 0.07, 1.0))
	if sea:
		_shells(b, s, rng)
		for i in 2 + size:                   # weed that hangs down its sides, a tangle at a time
			var front := i < 2 or rng.randf() < 0.5
			var x := rng.randf_range(-0.40, 0.40) * (s.x if front else s.z)
			var out := Vector3.BACK if front else Vector3.RIGHT * (1.0 if rng.randf() < 0.5 else -1.0)
			var along := Vector3.UP.cross(out)
			var top := s.y - rng.randf_range(0.0, 0.05)
			for k in rng.randi_range(7, 12):
				var fan := rng.randfn(0, 0.28)
				var way := (Vector3.DOWN + along * fan).normalized()
				_weed(b, out * ((s.z if front else s.x) / 2 + 0.020 + 0.0012 * k) + along * (x + rng.randfn(0, 0.022)) + Vector3.UP * top, way, out, rng.randf_range(0.30, 0.92) * (top - 0.02), rng)
	return b.mesh(KvThings.material())


static func _lid(size: int, sea: bool) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + size * 10 + int(sea)
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	var s := SIZES[size]
	var rows: int = [3, 4, 5][size]
	for k in rows:
		b.box(KvBuild.at(Vector3(rng.randf_range(-0.003, 0.003), 0.010, s.z / rows * (k + 0.5))), Vector3(s.x + 0.012, 0.018, s.z / rows - 0.006), _tone(sea, rng, 0.85, 1.2))
	var bars: Array = [-0.35, 0.35] if size < LARGE else [-0.38, 0.0, 0.38]
	for e: float in bars:
		b.uv2 = Vector2(KvBuild.WOOD, 0)
		b.box(KvBuild.at(Vector3(e * s.x, 0.027, s.z / 2)), Vector3(0.07, 0.017, s.z - 0.03), _tone(sea, rng, 1.05, 1.2))
		b.uv2 = Vector2(KvBuild.METAL, 0)
		for k in rows:
			b.box(KvBuild.at(Vector3(e * s.x + 0.014 * (k % 2 * 2 - 1), 0.036, s.z / rows * (k + 0.5))), Vector3(0.007, 0.003, 0.007), IRON)
	if size == LARGE:
		b.uv2 = Vector2(KvBuild.RUST, 0)
		for x: float in [-s.x * 0.25, s.x * 0.25]:
			b.box(KvBuild.at(Vector3(x, 0.021, s.z / 2)), Vector3(0.034, 0.004, s.z + 0.010), RUSTY)
	if sea:                                  # and weed the water laid across it
		for i in 2 + size:
			var middle := Vector3(rng.randf_range(-0.36, 0.36) * s.x, 0.038, s.z * rng.randf_range(0.35, 0.62))
			var turn := rng.randf() * TAU
			for k in rng.randi_range(8, 12):     # most of it pulled one way, as the water ran off
				var a := turn + rng.randfn(0, 0.75)
				var way := Vector3(sin(a), 0, cos(a))
				var room := minf((s.x / 2 - middle.x * signf(way.x)) / maxf(absf(way.x), 0.01), (s.z - middle.z if way.z > 0.0 else middle.z) / maxf(absf(way.z), 0.01))
				_weed(b, middle + Vector3(rng.randfn(0, 0.02), 0.0012 * k, rng.randfn(0, 0.02)), way, Vector3.UP, minf(rng.randf_range(0.12, 0.34), room * 0.9), rng)
	return b.mesh(KvThings.material())


## Two arrows: this side up. A sign everybody knows, in paint that is nearly gone.
static func _arrows(b: KvBuild, s: Vector3, sea: bool) -> void:
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var c := Color(0.30, 0.29, 0.26, 0.8) if sea else Color(0.045, 0.040, 0.036, 0.8)
	var z := s.z / 2 + 0.0006
	var h := s.y * 0.30
	for k in 2:
		var at := Vector3(-s.x * 0.27 + k * h * 0.62, s.y * 0.36, z)
		b.quad([at + Vector3(-h * 0.07, 0, 0), at + Vector3(h * 0.07, 0, 0), at + Vector3(h * 0.07, h * 0.62, 0), at + Vector3(-h * 0.07, h * 0.62, 0)], Vector3.BACK, c)
		b.quad([at + Vector3(-h * 0.23, h * 0.58, 0), at + Vector3(h * 0.23, h * 0.58, 0), at + Vector3(h * 0.01, h, 0), at + Vector3(-h * 0.01, h, 0)], Vector3.BACK, c)


## Shells that grew on it, low, where it always lay in the water.
static func _shells(b: KvBuild, s: Vector3, rng: RandomNumberGenerator) -> void:
	b.uv2 = Vector2(KvBuild.MATT, 0)
	for group in 5:
		var middle := Vector2(rng.randf_range(-0.45, 0.45) * s.x, rng.randf_range(0.03, 0.30) * s.y)
		for i in rng.randi_range(5, 11):
			var p := middle + Vector2(rng.randfn(0, 0.022), rng.randfn(0, 0.016))
			var r := rng.randf_range(0.003, 0.0075)
			b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(clampf(p.x, -s.x / 2 + 0.01, s.x / 2 - 0.01), maxf(p.y, 0.012), s.z / 2 + (0.017 if absf(absf(p.x) - s.x / 2 + 0.045) < 0.037 else 0.0))),
				[[r * 0.35, r * 0.9], [r, 0.0]], Color(0.40, 0.38, 0.33, 0.8) * rng.randf_range(0.7, 1.1), 6)


## A ribbon of weed: from `from` along `way`, lying on what `out` points away from. It winds and gets thinner. Both sides.
static func _weed(b: KvBuild, from: Vector3, way: Vector3, out: Vector3, long: float, rng: RandomNumberGenerator) -> void:
	b.uv2 = Vector2(7, 0)
	var c := WEED[rng.randi() % WEED.size()] * rng.randf_range(0.8, 1.3)
	c.a = 0.22
	var wide := rng.randf_range(0.005, 0.013)
	var side := way.cross(out).normalized()
	var turn := rng.randf() * TAU
	var last := []
	for i in 6:
		var t := i / 5.0
		var p := from + way * long * t + side * 0.022 * sin(turn + t * 5.0) + out * (0.004 + 0.004 * sin(turn * 2.0 + t * 9.0))
		var w := wide * (1.0 - 0.75 * t) * (1.0 + 0.35 * sin(t * 21.0 + turn))
		var now := [p - side * w, p + side * w]
		if last:
			b.quad([last[0], last[1], now[1], now[0]], out, c)
			b.quad([last[0], last[1], now[1], now[0]], -out, c.darkened(0.3))
		last = now
