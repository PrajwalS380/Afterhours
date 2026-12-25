class_name KvGunShapes
extends RefCounted
## The guns of S-23 (chapter 65), made by us: nobody can say which real one they are. y = where it shoots, z = up, the web of
## the hand at zero. Each returns [body, [part, mesh, place], …] as KvGuns.make wants it.

const STEEL := Color(0.270, 0.280, 0.300, 0.36)
const WORN := Color(0.50, 0.50, 0.505, 0.32)
const GRIP := Color(0.250, 0.130, 0.066, 0.45)
const BLACK := Color(0.004, 0.004, 0.004, 1.0)
const BRASS := Color(0.50, 0.36, 0.13, 0.30)
const COPPER := Color(0.50, 0.26, 0.14, 0.34)
const DULL := Color(0.112, 0.116, 0.120, 0.76)       ## hard rubber and plastic
const OLIVE := Color(0.185, 0.200, 0.135, 0.64)
const RUST := Color(0.330, 0.098, 0.064, 0.62)       ## harbour paint
const NAVY := Color(0.150, 0.195, 0.215, 0.62)
const PALE := Color(0.400, 0.265, 0.150, 0.47)       ## light wood


static func make(kind: String, big := false) -> Array:
	match kind:
		"bagula": return [_magazine(Vector3(0, 0.088, -0.020), 0.200, 0.0220, 0.0330, 0.0, _t(STEEL, 0.9), false)]
		"vesper": return _vesper(big)
		"khatmal": return _khatmal(big)
		"kestrel": return _kestrel(big)
		"shikra": return _shikra(big)
		"longshot": return _longshot(big)
		"breaker": return _breaker()
		"winch": return _winch(big)
	return []


# ---------------------------------------------------------------- what they have in common

static func _new() -> KvBuild:
	return KvBuild.new()


static func _done(b: KvBuild) -> ArrayMesh:
	return b.mesh(KvThings.material())


