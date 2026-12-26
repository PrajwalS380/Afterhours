class_name KvStraw
extends Node3D
## A person of straw in the Armoury (K-50): sacks stuffed and tied, on a bamboo pole, some on a small wagon that runs on rails.
## Where it is, KvArmouryPlan.straw_at says from the seconds alone. What a hit does to it is only looks.

const P := preload("res://game/kv/world/armoury/kv_armoury_plan.gd")
const JUTE := Color(0.44, 0.35, 0.23, 0.95)
const STRAW := Color(0.58, 0.47, 0.24, 0.9)
const TROUSERS := [Color(0.16, 0.19, 0.22, 0.95), Color(0.25, 0.21, 0.17, 0.95), Color(0.19, 0.22, 0.17, 0.95)]
const ROPE := Color(0.26, 0.20, 0.13, 0.95)
const POLE := Color(0.36, 0.29, 0.15, 0.6)
const SASH := [Color(0.34, 0.08, 0.06, 0.9), Color(0.07, 0.17, 0.27, 0.9), Color(0.40, 0.27, 0.06, 0.9)]
const NEAR := [6.0, 14.0, 24.0]

static var _meshes := {}

var number := 0
var body := MeshInstance3D.new()
var wagon: MeshInstance3D
var _lean := Vector2.ZERO                ## rad: to its side, to its back
var _pace := Vector2.ZERO
var _fast := 0.0
var _t := 0.0
var _bits: Array[CPUParticles3D] = []
var _next := 0
var _fine := true


func _ready() -> void:
	name = "Straw%d" % number
	body.mesh = shape(number % 3, true)
	add_child(body)
	if P.STRAW[number][2] > 0.0:
		wagon = MeshInstance3D.new()
		wagon.mesh = shape(-1, true)
		add_child(wagon)
		body.position.y = 0.12
	for i in 2:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 22
		p.lifetime = 1.5
		p.mesh = shape(-2, true)
		p.direction = Vector3(0, 0.35, 1)
		p.spread = 38.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 3.4
		p.gravity = Vector3(0, -4.2, 0)
		p.damping_min = 1.5
		p.damping_max = 3.5
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.angle_max = 360.0
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.3
		p.particle_flag_align_y = false
		add_child(p)
		_bits.append(p)


func go(t: float) -> void:
	var q := P.straw_at(number, t)
	position = q[0]
	_fast = q[1]


func hit(at: Vector3, way: Vector3, part: String) -> void:
	var k: float = 1.3 if part == "head" else 0.5 if part == "legs" else 1.0
	_pace += Vector2(-way.x, -way.z).limit_length(1.0) * 2.6 * k + Vector2(1.6 * (at.x - position.x), 0.0)
	var p := _bits[_next]
	_next = 1 - _next
	var from: Vector3 = get_parent_node_3d().to_global(at)      # the hall may stand anywhere
	p.global_position = from
	p.look_at(from + way + Vector3(0, 0.001, 0), Vector3.UP)
	p.restart()


func _process(dt: float) -> void:
	_t += dt
	var goal := Vector2(_fast * 0.030, 0.0)
	_pace += ((goal - _lean) * 62.0 - _pace * 3.4) * dt
	_lean += _pace * dt
	_lean = _lean.limit_length(0.55)
	body.rotation = Vector3(-_lean.y, 0.05 * sin(_t * 0.7 + number), -_lean.x + 0.012 * sin(_t * 1.3 + number * 2.0))


func look_from(eye: Vector3, tier: int) -> void:
	var fine: bool = position.distance_to(eye) < NEAR[tier] + (1.0 if _fine else 0.0)
	if fine != _fine:
		_fine = fine
		body.mesh = shape(number % 3, fine)


