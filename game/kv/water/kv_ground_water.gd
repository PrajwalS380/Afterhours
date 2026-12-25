class_name KvGroundWater
extends RefCounted
## Where rain stands and runs in a lane (K-15), worked out from the shape of the ground: hollows between settled stones, two
## cart ruts, the drain. Made once by tools (tests/tools/kv_water_make.tscn), read by the game as a small picture:
##   red    when this point floods: 0 at once, 200 after ten minutes of the heaviest rain, more: never, but near the shore
##   green  how much water runs over it
##   blue, alpha   which way it runs, x and z

const CELL := 0.125
const MINUTES := 10.0
const RAIN_MM_H := 60.0                  ## rain = 1, the cloudburst of chapter 47
const SOAK := 1.2                        ## minutes until dry stone and dust have drunk enough
const KEPT := 0.30                       ## of what comes to a hollow. The rest finds a joint between the stones
const RUNS := 0.9                        ## the rest stays in joints
const DRAIN := Vector2(0.35, 0.30)       ## width, depth
const ROUGH := 0.015
const LAID := ["street", "back court", "pump court", "Crab Alley", "behind the court", "court step", "behind N6 to N8", "behind the south side", "tram street"]
const TEN := 200.0 / 255.0               ## red at ten minutes

var quarter := false                     ## the port quarter's ground instead of the lane's, with coarser points
var cell := CELL
var from := Vector2.ZERO
var size := Vector2i.ZERO
var ground := PackedFloat32Array()       ## height with hollows, or NAN where no rain runs
var level := PackedFloat32Array()        ## how high water can stand there
var area := PackedFloat32Array()         ## m² whose rain comes past here
var when := PackedFloat32Array()         ## minutes of the heaviest rain until this point is under water, INF never
var next := PackedInt32Array()           ## the cell the water goes on to, −1 at a drain


static func of(plan: KvLanePlan, quarter_ := false) -> KvGroundWater:
	var g := KvGroundWater.new()
	g.quarter = quarter_
	g.cell = CELL * 2.0 if quarter_ else CELL
	g._shape(plan)
	g._fill()
	g._puddles()
	return g


## What the feet of a century did to the stones, in metres. No stone is moved: only the water knows it.
static func hollow(noise: FastNoiseLite, x: float, z: float) -> float:
	var lane := 3.4 if absf(z) < KvLanePlan.HALF and x < 103.0 else 2.2       # more feet and wheels than in the courts
	var h := noise.get_noise_2d(x * (0.8 if lane < 3.0 else 0.62), z * (1.0 if lane < 3.0 else 0.8)) * 0.034 * lane + noise.get_noise_2d(x * 3.1 + 90.0, z * 3.1) * 0.010
	for rut: float in [-0.62, 0.42]:                     # carts have one track: 1.04 m
		var d := (z - rut - noise.get_noise_2d(x * 0.3, rut * 50.0) * 0.12) / 0.075
		h -= 0.011 * exp(-d * d)
	return h


func _shape(plan: KvLanePlan) -> void:
	var sky := KvSky.of(plan)
	from = Vector2(-0.5, KvLanePlan.NORTH_END - 0.5)
	size = Vector2i(ceili(130.5 / cell), ceili((KvLanePlan.SOUTH_END - KvLanePlan.NORTH_END + 1.0) / cell))
	if quarter:
		from = KvWet.QUARTER_FROM
		size = Vector2i(504, 852)
	ground.resize(size.x * size.y)
	ground.fill(NAN)
	var noise := FastNoiseLite.new()
	noise.seed = 47
	noise.frequency = 0.5
	noise.fractal_octaves = 2
	for b in plan.blocks:
		if (b.group != "ground" or b.name not in LAID) if not quarter else b.name not in ["quarter ground", "quay"]:
			continue
		for j in range(_j(b.lo.z), _j(b.hi.z - 0.001) + 1):
			for i in range(_i(b.lo.x), _i(b.hi.x - 0.001) + 1):
				var x := from.x + (i + 0.5) * cell
				var z := from.y + (j + 0.5) * cell
				if x < b.lo.x or x > b.hi.x or z < b.lo.z or z > b.hi.z:
					continue
				var y := b.top(x, z)
				if y >= sky.lands(x, z) - 0.02 and not is_nan(y):     # under a house there's no rain, and nothing to run on
					ground[j * size.x + i] = y + hollow(noise, x, z)


