class_name KvStreetThings
extends Node3D
## What one hides behind on the ways of the port (O-4, D-1936): cable reels, crates, sandbags, bales, carts, engines, barriers,
## boilers, boats and mooring stones. Only looks: where they stand is in tools/kv/quarter/street_things.json. Each fills its
## block, so what hides you also looks as if it does.

const NEAR := [11.0, 17.0, 26.0]         ## m, for each picture setting: nearer than this every sack is round
const PIECE := 12.0                      ## m of ground in one mesh: the engine gives each only 8 lamps
const TEAK := Color(0.33, 0.25, 0.17, 0.85)
const GREY_WOOD := Color(0.40, 0.36, 0.30, 0.92)
const IRON := Color(0.10, 0.115, 0.12, 0.55)
const RUSTY := Color(0.33, 0.185, 0.115, 0.92)
const JUTE := Color(0.46, 0.38, 0.26, 0.96)
const ROPE := Color(0.42, 0.33, 0.20, 0.95)
const STONE := Color(0.42, 0.40, 0.37, 0.9)
const PAINT := [Color(0.20, 0.36, 0.40, 0.55), Color(0.46, 0.20, 0.13, 0.6), Color(0.56, 0.44, 0.18, 0.6), Color(0.27, 0.38, 0.27, 0.6), Color(0.20, 0.27, 0.42, 0.55)]

var lane: KvLane
var pieces: Array[Dictionary] = []       ## {box: AABB, near, plain}
var _job := -1
var _raw := []


static func covers(b: KvLanePlan.Block) -> bool:
	return b.group == "street things"


func begin(lane_: KvLane) -> void:
	lane = lane_
	name = "StreetThings"
	_job = WorkerThreadPool.add_task(_shape, true, "street things")


func finish() -> void:
	WorkerThreadPool.wait_for_task_completion(_job)
	for q: Array in _raw:
		pieces.append({"box": q[0], "near": _put(q[1]), "plain": _put(q[2])})
	_raw.clear()


func look_from(eye: Vector3, tier: int) -> void:
	for p in pieces:
		var fine: bool = KvBoxYard._gap(p.box, eye) < NEAR[tier] + (1.5 if p.near.visible else 0.0)
		p.near.visible = fine
		var casts := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if fine else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if p.plain.cast_shadow != casts:                     # near by the plain one stays, for the shadow alone
			p.plain.cast_shadow = casts


func _put(a: Array) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = KvBuild.mesh_of(a)
	m.material_override = KvThings.material()
	m.set_instance_shader_parameter("dust", 0.05)
	m.set_instance_shader_parameter("wet", 0.9)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	KvThings.outside(m, 0.6)
	add_child(m)
	return m


## In another thread: only numbers.
func _shape() -> void:
	var parts := {}
	for b in lane.plan.blocks:
		if not covers(b):
			continue
		var mid := (b.lo + b.hi) * 0.5
		var key := Vector2i(floori(mid.x / PIECE), floori(mid.z / PIECE))
		if not parts.has(key):
			parts[key] = [AABB(b.lo, b.hi - b.lo), KvBuild.new(), KvBuild.new()]
		parts[key][0] = (parts[key][0] as AABB).merge(AABB(b.lo, b.hi - b.lo))
		for k in 2:
			draw(parts[key][1 + k], b.name, where_of(lane.plan, b), size_of(b), absi(hash(b.lo)), k == 0)
	for key: Vector2i in parts:
		_raw.append([parts[key][0], parts[key][1].lists(), parts[key][2].lists()])


## Its middle on the ground, x along its longer side.
static func where_of(plan: KvLanePlan, b: KvLanePlan.Block) -> Transform3D:
	var x := (b.lo.x + b.hi.x) * 0.5
	var long_z := b.hi.z - b.lo.z > b.hi.x - b.lo.x
	var turn := (PI / 2.0 if long_z else 0.0) + (PI if absi(hash(b.lo)) % 2 else 0.0)
	return Transform3D(Basis(Vector3.UP, turn), Vector3(x, KvQuarterPlan.height(plan, x), (b.lo.z + b.hi.z) * 0.5))


