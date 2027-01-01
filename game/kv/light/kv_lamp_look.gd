class_name KvLampLook
extends Node3D
## What you see of the lane's lamps (K-16): bulbs, shades, tubes and the wires to their meters, and the light that the farther
## ones throw on walls and ground: one draw of each for every ZONE of the lane that isn't hidden. KvLamps makes it.

const MOST := 22
const ZONE := 24.0                        ## m
const GLASS := 0.5                        ## alpha of what bursts
const TEETH := 0.25                      ## alpha of what is left of it: only there when it has
const IRON := Color(0.10, 0.105, 0.11)
const ENAMEL := Color(0.75, 0.76, 0.72)
const BRASS := Color(0.42, 0.30, 0.12)
const WIRE := Color(0.035, 0.033, 0.03)
const CHINA := Color(0.72, 0.70, 0.64)
const WALLS := ["wall", "front", "burnt wall", "chalk wall"]
const FACE := KvLanePlan.HALF
const HANGS := {1: 0.62, 4: 0.56, 6: 0.48, 10: 0.55, 11: 0.66}      ## lamp → m of cord above it
const STEPS_AT := 102.0                 ## from here up nothing is painted on the ground
const BAND := 3.32                       ## m above a house's floor: a strip of wall without windows

var lamps: KvLamps
var things := MeshInstance3D.new()       ## their pieces hang under these two
var pools := MeshInstance3D.new()
var _zones := KvZones.new(ZONE)
var routes := {}                         ## lamp number → points of its wire, from the lamp to its meter
var _b := KvBuild.new()
var _n := 0                              ## the lamp that glows in what is being made
var _was := PackedFloat32Array()
var _swing := Vector3.ZERO


func setup(l: KvLamps) -> void:
	lamps = l
	for q in _mine():
		_n = q.n
		_b = _zones.at(q.at)
		_make(q)
	_n = 0
	_wires()
	things.name = "fixtures"
	things.material_override = _material("kv_lamp_look")
	pools.name = "pools"
	pools.material_override = _material("kv_lamp_pools")
	var at := PackedVector4Array()
	at.resize(MOST)
	for q in _mine():
		at[q.n] = Vector4(q.at.x, q.at.y, q.at.z, q.reach)
	pools.material_override.set_shader_parameter("lamp_at", at)
	for m: MeshInstance3D in [things, pools]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # a lamp would stand in its own light
		add_child(m)
	_zones.hang_under(things)
	_pools().hang_under(pools)
	var from := PackedVector4Array()
	from.resize(MOST)
	for q in _mine():
		if HANGS.has(int(q.n)):
			from[q.n] = Vector4(q.at.x, q.at.y + HANGS[int(q.n)], q.at.z, 1.0)
	things.material_override.set_shader_parameter("hangs", from)
	follow()


## Those of the quarter have a look of their own.
func _mine() -> Array[Dictionary]:
	return lamps.lamps.filter(func(l: Dictionary) -> bool: return int(l.n) < MOST)


## The wind takes whatever hangs on a cord or a chain (K-31). Its light stays where it is.
func swing(clock: float, wind: float, gust: float) -> void:
	var a := clampf(wind * (0.4 + 0.8 * gust) / 15.0, 0.0, 1.2)
	_swing = Vector3(a * a * 0.75, a * a * -0.15, clock)
	things.material_override.set_shader_parameter("swing", _swing)


## Lamp → how far the wind has it now: the same sum as in kv_lamp_look.gdshader.
func moved() -> Dictionary:
	var out := {}
	for n: int in HANGS:
		var x: float = lamps.lamps[n - 1].at.x
		var s := Vector2(_swing.x, _swing.y)
		var a := s * (0.8 + 0.45 * sin(_swing.z * 5.1 + x)) + Vector2(sin(_swing.z * 3.7 + x * 2.0), cos(_swing.z * 4.3 + x)) * 0.35 * s.length()
		var leans := 1.0 / sqrt(1.0 + a.length_squared())
		out[n] = Vector3(a.x * leans, 1.0 - leans, a.y * leans) * HANGS[n]
	return out


