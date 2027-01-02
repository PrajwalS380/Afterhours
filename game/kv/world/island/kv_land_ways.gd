class_name KvLandWays
extends RefCounted
## How computer players find their way over the big island's open land (chapter 70). KvGround knows the streets; this knows
## the land, and JOINS is where both meet. Points are (x, −z), as everywhere in the survival game.

const CELL := 4.0
const N := 160
## [a point of the streets, the first point on the land]: up the long steps, and over the port's open edges
const JOINS := [[Vector2(102, 0), Vector2(122, 0)], [Vector2(104, -52), Vector2(111, -52)], [Vector2(104, -95), Vector2(111, -95)], [Vector2(104, -140), Vector2(111, -140)],
	[Vector2(104, -190), Vector2(111, -190)], [Vector2(27, -224), Vector2(27, -234)], [Vector2(90, -224), Vector2(90, -233)]]
const TRAM := Rect2(120.6, -16.6, 9.4, 33.2)      ## x, z: the tram street is land too

static var _kept: KvLandWays

var plan := KvGroundPlan.the()
var _net := AStarGrid2D.new()
var _more := {}                          ## metres that houses and things of the plan take away


static func the() -> KvLandWays:
	if _kept == null:
		_kept = KvLandWays.new()
	return _kept


func _init() -> void:
	_net.region = Rect2i(0, 0, N, N)
	_net.cell_size = Vector2.ONE * CELL
	_net.offset = Vector2(KvGroundPlan.X0, KvGroundPlan.Z0) + Vector2.ONE * CELL * 0.5
	_net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_net.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.update()
	var was := KvGroundPlan.wanted
	KvGroundPlan.wanted = true
	for b: KvLanePlan.Block in KvLanePlan.make(true, "boat", "none").blocks:      # tram sheds, the last houses, things in the tram street
		var x := (b.lo.x + b.hi.x) * 0.5
		var z := (b.lo.z + b.hi.z) * 0.5
		var foot := Rect2(b.lo.x, b.lo.z, b.hi.x - b.lo.x, b.hi.z - b.lo.z)
		if b.hi.x - b.lo.x > 60.0 or KvGroundPlan.BLOCKS.any(func(r: Rect2) -> bool: return r.encloses(foot)):
			continue
		var y := plan.level(x, z) if KvGroundPlan.beyond(x, z) else 8.98
		if b.name == "street":
			continue
		if b.hi.y < y + 0.35 or b.lo.y > y + 1.8:
			continue
		for i in range(floori(b.lo.x - 0.45 - KvGroundPlan.X0), floori(b.hi.x + 0.45 - KvGroundPlan.X0) + 1):
			for j in range(floori(b.lo.z - 0.45 - KvGroundPlan.Z0), floori(b.hi.z + 0.45 - KvGroundPlan.Z0) + 1):
				_more[Vector2i(i, j)] = true
	KvGroundPlan.wanted = was
	var taken := {}
	for m: Vector2i in _more:
		if (m.x % 4) in [1, 2] and (m.y % 4) in [1, 2]:
			taken[m / 4] = true
	for j in N:
		for i in N:
			var k := Vector2i(i, j)
			var c := plan.cost[j * N + i]
			var at := _net.get_point_position(k)
			if TRAM.has_point(at):
				c = 10
			if c == 0 or taken.has(k) or KvTowns.house_at(Vector3(at.x, plan.level(at.x, at.y) + 1.0, at.y)) != "":      # through a house KvTowns finds the way
				_net.set_point_solid(k)
			elif c > 10:
				_net.set_point_weight_scale(k, c / 10.0)


## Is this place (x, −z) open land? The lane's and the port's own ground isn't.
static func on_land(p: Vector2) -> bool:
	return KvGroundPlan.beyond(p.x, -p.y) and KvQuarterPlan.inside(p.x, -p.y).get("kind", "") != "ship" or TRAM.has_point(Vector2(p.x, -p.y))


## Can somebody stand here?
func open_at(p: Vector2) -> bool:
	var i := floori(p.x - KvGroundPlan.X0)
	var j := floori(-p.y - KvGroundPlan.Z0)
	if i < 0 or j < 0 or i >= 640 or j >= 640 or _more.has(Vector2i(i, j)):
		return false
	return TRAM.has_point(Vector2(p.x, -p.y)) or plan.is_free(p.x, -p.y)


## Nothing between them?
func clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.35)                  # or the corner of something slips between two looks
	for k in n + 1:
		if not open_at(a.lerp(b, float(k) / maxi(n, 1))):
			return false
	return true


## The way over the land, both ends included. Empty: there is none.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	if from.distance_to(to) < 60.0 and clear(from, to):
		return PackedVector2Array([from, to])
	var a := _near(from)
	var b := _near(to)
	if a.x < 0 or b.x < 0:
		return PackedVector2Array()
	var raw := PackedVector2Array([from])
	for q in _net.get_point_path(a, b):
		raw.append(Vector2(q.x, -q.y))
	if raw.size() == 1:
		return PackedVector2Array()
	raw.append(to)
	var out := PackedVector2Array([from])
	var i := 0
	while i < raw.size() - 1:                      # as straight as it goes, but not over what costs more than plain ground
		var far := i + 1
		for step: int in [12, 8, 5, 3, 2]:
			if i + step < raw.size() and clear(raw[i], raw[i + step]) and _plain(raw, i, step):
				far = i + step
				break
		if far == i + 1 and not clear(raw[i], raw[far]):                            # the corner of something stands between two places: round it at a right angle
			for c: Vector2 in [Vector2(raw[far].x, raw[i].y), Vector2(raw[i].x, raw[far].y)]:
				if clear(raw[i], c) and clear(c, raw[far]):
					out.append(c)
					break
		out.append(raw[far])
		i = far
	return out


func _plain(raw: PackedVector2Array, i: int, step: int) -> bool:
	for k: float in [0.25, 0.5, 0.75]:
		var p := raw[i].lerp(raw[i + step], k)
		if _net.get_point_weight_scale(_cell(p)) > 1.0 + 1.3 * _net.get_point_weight_scale(_cell(raw[i + int(step * k)])):
			return false
	return true


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori((p.x - KvGroundPlan.X0) / CELL), 0, N - 1), clampi(floori((-p.y - KvGroundPlan.Z0) / CELL), 0, N - 1))


func _near(p: Vector2) -> Vector2i:
	var c := _cell(p)
	var best := Vector2i(-1, -1)
	var least := INF
	for r in 7:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var k := c + Vector2i(i, j)
				if maxi(absi(i), absi(j)) == r and _net.is_in_boundsv(k) and not _net.is_point_solid(k):
					var q := _net.get_point_position(k)
					var d := Vector2(q.x, -q.y).distance_to(p)
					if d < least:
						least = d
						best = k
		if best.x >= 0:
			return best
	return best


## Somewhere else on the land, not too far.
func stray(from: Vector2, rng: RandomNumberGenerator) -> Vector2:
	for i in 24:
		var p := from + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(18.0, 60.0)
		if on_land(p) and open_at(p) and not _net.is_point_solid(_cell(p)):
			return p
	return from
