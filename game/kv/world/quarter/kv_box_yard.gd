class_name KvBoxYard
extends Node3D
## The box yard of the port quarter (K-38): 60 steel boxes, a ladder welded on every stack, and what lies between them.
## Only looks: boxes, ladders and heaps are in tools/kv/quarter/plan.py.
##   b.mesh of one box: KvBoxYard.steel(KvBuild.new(), where, colour, n)

const PAINT := [Color(0.52, 0.25, 0.18, 0.72), Color(0.23, 0.38, 0.46, 0.68), Color(0.60, 0.48, 0.27, 0.74), Color(0.29, 0.40, 0.31, 0.72), Color(0.56, 0.56, 0.52, 0.74), Color(0.21, 0.28, 0.42, 0.7), Color(0.58, 0.34, 0.19, 0.75)]
const RUSTY := Color(0.33, 0.185, 0.115, 0.92)
const IRON := Color(0.10, 0.115, 0.12, 0.55)
const NEAR := [13.0, 20.0, 30.0]         ## m, for each picture setting: nearer than this the folds are real
const FAR := 60.0
const PIECE := 20.0                      ## m of yard in one mesh: the engine gives each only 8 lamps

var lane: KvLane
var pieces: Array[Dictionary] = []       ## {box: AABB, near, plain}
var far: MeshInstance3D
var _job := -1
var _raw := []
var _all := []


static func covers(b: KvLanePlan.Block) -> bool:
	return b.group == "boxes" or b.group == "yard things"


func setup(lane_: KvLane) -> void:
	begin(lane_)
	finish()


## The shapes are worked out by a helper while the rest of the quarter is built. finish() waits for it and hangs them up.
func begin(lane_: KvLane) -> void:
	lane = lane_
	name = "BoxYard"
	_job = WorkerThreadPool.add_task(_shape, true, "box yard")


func finish() -> void:
	WorkerThreadPool.wait_for_task_completion(_job)
	for q: Array in _raw:
		pieces.append({"box": q[1], "near": _put(q[2], "near %s" % q[0]), "plain": _put(q[3], "plain %s" % q[0])})
	far = _put(_all, "far")
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_raw.clear()
	_all.clear()


## In another thread: only numbers, nothing that touches the picture.
func _shape() -> void:
	var d := KvQuarterPlan.data()
	var all := KvBuild.new()
	var parts := {}
	var n := 0
	for b: Array in d.boxes:
		var key := Vector2i(int(b[0] / PIECE), int((b[1] - 102.0) / 16.0))
		if not parts.has(key):
			parts[key] = [KvBuild.new(), KvBuild.new(), AABB(Vector3(b[0], 2, b[1]), Vector3.ZERO)]
		var where := box_at(lane.plan, b)
		var c := colour(n)
		var doors := side_of(d, b) < 0.0                      # its doors look away from the ladder
		if not doors:
			where = where * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		steel(parts[key][0], where, c, n)
		plain(parts[key][1], where, c)
		plain(all, where, c)
		parts[key][2] = (parts[key][2] as AABB).merge(AABB(where.origin - Vector3(3.05, 0, 1.22), Vector3(6.1, 2.6, 2.44)))
		n += 1
	for l: Array in lane.plan.climbs:
		var key := Vector2i(int((l[0].x - 3.0 * l[2].x) / PIECE), int((l[0].z - 102.0) / 16.0))
		if parts.has(key):
			ladder(parts[key][0], l[0], l[1].y, l[2])
			ladder(parts[key][1], l[0], l[1].y, l[2], false)
	for b in lane.plan.blocks:
		if b.group == "yard things":
			var key := Vector2i(int(b.lo.x / PIECE), int((b.lo.z - 102.0) / 16.0))
			if not parts.has(key):
				key = Vector2i(clampi(key.x, 1, 4), clampi(key.y, 0, 2))
			for k in 2:
				_thing(parts[key][k], b, k == 0)
	for key: Vector2i in parts:
		_bays(parts[key][0], parts[key][2])
		_bays(parts[key][1], parts[key][2])
		_raw.append([key, parts[key][2], parts[key][0].lists(), parts[key][1].lists()])
	_all = all.lists()


