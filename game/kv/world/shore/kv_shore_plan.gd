class_name KvShorePlan
extends RefCounted
## Where the island ends (the owner, 26 December: islands have ocean round them, no walls). On every side the ground goes
## down over long stone steps into the sea, as in an Indian port town, and a low wall runs along the top with gaps in it.
## Shared by phones and server: everything here comes from the plan alone.
##
## Nobody is stopped by a wall and nobody drowns out of sight: the further out one wades, the harder the swell carries
## one back to the steps, and the water is cold.

const RISER := 0.20
const TREAD := 0.34
const FLIGHT := 9                         ## steps, then a landing
const LANDING := 1.5
const BED := -0.35                        ## m: sand below the last step. The sea stands at KvFar.SEA
const SEA := 1.0
const WET := 1.75                         ## m: below it the stone is dark and green
const BACK := 14.0                        ## m of ground behind the last rows of the lane's houses …
const BEHIND := 18.0                      ## … and behind the last ones up the hill: the tram's sheds stand there
const WEST := -4.0                        ## m: here the lane's own water steps go into the harbour
const LANE_END := 138.0                   ## the last house over the tram street
const SHED := [138.0, 153.0, 36.2, 2.5]   ## from x, to x, |z| of its middle, half as wide
const RIM := [0.90, 0.34, 6.4, 2.6]       ## the low wall: high, thick, m of it, m of gap
const STAIRS := [[21.0, 6.0], [80.0, 5.0], [106.0, 5.0], [218.0, 6.0]]      ## [z, wide]: steps from the harbour up to the quay
const FREE := 5.0                         ## m of water one may walk in as one likes …
const FULL := 15.0                        ## … and here the swell is faster than anybody runs
const CARRIES := 5.2                      ## m/s


## How far out a step of this height lies. `high`: the top one.
static func out_at(high: float, y: float) -> float:
	var n := roundi((high - y) / RISER)
	return n * TREAD + floorf(float(n) / FLIGHT) * LANDING


static func add(plan: KvLanePlan) -> void:
	var foot: float = plan.data.foot
	plan.blocks = plan.blocks.filter(func(b: KvLanePlan.Block) -> bool:
		return b.name not in ["quarter wall", "harbour wall", "harbour edge", "tram street end"])
	if plan.wide:
		_wide(plan)
		return
	plan._group = "sea bed"
	plan.block("sea bed", -90, 215, -2.0, BED, -110, 300)
	plan.block("mud", -60, 0, -1, 0, -60, KvLanePlan.NORTH_END)
	plan.block("mud", -60, -20, -1, 0, KvLanePlan.NORTH_END, KvLanePlan.SOUTH_END)
	var x1 := LANE_END + BEHIND
	var z0 := KvLanePlan.NORTH_END - 11.0 - BACK
	var high: float = plan.street(120.0)
	var up := func(x: float) -> float: return plan.street(minf(x, 120.0))
	_side(plan, "north", up, high, 0.0, x1, z0, KvLanePlan.NORTH_END, false)
	_sheds(plan, high)
	if plan.quarter:
		var far: Array = KvQuarterPlan.data().far
		var south := KvLanePlan.SOUTH_END
		_end(plan, "east", high, 129.0, x1, z0, south + 11.0 + BACK, true, true)
		_side(plan, "corner", up, high, far[0], x1, south + 11.0 + BACK, south, true)
		var top := KvQuarterPlan.height(plan, far[0])
		_side(plan, "south", func(x: float) -> float: return KvQuarterPlan.height(plan, x), top, -18.0, far[0], far[1], far[1] - 0.3, true)
		_end(plan, "quarter east", top, far[0] - 0.3, far[0], south + 11.0 + BACK, far[1], false, true)
		_quay_steps(plan, foot)
	else:
		var z1 := KvLanePlan.SOUTH_END + 11.0 + BACK
		_end(plan, "east", high, 129.0, x1, z0, z1, true, true)
		_side(plan, "south", up, high, 0.0, x1, z1, KvLanePlan.SOUTH_END, true)
		plan._group = "sea bed"
		plan.block("mud", -60, 0, -1, 0, KvLanePlan.SOUTH_END, 60)