## m along, high, across.
static func size_of(b: KvLanePlan.Block) -> Vector3:
	var s := b.hi - b.lo
	return Vector3(maxf(s.x, s.z), s.y - 0.2, minf(s.x, s.z))


static func draw(b: KvBuild, kind: String, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	match kind:
		"cable reel": _reel(b, w, s, n, fine)
		"crates": _crates(b, w, s, n, fine)
		"sandbags": _bags(b, w, s, n, fine)
		"bales": _bales(b, w, s, n, fine)
		"hand cart": _cart(b, w, s, n, fine)
		"engine": _engine(b, w, s, n, fine)
		"barrier": _barrier(b, w, s, n, fine)
		"boiler": _boiler(b, w, s, n, fine)
		"boat": _boat(b, w, s, n, fine)
		"anchor stones": _stones(b, w, s, n, fine)


## Something soft that lies: `flat` 1 is a brick, 0 an egg.
static func pillow(b: KvBuild, w: Transform3D, half: Vector3, c: Color, flat := 0.55, around := 10, up := 6) -> void:
	var soft := func(v: float) -> float: return signf(v) * pow(absf(v), 1.0 - flat)
	var point := func(i: int, k: int) -> Vector3:
		var a := TAU * i / around
		var e := lerpf(-PI / 2.0, PI / 2.0, float(k) / up)
		return Vector3(soft.call(cos(a)) * soft.call(cos(e)) * half.x, soft.call(sin(e)) * half.y, soft.call(sin(a)) * soft.call(cos(e)) * half.z)
	var smooth := func(p: Vector3) -> Vector3: return (w.basis * Vector3(signf(p.x) * pow(absf(p.x / half.x), 1.0 + flat * 3.0) / half.x, signf(p.y) * pow(absf(p.y / half.y), 1.0 + flat * 3.0) / half.y, signf(p.z) * pow(absf(p.z / half.z), 1.0 + flat * 3.0) / half.z)).normalized()
	var ink := func(p: Vector3) -> Color:                       # dirt and shade where one lies on the next
		var low := 0.62 + 0.38 * smoothstep(-1.0, 0.25, p.y / half.y)
		return Color(c.r * low, c.g * low, c.b * low, c.a)
	for k in up:
		for i in around:
			var q := [point.call(i, k), point.call(i + 1, k), point.call(i + 1, k + 1), point.call(i, k + 1)]
			_soft(b, w, q, q.map(smooth), q.map(ink))


## Four corners round, each with its own way to look: no edges where there are none.
static func _soft(b: KvBuild, w: Transform3D, q: Array, outs: Array, cs: Array) -> void:
	var a: Vector3 = q[0]
	var turn: bool = (w.basis * (q[2] - a)).cross(w.basis * (q[3] - q[1])).dot(outs[0] + outs[1] + outs[2] + outs[3]) > 0.0
	for j: int in [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]:
		b.corner(w * q[j], outs[j], cs[j], Vector2(q[j].x, q[j].y + q[j].z))
	b.count += 2


static func _turned_z(w: Transform3D, z: float) -> Transform3D:
	return w * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, z))