## Darker or lighter, as rough as before.
static func _t(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


## What it's made of is said by how rough its colour is: hard rubber, paint, wood, or steel that hands have rubbed.
static func _made(b: KvBuild, c: Color) -> void:
	if c.a > 0.70 and c.a < 0.90:
		b.uv2 = Vector2(KvBuild.MATT, 0)
	elif c.a > 0.55 and c.a < 0.70:
		b.uv2 = Vector2(KvBuild.PAINT, 1)
	elif c.a > 0.44 and c.a < 0.48:
		b.uv2 = Vector2(KvBuild.WOOD, 0)
	else:
		b.uv2 = Vector2(KvBuild.METAL, 8)


## Wood has no corners along its length: more rings on a soft line through the given ones.
static func _loft(b: KvBuild, line: Array, sides := 16, square := 0.8) -> void:
	_made(b, line[0][3])
	if int(b.uv2.x) == KvBuild.WOOD and line.size() > 3:
		var fine := []
		for i in line.size() - 1:
			var q := [line[maxi(i - 1, 0)], line[i], line[i + 1], line[mini(i + 2, line.size() - 1)]]
			var n := 5 if (q[1][0] as Vector3).distance_to(q[2][0]) > 0.018 else 2
			for k in n:
				var t := k / float(n)
				fine.append([(q[1][0] as Vector3).cubic_interpolate(q[2][0], q[0][0], q[3][0], t),
					clampf(cubic_interpolate(q[1][1], q[2][1], q[0][1], q[3][1], t), minf(q[1][1], q[2][1]) * 0.98, maxf(q[1][1], q[2][1]) * 1.02),
					clampf(cubic_interpolate(q[1][2], q[2][2], q[0][2], q[3][2], t), minf(q[1][2], q[2][2]) * 0.98, maxf(q[1][2], q[2][2]) * 1.02), (q[1][3] as Color).lerp(q[2][3], t)])
		fine.append(line[-1])
		line = fine
	KvGuns._loft(b, line, sides, square)


static func _tube(b: KvBuild, from: Vector3, to: Vector3, r0: float, r1: float, c: Color, sides := 18) -> void:
	_loft(b, [[from, r0, r0, c], [to, r1, r1, c]], sides, 1.0)


static func _bx(b: KvBuild, where: Transform3D, size: Vector3, c: Color) -> void:
	_made(b, c)
	b.box(where, size, c)


## A plate on the end of a stock, in the same direction as its last piece.
static func _plate(b: KvBuild, line: Array, thick: float, c: Color, sides: int, square: float) -> void:
	var e: Array = line[-1]
	var out := ((e[0] as Vector3) - (line[-2][0] as Vector3)).normalized()
	_loft(b, [[e[0], e[1] * 0.985, e[2] * 0.985, c], [(e[0] as Vector3) + out * thick * 0.7, e[1] * 0.985, e[2] * 0.985, c], [(e[0] as Vector3) + out * thick, e[1] * 0.88, e[2] * 0.94, c]], sides, square)


## A block with soft edges from y0 to y1, z0 to z1, w wide, its ends a little smaller.
static func _block(b: KvBuild, y0: float, y1: float, z0: float, z1: float, w: float, c: Color, soft := 0.003, square := 0.30) -> void:
	var z := (z0 + z1) / 2.0
	var h := absf(z1 - z0) / 2.0
	_loft(b, [[Vector3(0, y0, z), w / 2 - soft, h - soft, c], [Vector3(0, y0 + soft, z), w / 2, h, c], [Vector3(0, y1 - soft, z), w / 2, h, c], [Vector3(0, y1, z), w / 2 - soft, h - soft, c]], 20, square)


## A barrel with a dark mouth. `line`: [y, r].
static func _barrel(b: KvBuild, z: float, line: Array, bore := 0.0042, c := STEEL) -> void:
	_loft(b, line.map(func(p: Array) -> Array: return [Vector3(0, p[0], z), p[1], p[1], c]), 22, 1.0)
	var end: float = line[-1][0]
	_tube(b, Vector3(0, end - 0.0006, z), Vector3(0, end + 0.0006, z), bore, bore, BLACK)


static func _trigger(b: KvBuild, y: float, z: float, wide := 0.032, deep := 0.026) -> void:
	_loft(b, [[Vector3(0, y, z), 0.0030, 0.0030, WORN], [Vector3(0, y + 0.004, z - 0.012), 0.0028, 0.0019, WORN], [Vector3(0, y, z - 0.022), 0.0024, 0.0013, WORN]], 8, 0.7)
	var bow := []
	for i in 15:
		var a := lerpf(-0.05, PI + 0.10, i / 14.0)
		bow.append([Vector3(0, y + 0.003 + wide * cos(a), z - 0.002 - deep * sin(a)), 0.0050, 0.0015, STEEL])
	_loft(b, bow, 8, 0.6)


## What the hand holds: under the web, leaning back, with grooves for the fingers.
static func _grip(b: KvBuild, c: Color, long := 0.092, lean := 0.36, thick := 1.0) -> void:
	var line := [[Vector3(0, -0.006, 0.018), 0.0125 * thick, 0.0190, c]]
	for i in 9:
		var t := (i + 1) / 9.0
		var groove := 0.0014 * sin(t * TAU * 2.6)
		line.append([Vector3(0, -0.012 - lean * long * t, 0.014 - long * t), (0.0142 + 0.0010 * t) * thick, 0.0192 + groove + 0.0012 * t, _t(c, (1.0 - 0.10 * t))])
	line.append([Vector3(0, -0.013 - lean * long * 1.03, 0.012 - long * 1.03), 0.0122 * thick, 0.0170, _t(c, 0.8)])
	_loft(b, line, 22, 0.72)


## Teeth along the top, for sights and glass.
static func _rail(b: KvBuild, y0: float, y1: float, z: float, c := STEEL) -> void:
	_block(b, y0, y1, z - 0.004, z, 0.0150, c, 0.0010, 0.25)
	var n := int((y1 - y0) / 0.0100)
	for i in n:
		_bx(b, KvBuild.at(Vector3(0, y0 + 0.005 + 0.0100 * i, z + 0.0016)), Vector3(0.0205, 0.0052, 0.0040), c)


## A ring to look through behind, a post between two ears in front. `line`: height of the eye.
static func _sights(b: KvBuild, back: float, front: float, z: float, line: float) -> void:
	_bx(b, KvBuild.at(Vector3(0, back, z + 0.003)), Vector3(0.0180, 0.0120, 0.0070), STEEL)
	for s: float in [-1.0, 1.0]:
		_bx(b, KvBuild.at(Vector3(0.0082 * s, back, lerpf(z, line, 0.62))), Vector3(0.0028, 0.0085, (line - z) * 1.25), STEEL)
		_bx(b, Transform3D(Basis(Vector3.UP, -0.24 * s), Vector3(0.0078 * s, front, lerpf(z, line, 0.55))), Vector3(0.0022, 0.0110, (line - z) * 1.25), STEEL)
	_bx(b, KvBuild.at(Vector3(0, back, line - 0.0095)), Vector3(0.0150, 0.0050, 0.0060), STEEL)
	_bx(b, KvBuild.at(Vector3(0, front, z + 0.003)), Vector3(0.0170, 0.0130, 0.0070), STEEL)
	_bx(b, KvBuild.at(Vector3(0, front, (z + line) / 2.0)), Vector3(0.0020, 0.0050, line - z), WORN)


static func _screws(b: KvBuild, at: Array, x: float, r := 0.0030) -> void:
	for p: Vector2 in at:
		for s: float in [-1.0, 1.0]:
			_tube(b, Vector3((x - 0.001) * s, p.x, p.y), Vector3((x + 0.0009) * s, p.x, p.y), r, r * 0.86, WORN, 12)
			_bx(b, KvBuild.at(Vector3((x + 0.0009) * s, p.x, p.y)), Vector3(0.0005, r * 1.4, r * 0.32), BLACK)


## A magazine that hangs from `top`, bent forward by `bend` rad over its length, with a slit that shows the rounds in it.
static func _magazine(top: Vector3, long: float, wide: float, deep: float, bend: float, c: Color, slit := true, lean := 0.06) -> ArrayMesh:
	var b := _new()
	var line := []
	var at := top
	var a := lean
	var way := []
	for i in 11:
		way.append([at, a])
		line.append([at, wide / 2.0, deep / 2.0, _t(c, (1.0 + 0.10 * (i % 2)))])
		at += Vector3(0, sin(a), -cos(a)) * long / 10.0
		a += bend / 10.0
	_loft(b, line, 20, 0.36)
	a = way[-1][1]
	at = way[-1][0]
	var out := Vector3(0, sin(a), -cos(a))
	_loft(b, [[at, wide * 0.60, deep * 0.57, _t(c, 0.8)], [at + out * 0.007, wide * 0.60, deep * 0.57, _t(c, 0.8)]], 20, 0.36)
	for i in range(2, 10):                   # ribs along both sides, and in the slit brass beside brass
		var p: Vector3 = way[i][0]
		var t: float = way[i][1]
		var turn := Basis(Vector3.RIGHT, t)
		for s: float in [-1.0, 1.0]:
			if slit:
				_bx(b, Transform3D(turn, p + Vector3(wide / 2.0 * s, 0, 0)), Vector3(0.0008, deep * 0.30, long * 0.085), BLACK)
				_tube(b, p + Vector3((wide / 2.0 + 0.0006) * s, 0, 0) - turn.y * deep * 0.12, p + Vector3((wide / 2.0 + 0.0006) * s, 0, 0) + turn.y * deep * 0.12, long * 0.030, long * 0.026, BRASS, 8)
			_bx(b, Transform3D(turn, p + Vector3(wide / 2.0 * s, 0, 0) - turn.y * deep * 0.36), Vector3(0.0020, deep * 0.07, long * 0.10), _t(c, 1.2))
	return _done(b)


## What the fingers catch when it has to go fast: a bent strap at the foot of a magazine.
static func loop(of: Mesh) -> ArrayMesh:
	var b := _new()
	var box := of.get_aabb()
	var y := box.position.y + 0.5 * box.size.y + (0.30 * box.size.y if box.size.y > 0.07 and box.size.z > 0.15 else 0.0)
	var line := []
	for i in 13:
		var a := PI * i / 12.0
		line.append([Vector3(0, y + 0.017 * cos(a), box.position.z + 0.010 - 0.034 * sin(a)), 0.0085, 0.0022, _t(DULL, 0.8)])
	_loft(b, line, 10, 0.5)
	return _done(b)


## A slot of air in a side, only painted dark and set in.
static func _slots(b: KvBuild, y0: float, step_: float, n: int, z: float, x: float, long: float, high: float) -> void:
	for i in n:
		for s: float in [-1.0, 1.0]:
			_loft(b, [[Vector3(x * s - 0.0006 * s, y0 + step_ * i, z), high / 2, high / 2, BLACK], [Vector3(x * s - 0.0006 * s, y0 + step_ * i + long, z), high / 2, high / 2, BLACK]], 10, 1.0)


# ---------------------------------------------------------------- one by one

## Flat grey slide over a dark frame. Fifteen in the handle.
static func _vesper(big: bool) -> Array:
	var b := _new()
	var z := 0.042
	_block(b, -0.030, 0.142, 0.016, 0.030, 0.0215, DULL)                     # frame
	_block(b, 0.066, 0.140, 0.010, 0.022, 0.0200, DULL, 0.002)
	for i in 5:
		_bx(b, KvBuild.at(Vector3(0, 0.078 + 0.012 * i, 0.0095)), Vector3(0.0180, 0.0050, 0.0030), _t(DULL, 1.3))
	_loft(b, [[Vector3(0, -0.030, 0.030), 0.0100, 0.0050, DULL], [Vector3(0, -0.042, 0.034), 0.0070, 0.0030, DULL]], 12, 0.6)      # over the web of the hand
	_barrel(b, z, [[0.060, 0.0076], [0.152, 0.0076], [0.1535, 0.0068]], 0.0047, WORN)
	_trigger(b, 0.026, 0.012, 0.027, 0.024)
	_screws(b, [Vector2(0.052, 0.024), Vector2(-0.008, 0.022)], 0.0106, 0.0022)
	_bx(b, KvBuild.at(Vector3(-0.0115, 0.002, 0.026)), Vector3(0.0030, 0.0260, 0.0050), STEEL)      # what holds the slide
	_grip(b, DULL, 0.086, 0.30, 0.92)
	for i in 7:
		for s: float in [-1.0, 1.0]:
			_bx(b, Transform3D(Basis(Vector3.RIGHT, -0.29), Vector3(0.0133 * s, -0.022 - 0.0026 * i, -0.010 - 0.0088 * i)), Vector3(0.0016, 0.0240, 0.0034), _t(DULL, 1.5))
	var body := _done(b)
	b = _new()
	_block(b, -0.034, 0.150, 0.0295, 0.0560, 0.0245, _t(STEEL, 1.25), 0.0025, 0.32)
	for i in 7:
		for s: float in [-1.0, 1.0]:
			_bx(b, Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(0.0121 * s, -0.026 + 0.0048 * i, 0.0430)), Vector3(0.0014, 0.0018, 0.0210), BLACK)
	_bx(b, KvBuild.at(Vector3(0.0085, 0.060, 0.0510)), Vector3(0.0085, 0.0360, 0.0110), Color(0.012, 0.012, 0.013, 0.5))      # where the shells come out
	_bx(b, KvBuild.at(Vector3(0.0070, 0.060, 0.0480)), Vector3(0.0120, 0.0330, 0.0080), WORN)
	_bx(b, KvBuild.at(Vector3(0, 0.140, 0.0585)), Vector3(0.0030, 0.0070, 0.0060), WORN)
	for s: float in [-1.0, 1.0]:
		_bx(b, KvBuild.at(Vector3(0.0050 * s, -0.022, 0.0585)), Vector3(0.0055, 0.0070, 0.0060), STEEL)
	var slide := _done(b)
	return [body, ["Slide", slide, Vector3.ZERO], ["Magazine", _magazine(Vector3(0, -0.018, -0.004), 0.112 if big else 0.082, 0.0190, 0.0250, 0.0, _t(STEEL, 0.8), false, -0.30), Vector3.ZERO]]