static func _quay_steps(plan: KvLanePlan, quay: float) -> void:
	plan._group = "shore quay"
	var bed := KvGroundPlan.BED if plan.wide else BED
	for p: Array in STAIRS:
		for i in range(1, ceili((quay - bed - 0.02) / RISER)):
			plan.block("ghat" if quay - i * RISER > WET else "wet ghat", -18.0 - (i + 1) * TREAD, -18.0, -1.0, quay - i * RISER, p[0], p[0] + p[1])


## On the big island (chapter 70) land goes on where today's steps went down; only the harbour's edge stays as it is.
static func _wide(plan: KvLanePlan) -> void:
	plan.blocks = plan.blocks.filter(func(b: KvLanePlan.Block) -> bool:          # the tram street opens to the land: two houses less
		return not (b.name == "neighbour" and (b.lo.x > 129.0 and absf(b.lo.z + b.hi.z) < 18.0 or b.lo.x > 108.15 and b.lo.x < 120.0)))
	for b in plan.blocks:                                # and the last of the row reaches to the house at the corner
		if b.name == "neighbour" and absf(b.hi.x - 108.1) < 0.2:
			b.hi.x = 111.9
	plan._group = "sea bed"
	plan.block("sea bed", -140, 720, -2.0, KvGroundPlan.BED, -440, 440)
	plan.block("mud", -60, -20, -1, 0, -40, KvLanePlan.SOUTH_END)
	_sheds(plan, plan.street(120.0))
	_quay_steps(plan, plan.data.foot)
	KvBackRows.fit(plan)


## The tram goes into a shed at each end of its line, and out of it again. Behind that is the sea.
static func _sheds(plan: KvLanePlan, high: float) -> void:
	for s: float in [-1.0, 1.0]:
		plan._group = "tram shed"
		var z := s * SHED[2]
		var half: float = SHED[3]
		var top := high + 6.6
		for side: float in [-1.0, 1.0]:
			plan.block("shed wall", SHED[0], SHED[1], high - 0.3, top, z + side * half, z + side * (half + 0.35))
		plan.block("shed wall", SHED[1] - 0.35, SHED[1], high - 0.3, top, z - half, z + half)
		plan.block("shed wall", SHED[0], SHED[0] + 0.35, high + 6.1, top, z - half, z + half)
		plan.block("shed roof", SHED[0] - 0.5, SHED[1] + 0.3, top, top + 0.12, z - half - 0.7, z + half + 0.7)
		plan._group = "neighbours"
		plan.block("neighbour", 112, 122.2, high - 1.0, high + 7.5, s * 18.0, s * 32.0)


## Steps along x, for ground that climbs along x: each one begins where the ground is as high as it is, so the flight
## follows the hill. `rim`: where the ground ends. `inner`: where the houses' ground begins, the steps fill up to there.
static func _side(plan: KvLanePlan, id: String, up: Callable, high: float, x0: float, x1: float, rim: float, inner: float, south: bool) -> void:
	plan._group = "shore " + id
	var y := high
	while y > BED + 0.02:
		var from := x0
		while from < x1 and float(up.call(from)) < y - 0.001:
			from += 0.5
		var out := out_at(high, y)
		if from < x1:
			plan.block("ghat" if y > WET else "wet ghat", from, x1, -1.0, y, inner, rim + (out if south else -out))
		y -= RISER
	var x := x0 + 1.0
	while x < x1 - 1.0:
		var to := minf(x + RIM[2], x1)
		var g := minf(float(up.call(x)), float(up.call(to)))
		plan.block("sea wall", x, to, g - 0.6, maxf(float(up.call(x)), float(up.call(to))) + RIM[0], rim - RIM[1] if south else rim, rim if south else rim + RIM[1])
		x = to + RIM[3]