static func _reel(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	var r := s.x * 0.5
	var h := s.z * 0.5
	var t := w * KvBuild.at(Vector3(0, r, 0))
	var sides := 28 if fine else 12
	var wood := GREY_WOOD.lerp(TEAK, 0.25 * (n % 4))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for z: float in [-1.0, 1.0]:
		b.turned(_turned_z(t, z * (h - 0.035)), [[0.0, 0.035], [r, 0.035], [r, -0.035], [0.0, -0.035]], wood, sides)
	b.uv2 = Vector2(KvBuild.MATT, 0)
	var cable := Color(0.03, 0.031, 0.034, 0.6) if n % 2 else ROPE
	var line := [[r * 0.40, h - 0.07]]
	var turns := 9 if fine else 1
	for i in turns:                                          # layer after layer, each turn a little round
		var y0 := lerpf(h - 0.08, -h + 0.08, float(i) / turns)
		var y1 := lerpf(h - 0.08, -h + 0.08, float(i + 1) / turns)
		line += [[r * 0.70, y0 - 0.004], [r * 0.735, (y0 + y1) * 0.5]]
	line += [[r * 0.70, -h + 0.08], [r * 0.40, -h + 0.07]]
	b.turned(_turned_z(t, 0.0), line, cable, sides)
	if not fine:
		return
	for z: float in [-1.0, 1.0]:
		var face := z * (h + 0.001)
		b.uv2 = Vector2(KvBuild.WOOD, 0)
		for k in 3:                                           # battens across its boards
			b.box(t * Transform3D(Basis(Vector3.BACK, PI / 3.0 * k + n), Vector3(0, 0, z * (h + 0.012 - 0.004 * k))), Vector3(r * 1.86, 0.12, 0.024), wood.darkened(0.18 + 0.05 * k))
		b.uv2 = Vector2(KvBuild.RUST, 0)
		b.turned(_turned_z(t, face), [[0.0, 0.03], [0.10, 0.03], [0.10, -0.03], [0.0, -0.03]], RUSTY, 10)
		for k in 6:
			var a := TAU * (k + 0.5) / 6.0
			b.turned(_turned_z(t * KvBuild.at(Vector3(cos(a), sin(a), 0) * r * 0.55), face), [[0.0, 0.022], [0.022, 0.018], [0.024, -0.018], [0.0, -0.022]], RUSTY, 6)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [-1.0, 1.0]:                              # so that it doesn't roll away
		b.box(w * Transform3D(Basis(Vector3.BACK, x * 0.5), Vector3(x * r * 0.62, 0.06, 0)), Vector3(0.26, 0.10, s.z * 0.8), wood.darkened(0.3))
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.rod([t * Vector3(r * 0.71, 0.05, 0.1), w * Vector3(r * 0.86, 0.10, 0.12), w * Vector3(r * 0.92, 0.02, 0.2)], 0.018, cable, 6)      # a loose end


static func _slats(b: KvBuild, w: Transform3D, s: Vector3, c: Color, fine: bool) -> void:
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	if not fine:
		b.box(w * KvBuild.at(Vector3(0, s.y * 0.5, 0)), s, c.darkened(0.12))
		return
	var rows := maxi(roundi(s.y / 0.13), 2)
	b.box(w * KvBuild.at(Vector3(0, s.y * 0.5, 0)), s - Vector3(0.06, 0.05, 0.06), Color(0.035, 0.03, 0.028, 1))      # it's dark inside
	for k in rows:
		var y := s.y * (k + 0.5) / rows
		var tone := c.lightened(0.05 * ((k * 5) % 3)).darkened(0.06 * ((k * 3) % 2))
		for z: float in [-1.0, 1.0]:
			b.box(w * KvBuild.at(Vector3(0, y, z * (s.z * 0.5 - 0.022))), Vector3(s.x - 0.02, s.y / rows - 0.018, 0.018), tone)
			b.box(w * KvBuild.at(Vector3(z * (s.x * 0.5 - 0.022), y, 0)), Vector3(0.018, s.y / rows - 0.018, s.z - 0.06), tone)
	for k in 4:
		b.box(w * KvBuild.at(Vector3(0, s.y - 0.012, s.z * (-0.375 + 0.25 * k))), Vector3(s.x - 0.02, 0.022, s.z * 0.25 - 0.014), c.lightened(0.03 * (k % 2)))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:                          # battens at the corners
			b.box(w * KvBuild.at(Vector3(x * (s.x * 0.5 - 0.05), s.y * 0.5, z * (s.z * 0.5 - 0.006))), Vector3(0.085, s.y, 0.02), c.darkened(0.2))


static func _crates(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	var low := s.y * 0.54
	_slats(b, w * KvBuild.at(Vector3(-s.x * 0.21, 0, 0)), Vector3(s.x * 0.56, low, s.z * 0.96), GREY_WOOD, fine)
	_slats(b, w * KvBuild.at(Vector3(s.x * 0.285, 0, 0.01)), Vector3(s.x * 0.41, low * 0.94, s.z * 0.90), TEAK.lightened(0.05), fine)
	_slats(b, w * Transform3D(Basis(Vector3.UP, 0.06 * (n % 3 - 1)), Vector3(-s.x * 0.10, low, -0.01)), Vector3(s.x * 0.62, s.y - low, s.z * 0.84), TEAK, fine)
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	pillow(b, w * Transform3D(Basis(Vector3.UP, 0.3), Vector3(s.x * 0.36, low + 0.09, 0)), Vector3(s.x * 0.14, 0.11, s.z * 0.32), JUTE, 0.35, 10 if fine else 6, 6 if fine else 3)


static func _bags(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	var rows := 6
	var high := s.y / rows
	for k in rows:
		var many := 4 if k % 2 == 0 else 3
		var wide := s.x / 4.0
		for i in many:
			var x := (i - (many - 1) * 0.5) * wide
			var j := (n + k * 7 + i * 13) % 9
			var c := JUTE.lerp(Color(0.38, 0.37, 0.32, 0.96), 0.12 * j).darkened(0.05 * (j % 3))
			var t := w * Transform3D(Basis(Vector3.UP, 0.05 * (j % 3 - 1)) * Basis(Vector3.BACK, 0.03 * (j % 4 - 1.5)), Vector3(x + 0.01 * (j - 4), high * (k + 0.5), 0.012 * (j % 5 - 2)))
			pillow(b, t, Vector3(wide * 0.53, high * 0.60, s.z * (0.49 - 0.012 * k)), c, 0.60, 12 if fine else 6, 4 if fine else 2)
			if fine:                                           # the tied end
				pillow(b, t * KvBuild.at(Vector3(wide * 0.50, 0.0, 0.03 * (j % 3 - 1))), Vector3(0.03, high * 0.30, 0.05), c.darkened(0.15), 0.2, 6, 2)


static func _bales(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	for q: Array in [[-0.25, 0.0, 0.49, 0.52, 0.0], [0.25, 0.0, 0.49, 0.52, 0.04], [-0.03, 0.50, 0.54, 0.50, -0.05]]:
		var half := Vector3(s.x * q[2], s.y * q[3], s.z * 0.97) * 0.5
		var t := w * Transform3D(Basis(Vector3.UP, q[4]), Vector3(s.x * q[0], s.y * q[1] + half.y, 0))
		b.uv2 = Vector2(KvBuild.CLOTH, 0)
		var c := JUTE.lerp(Color(0.52, 0.46, 0.34, 0.97), 0.2 * ((n + int(q[0] * 9.0)) % 4))
		pillow(b, t, half, c, 0.80, 20 if fine else 8, 8 if fine else 4)
		if fine:
			b.uv2 = Vector2(KvBuild.MATT, 0)
			for x: float in [-0.5, 0.0, 0.5]:                    # ropes that cut in
				var ring := []
				for i in 17:
					var a := TAU * i / 16.0
					var e := Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.22), signf(sin(a)) * pow(absf(sin(a)), 0.22))
					ring.append(t * Vector3(x * half.x, e.y * half.y * 0.995, e.x * half.z * 0.995))
				b.rod(ring, 0.011, ROPE.darkened(0.2), 5)


## A cart turned on its side: its bed is the wall, its wheels stand out behind.
static func _cart(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	var paint: Color = PAINT[n % PAINT.size()]
	var z := -s.z * 0.44
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	var boards := 7 if fine else 1
	for i in boards:                                          # leaning a little
		var high := (s.y - 0.02) / boards
		b.box(w * Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0, high * (i + 0.5), z + 0.06 * high * i)), Vector3(s.x * (1.0 - 0.02 * ((i * 5 + n) % 3)), high - (0.012 if fine else 0.0), 0.035), GREY_WOOD.lightened(0.05 * ((i * 3 + n) % 3)))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	for x: float in [-1.0, 1.0]:
		b.box(w * KvBuild.at(Vector3(x * (s.x * 0.5 - 0.04), s.y * 0.5, z + 0.07)), Vector3(0.07, s.y, 0.09), paint)
	for y: float in [0.16, 0.86]:
		b.box(w * KvBuild.at(Vector3(0, s.y * y, z + 0.07 + 0.05 * y)), Vector3(s.x - 0.1, 0.08, 0.07), paint.darkened(0.12))
	var r := minf(s.y * 0.38, 0.43)                             # one wheel still turns on the upper end of the axle
	var hub := w * KvBuild.at(Vector3(0, s.y * 0.52, s.z * 0.42))
	b.uv2 = Vector2(KvBuild.METAL, 0)
	b.rod([w * Vector3(0, s.y * 0.52, z), hub.origin], 0.028, IRON, 6)
	var ring := []
	var parts := 22 if fine else 10
	for i in parts + 1:
		ring.append(hub * (Vector3(cos(TAU * i / parts), sin(TAU * i / parts), 0) * r))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.rod(ring, 0.030, TEAK, 6 if fine else 4)
	for i in 8:
		var a := TAU * i / 8.0 + n
		b.rod([hub.origin, hub * (Vector3(cos(a), sin(a), 0) * r)], 0.018, TEAK.lightened(0.06), 5 if fine else 3)
	b.turned(_turned_z(hub, 0), [[0.0, 0.07], [0.06, 0.06], [0.075, 0.0], [0.06, -0.06], [0.0, -0.07]], paint.darkened(0.2), 10 if fine else 6)
	b.uv2 = Vector2(KvBuild.CLOTH, 0)                           # what fell from it
	for q: Array in [[-0.26, 0.15, 0.30], [0.27, 0.14, 0.27], [-0.02, 0.13, 0.24]]:
		pillow(b, w * Transform3D(Basis(Vector3.UP, q[0] * 2.0), Vector3(s.x * q[0], q[1], s.z * 0.12)), Vector3(q[2], q[1], s.z * 0.22), JUTE.darkened(absf(q[0]) * 0.4), 0.40, 12 if fine else 6, 6 if fine else 3)


static func _engine(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	var paint: Color = [PAINT[3], PAINT[0], Color(0.30, 0.31, 0.30, 0.5)][n % 3]
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for z: float in [-1.0, 1.0]:                              # on two beams, ready to be lifted
		b.box(w * KvBuild.at(Vector3(0, 0.07, z * s.z * 0.33)), Vector3(s.x, 0.14, 0.15), TEAK.darkened(0.2))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	var block := Vector3(s.x * 0.70, s.y * 0.46, s.z * 0.72)
	b.box(w * KvBuild.at(Vector3(-s.x * 0.06, 0.14 + block.y * 0.5, 0)), block, paint)
	b.box(w * KvBuild.at(Vector3(-s.x * 0.06, 0.14 + block.y * 0.12, 0)), block * Vector3(1.05, 0.14, 1.18), paint.darkened(0.2))
	b.box(w * KvBuild.at(Vector3(-s.x * 0.06, 0.14 + block.y, 0)), block * Vector3(1.02, 0.08, 1.04), paint.darkened(0.15))
	var top := 0.14 + block.y
	var high := s.y - top
	for i in 3:                                               # its cylinders, with ribs
		var x := -s.x * 0.06 + block.x * (i - 1) * 0.32
		var line := []
		for k in (4 if fine else 1):
			var y: float = high * (0.86 - 0.21 * k)
			line += [[block.x * 0.15, y], [block.x * 0.15, y - high * 0.06], [block.x * 0.125, y - high * 0.07], [block.x * 0.125, y - high * 0.16]] if fine else [[block.x * 0.145, y]]
		b.turned(w * KvBuild.at(Vector3(x, top, 0)), [[0.0, high], [block.x * 0.09, high], [block.x * 0.13, high * 0.92]] + line + [[block.x * 0.14, 0.0]], paint.lightened(0.05), 12 if fine else 8)
	b.uv2 = Vector2(KvBuild.METAL, 0)
	var r := s.y * 0.40                                         # the flywheel
	var fly := w * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s.x * 0.5 - 0.09, r + 0.06, 0))
	b.turned(fly, [[0.0, 0.05], [r * 0.25, 0.06], [r * 0.30, 0.02], [r * 0.80, 0.02], [r * 0.82, 0.08], [r, 0.08], [r, -0.08], [r * 0.82, -0.08], [r * 0.80, -0.02], [0.0, -0.02]], IRON.lightened(0.10), 22 if fine else 12)
	if not fine:
		return
	for z: float in [-1.0, 1.0]:
		b.uv2 = Vector2(KvBuild.RUST if z > 0.0 else KvBuild.METAL, 0)      # the pipe on one side, brass on the other
		var p := []
		for i in 3:
			var x := -s.x * 0.06 + block.x * (i - 1) * 0.32
			b.rod([w * Vector3(x, top + high * 0.35, z * block.x * 0.10), w * Vector3(x, top + high * 0.35, z * s.z * 0.30), w * Vector3(x, top + high * 0.12, z * s.z * 0.36)], 0.032, RUSTY if z > 0.0 else Color(0.48, 0.36, 0.16, 0.4), 6)
			p.append(w * Vector3(x, top + high * 0.12, z * s.z * 0.36))
		b.rod(p, 0.045, RUSTY if z > 0.0 else Color(0.48, 0.36, 0.16, 0.4), 8)
		b.uv2 = Vector2(KvBuild.PAINT, 0)
		for i in 3:                                             # lids with bolts
			var c := Vector3(-s.x * 0.06 + block.x * (i - 1) * 0.32, 0.14 + block.y * 0.55, z * (block.z * 0.5 + 0.012))
			b.box(w * KvBuild.at(c), Vector3(block.x * 0.24, block.y * 0.42, 0.03), paint.darkened(0.12))
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				b.turned(_turned_z(w * KvBuild.at(c + Vector3(q.x * block.x * 0.095, q.y * block.y * 0.17, 0)), z * 0.018), [[0.0, 0.012], [0.013, 0.012], [0.013, -0.012], [0.0, -0.012]], IRON, 6)