## Hardly longer than a hand, painted with what was left of a boat. Nine hundred a minute.
static func _khatmal(big: bool) -> Array:
	var b := _new()
	var z := 0.046
	_block(b, -0.072, 0.128, 0.022, 0.066, 0.0330, RUST, 0.005, 0.45)
	for y: float in [-0.050, 0.108]:
		_block(b, y, y + 0.010, 0.0205, 0.0675, 0.0355, STEEL, 0.002, 0.45)
	_barrel(b, z, [[0.126, 0.0120], [0.150, 0.0115], [0.151, 0.0080], [0.186, 0.0078], [0.187, 0.0100], [0.206, 0.0100], [0.208, 0.0085]], 0.0047)
	for i in 4:
		_tube(b, Vector3(0, 0.1295 + 0.005 * i, z), Vector3(0, 0.1320 + 0.005 * i, z), 0.0132, 0.0132, WORN, 22)
	_rail(b, -0.040, 0.100, 0.0705)
	_sights(b, -0.032, 0.092, 0.0725, 0.0900)
	_bx(b, KvBuild.at(Vector3(0.0160, 0.052, 0.0520)), Vector3(0.0030, 0.0480, 0.0160), Color(0.012, 0.012, 0.013, 0.5))
	_screws(b, [Vector2(-0.058, 0.030), Vector2(0.084, 0.030), Vector2(0.020, 0.030)], 0.0166)
	_trigger(b, 0.026, 0.018, 0.027, 0.026)
	# a plate for the shoulder on two rods, pushed in
	for s: float in [-1.0, 1.0]:
		_tube(b, Vector3(0.0125 * s, -0.060, 0.050), Vector3(0.0125 * s, -0.158, 0.046), 0.0032, 0.0032, WORN, 10)
	_loft(b, [[Vector3(0, -0.156, 0.066), 0.0165, 0.0050, STEEL], [Vector3(0, -0.162, 0.030), 0.0170, 0.0055, STEEL], [Vector3(0, -0.156, -0.018), 0.0150, 0.0050, STEEL]], 14, 0.6)
	# a second handle in front, a bent bar
	_loft(b, [[Vector3(0, 0.104, 0.022), 0.0120, 0.0130, DULL], [Vector3(0, 0.108, -0.010), 0.0128, 0.0140, DULL], [Vector3(0, 0.112, -0.044), 0.0132, 0.0145, DULL], [Vector3(0, 0.113, -0.052), 0.0110, 0.0120, _t(DULL, 0.8)]], 18, 0.8)
	_grip(b, DULL, 0.090, 0.16, 1.08)
	var body := _done(b)
	b = _new()
	_loft(b, [[Vector3(-0.0165, 0.060, 0.060), 0.0045, 0.0045, WORN], [Vector3(-0.0310, 0.060, 0.062), 0.0055, 0.0055, WORN]], 12, 1.0)
	return [body, ["Magazine", _magazine(Vector3(0, -0.014, -0.010), 0.222 if big else 0.178, 0.0190, 0.0290, 0.0, _t(STEEL, 1.1), true, -0.15), Vector3.ZERO], ["Slide", _done(b), Vector3.ZERO]]