func look_from(eye: Vector3, tier: int) -> void:
	var least := INF
	for p in pieces:
		p.gap = _gap(p.box, eye)
		least = minf(least, p.gap)
	far.visible = least > FAR
	var seen := KvSeen.from(eye, lane.plan.level)
	for i in pieces.size():
		var p := pieces[i]
		if not KvSeen.has(seen, "yard %d" % i):
			p.near.visible = false
			p.plain.visible = false
			continue
		var fine: bool = p.gap < NEAR[tier] + (1.5 if p.near.visible else 0.0)
		p.near.visible = fine and not far.visible
		p.plain.visible = not fine and not far.visible


static func _gap(b: AABB, eye: Vector3) -> float:
	return eye.distance_to(eye.clamp(b.position, b.end))


func _put(a: Array, n: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = KvBuild.mesh_of(a)
	m.material_override = KvThings.material()
	m.set_instance_shader_parameter("dust", 0.06)
	m.set_instance_shader_parameter("wet", 0.9)
	KvThings.outside(m, 0.6)
	add_child(m)
	return m


## The middle of a box's floor. The boxes of a stack don't lie exactly over each other, but nothing leaves its block by more than a finger.
static func box_at(plan: KvLanePlan, b: Array) -> Transform3D:
	var d := KvQuarterPlan.data()
	return KvBuild.at(Vector3(b[0] + d.box[0] * 0.5, KvQuarterPlan.height(plan, b[0] + d.box[0] * 0.5) + d.box[1] * b[2], b[1] + d.box[2] * 0.5))


static func side_of(d: Dictionary, b: Array) -> float:
	for c: Array in d.climbs:
		if absf(c[1] - b[1] - d.box[2] * 0.5) < 0.1 and c[0] > b[0] - 0.1 and c[0] < b[0] + d.box[0] + 0.1:
			return -1.0 if c[2] == "-x" else 1.0
	return 1.0


static func colour(n: int) -> Color:
	var c: Color = PAINT[(n * 11 + n / 3 * 5 + n / 7) % PAINT.size()]
	return c.darkened(0.12 * (n * 7 % 3)).lerp(Color(0.50, 0.48, 0.44, c.a), 0.10 * (n * 5 % 4))      # the sun has eaten some of them


## One steel box: feet at the origin, 6.1 m along x, its doors at +x.
static func steel(b: KvBuild, where: Transform3D, c: Color, n: int) -> void:
	var d := KvQuarterPlan.data()
	var s := Vector3(d.box[0], d.box[1], d.box[2])
	var h := s * 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 380 + n
	var frame := c.darkened(0.22)
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	_folds(b, where, Vector3(-h.x + 0.13, 0, h.z), Vector3.RIGHT, Vector3.BACK, s.x - 0.26, s.y, 17, c)
	_folds(b, where, Vector3(h.x - 0.13, 0, -h.z), Vector3.LEFT, Vector3.FORWARD, s.x - 0.26, s.y, 17, c)
	_folds(b, where, Vector3(-h.x, 0, -h.z + 0.13), Vector3.BACK, Vector3.LEFT, s.z - 0.26, s.y, 7, c)
	for i in 6:                                               # the roof: flat folds, rust where water stands
		var x0 := -h.x + 0.1 + (s.x - 0.2) * i / 6.0
		var x1 := x0 + (s.x - 0.2) / 6.0 - 0.05
		var top := c.darkened(0.15).lerp(RUSTY, rng.randf() * 0.75)
		_q(b, where, [Vector3(x0, s.y - 0.012, h.z - 0.1), Vector3(x1, s.y - 0.012, h.z - 0.1), Vector3(x1, s.y - 0.012, -h.z + 0.1), Vector3(x0, s.y - 0.012, -h.z + 0.1)], Vector3.UP, top)
		_q(b, where, [Vector3(x1, s.y - 0.026, h.z - 0.1), Vector3(x1 + 0.05, s.y - 0.026, h.z - 0.1), Vector3(x1 + 0.05, s.y - 0.026, -h.z + 0.1), Vector3(x1, s.y - 0.026, -h.z + 0.1)], Vector3.UP, top.darkened(0.4))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			b.box(where * KvBuild.at(Vector3(x * (h.x - 0.065), h.y, z * (h.z - 0.065))), Vector3(0.13, s.y - 0.22, 0.13), frame)
			for y: float in [0.06, s.y - 0.06]:                # the castings at its corners, with the hole for the hook
				b.uv2 = Vector2(KvBuild.METAL, 0)
				b.box(where * KvBuild.at(Vector3(x * (h.x - 0.075), y, z * (h.z - 0.07))), Vector3(0.158, 0.12, 0.148), RUSTY.lerp(c, 0.3))
				b.box(where * KvBuild.at(Vector3(x * (h.x - 0.085), y, z * (h.z + 0.001))), Vector3(0.07, 0.05, 0.012), Color(0.01, 0.01, 0.01, 1))
				b.uv2 = Vector2(KvBuild.PAINT, 0)
	for z: float in [-1.0, 1.0]:
		b.box(where * KvBuild.at(Vector3(0, 0.07, z * (h.z - 0.05))), Vector3(s.x - 0.3, 0.14, 0.10), frame.lerp(RUSTY, 0.35))
		b.box(where * KvBuild.at(Vector3(0, s.y - 0.05, z * (h.z - 0.04))), Vector3(s.x - 0.3, 0.09, 0.08), frame)
		for k: float in [-1.02, 1.02]:                          # where the fork of the lorry goes in
			b.box(where * KvBuild.at(Vector3(k, 0.07, z * (h.z + 0.0005))), Vector3(0.36, 0.10, 0.006), Color(0.012, 0.012, 0.012, 1))
	b.box(where * KvBuild.at(Vector3(-h.x + 0.05, 0.07, 0)), Vector3(0.10, 0.14, s.z - 0.3), frame.lerp(RUSTY, 0.35))
	for x: float in [-1.0, 1.0]:
		b.box(where * KvBuild.at(Vector3(x * (h.x - 0.05), s.y - 0.06, 0)), Vector3(0.10, 0.12, s.z - 0.3), frame)
	b.box(where * KvBuild.at(Vector3(h.x - 0.05, 0.07, 0)), Vector3(0.10, 0.14, s.z - 0.3), frame.lerp(RUSTY, 0.5))
	for z: float in [-1.0, 1.0]:                               # two doors, four bars, their handles
		var mid := z * (h.z - 0.13) * 0.5
		var wide := h.z - 0.145
		b.box(where * KvBuild.at(Vector3(h.x - 0.10, h.y + 0.01, mid)), Vector3(0.05, s.y - 0.28, wide), c)
		for y: float in [0.62, 1.27, 1.92]:
			b.box(where * KvBuild.at(Vector3(h.x - 0.078, y, mid)), Vector3(0.022, 0.36, wide - 0.10), c.darkened(0.10))
		b.uv2 = Vector2(KvBuild.METAL, 0)
		for k: float in [-0.27, 0.27]:
			var rod := mid + k
			b.rod([where * Vector3(h.x - 0.035, 0.10, rod), where * Vector3(h.x - 0.035, s.y - 0.10, rod)], 0.017, Color(0.24, 0.23, 0.21, 0.5).lerp(RUSTY, 0.4), 5)
			for y: float in [0.24, 1.05, 1.55, 2.36]:
				b.box(where * KvBuild.at(Vector3(h.x - 0.045, y, rod)), Vector3(0.05, 0.05, 0.09), RUSTY)
			_stick(b, where, Vector3(h.x - 0.018, 1.05, rod), Vector3(h.x - 0.018, 1.02 + 0.02 * (n % 3), rod - signf(k) * 0.24), 0.012, IRON)
		b.uv2 = Vector2(KvBuild.PAINT, 0)
	for k in 16:                                              # rust runs down from the upper edge, and blooms at the foot
		var z := 1.0 if rng.randf() < 0.5 else -1.0
		var x := rng.randf_range(-h.x + 0.3, h.x - 0.4)
		var wide := rng.randf_range(0.02, 0.10)
		var from := s.y - 0.09 if k % 3 else rng.randf_range(0.9, 1.9)
		var long := rng.randf_range(0.25, 1.3)
		_fade(b, where, Vector3(x, from, z * (h.z + 0.002)), Vector3(wide * z, 0, 0), minf(long, from - 0.12), Vector3(0, 0, z), RUSTY, c)
	for k in 5:                                               # and patches where the paint has gone altogether
		var z := 1.0 if rng.randf() < 0.5 else -1.0
		var mid := Vector3(rng.randf_range(-h.x + 0.5, h.x - 0.6), rng.randf_range(0.3, 1.3), z * (h.z + 0.0015))
		var r := Vector2(rng.randf_range(0.08, 0.30), rng.randf_range(0.06, 0.24))
		for i in 7:
			var a := TAU * i / 7.0
			var e := TAU * (i + 1) / 7.0
			var ka := 0.7 + 0.3 * sin(i * 2.7 + k)
			var ke := 0.7 + 0.3 * sin((i + 1) % 7 * 2.7 + k)
			_q(b, where, [mid, mid, mid + Vector3(cos(e) * r.x * ke * z, sin(e) * r.y * ke, 0), mid + Vector3(cos(a) * r.x * ka * z, sin(a) * r.y * ka, 0)], Vector3(0, 0, z), [RUSTY, RUSTY, RUSTY.lerp(c, 0.5), RUSTY.lerp(c, 0.5)])
	if n % 3 == 0:                                            # an old company's band in white, nearly gone
		b.uv2 = Vector2(KvBuild.PAINT, 0)
		for z: float in [-1.0, 1.0]:
			for k in 11:
				if (k * 5 + n) % 7 == 0:
					continue
				var x := -h.x + 0.13 + 0.334 * (k + 3)
				b.box(where * KvBuild.at(Vector3(x + 0.085, 1.72 + 0.0 * k, z * (h.z - 0.014))), Vector3(0.125, 0.30, 0.006), c.lerp(Color(0.52, 0.50, 0.46, 0.8), 0.55))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.box(where * KvBuild.at(Vector3(h.x - 0.062, 1.98, h.z * 0.5)), Vector3(0.006, 0.17, 0.24), Color(0.42, 0.41, 0.38, 0.6))      # plates with nothing left to read
	b.box(where * KvBuild.at(Vector3(h.x - 0.062, 1.45, -h.z * 0.62)), Vector3(0.006, 0.12, 0.12), Color(0.46, 0.33, 0.05, 0.6))


static func _q(b: KvBuild, where: Transform3D, p: Array, out: Vector3, cs: Variant) -> void:
	b.quad(p.map(func(v: Vector3) -> Vector3: return where * v), where.basis * out, cs)


static func _stick(b: KvBuild, where: Transform3D, a: Vector3, z: Vector3, r: float, c: Color) -> void:
	b.rod([where * a, where * z], r, c, 4)


## Folded steel: `n` folds along `way`, 36 mm deep. The lowest hand's breadth is rusty.
static func _folds(b: KvBuild, where: Transform3D, a: Vector3, way: Vector3, out: Vector3, long: float, high: float, n: int, c: Color) -> void:
	var step := long / n
	const DEEP := 0.036
	var foot := c.lerp(RUSTY, 0.7)
	for i in n:
		var u0 := step * i
		var line := [[u0, 0.0], [u0 + step * 0.42, 0.0], [u0 + step * 0.52, DEEP], [u0 + step * 0.90, DEEP], [u0 + step, 0.0]]
		for k in 4:
			var p: Vector3 = a + way * line[k][0] - out * (0.008 + line[k][1])
			var q: Vector3 = a + way * line[k + 1][0] - out * (0.008 + line[k + 1][1])
			var turned_: Vector3 = (out * (line[k + 1][0] - line[k][0]) + way * (line[k + 1][1] - line[k][1])).normalized()
			var cc := c.darkened(0.12) if k == 2 else c
			var y1 := 0.40 + 0.12 * sin(i * 2.1 + a.z)
			_q(b, where, [p + Vector3(0, 0.12, 0), q + Vector3(0, 0.12, 0), q + Vector3(0, y1, 0), p + Vector3(0, y1, 0)], turned_, [foot, foot, cc, cc])
			_q(b, where, [p + Vector3(0, y1, 0), q + Vector3(0, y1, 0), q + Vector3(0, high - 0.08, 0), p + Vector3(0, high - 0.08, 0)], turned_, cc)


## A stripe that begins strong and is gone at its lower end.
static func _fade(b: KvBuild, where: Transform3D, from: Vector3, wide: Vector3, long: float, out: Vector3, c: Color, into: Color) -> void:
	var d := Vector3(0, -long, 0)
	_q(b, where, [from + d, from + wide + d, from + wide, from], out, [into, into, c, c])


## From further away: the same box with its folds painted on.
static func plain(b: KvBuild, where: Transform3D, c: Color) -> void:
	var d := KvQuarterPlan.data()
	var s := Vector3(d.box[0], d.box[1], d.box[2])
	var h := s * 0.5
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.box(where * KvBuild.at(Vector3(0, h.y, 0)), s - Vector3(0.02, 0.0, 0.02), c.darkened(0.16))
	for z: float in [-1.0, 1.0]:
		for i in 17:
			var x := -h.x + 0.13 + (s.x - 0.26) * i / 17.0
			_q(b, where, [Vector3(x, 0.16, z * h.z), Vector3(x + 0.19, 0.16, z * h.z), Vector3(x + 0.19, s.y - 0.1, z * h.z), Vector3(x, s.y - 0.1, z * h.z)], Vector3(0, 0, z), c)
	for z: float in [-0.75, -0.25, 0.25, 0.75]:
		_q(b, where, [Vector3(h.x, 0.1, z - 0.02), Vector3(h.x, 0.1, z + 0.02), Vector3(h.x, s.y - 0.1, z + 0.02), Vector3(h.x, s.y - 0.1, z - 0.02)], Vector3.RIGHT, IRON.lightened(0.1))


## Rungs of round iron, welded on. `foot`: on the ground at the steel, `top`: the height of the steel one climbs to.
static func ladder(b: KvBuild, foot: Vector3, top: float, out: Vector3, fine := true) -> void:
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var side := Vector3(-out.z, 0, out.x) * 0.22
	var c := Color(0.55, 0.42, 0.14, 0.75)
	for s: float in [-1.0, 1.0]:
		var p := foot + side * s + out * 0.13
		b.rod([p + Vector3(0, 0.12, 0), Vector3(p.x, top + 0.02, p.z), Vector3(p.x, top + 0.02, p.z) - out * 0.30], 0.019, c, 6 if fine else 3)
		var y := foot.y + 0.5
		while y < top and fine:
			_stick(b, Transform3D.IDENTITY, Vector3(p.x, y, p.z), Vector3(p.x, y, p.z) - out * 0.12, 0.012, RUSTY)
			y += 1.05
	var r := foot.y + 0.32
	while r < top - 0.05:
		b.rod([Vector3(foot.x, r, foot.z) + side + out * 0.13, Vector3(foot.x, r, foot.z) - side + out * 0.13], 0.0125, c.lerp(IRON, 0.4), 5 if fine else 3)
		r += 0.285


# ---------------------------------------------------------------- between the boxes

func _thing(b: KvBuild, k: KvLanePlan.Block, fine: bool) -> void:
	var c := Vector3((k.lo.x + k.hi.x) * 0.5, 0, (k.lo.z + k.hi.z) * 0.5)
	c.y = KvQuarterPlan.height(lane.plan, c.x)
	var n := absi(hash(k.lo))
	match k.name:
		"pallets":
			var wood := Color(0.42, 0.35, 0.26, 0.9)
			b.uv2 = Vector2(KvBuild.WOOD, 0)
			for i in 5:
				var t := KvBuild.at(c + Vector3(0.02 * sin(i * 2.2 + n), 0.144 * i, 0.012 * cos(i * 1.7)))
				if not fine:
					b.box(t * KvBuild.at(Vector3(0, 0.065, 0)), Vector3(1.14, 0.11, 0.5), wood.darkened(0.1 * (i % 2)))
					continue
				for x: float in [-0.52, 0.0, 0.52]:
					b.box(t * KvBuild.at(Vector3(x, 0.062, 0)), Vector3(0.09, 0.09, 0.5), wood.darkened(0.3))
				for z in 4:
					b.box(t * KvBuild.at(Vector3(0, 0.12, -0.2 + 0.133 * z)), Vector3(1.16, 0.02, 0.10), wood.lightened(0.05 * ((z + i) % 3)))
		"drums":
			for s: float in [-0.3, 0.3]:
				var p := KvBuild.at(c + Vector3(s, 0, 0))
				var paint: Color = [Color(0.18, 0.31, 0.46, 0.6), Color(0.50, 0.25, 0.16, 0.7), Color(0.26, 0.36, 0.27, 0.7)][(n + int(s > 0.0)) % 3]
				b.uv2 = Vector2(KvBuild.PAINT, 0)
				b.turned(p, [[0.0, 0.86], [0.27, 0.86], [0.272, 0.88], [0.288, 0.88], [0.288, 0.86], [0.283, 0.60], [0.293, 0.59], [0.283, 0.57], [0.283, 0.31], [0.293, 0.30], [0.283, 0.28], [0.283, 0.02], [0.288, 0.0]] if fine else [[0.0, 0.87], [0.285, 0.87], [0.285, 0.0]], paint, 18 if fine else 8)
				if fine:
					b.turned(p * KvBuild.at(Vector3(0.17, 0.862, 0.05)), [[0.0, 0.018], [0.03, 0.016], [0.034, 0.0]], IRON, 8)
		"tyres":
			b.uv2 = Vector2(KvBuild.MATT, 0)
			for i in 3:
				var t := KvBuild.at(c + Vector3(0.02 * sin(i * 3.0 + n), 0.10 + 0.205 * i, 0.02 * cos(i * 2.0 + n)))
				b.turned(t, [[0.15, 0.08], [0.20, 0.10], [0.27, 0.095], [0.297, 0.06], [0.297, -0.06], [0.27, -0.095], [0.20, -0.10], [0.15, -0.08], [0.17, 0.0], [0.15, 0.08]], Color(0.028, 0.028, 0.03, 0.85), 16 if fine else 8)
		"concrete":
			b.uv2 = Vector2(KvBuild.MATT, 0)
			var stone := Color(0.50, 0.49, 0.46, 0.92)
			for w: Array in [[0.30, 0.0, 0.30, 0.20], [0.30, 0.20, 0.14, 0.40], [0.14, 0.40, 0.10, 0.82]]:
				for s: float in [-1.0, 1.0]:
					var out := Vector3(s * (w[3] - w[1]), w[0] - w[2], 0).normalized()
					b.quad([c + Vector3(s * w[0], w[1], -1), c + Vector3(s * w[0], w[1], 1), c + Vector3(s * w[2], w[3], 1), c + Vector3(s * w[2], w[3], -1)], out, [stone.darkened(0.35 if w[1] == 0.0 else 0.0), stone.darkened(0.35 if w[1] == 0.0 else 0.0), stone, stone])
				for z: float in [-1.0, 1.0]:
					b.quad([c + Vector3(-w[0], w[1], z), c + Vector3(w[0], w[1], z), c + Vector3(w[2], w[3], z), c + Vector3(-w[2], w[3], z)], Vector3(0, 0, z), stone.darkened(0.1))
			b.quad([c + Vector3(-0.10, 0.82, 1), c + Vector3(0.10, 0.82, 1), c + Vector3(0.10, 0.82, -1), c + Vector3(-0.10, 0.82, -1)], Vector3.UP, stone.lightened(0.1))
			b.uv2 = Vector2(KvBuild.PAINT, 0)
			for z in 4:                                         # yellow and black once
				if (z + n) % 4:
					for s: float in [-1.0, 1.0]:
						b.box(Transform3D(Basis(Vector3.BACK, s * 0.095), c + Vector3(s * 0.1195, 0.62, -0.75 + 0.5 * z)), Vector3(0.008, 0.26, 0.22), Color(0.56, 0.44, 0.16, 0.9))


## The bays painted on the ground, worn off where wheels go, and oil where lorries stood.
func _bays(b: KvBuild, box: AABB) -> void:
	var d := KvQuarterPlan.data()
	var seen := {}
	for q: Array in d.boxes:
		var p := Vector2(q[0], q[1])
		if seen.has(p) or q[0] < box.position.x - 0.1 or q[0] > box.end.x or q[1] < box.position.z - 0.1 or q[1] > box.end.z:
			continue
		seen[p] = true
		b.uv2 = Vector2(KvBuild.PAINT, 0)
		var white := Color(0.62, 0.60, 0.54, 0.9)
		for z: float in [p.y - 0.35, p.y + d.box[2] + 0.35]:
			for k in 5:
				if (int(p.x) * 3 + int(z) + k * 5) % 7 > 1:
					_flat(b, p.x - 0.4 + 1.38 * k, p.x - 0.4 + 1.38 * k + 1.2, z - 0.05, z + 0.05, white.darkened(0.12 * (k * 3 % 4)))
		b.uv2 = Vector2(5, 0)
		var n := absi(hash(p))
		if n % 3 == 0:
			var o := Vector3(p.x + 6.9 + n % 3 * 0.8, 0, p.y + 1.0 + n % 5 * 0.3)
			o.y = KvQuarterPlan.height(lane.plan, o.x) + 0.004
			b.turned(Transform3D(Basis(Vector3.BACK, atan(lane.plan.data.slope)) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), o), [[0.0, 0.006], [0.42 + n % 4 * 0.1, 0.004], [0.55 + n % 4 * 0.1, 0.0]], Color(0.012, 0.012, 0.014, 0.22), 14)


func _flat(b: KvBuild, x0: float, x1: float, z0: float, z1: float, c: Color) -> void:
	var y0 := KvQuarterPlan.height(lane.plan, x0) + 0.006
	var y1 := KvQuarterPlan.height(lane.plan, x1) + 0.006
	b.quad([Vector3(x0, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x0, y0, z0)], Vector3.UP, c)