## Steps along z at the high end. `n`, `s`: do they go round the corner there?
static func _end(plan: KvLanePlan, id: String, high: float, inner: float, rim: float, z0: float, z1: float, n: bool, s: bool) -> void:
	plan._group = "shore " + id
	var y := high
	while y > BED + 0.02:
		var out := out_at(high, y)
		plan.block("ghat" if y > WET else "wet ghat", inner, rim + out, -1.0, y, z0 - (out if n else 0.0), z1 + (out if s else 0.0))
		y -= RISER
	var z := z0 + 1.0
	while z < z1 - 1.0:
		var to := minf(z + RIM[2], z1)
		plan.block("sea wall", rim - RIM[1], rim, high - 0.6, high + RIM[0], z, to)
		z = to + RIM[3]


## The dry island, coarse: [Rect2 …], or the big island's ground first (KvGroundPlan). The ship counts where it lies.
static func land(plan: KvLanePlan) -> Array:
	if plan.wide:
		var all_: Array = [plan.wide]
		if plan.ship != "none":
			var s: Dictionary = KvQuarterPlan.data().ship
			all_.append(Rect2(s.x0, s.z0, -18.0 - s.x0, s.z1 - s.z0))
		return all_
	var high: float = plan.street(120.0)
	var o := out_at(high, 0.8)
	var z0 := KvLanePlan.NORTH_END - 11.0 - BACK
	if not plan.quarter:
		return [Rect2(WEST, z0 - o, LANE_END + BEHIND - WEST + o, KvLanePlan.SOUTH_END + 11.0 + BACK - z0 + 2.0 * o)]
	var far: Array = KvQuarterPlan.data().far
	var q := out_at(KvQuarterPlan.height(plan, far[0]), 0.8)
	var all := [Rect2(WEST, z0 - o, LANE_END + BEHIND - WEST + o, KvLanePlan.SOUTH_END + 11.0 + BACK - z0 + 2.0 * o), Rect2(-18.0, KvLanePlan.SOUTH_END, 18.0 + float(far[0]) + q, float(far[1]) - KvLanePlan.SOUTH_END + q)]
	if plan.ship != "none":
		var s: Dictionary = KvQuarterPlan.data().ship
		all.append(Rect2(s.x0, s.z0, -18.0 - s.x0, s.z1 - s.z0))
	return all


## [m out in the sea, the way back]
static func out(lands: Array, x: float, z: float) -> Array:
	var best := INF
	var way := Vector3.ZERO
	for r: Variant in lands:
		if r is KvGroundPlan:
			var o: Array = r.out(x, z)
			best = o[0]
			way = o[1]
			continue
		var near := Vector2(clampf(x, r.position.x, r.end.x), clampf(z, r.position.y, r.end.y))
		var d := near.distance_to(Vector2(x, z))
		if d < best:
			best = d
			way = Vector3(near.x - x, 0, near.y - z).normalized()
	return [best, way]


## m/s the swell gives somebody who wades there. From the place alone, so phone and server never differ.
static func carries(lands: Array, at: Vector3) -> Vector3:
	if at.y > SEA - 0.55:                     # not up to the knees: it only pulls at the feet
		return Vector3.ZERO
	var o := out(lands, at.x, at.z)
	var k := smoothstep(FREE, FULL, float(o[0]))
	if k <= 0.0:
		return Vector3.ZERO
	return (o[1] as Vector3) * CARRIES * k


## m of sea over somebody's feet: the open sea or tonight's flood, whichever stands higher. `ebb`: it has run out.
static func deep(at: Vector3, flood: float, ebb := false) -> float:
	return maxf(flood, 0.0 if ebb or at.y > SEA else SEA) - at.y


## × for the legs: water up to the chest leaves less than half of one's speed.
static func wades(deep: float) -> float:
	return lerpf(1.0, 0.42, smoothstep(0.15, 1.25, deep))