static func _material(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/kv/light/" + file + ".gdshader")
	KvFog.join(m)
	return m


## The brightness of now.
func follow() -> void:
	var glow := PackedFloat32Array()
	var paint := PackedVector4Array()
	glow.resize(MOST)
	paint.resize(MOST)
	for l in _mine():
		var k: float = l.get("shown", l.level)
		glow[l.n] = -1.0 if l.out else k                      # below 0 its glass isn't drawn, and the teeth in the holder are
		var far: float = k * l.strength * (1.0 - l.real) if l.real_one and l.kind != "headlight" else 0.0
		paint[l.n] = Vector4(l.colour.r, l.colour.g, l.colour.b, far)
	if glow == _was:
		return
	_was = glow
	things.material_override.set_shader_parameter("glow", glow)
	pools.material_override.set_shader_parameter("lamps", paint)


# ---------------------------------------------------------------- shapes

func _turned(at: Transform3D, line: Array, c: Color, shine := 0.0, sides := 10) -> void:
	_b.uv2 = Vector2(_n, shine)
	_b.turned(at, line, c, sides)


func _box(at: Transform3D, size: Vector3, c: Color, shine := 0.0) -> void:
	_b.uv2 = Vector2(_n, shine)
	_b.box(at, size, c)


func _rod(points: Array, r: float, c: Color, sides := 4, shine := 0.0) -> void:
	_b.uv2 = Vector2(_n, shine)
	_b.rod(points, r, c, sides)


static func brittle(r: float, g: float, b: float) -> Color:
	return Color(r, g, b, GLASS)


## Splinters that stay in the holder when the glass is gone: round `p`, hanging down.
func _teeth(p: Vector3, r: float, long: float, many := 6, way := Vector3.DOWN) -> void:
	_b.uv2 = Vector2(_n, 0.0)
	teeth(_b, p, r, long, many, way)


static func teeth(b: KvBuild, p: Vector3, r: float, long: float, many := 6, way := Vector3.DOWN) -> void:
	var c := Color(0.36, 0.40, 0.38, TEETH)
	for k in many:
		var a := TAU * k / many + 0.4 * sin(k * 5.1 + p.x)
		var q := Quaternion(Vector3.DOWN, way) if way != Vector3.UP else Quaternion(Vector3.RIGHT, PI)
		var out := q * Vector3(cos(a), 0, sin(a))
		var side := q * Vector3(-sin(a), 0, cos(a)) * r * 2.2 / many
		var tip := p + out * r * 1.12 + way * long * (0.45 + 0.55 * absf(sin(k * 2.7 + p.x * 3.0))) + side * 0.4
		for v: Array in [[p + out * r - side, out], [tip, out], [p + out * r + side, out], [p + out * r - side, -out], [p + out * r + side, -out], [tip, -out]]:
			b.corner(v[0], v[1], c)
		b.count += 2


## A bulb whose middle is the lamp, with its holder above.
func _bulb(p: Vector3, r := 0.030) -> void:
	_turned(KvBuild.at(p), [[0.012, r * 1.5], [r * 0.6, r * 0.85], [r, 0.0], [r * 0.75, -r * 0.7], [0.002, -r]], brittle(0.95, 0.9, 0.8), 1.0)
	_teeth(p + Vector3(0, r * 1.5, 0), 0.013, r * 1.1)
	_turned(KvBuild.at(p), [[0.004, r * 1.5 + 0.055], [0.017, r * 1.5 + 0.045], [0.019, r * 1.5], [0.012, r * 1.5 - 0.002]], Color(0.05, 0.035, 0.025))


func _hood(p: Vector3, wide: float, tall: float) -> void:
	_turned(KvBuild.at(p), [[0.02, tall + 0.05], [0.035, tall], [wide * 0.55, tall * 0.62], [wide, 0.0], [wide + 0.006, -0.012]], Color(0.05, 0.12, 0.10), 0.0, 14)
	_turned(KvBuild.at(p), [[wide, -0.010], [wide * 0.53, tall * 0.58], [0.03, tall * 0.92]], ENAMEL, 0.45, 14)      # its inside is lit


func _make(l: Dictionary) -> void:
	var p: Vector3 = l.at
	var s := signf(p.z)                                       # towards the wall
	var wall := Vector3(p.x, p.y, s * FACE)
	match int(l.n):
		1:                                                    # below the fish awning
			_bulb(p)
			_hood(p + Vector3(0, 0.03, 0), 0.13, 0.09)
			_rod([p + Vector3(0, 0.09, 0), p + Vector3(0, 0.62, 0)], 0.004, WIRE)
			routes[1] = [p + Vector3(0, 0.62, 0), wall + Vector3(0, 0.62, -s * 0.02)]
		2:                                                    # the spark at the hull
			_box(KvBuild.at(p), Vector3(0.03, 0.03, 0.03), Color.WHITE, 3.0)
			_rod([p + Vector3(0.02, 0.0, 0.02), p + Vector3(0.14, 0.16, 0.20)], 0.004, IRON)
			var box := meter_at("house/S1")                       # its cable hangs down from the beams of the shed
			var roof := box.y + 1.15
			routes[2] = [p + Vector3(0.14, 0.16, 0.20), p + Vector3(0.45, 0.10, 0.30), Vector3(p.x + 0.45, roof, p.z + 0.3), Vector3(p.x + 0.45, roof, box.z), Vector3(box.x, roof, box.z), box]
			_rod(routes[2], 0.007, WIRE, 4)
		3:                                                    # the harbour's lantern: glass in a cage on an iron arm
			_turned(KvBuild.at(p), [[0.085, 0.13], [0.10, 0.10], [0.10, -0.10], [0.085, -0.13]], brittle(0.3, 0.9, 0.55), 1.1, 12)
			_teeth(p + Vector3(0, 0.125, 0), 0.088, 0.09, 9)
			_teeth(p - Vector3(0, 0.125, 0), 0.088, 0.06, 7, Vector3.UP)
			_turned(KvBuild.at(p), [[0.004, 0.125], [0.02, 0.115], [0.02, 0.05], [0.013, 0.048]], Color(0.05, 0.035, 0.025))      # the bare holder in it
			_turned(KvBuild.at(p), [[0.015, 0.27], [0.05, 0.22], [0.15, 0.14], [0.15, 0.125], [0.09, 0.12]], IRON, 0.0, 12)
			_turned(KvBuild.at(p), [[0.12, -0.12], [0.13, -0.15], [0.06, -0.19], [0.002, -0.19]], IRON, 0.0, 12)
			for k in 6:
				var a := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * 0.118
				_rod([p + a + Vector3(0, 0.13, 0), p + a - Vector3(0, 0.13, 0)], 0.005, IRON)
			_rod([p + Vector3(0, 0.25, 0), p + Vector3(0, 0.42, 0), wall + Vector3(0, 0.42, 0)], 0.016, IRON, 6)
			_rod([p + Vector3(0, 0.42, s * 0.1), wall + Vector3(0, 0.02, 0)], 0.010, IRON)
			_box(KvBuild.at(wall + Vector3(0, 0.22, -s * 0.01)), Vector3(0.10, 0.55, 0.02), IRON)
			routes[3] = [wall + Vector3(0, 0.42, -s * 0.03)]
		4:                                                    # Farid's oil lamp on a chain
			_turned(KvBuild.at(p), [[0.016, 0.13], [0.022, 0.09], [0.040, 0.02], [0.034, -0.045], [0.028, -0.06]], brittle(0.9, 0.62, 0.3), 0.28, 12)
			_teeth(p - Vector3(0, 0.06, 0), 0.029, 0.045, 7, Vector3.UP)
			_turned(KvBuild.at(p - Vector3(0, 0.02, 0)), [[0.002, 0.045], [0.009, 0.012], [0.010, 0.0], [0.003, -0.02]], brittle(1.0, 0.85, 0.5), 3.0, 6)
			_turned(KvBuild.at(p), [[0.030, -0.06], [0.036, -0.075], [0.075, -0.10], [0.080, -0.13], [0.055, -0.155], [0.002, -0.158]], BRASS, 0.0, 14)
			_turned(KvBuild.at(p + Vector3(0, 0.17, 0)), [[0.004, 0.035], [0.10, 0.0], [0.102, -0.006]], BRASS, 0.0, 14)
			for k in 3:
				var a := Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0)) * 0.078
				_rod([p + a - Vector3(0, 0.11, 0), p + a * 1.2 + Vector3(0, 0.165, 0), p + Vector3(0, 0.34, 0)], 0.003, IRON, 3)
			_rod([p + Vector3(0, 0.34, 0), p + Vector3(0, 0.56, 0)], 0.004, IRON)
		6:                                                    # red paper round the bulb over the flowers
			_bulb(p)
			_turned(KvBuild.at(p), [[0.03, 0.12], [0.10, 0.10], [0.155, 0.03], [0.155, -0.04], [0.10, -0.12], [0.05, -0.135]], Color(0.85, 0.07, 0.04), 0.75, 16)
			_rod([p + Vector3(0, 0.09, 0), p + Vector3(0, 0.48, 0)], 0.004, WIRE)
			routes[6] = [p + Vector3(0, 0.48, 0), wall + Vector3(0, 0.50, -s * 0.02)]
		9:                                                    # a green tube round the clinic's sign
			var a := Vector3(0.44, 0.44, 0)
			var o := Vector3(p.x, lamps.lane.plan.plot("N5").floor + 2.5, s * (FACE - 0.07))
			_rod([o + a, o + a * Vector3(-1, 1, 1), o - a, o + a * Vector3(1, -1, 1), o + a], 0.011, brittle(0.4, 1.0, 0.65), 6, 1.6)
			for q: Vector3 in [o + a, o - a, o + a * Vector3(-1, 1, 1), o + a * Vector3(1, -1, 1)]:      # its clips at the corners hold what is left
				_teeth(q, 0.010, 0.05, 4, Vector3(-signf(q.x - o.x), 0, 0))
				_box(KvBuild.at(q + Vector3(0, 0, s * 0.012)), Vector3(0.035, 0.035, 0.02), IRON)
			_box(KvBuild.at(o + Vector3(0.44, -0.53, s * 0.02)), Vector3(0.16, 0.10, 0.09), IRON)
			routes[9] = [o + Vector3(0.44, -0.53, s * 0.056)]
		10:                                                   # the city's lamp on a span wire over the court
			var x0: float = lamps.lane.plan.plot("N5").x1
			var x1: float = lamps.lane.plan.plot("N6").x0
			var high := p.y + 0.95
			_rod(KvBuild.hang(Vector3(x0, high, p.z), p + Vector3(0, 0.55, 0), 0.03, 4) + KvBuild.hang(p + Vector3(0, 0.55, 0), Vector3(x1, high, p.z), 0.03, 4), 0.007, IRON)
			for x: float in [x0 + 0.02, x1 - 0.02]:
				_box(KvBuild.at(Vector3(x, high, p.z)), Vector3(0.05, 0.16, 0.16), IRON)
			_rod([p + Vector3(0, 0.55, 0), p + Vector3(0, 0.30, 0)], 0.012, IRON, 6)
			_turned(KvBuild.at(p), [[0.03, 0.34], [0.09, 0.31], [0.10, 0.16], [0.13, 0.13]], IRON, 0.0, 14)
			_hood(p + Vector3(0, 0.0, 0), 0.27, 0.14)
			_turned(KvBuild.at(p), [[0.05, 0.10], [0.055, 0.0], [0.045, -0.05], [0.002, -0.07]], brittle(1.0, 0.75, 0.4), 1.5, 10)
			_teeth(p + Vector3(0, 0.10, 0), 0.05, 0.10, 8)
			_rod([p + Vector3(0, 0.12, 0), p - Vector3(0, 0.035, 0)], 0.007, Color(0.30, 0.27, 0.24), 5)      # the burner in it
			routes[10] = KvBuild.hang(p + Vector3(0, 0.42, 0), Vector3(x1 - 0.03, high - 0.12, p.z), 0.10, 8)
		11:                                                   # sixty watches on threads: radium paint, invented
			for k in 60:
				var q := Vector3(52.72 + (k % 10) * 0.115, p.y + 0.42 - (k / 10) * 0.165 + 0.025 * sin(k * 5.3), s * (FACE + 0.30 + 0.05 * sin(k * 2.1)))
				var turn := Transform3D(Basis(Vector3.UP, 0.5 * sin(k * 3.7)) * Basis(Vector3.RIGHT, PI / 2), q)
				var r := 0.021 + 0.005 * sin(k * 7.7)
				_turned(turn, [[0.002, 0.009], [r * 0.8, 0.009], [r, 0.006], [r, -0.004]], BRASS if k % 3 else ENAMEL, 0.0, 8)
				_turned(turn, [[0.001, 0.0100], [r * 0.72, 0.0098]], Color(0.25, 1.0, 0.45), 0.5 if k % 7 else 0.12, 8)
			for k in 10:
				var x := 52.72 + k * 0.115
				_rod([Vector3(x, p.y + 0.66, s * (FACE + 0.30)), Vector3(x, p.y - 0.42, s * (FACE + 0.30))], 0.0012, WIRE, 3)
		12:                                                   # Baba Kale's: a bulb on an arm that bends, clamped to the sill
			var foot := Vector3(p.x + 0.42, lamps.lane.plan.plot("N6").floor + 0.92, s * (FACE + 0.12))
			var knee := foot + Vector3(0.10, 0.46, s * 0.06)
			var end := p + Vector3(0, 0.12, 0)
			_box(KvBuild.at(foot + Vector3(0, -0.02, 0)), Vector3(0.07, 0.07, 0.09), IRON)
			_rod([foot, knee, end], 0.007, BRASS, 6)
			_rod([foot + Vector3(0.02, 0, 0), knee + Vector3(0.02, 0, 0)], 0.003, IRON)
			_turned(KvBuild.at(knee), [[0.002, 0.018], [0.018, 0.0], [0.002, -0.018]], BRASS, 0.0, 8)
			_bulb(p, 0.027)
			_hood(p + Vector3(0, 0.0, 0), 0.085, 0.08)
			routes[12] = [foot, Vector3(56.56, foot.y, s * (FACE + 0.02)), Vector3(56.56, foot.y, s * (FACE - 0.02))]
		13:                                                   # a blue tube behind the window upstairs, below it a dial that somebody turns
			_rod([p - Vector3(0.45, 0, 0), p + Vector3(0.45, 0, 0)], 0.014, brittle(0.5, 0.65, 1.0), 8, 1.6)
			_teeth(p - Vector3(0.45, 0, 0), 0.013, 0.07, 5, Vector3.RIGHT)
			_teeth(p + Vector3(0.45, 0, 0), 0.013, 0.10, 5, Vector3.LEFT)
			for x: float in [-0.47, 0.47]:
				_box(KvBuild.at(p + Vector3(x, 0, 0)), Vector3(0.04, 0.05, 0.05), CHINA)
			_box(KvBuild.at(p + Vector3(0, 0.05, 0.02 * s)), Vector3(1.0, 0.05, 0.06), ENAMEL)
			var set_ := Vector3(56.9, lamps.lane.plan.plot("S6").floor + 1.03, s * (FACE + 0.36))
			_box(KvBuild.at(set_), Vector3(0.40, 0.25, 0.20), Color(0.20, 0.10, 0.045))
			_box(KvBuild.at(set_ + Vector3(0.06, 0.05, -s * 0.101)), Vector3(0.20, 0.07, 0.004), Color(1.0, 0.72, 0.34), 0.9)
			for x: float in [-0.12, 0.02, 0.14]:
				_turned(Transform3D(Basis(Vector3.RIGHT, -s * PI / 2), set_ + Vector3(x, -0.07, -s * 0.10)), [[0.002, 0.02], [0.018, 0.02], [0.02, 0.0]], Color(0.06, 0.04, 0.03), 0.0, 8)
			routes[13] = [p + Vector3(0.47, 0.05, 0), Vector3(p.x + 0.47, p.y + 0.05, s * (FACE + 0.23)), Vector3(p.x + 0.56, p.y + 0.36, s * (FACE - 0.02))]
		14:                                                   # wood below the copper vat
			var ground := Vector3(p.x, lamps.lane.plan.plot("N7").floor, s * (FACE + 3.215))
			for k in 6:
				var a := TAU * k / 6.0 + 0.3
				var out := Vector3(cos(a), 0, sin(a))
				_rod([ground + out * 0.44 + Vector3(0, 0.035, 0), ground + out * 0.08 + Vector3(0, 0.07, 0)], 0.028, Color(0.05, 0.035, 0.03), 6)
				_rod([ground + out * 0.20 + Vector3(0, 0.085, 0), ground + out * 0.05 + Vector3(0, 0.09, 0)], 0.022, Color(1.0, 0.30, 0.06), 5, 1.0)
			for k in 9:
				var a := TAU * k / 9.0
				var f := ground + Vector3(cos(a) * (0.12 + 0.06 * (k % 3)), 0.07, sin(a) * (0.12 + 0.06 * (k % 3)))
				_turned(KvBuild.at(f), [[0.001, 0.15 + 0.05 * (k % 2)], [0.022, 0.07], [0.030, 0.02], [0.004, 0.0]], Color(1.0, 0.52, 0.16), 2.2, 5)
		15:                                                   # a candle on the burnt sill
			var foot := Vector3(p.x, p.y - 0.13, p.z)
			_turned(KvBuild.at(foot), [[0.004, 0.092], [0.013, 0.09], [0.014, 0.012], [0.05, 0.008], [0.052, 0.0]], Color(0.72, 0.66, 0.52), 0.10, 10)
			_turned(KvBuild.at(foot + Vector3(0, 0.095, 0)), [[0.001, 0.045], [0.006, 0.020], [0.006, 0.010], [0.001, 0.0]], brittle(1.0, 0.8, 0.42), 3.0, 6)
		17:                                                   # four on the gallery: two are broken, one gives no light worth counting
			for q: Array in [[91.6, 0.0, 0.0], [94.9, 1.0, 1.0], [98.4, 0.22, 0.6], [101.3, 0.0, 0.0]]:
				var b := Vector3(q[0], p.y, p.z)
				var w := Vector3(q[0], p.y + 0.16, s * FACE)
				_rod([b + Vector3(0, 0.09, 0), b + Vector3(0, 0.16, 0), w], 0.009, IRON, 5)
				_turned(Transform3D(Basis(Vector3.RIGHT, -s * PI / 2), w), [[0.002, 0.02], [0.035, 0.018], [0.045, 0.0]], CHINA, 0.0, 10)
				_turned(KvBuild.at(b), [[0.004, 0.10], [0.017, 0.09], [0.019, 0.045], [0.012, 0.043]], Color(0.05, 0.035, 0.025))
				if q[2] > 0.0:
					_turned(KvBuild.at(b), [[0.012, 0.045], [0.018, 0.026], [0.03, 0.0], [0.022, -0.021], [0.002, -0.03]], brittle(0.95, 0.9, 0.8) if q[1] == 1.0 else Color(0.95, 0.9, 0.8), q[1])
					if q[1] == 1.0:
						_teeth(b + Vector3(0, 0.045, 0), 0.013, 0.032)
				elif q[0] < 95.0:                                  # its neck still sits in the holder
					_turned(KvBuild.at(b), [[0.012, 0.045], [0.014, 0.03], [0.019, 0.018]], Color(0.4, 0.4, 0.38), 0.0, 7)
			routes[17] = [Vector3(101.3, p.y + 0.19, s * (FACE - 0.02)), Vector3(94.9, p.y + 0.19, s * (FACE - 0.02)), Vector3(91.6, p.y + 0.19, s * (FACE - 0.02))]
		18:                                                   # the tram company's lamp on the wall of the steps
			_hood(p, 0.19, 0.12)
			_turned(KvBuild.at(p), [[0.03, 0.08], [0.05, 0.02], [0.05, -0.03], [0.002, -0.06]], brittle(0.95, 0.95, 0.9), 1.3, 10)
			_teeth(p + Vector3(0, 0.08, 0), 0.034, 0.08, 7)
			_rod([p + Vector3(0, 0.16, 0), p + Vector3(0, 0.30, 0), p + Vector3(0, 0.34, s * 0.12), wall + Vector3(0, 0.34, 0)], 0.015, IRON, 6)
			_rod([p + Vector3(0, 0.33, s * 0.15), wall + Vector3(0, 0.05, 0)], 0.009, IRON)
			_box(KvBuild.at(wall + Vector3(0, 0.2, -s * 0.01)), Vector3(0.12, 0.42, 0.02), IRON)
		20:                                                   # on two thin poles behind the rails, top of the steps
			var street := p.y - 2.62
			for z: float in [-1.72, 1.72]:
				_rod([Vector3(p.x, street - 0.2, z), Vector3(p.x, street + 3.1, z)], 0.030, IRON, 8)
			_rod([p + Vector3(0, 0.15, 0), p + Vector3(0, 0.36, 0), Vector3(p.x, p.y + 0.36, -1.72)], 0.012, IRON, 6)
			_bulb(p, 0.034)
			_hood(p + Vector3(0, 0.02, 0), 0.17, 0.11)