func _i(x: float) -> int:
	return clampi(floori((x - from.x) / cell), 0, size.x - 1)


func _j(z: float) -> int:
	return clampi(floori((z - from.y) / cell), 0, size.y - 1)


## Rises from every drain and edge at once, lowest first: so each cell learns how high water must stand before it can leave.
func _fill() -> void:
	var n := ground.size()
	level.resize(n)
	level.fill(INF)
	next.resize(n)
	next.fill(-1)
	var low := INF
	for y in ground:
		if y < low:
			low = y
	var todo: Array[PackedInt32Array] = []              # one list for each millimetre
	todo.resize(12000)
	var steps := [1, -1, size.x, -size.x, size.x + 1, size.x - 1, -size.x + 1, -size.x - 1]
	for j in range(1, size.y - 1):
		for i in range(1, size.x - 1):
			var k := j * size.x + i
			if is_nan(ground[k]) or not _leaves(k, i, j):
				continue
			level[k] = ground[k]
			todo[int((ground[k] - low) * 1000.0)].append(k)
	var order := PackedInt32Array()
	var mm := 0
	while mm < todo.size():
		var list := todo[mm]
		if list.is_empty():
			mm += 1
			continue
		todo[mm] = PackedInt32Array()
		for k in list:
			order.append(k)
			for s: int in steps:
				var q: int = k + s
				if q < 0 or q >= n or is_nan(ground[q]) or level[q] < INF:
					continue
				level[q] = maxf(ground[q], level[k])
				next[q] = k
				todo[maxi(int((level[q] - low) * 1000.0), mm)].append(q)
	area.resize(n)
	area.fill(0.0)
	for x in range(order.size() - 1, -1, -1):
		var k := order[x]
		area[k] += cell * cell
		if next[k] >= 0:
			area[next[k]] += area[k]


## Water leaves into the drain along the street, over the water steps, through the grates and at the foot of the tram steps.
func _leaves(k: int, i: int, j: int) -> bool:
	var x := from.x + (i + 0.5) * cell
	var z := from.y + (j + 0.5) * cell
	if quarter:                                        # over the quay's edge, and through a grate every 14 m of street
		return x < -17.6 or Vector2(fposmod(x, 14.0) - 7.0, fposmod(z, 14.0) - 7.0).length() < 0.3
	if absf(z) < KvLanePlan.HALF and x < 103.0:
		return z > KvLanePlan.HALF - 0.35 - cell * 1.01 or x < cell * 1.01
	for g: Vector2 in GRATES:
		if Vector2(x, z).distance_to(g) < 0.3:
			return true
	return absf(z) >= KvLanePlan.HALF and (x < 13.0 or x > 103.0) and (is_nan(ground[k + 1]) or is_nan(ground[k - 1]) or is_nan(ground[k + size.x]) or is_nan(ground[k - size.x]))

const GRATES := [Vector2(46.0, -6.0), Vector2(27.0, -14.0), Vector2(47.8, 8.0), Vector2(68.0, 14.6), Vector2(99.5, 4.4), Vector2(82.0, -9.0), Vector2(98.0, -9.0), Vector2(60.0, -15.0), Vector2(30.0, 14.6), Vector2(18.7, 12.0)]