## The one everybody knows after a week: olive, straight, calm.
static func _kestrel(big: bool) -> Array:
	var b := _new()
	var z := 0.044
	_block(b, -0.062, 0.160, 0.024, 0.064, 0.0320, OLIVE, 0.004, 0.40)                                 # upper half
	_block(b, -0.054, 0.118, 0.002, 0.028, 0.0270, _t(OLIVE, 0.9), 0.003, 0.35)                           # lower half
	_loft(b, [[Vector3(0, 0.082, 0.010), 0.0150, 0.0240, _t(OLIVE, 0.9)], [Vector3(0, 0.084, -0.016), 0.0152, 0.0245, _t(OLIVE, 0.9)], [Vector3(0, 0.085, -0.020), 0.0162, 0.0255, _t(OLIVE, 0.8)]], 18, 0.36)
	# round the barrel eight-cornered, with air
	_loft(b, [[Vector3(0, 0.158, z), 0.0205, 0.0215, DULL], [Vector3(0, 0.164, z), 0.0225, 0.0235, DULL], [Vector3(0, 0.388, z), 0.0212, 0.0222, DULL], [Vector3(0, 0.394, z), 0.0190, 0.0200, DULL]], 8, 1.0)
	_slots(b, 0.186, 0.052, 4, z + 0.0035, 0.0203, 0.034, 0.0085)
	_slots(b, 0.200, 0.052, 4, z - 0.0125, 0.0172, 0.026, 0.0060)
	_barrel(b, z, [[0.390, 0.0088], [0.462, 0.0080], [0.463, 0.0108], [0.468, 0.0112], [0.504, 0.0108], [0.508, 0.0094]], 0.0044)
	for i in 3:
		for a in 4:
			var w := Vector3(cos(a * PI / 2 + PI / 4), 0, sin(a * PI / 2 + PI / 4))
			_tube(b, Vector3(0, 0.474 + 0.010 * i, z) + w * 0.0100, Vector3(0, 0.480 + 0.010 * i, z) + w * 0.0100, 0.0022, 0.0022, BLACK, 8)
	_block(b, 0.396, 0.412, z - 0.013, z + 0.020, 0.0200, STEEL, 0.002)                                # where the gas is taken
	_rail(b, -0.056, 0.392, 0.0690)
	_sights(b, -0.046, 0.374, 0.0705, 0.0920)
	_bx(b, KvBuild.at(Vector3(0.0156, 0.078, 0.0460)), Vector3(0.0030, 0.0600, 0.0170), Color(0.012, 0.012, 0.013, 0.5))
	_bx(b, KvBuild.at(Vector3(0.0162, 0.046, 0.0460)), Vector3(0.0060, 0.0060, 0.0180), OLIVE)
	_screws(b, [Vector2(-0.040, 0.016), Vector2(0.108, 0.018), Vector2(0.040, 0.016)], 0.0136)
	_tube(b, Vector3(-0.0130, 0.004, 0.016), Vector3(-0.0168, 0.004, 0.016), 0.0052, 0.0050, WORN, 14)      # one, or many
	_bx(b, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-0.0168, 0.010, 0.0185)), Vector3(0.0030, 0.0150, 0.0042), WORN)
	_trigger(b, 0.026, 0.004, 0.030, 0.024)
	# the stock: a tube, a shell round it, a soft end
	_loft(b, [[Vector3(0, -0.060, 0.042), 0.0135, 0.0135, STEEL], [Vector3(0, -0.168, 0.042), 0.0135, 0.0135, STEEL]], 20, 1.0)
	for i in 5:
		_tube(b, Vector3(0, -0.075 - 0.012 * i, 0.0290), Vector3(0, -0.080 - 0.012 * i, 0.0290), 0.0052, 0.0052, BLACK, 10)
	var stock := [[Vector3(0, -0.126, 0.034), 0.0160, 0.0220, DULL], [Vector3(0, -0.134, 0.032), 0.0182, 0.0250, DULL], [Vector3(0, -0.200, 0.018), 0.0186, 0.0400, DULL], [Vector3(0, -0.272, 0.004), 0.0186, 0.0580, DULL], [Vector3(0, -0.276, 0.003), 0.0176, 0.0570, DULL]]
	_loft(b, stock, 22, 0.42)
	_plate(b, stock, 0.016, _t(DULL, 0.6), 22, 0.42)
	_grip(b, DULL, 0.094, 0.36)
	var body := _done(b)
	b = _new()
	_loft(b, [[Vector3(-0.0155, 0.120, 0.052), 0.0040, 0.0040, WORN], [Vector3(-0.0330, 0.120, 0.053), 0.0050, 0.0050, WORN]], 12, 1.0)
	_bx(b, KvBuild.at(Vector3(0.0164, 0.078, 0.0470)), Vector3(0.0012, 0.0440, 0.0110), WORN)
	return [body, ["Magazine", _magazine(Vector3(0, 0.084, -0.008), 0.226 if big else 0.172, 0.0240, 0.0560, 0.58 if big else 0.44, _t(STEEL, 0.8)), Vector3.ZERO], ["Slide", _done(b), Vector3.ZERO]]