## 0 … 2: a figure, -1: the wagon, -2: one straw
static func shape(what: int, fine: bool) -> ArrayMesh:
	var k := what * 2 + int(fine)
	if not _meshes.has(k):
		var b := KvBuild.new()
		match what:
			-1: _wagon(b)
			-2:
				b.uv2 = Vector2(KvBuild.WOVEN, 0)
				b.box(Transform3D.IDENTITY, Vector3(0.004, 0.07, 0.002), STRAW.lightened(0.15))
			_: _figure(b, what, fine)
		_meshes[k] = b.mesh(KvThings.material())
	return _meshes[k]


static func _figure(b: KvBuild, n: int, fine: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + n
	var parts := 14 if fine else 7
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.rod([Vector3(0, 1.50, -0.02), Vector3(0, 0.0, -0.02)], 0.022, POLE, 7 if fine else 4)
	b.rod([Vector3(-0.62, 1.36, 0), Vector3(0.62, 1.39, 0)], 0.017, POLE, 6 if fine else 4)
	b.uv2 = Vector2(KvBuild.WOVEN, 0)
	# trunk: two sacks, one tied into the other
	_sack(b, [[Vector3(0, 0.80, 0), 0.07, 0.06], [Vector3(0, 0.83, 0), 0.155, 0.115], [Vector3(0, 0.93, 0.005), 0.185, 0.140], [Vector3(0, 1.03, 0.01), 0.170, 0.130], [Vector3(0, 1.07, 0.01), 0.135, 0.105], [Vector3(0, 1.12, 0.01), 0.165, 0.125],
		[Vector3(0, 1.24, 0.012), 0.205, 0.140], [Vector3(0, 1.35, 0.005), 0.210, 0.125], [Vector3(0, 1.42, 0), 0.140, 0.090], [Vector3(0, 1.46, 0), 0.065, 0.055]], JUTE, parts + 4, n * 3.0, fine)
	# head
	_sack(b, [[Vector3(0, 1.45, 0), 0.060, 0.055], [Vector3(0, 1.49, 0), 0.050, 0.050], [Vector3(0, 1.525, 0.005), 0.088, 0.092], [Vector3(0, 1.60, 0.01), 0.108, 0.116], [Vector3(0, 1.67, 0.008), 0.098, 0.105], [Vector3(0, 1.72, 0), 0.062, 0.066], [Vector3(0, 1.745, 0), 0.012, 0.012]], JUTE.lightened(0.10), parts, n * 5.0 + 1.0, fine)
	for s: float in [-1.0, 1.0]:                              # arms and legs
		var d := rng.randf_range(-0.05, 0.03)
		_sack(b, [[Vector3(s * 0.17, 1.37, 0), 0.075, 0.07], [Vector3(s * 0.28, 1.36 + d * 0.3, 0.005), 0.068, 0.065], [Vector3(s * 0.42, 1.35 + d, 0.01), 0.056, 0.054], [Vector3(s * 0.54, 1.36 + d, 0.012), 0.050, 0.048], [Vector3(s * 0.575, 1.365 + d, 0.012), 0.030, 0.030]], JUTE.darkened(0.08), parts - 3, s * 2.0 + n, fine)
		_sack(b, [[Vector3(s * 0.075, 0.93, 0), 0.095, 0.115], [Vector3(s * 0.100, 0.78, 0.01), 0.100, 0.112], [Vector3(s * 0.112, 0.60, 0.018), 0.082, 0.094], [Vector3(s * 0.114, 0.50, 0.012), 0.060, 0.064], [Vector3(s * 0.120, 0.40, 0.0), 0.078, 0.086], [Vector3(s * 0.125, 0.22, -0.006), 0.070, 0.074], [Vector3(s * 0.125, 0.165, 0), 0.040, 0.040]], TROUSERS[n], parts - 3, s + n * 2.0, fine)
		for q: Array in [[Vector3(s * 0.575, 1.365 + d, 0.012), Vector3(s, 0, 0)], [Vector3(s * 0.115, 0.17, 0), Vector3(0, -1, 0)]]:
			_tuft(b, q[0], q[1], 46 if fine else 8, 0.17, rng)
	_tuft(b, Vector3(0, 1.462, 0), Vector3(0, 0.05, 0), 60 if fine else 9, 0.15, rng, true)
	if fine:                                                 # straw comes through where a sack is torn
		for i in 12:
			var a := rng.randf_range(-1.4, 1.4)
			var y := rng.randf_range(0.88, 1.36)
			_tuft(b, Vector3(sin(a) * 0.18, y, cos(a) * 0.125), Vector3(sin(a), -0.2, cos(a)), 12, 0.085, rng)
		for i in 5:                                          # patches, sewn on with big stitches
			var a := rng.randf_range(-1.1, 1.1)
			var y := rng.randf_range(0.92, 1.32)
			var out := Vector3(sin(a), 0.0, cos(a) * 1.3).normalized()
			var side := Vector3.UP.cross(out)
			var at := Vector3(sin(a) * (0.17 + 0.03 * smoothstep(1.1, 1.3, y)), y, 0.012 + cos(a) * 0.138) + out * 0.008
			var w := rng.randf_range(0.035, 0.055)
			b.uv2 = Vector2(KvBuild.CLOTH, 0)
			b.quad([at - side * w + Vector3(0, w, 0), at + side * w + Vector3(0, w * 0.9, 0), at + side * w * 0.9 - Vector3(0, w, 0), at - side * w - Vector3(0, w * 1.1, 0)], out, [SASH[(i + n) % 3].lerp(JUTE, 0.45), JUTE.darkened(0.3), TROUSERS[i % 3]][i % 3])
			b.uv2 = Vector2(KvBuild.WOVEN, 0)
			for k in 8:
				var d := side.rotated(out, TAU * k / 8.0 + 0.4) * w * 1.15
				b.rod([at + d * 0.8 + out * 0.002, at + d * 1.15 + out * 0.002], 0.0018, ROPE.lightened(0.3), 3)
	for s: float in [-1.0, 1.0]:
		_ring(b, Vector3(s * 0.114, 0.50, 0.012), 0.064, 0.068, 0.008, ROPE, parts)
		_ring(b, Vector3(s * 0.125, 0.18, 0.0), 0.050, 0.052, 0.007, ROPE, parts)
	# rope and sash
	for q: Array in [[1.07, 0.142, 0.112], [1.487, 0.055, 0.055], [1.505, 0.056, 0.056]]:
		_ring(b, Vector3(0, q[0], 0.008), q[1], q[2], 0.009, ROPE, parts)
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	var c: Color = SASH[n]
	for i in 6:
		var k0 := i / 6.0
		var k1 := (i + 1) / 6.0
		var at_ := func(k: float, e: float) -> Vector3:
			var u := lerpf(0.215, -0.185, k)
			return Vector3(u, lerpf(1.40, 1.02, k) + e, sqrt(maxf(0.0, 1.0 - u * u / 0.049)) * 0.148 + 0.018)
		b.quad([at_.call(k0, 0.045), at_.call(k1, 0.045), at_.call(k1, -0.045), at_.call(k0, -0.045)], Vector3(0.0, 0.1, 1.0).normalized(), c)
	# the spot to aim at: chalked rings
	b.uv2 = Vector2(KvBuild.MATT, 0)
	_ring(b, Vector3(0, 1.605, 0.118), 0.045, 0.0, 0.004, Color(0.72, 0.70, 0.62, 0.95), 14, 0.045)


static func _ring(b: KvBuild, at: Vector3, rx: float, rz: float, r: float, c: Color, n: int, ry := 0.0) -> void:
	var l := []
	for i in n + 1:
		var a := TAU * i / n
		l.append(at + Vector3(cos(a) * rx, sin(a) * ry, sin(a) * rz))
	b.rod(l, r, c, 4)


## A stuffed sack along a line of [middle, half as wide, half as deep]: it bulges, and has folds where it's tied.
static func _sack(b: KvBuild, line: Array, c: Color, n: int, own: float, fine: bool) -> void:
	var rows := []
	var steps := 3 if fine else 1
	for i in (line.size() - 1) * steps + 1:
		var f := float(i) / steps
		var j := mini(int(f), line.size() - 2)
		var k := smoothstep(0.0, 1.0, f - j) * 0.5 + (f - j) * 0.5
		rows.append([line[j][0].lerp(line[j + 1][0], k), lerpf(line[j][1], line[j + 1][1], k), lerpf(line[j][2], line[j + 1][2], k)])
	var pts := []
	for i in rows.size():
		var y: Vector3 = (rows[mini(i + 1, rows.size() - 1)][0] - rows[maxi(i - 1, 0)][0]).normalized()
		var x := Vector3.RIGHT if absf(y.y) > 0.6 else Vector3.UP
		x = (x - y * x.dot(y)).normalized()
		var z := x.cross(y)
		var row := []
		var small := 1.0 - clampf(rows[i][1] / 0.12, 0.0, 1.0)
		for k in n:
			var a := TAU * k / n
			var w := 1.0 + 0.05 * sin(a * 3.0 + i * 0.7 / steps * 3.0 + own) + 0.035 * sin(a * 5.0 - i * 0.9 + own * 2.0) + small * 0.10 * sin(a * 9.0 + own)
			row.append(rows[i][0] + x * cos(a) * rows[i][1] * w + z * sin(a) * rows[i][2] * w)
		pts.append(row)
	var normal := func(i: int, k: int) -> Vector3:
		var u: Vector3 = pts[i][(k + 1) % n] - pts[i][(k + n - 1) % n]
		var v: Vector3 = pts[mini(i + 1, pts.size() - 1)][k] - pts[maxi(i - 1, 0)][k]
		var o := u.cross(v).normalized()
		return o if o.dot(pts[i][k] - rows[i][0]) >= 0.0 else -o
	for i in pts.size() - 1:
		for k in n:
			var q := [[i, k], [i, (k + 1) % n], [i + 1, (k + 1) % n], [i + 1, k]]
			var turn: bool = (pts[i][(k + 1) % n] - pts[i][k]).cross(pts[i + 1][k] - pts[i][k]).dot(normal.call(i, k)) > 0.0
			for j: int in [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]:
				var o: Vector3 = normal.call(q[j][0], q[j][1])
				var shade := 0.72 + 0.28 * clampf(o.y * 0.5 + 0.65, 0.0, 1.0)
				b.corner(pts[q[j][0]][q[j][1]], o, Color(c.r * shade, c.g * shade, c.b * shade, c.a), Vector2(float(k if j != 1 and j != 2 else k + 1) / n * 0.7, q[j][0] * 0.05))
			b.count += 2


static func _tuft(b: KvBuild, at: Vector3, way: Vector3, many: int, long: float, rng: RandomNumberGenerator, round_ := false) -> void:
	for i in many:
		var d := way.normalized() + Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
		if round_:
			var a := rng.randf() * TAU
			d = Vector3(cos(a), rng.randf_range(-0.7, 0.5), sin(a))
		var l := long * rng.randf_range(0.5, 1.1)
		var p := at + d.normalized() * 0.02
		var e := p + d.normalized() * l + Vector3(0, -l * 0.2, 0)
		b.rod([p, e], 0.0026, STRAW.lightened(rng.randf_range(-0.05, 0.25)), 3)


static func _wagon(b: KvBuild) -> void:
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.box(KvBuild.at(Vector3(0, 0.125, 0)), Vector3(0.62, 0.05, 0.42), Color(0.24, 0.17, 0.10, 0.8))
	b.uv2 = Vector2(KvBuild.RUST, 0)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.14, 0.14]:
			b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 0.085, z)), [[0.0, 0.016], [0.042, 0.016], [0.042, -0.012], [0.052, -0.014], [0.052, -0.02], [0.0, -0.02]], Color(0.20, 0.13, 0.09, 0.7), 12)
	b.turned(KvBuild.at(Vector3(0, 0.15, -0.02)), [[0.032, 0.14], [0.036, 0.0], [0.07, 0.0]], Color(0.20, 0.13, 0.09, 0.7), 8)
