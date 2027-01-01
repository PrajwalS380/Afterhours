class_name KvRamps
extends RefCounted
## Smooth ramps over stairs, worked out from the blocks (answer 28): the body slides up them on layer 1 while the feet
## stand on the true treads (KvWalker.FEET_LAYER). Every block whose name ends with "step" counts as a tread,
## and so do the steps into the sea ("ghat").

const LOW := 0.05
const HIGH := 0.30                       ## a higher edge isn't a step, it's something to climb
const GAP := 0.22                        ## m, as far may the floor begin behind the last tread
const LONG := 0.36                       ## m, the longest piece in front of one step


## Each piece: eight or six points of a wedge, ready for a ConvexPolygonShape3D.
static func of(plan: KvLanePlan) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var steps: Array[KvLanePlan.Block] = []
	for b in plan.blocks:
		if b.name.ends_with("step"):
			steps.append(b)
	for i in steps.size():
		var b := steps[i]
		var before: KvLanePlan.Block = null            # the one below in the same run
		var after: KvLanePlan.Block = null
		for j: int in [i - 1, i + 1]:
			if j < 0 or j >= steps.size() or steps[j].group != b.group or steps[j].name != b.name:
				continue
			var rise := steps[j].hi.y - b.hi.y
			if _way(b, steps[j]) != Vector3.ZERO and absf(rise) > LOW and absf(rise) < HIGH:
				if rise < 0.0: before = steps[j]
				else: after = steps[j]
		var ways: Array[Vector3] = []                  # the way up
		if before: ways = [_way(before, b)]
		elif after: ways = [_way(b, after)]
		else: ways = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]
		for w in ways:
			_front(plan, b, w, before, out)
			if after == null:
				_top(plan, b, w, out)
	for b in plan.blocks:                              # steps into the sea: each block lies under the next, so it has an edge on every side
		if b.name in ["ghat", "wet ghat"]:
			for w: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
				_front(plan, b, w, null, out)
	return out


## The way from one tread to the next, or zero when they don't touch.
static func _way(a: KvLanePlan.Block, b: KvLanePlan.Block) -> Vector3:
	var ox := minf(a.hi.x, b.hi.x) - maxf(a.lo.x, b.lo.x)
	var oz := minf(a.hi.z, b.hi.z) - maxf(a.lo.z, b.lo.z)
	if absf(ox) < 0.03 and oz > 0.3:
		return Vector3.RIGHT if b.lo.x > a.lo.x else Vector3.LEFT
	if absf(oz) < 0.03 and ox > 0.3:
		return Vector3.BACK if b.lo.z > a.lo.z else Vector3.FORWARD
	return Vector3.ZERO


## The wedge that lies in front of the edge of b.
static func _front(plan: KvLanePlan, b: KvLanePlan.Block, w: Vector3, before: KvLanePlan.Block, out: Array[PackedVector3Array]) -> void:
	var mid := (b.lo + b.hi) * 0.5
	var half := (b.hi - b.lo) * 0.5
	var edge := mid - w * absf(half.dot(w))
	edge.y = b.hi.y
	var long := minf(absf((b.hi - b.lo).dot(w)), LONG)
	var low := NAN
	if before:
		long = minf(absf((before.hi - before.lo).dot(w)), LONG)
		low = before.hi.y
	else:
		low = _under(plan, edge - w * long * 0.9, b.hi.y)
		if plan.wide:                                 # the bare ground of the big island isn't a block
			var land := plan.wide.level(edge.x - w.x * long * 0.9, edge.z - w.z * long * 0.9)
			if land < b.hi.y:
				low = land if is_nan(low) else maxf(low, land)
	if is_nan(low) or b.hi.y - low < LOW or b.hi.y - low > HIGH:
		return
	_wedge(edge, w, absf(half.dot(w.cross(Vector3.UP))), long, low, b.hi.y, out)


## The last tread goes up to a floor: the wedge lies on the tread itself.
static func _top(plan: KvLanePlan, b: KvLanePlan.Block, w: Vector3, out: Array[PackedVector3Array]) -> void:
	var mid := (b.lo + b.hi) * 0.5
	var half := (b.hi - b.lo) * 0.5
	var edge := mid + w * absf(half.dot(w))
	var high := NAN
	for far: float in [0.05, GAP]:
		if is_nan(high) or high < b.hi.y:
			high = _under(plan, edge + w * far + Vector3.UP * (b.hi.y - edge.y), b.hi.y + HIGH)
	if is_nan(high) or high - b.hi.y < LOW:
		return
	edge.y = high
	_wedge(edge, w, absf(half.dot(w.cross(Vector3.UP))), minf(absf((b.hi - b.lo).dot(w)), LONG), b.hi.y, high, out)


static func _wedge(edge: Vector3, w: Vector3, wide: float, long: float, low: float, high: float, out: Array[PackedVector3Array]) -> void:
	var side := w.cross(Vector3.UP) * wide
	var p := PackedVector3Array()
	for s: Vector3 in [side, -side]:
		p.append(Vector3(edge.x, high, edge.z) + s)
		p.append(Vector3(edge.x, low - 0.1, edge.z) + s)
		var foot := edge - w * long + s
		p.append(Vector3(foot.x, low, foot.z))
		p.append(Vector3(foot.x, low - 0.1, foot.z))
	out.append(p)


## The highest top at this point that isn't above `most`.
static func _under(plan: KvLanePlan, at: Vector3, most: float) -> float:
	var y := NAN
	for b in plan.blocks:
		if at.x < b.lo.x or at.x > b.hi.x or at.z < b.lo.z or at.z > b.hi.z:
			continue
		var t := b.top(at.x, at.z)
		if t <= most + 0.001 and (is_nan(y) or t > y):
			y = t
	return y