## Hawk: heavy steel in red wood. Goes through doors, and climbs.
static func _shikra(big: bool) -> Array:
	var b := _new()
	var z := 0.040
	_block(b, -0.072, 0.142, 0.004, 0.044, 0.0320, STEEL, 0.003, 0.28)
	_loft(b, [[Vector3(0, -0.066, 0.044), 0.0120, 0.0090, STEEL], [Vector3(0, -0.058, 0.047), 0.0150, 0.0130, STEEL], [Vector3(0, 0.128, 0.047), 0.0150, 0.0130, STEEL], [Vector3(0, 0.134, 0.046), 0.0135, 0.0110, STEEL]], 20, 0.85)
	for i in 5:                              # ribs pressed into the lid
		_loft(b, [[Vector3(-0.0128, -0.034 + 0.028 * i, 0.0525), 0.0024, 0.0016, WORN], [Vector3(0, -0.034 + 0.028 * i, 0.0608), 0.0024, 0.0016, WORN], [Vector3(0.0128, -0.034 + 0.028 * i, 0.0525), 0.0024, 0.0016, WORN]], 8, 0.9)
	_barrel(b, z, [[0.140, 0.0110], [0.300, 0.0092], [0.476, 0.0080], [0.477, 0.0112], [0.486, 0.0118], [0.520, 0.0104], [0.522, 0.0090]], 0.0050)
	_tube(b, Vector3(0, 0.150, 0.0640), Vector3(0, 0.372, 0.0640), 0.0078, 0.0078, STEEL, 18)      # the tube for the gas over it
	_block(b, 0.366, 0.386, 0.030, 0.074, 0.0190, STEEL, 0.002)
	for i in 3:
		_bx(b, Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0, 0.492 + 0.010 * i, z + 0.0095)), Vector3(0.0150, 0.0034, 0.0060), BLACK)
	_sights(b, 0.126, 0.444, 0.0600, 0.0860)
	_block(b, 0.434, 0.454, 0.030, 0.062, 0.0170, STEEL, 0.002)
	_bx(b, KvBuild.at(Vector3(0.0158, 0.060, 0.0440)), Vector3(0.0034, 0.0700, 0.0140), Color(0.012, 0.012, 0.013, 0.5))
	_bx(b, Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0.0172, 0.010, 0.0270)), Vector3(0.0026, 0.0950, 0.0090), WORN)      # the long lever: shut, many, one
	_screws(b, [Vector2(-0.050, 0.016), Vector2(0.018, 0.016), Vector2(0.124, 0.022), Vector2(0.036, 0.016)], 0.0161, 0.0034)
	_trigger(b, 0.026, 0.006, 0.030, 0.026)
	_loft(b, [[Vector3(0, 0.142, 0.034), 0.0200, 0.0160, GRIP], [Vector3(0, 0.150, 0.032), 0.0232, 0.0200, _t(GRIP, 1.1)], [Vector3(0, 0.240, 0.030), 0.0242, 0.0200, GRIP], [Vector3(0, 0.330, 0.033), 0.0215, 0.0170, _t(GRIP, 1.06)], [Vector3(0, 0.340, 0.034), 0.0180, 0.0140, _t(GRIP, 0.8)]], 22, 0.70)
	_loft(b, [[Vector3(0, 0.160, 0.066), 0.0145, 0.0095, GRIP], [Vector3(0, 0.168, 0.067), 0.0165, 0.0115, GRIP], [Vector3(0, 0.320, 0.067), 0.0155, 0.0108, GRIP], [Vector3(0, 0.328, 0.066), 0.0130, 0.0085, _t(GRIP, 0.8)]], 20, 0.80)
	var stock := [[Vector3(0, -0.068, 0.026), 0.0145, 0.0180, GRIP], [Vector3(0, -0.090, 0.024), 0.0158, 0.0200, _t(GRIP, 1.06)], [Vector3(0, -0.170, 0.008), 0.0180, 0.0330, GRIP], [Vector3(0, -0.284, -0.010), 0.0198, 0.0520, _t(GRIP, 0.92)]]
	_loft(b, stock, 24, 0.80)
	_plate(b, stock, 0.008, WORN, 24, 0.80)
	_grip(b, GRIP, 0.090, 0.34)
	var body := _done(b)
	b = _new()
	_loft(b, [[Vector3(0.0150, 0.086, 0.044), 0.0044, 0.0044, WORN], [Vector3(0.0260, 0.086, 0.046), 0.0042, 0.0042, WORN], [Vector3(0.0360, 0.080, 0.050), 0.0050, 0.0050, WORN]], 12, 1.0)
	_bx(b, KvBuild.at(Vector3(0.0166, 0.062, 0.0445)), Vector3(0.0014, 0.0560, 0.0110), WORN)
	return [body, ["Magazine", _magazine(Vector3(0, 0.088, 0.002), 0.232 if big else 0.178, 0.0260, 0.0600, 1.02 if big else 0.78, _t(STEEL, 0.9)), Vector3.ZERO], ["Slide", _done(b), Vector3.ZERO]]