## A hollow fills as fast as rain comes to it. Lowest points first, and a small hollow below a long slope before a large one.
func _puddles() -> void:
	var n := ground.size()
	when.resize(n)
	when.fill(INF)
	var seen := PackedByteArray()
	seen.resize(n)
	var steps := [1, -1, size.x, -size.x]
	for k0 in n:
		if seen[k0] or is_nan(ground[k0]) or level[k0] == INF or level[k0] - ground[k0] < 0.002:
			continue
		var all := PackedInt32Array([k0])
		seen[k0] = 1
		var at := 0
		var most := 0.0
		while at < all.size():
			var k := all[at]
			at += 1
			most = maxf(most, area[k])
			for s: int in steps:
				var q: int = k + s
				if q >= 0 and q < n and not seen[q] and level[q] == level[k0] and level[q] - ground[q] >= 0.002:
					seen[q] = 1
					all.append(q)
		if all.size() < 6:                                # smaller than a hand: that's only wet
			continue
		var list := Array(all)
		list.sort_custom(func(a: int, b: int) -> bool: return ground[a] < ground[b])
		var volume := 0.0
		var per_minute := most * RAIN_MM_H / 60000.0 * RUNS
		for x in list.size():
			if x > 0:
				volume += (ground[list[x]] - ground[list[x - 1]]) * x * cell * cell
			var t := SOAK + volume / (per_minute * KEPT)
			when[list[x]] = t if t <= MINUTES else INF


## Litres each second and the height of the water in the drain, `x` metres from the harbour. Manning, as in lane.py.
static func drain(x: float, rain: float) -> Dictionary:
	var q := RUNS * rain * RAIN_MM_H / 3600000.0 * maxf(120.0 - x, 0.0) * 40.0
	var lo := 0.0
	var hi := DRAIN.y
	for i in 20:
		var h := (lo + hi) * 0.5
		var a := DRAIN.x * h
		if a * pow(a / (DRAIN.x + 2.0 * h), 2.0 / 3.0) * sqrt(0.025) / ROUGH < q:
			lo = h
		else:
			hi = h
	return {"litres": q * 1000.0, "high": hi, "speed": q / maxf(DRAIN.x * hi, 0.0001)}


func picture() -> Image:
	var d := PackedByteArray()
	d.resize(size.x * size.y * 4)
	var way := _ways()
	var shore := _shores()
	for k in ground.size():
		d[k * 4] = clampi(roundi(shore[k] * TEN * 255.0), 0, 255)
		d[k * 4 + 1] = clampi(roundi(log(1.0 + area[k]) / log(200.0) * 31.0) * 8, 0, 255)      # coarse: the file stays small
		d[k * 4 + 2] = clampi(roundi(way[k].x * 8.0) * 15 + 128, 0, 255)
		d[k * 4 + 3] = clampi(roundi(way[k].y * 8.0) * 15 + 128, 0, 255)
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, d)


## Times with round shores. Where no water stands the numbers go on rising, so that the line between can run anywhere.
func _shores() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(ground.size())
	for k in ground.size():
		a[k] = 1.6 if when[k] == INF else when[k] / MINUTES
	for turn in 2:
		var b := a.duplicate()
		for j in range(1, size.y - 1):
			for i in range(1, size.x - 1):
				var k := j * size.x + i
				var sum := a[k] * 4.0 + (a[k - 1] + a[k + 1] + a[k - size.x] + a[k + size.x]) * 2.0
				sum += a[k - size.x - 1] + a[k - size.x + 1] + a[k + size.x - 1] + a[k + size.x + 1]
				b[k] = sum / 16.0
		a = b
	return a


## The way of the water, evened out over the cells around, or it would only know eight directions.
func _ways() -> PackedVector2Array:
	var raw := PackedVector2Array()
	raw.resize(ground.size())
	for k in ground.size():
		if next[k] >= 0:
			var s := next[k] - k
			var dj := roundi(float(s) / size.x)
			raw[k] = Vector2(s - dj * size.x, dj).normalized()
	var out := raw.duplicate()
	for j in range(2, size.y - 2):
		for i in range(2, size.x - 2):
			var k := j * size.x + i
			if is_nan(ground[k]):
				continue
			var sum := Vector2.ZERO
			for b: int in [-2, -1, 0, 1, 2]:
				for a: int in [-2, -1, 0, 1, 2]:
					sum += raw[k + b * size.x + a]
			out[k] = sum.normalized()
	return out