static func _barrier(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	b.uv2 = Vector2(KvBuild.MATT, 0)
	var c := STONE.lightened(0.06 * (n % 3))
	var line := [[0.5, 0.0], [0.5, 0.24], [0.24, 0.48], [0.17, 1.0]]
	var l := s.x * 0.5
	for i in 3:
		for z: float in [-1.0, 1.0]:
			var a := Vector2(line[i][0] * s.z, line[i][1] * s.y)
			var e := Vector2(line[i + 1][0] * s.z, line[i + 1][1] * s.y)
			var out := Vector3(0, a.x - e.x, z * (e.y - a.y)).normalized()
			var foot := c.darkened(0.3 if i == 0 else 0.0)
			b.quad([w * Vector3(-l, a.y, z * a.x), w * Vector3(l, a.y, z * a.x), w * Vector3(l, e.y, z * e.x), w * Vector3(-l, e.y, z * e.x)], w.basis * out, [foot, foot, c, c])
		for x: float in [-1.0, 1.0]:
			b.quad([w * Vector3(x * l, line[i][1] * s.y, -line[i][0] * s.z), w * Vector3(x * l, line[i][1] * s.y, line[i][0] * s.z), w * Vector3(x * l, line[i + 1][1] * s.y, line[i + 1][0] * s.z), w * Vector3(x * l, line[i + 1][1] * s.y, -line[i + 1][0] * s.z)], w.basis * Vector3(x, 0, 0), c.darkened(0.12))
	b.quad([w * Vector3(-l, s.y, -0.17 * s.z), w * Vector3(l, s.y, -0.17 * s.z), w * Vector3(l, s.y, 0.17 * s.z), w * Vector3(-l, s.y, 0.17 * s.z)], w.basis.y, c.lightened(0.12))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	for i in 6:                                                 # lamp oil yellow, half scraped off by lorries
		if (i * 5 + n) % 6 < 4:
			for z: float in [-1.0, 1.0]:
				b.box(w * Transform3D(Basis(Vector3.RIGHT, -z * 0.079 * s.z / 0.62), Vector3(l * (-0.83 + 0.333 * i), s.y * 0.76, z * 0.206 * s.z)), Vector3(s.x * 0.10, s.y * 0.34, 0.008), Color(0.54, 0.42, 0.14, 0.9).lerp(c, 0.12 * ((i + n) % 4)))
	if fine:
		b.uv2 = Vector2(KvBuild.RUST, 0)
		for x: float in [-0.55, 0.55]:                              # the irons it is lifted by
			b.rod([w * Vector3(x - 0.09, s.y - 0.02, 0), w * Vector3(x - 0.07, s.y + 0.05, 0), w * Vector3(x + 0.07, s.y + 0.05, 0), w * Vector3(x + 0.09, s.y - 0.02, 0)], 0.011, RUSTY, 5)


static func _boiler(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	var r := s.z * 0.48
	var l := s.x * 0.5
	var mid := w * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, s.y - r - 0.03, 0))      # y runs along it
	var c: Color = [RUSTY.lightened(0.04), Color(0.19, 0.20, 0.205, 0.6), RUSTY.lerp(PAINT[0], 0.35)][n % 3]
	b.uv2 = Vector2(KvBuild.RUST, 0)
	var line := [[0.0, l], [r * 0.45, l * 0.985], [r * 0.80, l * 0.94], [r * 0.97, l * 0.86]]
	for i in 3:                                                 # three rings of plate, one over the other
		var y1 := l * (0.86 - 0.573 * i)
		var y0 := y1 - l * 0.573
		line += [[r * (1.0 if i == 1 else 0.975), y1], [r * (1.0 if i == 1 else 0.975), y0]]
	b.turned(mid, line + [[r * 0.97, -l * 0.86], [r * 0.80, -l * 0.94], [r * 0.45, -l * 0.985], [0.0, -l]], c, 30 if fine else 14)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for x: float in [-0.62, 0.62]:                              # it lies on two sleepers
		b.box(w * KvBuild.at(Vector3(x * l, 0.06, 0)), Vector3(0.24, 0.12, s.z), TEAK.darkened(0.25))
		for z: float in [-1.0, 1.0]:
			b.box(w * Transform3D(Basis(Vector3.RIGHT, z * 0.7), Vector3(x * l, 0.20, z * r * 0.62)), Vector3(0.20, 0.13, 0.34), TEAK.darkened(0.1))
	b.uv2 = Vector2(KvBuild.RUST, 0)
	b.turned(w * KvBuild.at(Vector3(-l * 0.25, s.y - 0.10, 0)), [[0.0, 0.10], [0.19, 0.10], [0.19, 0.06], [0.15, 0.06], [0.15, -0.04]], c.darkened(0.15), 16 if fine else 8)
	if not fine:
		return
	for y: float in [l * 0.287, -l * 0.287]:
		for i in 26:                                              # rivets
			var a := TAU * i / 26.0
			for d: float in [-0.035, 0.035]:
				var out := Vector3(cos(a), 0, sin(a))
				b.box(mid * Transform3D(Basis(Vector3.UP, -a), out * (r * 1.002) + Vector3(0, y + d, 0)), Vector3(0.016, 0.020, 0.020), c.darkened(0.25))
	b.turned(mid * KvBuild.at(Vector3(0, l * 0.99, 0)), [[0.0, 0.03], [r * 0.34, 0.03], [r * 0.36, 0.0], [r * 0.36, -0.03]], c.darkened(0.2), 18)      # its fire door
	b.rod([mid * Vector3(-0.12, l + 0.03, 0.0), mid * Vector3(-0.12, l + 0.055, 0.1), mid * Vector3(0.02, l + 0.055, 0.1)], 0.012, IRON, 5)