## A long one for one shot at a time: pale wood with a hole for the thumb, a glass of three times.
static func _longshot(big: bool) -> Array:
	var b := _new()
	var z := 0.040
	_block(b, -0.076, 0.150, 0.016, 0.056, 0.0300, STEEL, 0.004, 0.45)
	_barrel(b, z, [[0.148, 0.0135], [0.180, 0.0118], [0.400, 0.0096], [0.600, 0.0086], [0.601, 0.0116], [0.650, 0.0116], [0.654, 0.0100]], 0.0048)
	for i in 4:
		for s: float in [-1.0, 1.0]:
			_tube(b, Vector3(0.0100 * s, 0.609 + 0.010 * i, z), Vector3(0.0122 * s, 0.609 + 0.010 * i, z), 0.0030, 0.0030, BLACK, 10)
	_tube(b, Vector3(0, 0.330, 0.0230), Vector3(0, 0.430, 0.0230), 0.0070, 0.0070, STEEL, 16)
	_block(b, 0.424, 0.440, 0.016, 0.054, 0.0190, STEEL, 0.002)
	_rail(b, -0.066, 0.140, 0.0610)
	_bx(b, KvBuild.at(Vector3(0.0148, 0.066, 0.0430)), Vector3(0.0030, 0.0640, 0.0180), Color(0.012, 0.012, 0.013, 0.5))
	_screws(b, [Vector2(-0.050, 0.026), Vector2(0.126, 0.026)], 0.0151)
	_trigger(b, 0.026, 0.004, 0.030, 0.024)
	# the wood goes round the hand in one piece
	_loft(b, [[Vector3(0, 0.345, 0.020), 0.0130, 0.0130, _t(PALE, 0.7)], [Vector3(0, 0.335, 0.018), 0.0195, 0.0195, PALE], [Vector3(0, 0.180, 0.012), 0.0225, 0.0225, _t(PALE, 1.05)], [Vector3(0, 0.040, 0.012), 0.0205, 0.0170, PALE], [Vector3(0, -0.060, 0.022), 0.0185, 0.0170, PALE], [Vector3(0, -0.130, 0.026), 0.0170, 0.0150, _t(PALE, 1.05)], [Vector3(0, -0.220, 0.024), 0.0185, 0.0190, PALE], [Vector3(0, -0.312, 0.010), 0.0195, 0.0330, _t(PALE, 0.95)]], 24, 0.78)
	_loft(b, [[Vector3(0, -0.044, -0.074), 0.0135, 0.0140, PALE], [Vector3(0, -0.100, -0.066), 0.0130, 0.0125, _t(PALE, 1.04)], [Vector3(0, -0.180, -0.050), 0.0145, 0.0150, PALE], [Vector3(0, -0.312, -0.036), 0.0185, 0.0260, _t(PALE, 0.95)]], 20, 0.80)
	_loft(b, [[Vector3(0, -0.140, 0.046), 0.0120, 0.0080, _t(PALE, 0.8)], [Vector3(0, -0.150, 0.050), 0.0150, 0.0110, PALE], [Vector3(0, -0.240, 0.048), 0.0150, 0.0110, PALE], [Vector3(0, -0.250, 0.044), 0.0120, 0.0080, _t(PALE, 0.8)]], 18, 0.8)
	_grip(b, PALE, 0.092, 0.34)
	_loft(b, [[Vector3(0, -0.310, -0.012), 0.0190, 0.0560, _t(DULL, 0.6)], [Vector3(0, -0.328, -0.013), 0.0175, 0.0530, _t(DULL, 0.6)]], 24, 0.70)
	var body := _done(b)
	b = _new()
	_loft(b, [[Vector3(0.0140, 0.096, 0.046), 0.0044, 0.0044, WORN], [Vector3(0.0330, 0.094, 0.048), 0.0054, 0.0054, WORN]], 12, 1.0)
	_bx(b, KvBuild.at(Vector3(0.0156, 0.068, 0.0440)), Vector3(0.0014, 0.0500, 0.0130), WORN)
	var out := [body, ["Magazine", _magazine(Vector3(0, 0.082, 0.000), 0.120 if big else 0.082, 0.0230, 0.0640, 0.10, STEEL), Vector3.ZERO], ["Slide", _done(b), Vector3.ZERO]]
	out.append_array(glass(float(KvGuns.KINDS.longshot.sight), -0.078, 0.112, 0.0610, 0.84))
	return out