# ---------------------------------------------------------------- wires

## Where a meter hangs: from the plan's `power` marks.
func meter_at(meter: String) -> Vector3:
	for m: Dictionary in lamps.lane.plan.marks:
		if m.mark.kind == "power" and m.mark.meter == meter:
			return Vector3(m.at[0], m.at[1], m.at[2])
	return Vector3.INF


## Along the strip of wall between two storeys, then straight down to the meter. The three lines have a box of their own.
func _wires() -> void:
	for l in _mine():
		if not routes.has(l.n) or l.meter == "" or l.n == 2:
			continue
		var line: Array = routes[l.n]
		var to := meter_at(l.meter)
		var s := signf(to.z)
		var wall := s * (FACE - 0.014)
		if l.meter == "line/harbour":
			var y: float = lamps.lane.plan.plot("N1").floor + 3.10
			line += [Vector3(l.at.x, y, wall), Vector3(to.x, y, wall), Vector3(to.x, to.y, wall)]
		elif l.meter == "line/city":
			line += [Vector3(to.x + 0.03, line[-1].y, to.z), to + Vector3(0.03, 0, 0)]
		else:
			var y: float = lamps.lane.plan.plot(l.meter.trim_prefix("house/")).floor + BAND
			line += [Vector3(line[-1].x, y, wall), Vector3(to.x, y, wall), Vector3(to.x, to.y + 0.2, wall)]
		routes[l.n] = line
		_b = _zones.at(l.at)
		_rod(line, 0.006, WIRE, 4)
		_clips(line)
	var plan := lamps.lane.plan
	for l in _mine():
		if l.n == 18:                                          # one box feeds both lamps of the tram line: up the wall, along its top, over the steps
			var box := meter_at("line/tram")
			var z := FACE - 0.014
			var up := [box, Vector3(box.x, l.at.y + 0.34, z), Vector3(l.at.x, l.at.y + 0.34, z)]
			_b = _zones.at(l.at)
			_rod(up, 0.008, WIRE, 4)
			_clips(up)
			routes[18] = up
			var end := Vector3(119.0, plan.street(119.0) + 3.05, 1.72)
			var along := [Vector3(box.x, l.at.y + 0.34, z), Vector3(box.x, plan.street(104.0) + 3.45, z), Vector3(118.94, plan.street(104.0) + 3.45, z), Vector3(118.94, plan.street(119.0) + 1.25, 1.70), end]
			along += KvBuild.hang(end, Vector3(119.0, end.y, -1.72), 0.12, 6)
			_rod(along, 0.008, WIRE, 4)
			routes[20] = [box] + along
	for m: String in ["line/harbour", "line/city", "line/tram", "house/S1"]:
		var at := meter_at(m)
		_b = _zones.at(at)
		var flat := m in ["line/city", "house/S1"]
		_box(Transform3D(Basis.IDENTITY, at), Vector3(0.10, 0.34, 0.24) if flat else Vector3(0.24, 0.34, 0.10), Color(0.16, 0.20, 0.18))
		_box(Transform3D(Basis.IDENTITY, at + (Vector3(-0.06, 0.02, 0.05) if flat else Vector3(0.05, 0.02, -signf(at.z) * 0.06))), Vector3(0.03, 0.12, 0.03), BRASS)      # its lever