## A rowing boat, keel up, on two logs.
static func _boat(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	var paint: Color = PAINT[(n / 3) % PAINT.size()]
	var second: Color = [Color(0.60, 0.57, 0.50, 0.75), PAINT[2], PAINT[1]][n % 3]
	var l := s.x * 0.5
	var foot := 0.16
	var high := s.y - foot - 0.03
	var along := 14 if fine else 6
	var ribs := 7 if fine else 4                                # from the gunwale up to the keel
	var point := func(i: int, k: int, z: float) -> Vector3:
		var u := lerpf(-1.0, 1.0, float(i) / along)
		var wide := (1.0 - pow(absf(u), 2.6)) * 0.94 + 0.06 * float(u < 0.0)      # a flat stern, a sharp bow
		var e := PI / 2.0 * k / ribs
		var up := lerpf(1.0, 0.80, pow(absf(u), 3.0))
		return Vector3(u * l * (1.0 - 0.10 * sin(e) * absf(u)), foot + high * up * pow(sin(e), 0.80) - 0.05 * u * u * (1.0 - sin(e)), z * s.z * 0.5 * wide * pow(cos(e), 0.62))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	for z: float in [-1.0, 1.0]:
		for i in along:
			for k in ribs:
				var q := [point.call(i, k, z), point.call(i + 1, k, z), point.call(i + 1, k + 1, z), point.call(i, k + 1, z)]
				var outs := []
				for g: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var du: Vector3 = point.call(mini(g[0] + 1, along), g[1], z) - point.call(maxi(g[0] - 1, 0), g[1], z)
					var dv: Vector3 = point.call(g[0], mini(g[1] + 1, ribs), z) - point.call(g[0], maxi(g[1] - 1, 0), z)
					var out := du.cross(dv).normalized()
					var p: Vector3 = point.call(g[0], g[1], z)
					outs.append(w.basis * (out if out.dot(Vector3(0, p.y - 0.2, p.z)) >= 0.0 else -out))
				var c := second if k == 0 else paint.darkened(0.07 * (k % 2)) if k < ribs - 2 else Color(0.30, 0.13, 0.10, 0.8)
				_soft(b, w, q, outs, [c.darkened(0.10), c.darkened(0.10), c, c])                  # each plank a little darker at its foot
	b.quad([w * (point.call(0, 0, -1.0) as Vector3), w * (point.call(0, 0, 1.0) as Vector3), w * (point.call(0, ribs - 1, 1.0) as Vector3), w * (point.call(0, ribs - 1, -1.0) as Vector3)], w.basis * Vector3.LEFT, paint.darkened(0.2))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	var keel := []
	for i in along + 1:
		keel.append(w * ((point.call(i, ribs, 1.0) as Vector3) + Vector3(0, 0.012, 0)))
	b.rod(keel, 0.030, TEAK.darkened(0.2), 5)
	for z: float in [-1.0, 1.0]:                                  # the rail
		var rail := []
		for i in along + 1:
			rail.append(w * (point.call(i, 0, z) as Vector3))
		b.rod(rail, 0.026, TEAK, 5)
	for x: float in [-0.52, 0.52]:
		b.rod([w * Vector3(x * l, 0.09, -s.z * 0.5), w * Vector3(x * l, 0.09, s.z * 0.5)], 0.085, TEAK.darkened(0.1), 9 if fine else 5)
	if fine:
		for z: float in [-1.0, 1.0]:                                # its oars lie under it
			b.rod([w * Vector3(-l * 0.8, 0.04, z * s.z * 0.40), w * Vector3(l * 0.7, 0.04, z * s.z * 0.44)], 0.022, GREY_WOOD, 6)


static func _stones(b: KvBuild, w: Transform3D, s: Vector3, n: int, fine: bool) -> void:
	b.uv2 = Vector2(KvBuild.MATT, 0)
	var low := s.y * 0.56
	for q: Array in [[-0.255, 0.0, 0.475, low, 0.96, 0.0], [0.255, 0.0, 0.475, low * 0.97, 0.92, 0.03], [-0.04, low, 0.60, s.y - low, 0.80, -0.07]]:
		var c := STONE.darkened(0.06 * ((n + int(q[0] * 20.0)) % 4))
		var half := Vector3(s.x * q[2], q[3], s.z * q[4]) * 0.5
		var t := w * Transform3D(Basis(Vector3.UP, q[5]), Vector3(s.x * q[0], q[1] + half.y, 0))
		b.box(t, half * 2.0 - Vector3(0.05, 0.0, 0.05), c)
		b.box(t, half * 2.0 - Vector3(0.0, 0.05, 0.0), c.darkened(0.06))      # its edges are knocked off
	b.uv2 = Vector2(KvBuild.RUST, 0)
	var ring := []
	var parts := 14 if fine else 7
	for i in parts + 1:
		var a := TAU * i / parts
		ring.append(w * Vector3(-0.04 * s.x + cos(a) * 0.13, s.y * 0.80 + sin(a) * 0.13, s.z * 0.42))
	b.rod(ring, 0.022, RUSTY, 7 if fine else 4)
	if fine:                                                      # a chain from it to the ground
		for i in 9:
			var p := Vector3(-0.04 * s.x + 0.05 * i, maxf(s.y * 0.68 - 0.085 * i, 0.02), s.z * (0.44 + 0.004 * i))
			var link := []
			for k in 9:
				var a := TAU * k / 8.0
				link.append(w * (p + (Vector3(cos(a) * 0.028, sin(a) * 0.055, 0) if i % 2 else Vector3(0, sin(a) * 0.055, cos(a) * 0.028))))
			b.rod(link, 0.009, RUSTY.darkened(0.2), 4)