## Six in a tube, and after each shot the hand pulls the wood back.
static func _breaker() -> Array:
	var b := _new()
	var z := 0.044
	_block(b, -0.060, 0.138, 0.006, 0.062, 0.0330, STEEL, 0.005, 0.42)
	_barrel(b, z, [[0.134, 0.0135], [0.160, 0.0122], [0.470, 0.0116], [0.474, 0.0104]], 0.0092)
	_tube(b, Vector3(0, 0.134, 0.0190), Vector3(0, 0.420, 0.0190), 0.0112, 0.0112, STEEL, 20)
	_loft(b, [[Vector3(0, 0.418, 0.0190), 0.0124, 0.0124, WORN], [Vector3(0, 0.430, 0.0190), 0.0124, 0.0124, WORN], [Vector3(0, 0.434, 0.0190), 0.0090, 0.0090, WORN]], 18, 1.0)
	_block(b, 0.396, 0.410, 0.012, 0.056, 0.0210, STEEL, 0.002)
	_tube(b, Vector3(0, 0.462, z + 0.010), Vector3(0, 0.462, z + 0.0265), 0.0020, 0.0022, BRASS, 10)
	for s: float in [-1.0, 1.0]:
		_bx(b, KvBuild.at(Vector3(0.0050 * s, -0.030, 0.0655)), Vector3(0.0050, 0.0080, 0.0100), STEEL)
	_bx(b, KvBuild.at(Vector3(0.0162, 0.056, 0.0400)), Vector3(0.0034, 0.0720, 0.0220), Color(0.012, 0.012, 0.013, 0.5))
	_block(b, 0.020, 0.110, 0.0050, 0.0075, 0.0200, BLACK, 0.001)                                     # where they go in
	for i in 4:                              # four more on its side, red paper and brass
		_tube(b, Vector3(-0.0215, 0.004 + 0.024 * i, 0.018), Vector3(-0.0215, 0.004 + 0.024 * i, 0.052), 0.0094, 0.0094, Color(0.26, 0.035, 0.030, 0.55), 14)
		_tube(b, Vector3(-0.0215, 0.004 + 0.024 * i, 0.050), Vector3(-0.0215, 0.004 + 0.024 * i, 0.063), 0.0097, 0.0097, BRASS, 14)
	_block(b, -0.010, 0.090, 0.028, 0.038, 0.0400, DULL, 0.002)
	_screws(b, [Vector2(-0.044, 0.016), Vector2(0.122, 0.016)], 0.0166, 0.0034)
	_trigger(b, 0.026, 0.006, 0.030, 0.026)
	var stock := [[Vector3(0, -0.056, 0.030), 0.0150, 0.0200, GRIP], [Vector3(0, -0.076, 0.022), 0.0152, 0.0190, _t(GRIP, 1.06)], [Vector3(0, -0.110, 0.008), 0.0155, 0.0205, GRIP], [Vector3(0, -0.180, -0.008), 0.0178, 0.0320, GRIP], [Vector3(0, -0.290, -0.024), 0.0198, 0.0500, _t(GRIP, 0.92)]]
	_loft(b, stock, 24, 0.85)
	_plate(b, stock, 0.02, RUST, 24, 0.85)
	_grip(b, GRIP, 0.082, 0.50)
	var body := _done(b)
	b = _new()
	var line := [[Vector3(0, 0.196, 0.020), 0.0180, 0.0155, _t(GRIP, 0.8)]]
	for i in 15:
		line.append([Vector3(0, 0.200 + 0.0086 * i, 0.019), 0.0222 - 0.0018 * (i % 2), 0.0200 - 0.0018 * (i % 2), _t(GRIP, (1.1 - 0.2 * (i % 2)))])
	line.append([Vector3(0, 0.326, 0.020), 0.0180, 0.0155, _t(GRIP, 0.8)])
	_loft(b, line, 22, 0.80)
	for s: float in [-1.0, 1.0]:
		_bx(b, KvBuild.at(Vector3(0.0130 * s, 0.160, 0.0190)), Vector3(0.0020, 0.0900, 0.0070), WORN)
	return [body, ["Pump", _done(b), Vector3.ZERO]]


## From the deck of a ship: sixty rounds in a drum, two legs, a handle to carry it by.
static func _winch(big: bool) -> Array:
	var b := _new()
	var z := 0.046
	_block(b, -0.094, 0.176, 0.006, 0.072, 0.0440, NAVY, 0.006, 0.36)
	_block(b, -0.070, 0.120, 0.068, 0.080, 0.0400, _t(NAVY, 1.12), 0.004, 0.40)                          # the lid
	for i in 4:
		_bx(b, KvBuild.at(Vector3(0, -0.046 + 0.042 * i, 0.0805)), Vector3(0.0280, 0.0220, 0.0030), _t(NAVY, 0.8))
	_barrel(b, z, [[0.174, 0.0170], [0.200, 0.0160], [0.201, 0.0120], [0.560, 0.0108], [0.561, 0.0150], [0.600, 0.0165], [0.604, 0.0140]], 0.0062)
	for i in 14:                             # it gets hot
		_tube(b, Vector3(0, 0.212 + 0.016 * i, z), Vector3(0, 0.218 + 0.016 * i, z), 0.0178, 0.0178, STEEL, 20)
	_tube(b, Vector3(0, 0.176, 0.0200), Vector3(0, 0.460, 0.0200), 0.0080, 0.0080, STEEL, 16)
	_block(b, 0.452, 0.474, 0.010, 0.068, 0.0240, STEEL, 0.003)
	_sights(b, -0.058, 0.462, 0.0800 - 0.006, 0.1040)
	_bx(b, KvBuild.at(Vector3(0, 0.462, 0.0720)), Vector3(0.0120, 0.0140, 0.0160), STEEL)
	# two legs, folded along the barrel
	for s: float in [-1.0, 1.0]:
		_loft(b, [[Vector3(0.0130 * s, 0.482, 0.022), 0.0060, 0.0060, WORN], [Vector3(0.0240 * s, 0.400, 0.004), 0.0052, 0.0052, WORN], [Vector3(0.0280 * s, 0.262, -0.006), 0.0046, 0.0046, WORN]], 12, 1.0)
		_loft(b, [[Vector3(0.0280 * s, 0.266, -0.006), 0.0090, 0.0090, DULL], [Vector3(0.0285 * s, 0.246, -0.007), 0.0070, 0.0070, DULL]], 12, 0.7)
	_loft(b, [[Vector3(0, 0.186, 0.018), 0.0150, 0.0135, GRIP], [Vector3(0, 0.194, 0.017), 0.0185, 0.0170, GRIP], [Vector3(0, 0.330, 0.017), 0.0175, 0.0160, GRIP], [Vector3(0, 0.338, 0.018), 0.0140, 0.0130, _t(GRIP, 0.8)]], 20, 0.75)
	# the handle over it, laid to the left
	_loft(b, [[Vector3(-0.004, 0.150, 0.076), 0.0050, 0.0050, WORN], [Vector3(-0.030, 0.152, 0.100), 0.0050, 0.0050, WORN], [Vector3(-0.036, 0.168, 0.106), 0.0050, 0.0050, WORN]], 12, 1.0)
	_bx(b, KvBuild.at(Vector3(0.0215, 0.080, 0.0500)), Vector3(0.0036, 0.0700, 0.0200), Color(0.012, 0.012, 0.013, 0.5))
	_screws(b, [Vector2(-0.080, 0.020), Vector2(0.160, 0.020), Vector2(-0.080, 0.056), Vector2(0.160, 0.056), Vector2(0.034, 0.018)], 0.0221, 0.0040)
	_trigger(b, 0.026, 0.008, 0.030, 0.027)
	_loft(b, [[Vector3(-0.036, 0.170, 0.106), 0.0085, 0.0085, GRIP], [Vector3(-0.036, 0.184, 0.106), 0.0115, 0.0115, GRIP], [Vector3(-0.036, 0.262, 0.106), 0.0115, 0.0115, _t(GRIP, 1.05)], [Vector3(-0.036, 0.276, 0.106), 0.0085, 0.0085, GRIP]], 16, 1.0)
	var stock := [[Vector3(0, -0.092, 0.036), 0.0180, 0.0260, GRIP], [Vector3(0, -0.110, 0.032), 0.0185, 0.0270, _t(GRIP, 1.05)], [Vector3(0, -0.200, 0.018), 0.0200, 0.0420, GRIP], [Vector3(0, -0.300, 0.004), 0.0215, 0.0600, _t(GRIP, 0.92)]]
	_loft(b, stock, 24, 0.75)
	_plate(b, stock, 0.009, WORN, 24, 0.75)
	_grip(b, GRIP, 0.092, 0.30, 1.08)
	var body := _done(b)
	b = _new()              # the drum, across
	var r := 0.069 if big else 0.057
	_made(b, NAVY)
	b.turned(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.034, 0.100, 0.005 - r)), [[0.0, 0.068], [(r - 0.007), 0.068], [(r - 0.001), 0.064], [r, 0.036], [r, 0.034], [(r - 0.001), 0.004], [(r - 0.007), 0.0], [0.0, 0.0]], NAVY, 40)
	for i in 8:
		var a := TAU * i / 8.0
		for x: float in [-0.0345, 0.0345]:
			_bx(b, Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 0.100, 0.005 - r) + Basis(Vector3.RIGHT, a) * Vector3(0, r * 0.56, 0)), Vector3(0.0030, 0.0300, 0.0050), _t(NAVY, 1.3))
	_tube(b, Vector3(-0.0370, 0.100, 0.005 - r), Vector3(0.0370, 0.100, 0.005 - r), 0.0090, 0.0090, WORN, 16)
	_bx(b, KvBuild.at(Vector3(0, 0.100, 0.002)), Vector3(0.0300, 0.0460, 0.0220), STEEL)
	var drum := _done(b)
	b = _new()
	_loft(b, [[Vector3(0.0210, 0.112, 0.052), 0.0050, 0.0050, WORN], [Vector3(0.0420, 0.110, 0.052), 0.0060, 0.0060, WORN]], 12, 1.0)
	return [body, ["Magazine", drum, Vector3.ZERO], ["Slide", _done(b), Vector3.ZERO]]