## A china clip each metre on what runs along a wall.
func _clips(line: Array) -> void:
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		if absf(a.z - b.z) > 0.01 or absf(absf(a.z) - FACE) > 0.03:
			continue
		for k in int(a.distance_to(b) / 1.1):
			_box(KvBuild.at(a.lerp(b, (k + 0.5) * 1.1 / a.distance_to(b))), Vector3(0.022, 0.022, 0.024), CHINA)


# ---------------------------------------------------------------- painted light

## Pieces of wall and ground within a lamp's reach. The shader works out the light on them as the engine would.
func _pools() -> KvZones:
	var plan := lamps.lane.plan
	var zones := KvZones.new(ZONE)
	for l in _mine():
		if not l.has("node") or l.kind == "weld" or absf(l.at.z) > 9.0:      # the court has no painted light
			continue
		_n = l.n
		_b = zones.at(l.at)
		var p: Vector3 = l.at
		var r: float = l.reach * 0.85
		for b: KvLanePlan.Block in plan.blocks:
			if b.name not in WALLS or b.hi.x < p.x - r or b.lo.x > p.x + r or b.hi.y < p.y - r or b.lo.y > p.y + r:
				continue
			for s: float in [-1.0, 1.0]:
				if absf((b.hi.z if s < 0.0 else b.lo.z) - s * FACE) > 0.03 or s * p.z > FACE + 0.05:
					continue
				var x0 := maxf(b.lo.x, p.x - r)
				var x1 := minf(b.hi.x, p.x + r)
				var y0 := maxf(b.lo.y, p.y - r)
				var y1 := minf(b.hi.y, p.y + r)
				var z := s * (FACE - 0.035)
				_quad(Vector3(x0, y0, z), Vector3(x1, y0, z), Vector3(x1, y1, z), Vector3(x0, y1, z), Vector3(0, 0, -s))
		var wide := -minf(10.0, FACE + r) if l.kind == "sodium" else -FACE
		var x := maxf(p.x - r, 0.0)
		while x < minf(p.x + r, STEPS_AT) - 0.05:
			var e := minf(x + 2.0, minf(p.x + r, STEPS_AT))
			_quad(Vector3(x, plan.street(x) + 0.014, FACE), Vector3(e, plan.street(e) + 0.014, FACE), Vector3(e, plan.street(e) + 0.014, -FACE), Vector3(x, plan.street(x) + 0.014, -FACE), Vector3.UP)
			if wide < -FACE and x > 41.0 and e < 52.0:
				_quad(Vector3(x, plan.level(x, -2.0) + 0.014, -FACE), Vector3(e, plan.level(e, -2.0) + 0.014, -FACE), Vector3(e, plan.level(e, wide) + 0.014, wide), Vector3(x, plan.level(x, wide) + 0.014, wide), Vector3.UP)
			x = e
	return zones



func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	_b.uv2 = Vector2(_n, lamps.lamps[_n - 1].reach)
	_b.quad([a, b, c, d], out, Color.WHITE)