# ---------------------------------------------------------------- what is put on them

## A glass on two feet: from y0, `long`, its foot on `rail`, `big` × the one of the Long Eye. → [["Glass", mesh, 0]]
static func glass(z: float, y0: float, long: float, rail: float, big := 1.0) -> Array:
	var b := _new()
	var dark := Color(_t(STEEL, 0.55), 0.42)
	var r := 0.0200 * big
	_loft(b, [[Vector3(0, y0, z), r * 0.93, r * 0.93, dark], [Vector3(0, y0 + 0.002, z), r, r, dark], [Vector3(0, y0 + 0.024, z), r, r, dark], [Vector3(0, y0 + 0.032, z), r * 0.90, r * 0.90, dark], [Vector3(0, y0 + 0.052, z), r * 0.66, r * 0.66, dark],
		[Vector3(0, y0 + long - 0.040, z), r * 0.66, r * 0.66, dark], [Vector3(0, y0 + long - 0.022, z), r * 1.06, r * 1.06, dark], [Vector3(0, y0 + long, z), r * 1.08, r * 1.08, dark], [Vector3(0, y0 + long + 0.002, z), r, r, dark]], 28, 1.0)
	for i in 8:
		_tube(b, Vector3(0, y0 + 0.004 + 0.0024 * i, z), Vector3(0, y0 + 0.0056 + 0.0024 * i, z), r * (1.02 + 0.03 * (i % 2)), r * (1.02 + 0.03 * (i % 2)), dark, 28)
	for y: float in [y0 + 0.052, y0 + long - 0.056]:
		_tube(b, Vector3(0, y, z), Vector3(0, y + 0.012, z), r * 0.78, r * 0.78, STEEL, 22)
		_bx(b, KvBuild.at(Vector3(0, y + 0.006, (z + rail) / 2.0)), Vector3(0.0140, 0.0120, z - rail), STEEL)
		_bx(b, KvBuild.at(Vector3(0, y + 0.006, rail + 0.003)), Vector3(0.0260, 0.0120, 0.0080), STEEL)
		_tube(b, Vector3(0.012, y + 0.006, rail + 0.003), Vector3(0.017, y + 0.006, rail + 0.003), 0.0046, 0.0046, WORN, 6)
	var m := y0 + long * 0.5 - 0.002
	_made(b, dark)
	b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, m, z + r * 0.60)), [[0.0, 0.0105], [0.0075, 0.0105], [0.0085, 0.0090], [0.0085, 0.0]], dark, 18)
	b.turned(Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(r * 0.60, m, z)), [[0.0, 0.0100], [0.0070, 0.0100], [0.0080, 0.0085], [0.0080, 0.0]], dark, 18)
	var pane := Color(0.018, 0.030, 0.055, 0.06)
	_tube(b, Vector3(0, y0 - 0.0005, z), Vector3(0, y0 + 0.0005, z), r * 0.86, r * 0.86, pane, 28)
	_tube(b, Vector3(0, y0 + long + 0.0015, z), Vector3(0, y0 + long + 0.0025, z), r * 0.93, r * 0.93, pane, 28)
	return [["Glass", _done(b), Vector3.ZERO]]
