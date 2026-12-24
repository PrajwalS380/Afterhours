class_name KvTelephone
extends Node3D
## The telephone box in the stair hall of D'Souza Building (K-20, chapter 47). Two draws, only while you're near.
##   lane.telephone.lift(true)          # the handset is in somebody's hand (draw it there: KvTelephone.handset_mesh())
##   lane.telephone.ring(3.0)           # hammer and handset tremble; the sound is the Lead's
## The operator's slip lies on its shelf: the mark N3/spot/2.

const AT := Vector2(17.67, -2.95)        ## x of the wall, z of its middle
const GREEN := Color(0.055, 0.125, 0.095, 0.5)
const BLACK := Color(0.018, 0.017, 0.018, 0.16)
const STEEL := Color(0.52, 0.53, 0.52, 0.3)
const WOOD := Color(0.17, 0.09, 0.045, 0.5)
const GLAZE := 5                          ## bakelite shines like glazed china
const PAPER := Color(0.66, 0.60, 0.46, 0.9)

var body := MeshInstance3D.new()
var handset := MeshInstance3D.new()
var cradle := Transform3D(Basis.IDENTITY, Vector3(0, 1.625, 0.085))       ## where the handset rests, z = out of the wall
var _rings := 0.0
static var _handset: ArrayMesh


func setup(lane: KvLane) -> void:
	name = "Telephone"
	transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(AT.x, lane.plan.plot("N3").floor, AT.y))
	body.name = "box"
	body.mesh = _box()
	handset.name = "handset"
	handset.mesh = handset_mesh()
	handset.transform = cradle
	for m: MeshInstance3D in [body, handset]:
		m.material_override = KvThings.material()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)


func lift(on: bool) -> void:
	handset.set_meta("lifted", on)
	handset.visible = body.visible and not on


func ring(seconds: float) -> void:
	_rings = seconds


func look_from(eye: Vector3) -> void:
	var far: float = {"weak": 5.0, "middle": 9.0, "strong": 16.0}[KvHouse.level]
	body.visible = eye.distance_to(position + Vector3(0, 1.4, 0)) < far and eye.y < position.y + 2.9
	handset.visible = body.visible and not handset.get_meta("lifted", false)


func _process(dt: float) -> void:
	if _rings > 0.0:
		_rings = maxf(_rings - dt, 0.0)
		var beat := fmod(_rings, 3.0)                          # two short ones, a pause
		var on := _rings > 0.0 and (beat < 0.4 or beat > 0.6 and beat < 1.0)
		handset.transform = cradle * KvBuild.at(Vector3(0, 0.0012 * sin(_rings * 125.0), 0) if on else Vector3.ZERO)


static func _box() -> ArrayMesh:
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for k in 5:                                               # boards behind it, painted once
		b.box(KvBuild.at(Vector3(-0.272 + k * 0.136, 1.42, 0.010)), Vector3(0.134, 1.14, 0.02), GREEN.lightened(0.02 * (k % 3)))
	for s: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(s * 0.350, 1.50, 0.125)), Vector3(0.022, 0.98, 0.25), GREEN)
		b.box(KvBuild.at(Vector3(s * 0.350, 0.955, 0.085)), Vector3(0.022, 0.12, 0.17), GREEN.darkened(0.1))
	b.box(Transform3D(Basis(Vector3.RIGHT, 0.20), Vector3(0, 2.030, 0.145)), Vector3(0.80, 0.020, 0.34), GREEN.darkened(0.15))
	b.box(KvBuild.at(Vector3(0, 1.945, 0.262)), Vector3(0.722, 0.115, 0.016), GREEN)
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	b.box(KvBuild.at(Vector3(0, 1.030, 0.135)), Vector3(0.68, 0.024, 0.27), WOOD)
	b.box(KvBuild.at(Vector3(0, 1.047, 0.267)), Vector3(0.68, 0.018, 0.010), WOOD.darkened(0.2))
	# the sign: a white handset on blue, nobody has to read it
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.box(KvBuild.at(Vector3(0, 1.945, 0.272)), Vector3(0.22, 0.092, 0.004), Color(0.04, 0.10, 0.27, 0.25))
	var white := Color(0.74, 0.74, 0.70, 0.3)
	b.rod([Vector3(-0.058, 1.940, 0.275), Vector3(-0.030, 1.962, 0.275), Vector3(0.030, 1.962, 0.275), Vector3(0.058, 1.940, 0.275)], 0.0075, white, 6)
	for s: float in [-1.0, 1.0]:
		b.box(KvBuild.at(Vector3(s * 0.060, 1.932, 0.275)), Vector3(0.036, 0.024, 0.010), white)
	# the telephone: a black case with sloping shoulders, a steel dial, a coin box below
	b.uv2 = Vector2(GLAZE, 0)
	b.box(KvBuild.at(Vector3(0, 1.500, 0.068)), Vector3(0.188, 0.180, 0.096), BLACK)
	b.box(KvBuild.at(Vector3(0, 1.500, 0.066)), Vector3(0.200, 0.164, 0.080), BLACK)
	b.box(Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 1.585, 0.066)), Vector3(0.172, 0.030, 0.078), BLACK)
	for s: float in [-1.0, 1.0]:                             # the fork that carries the handset
		b.uv2 = Vector2(KvBuild.METAL, 0)
		b.rod([Vector3(s * 0.045, 1.585, 0.085), Vector3(s * 0.045, 1.612, 0.085)], 0.006, STEEL, 6)
		b.rod([Vector3(s * 0.045, 1.632, 0.058), Vector3(s * 0.045, 1.611, 0.066), Vector3(s * 0.045, 1.611, 0.104), Vector3(s * 0.045, 1.632, 0.112)], 0.0045, STEEL, 5)
	var facing := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.500, 0.116))
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.turned(facing, [[0.002, 0.0022], [0.060, 0.002], [0.064, 0.0]], Color(0.66, 0.63, 0.54, 0.35), 24)
	b.uv2 = Vector2(KvBuild.METAL, 0)
	b.turned(facing, [[0.002, 0.0085], [0.019, 0.0080], [0.021, 0.0062], [0.054, 0.0060], [0.056, 0.0030]], STEEL, 24)
	b.rod([facing * Vector3(0.047, 0.008, 0.030), facing * Vector3(0.060, 0.010, 0.020)], 0.0028, STEEL, 5)
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	for k in 10:                                              # finger holes, with a number's dark spot in each
		var a := -0.75 - k * 0.50
		var hole := facing * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.0385, 0.0055, sin(a) * 0.0385))
		b.turned(hole, [[0.0005, 0.0009], [0.0078, 0.0008]], Color(0.60, 0.57, 0.48, 0.4), 8)
		b.turned(hole, [[0.0004, 0.0013], [0.0026, 0.0012]], BLACK, 5)
	b.uv2 = Vector2(KvBuild.PAINT, 1)
	var grey := Color(0.16, 0.19, 0.18, 0.42)
	b.box(KvBuild.at(Vector3(0, 1.300, 0.072)), Vector3(0.200, 0.200, 0.104), grey)
	b.box(KvBuild.at(Vector3(0, 1.398, 0.066)), Vector3(0.212, 0.012, 0.112), grey.darkened(0.25))
	b.uv2 = Vector2(KvBuild.METAL, 0)
	b.box(KvBuild.at(Vector3(-0.050, 1.355, 0.1255)), Vector3(0.050, 0.034, 0.004), STEEL)
	b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.055, 1.352, 0.124)), [[0.002, 0.012], [0.013, 0.011], [0.015, 0.0]], STEEL, 12)
	b.box(KvBuild.at(Vector3(0.0, 1.238, 0.1255)), Vector3(0.074, 0.050, 0.004), STEEL)
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.box(KvBuild.at(Vector3(-0.050, 1.355, 0.1278)), Vector3(0.030, 0.0042, 0.0012), Color(0.004, 0.004, 0.004, 0.9))
	b.box(KvBuild.at(Vector3(0.0, 1.238, 0.1278)), Vector3(0.056, 0.032, 0.0012), Color(0.006, 0.006, 0.006, 0.9))
	# its cords: cloth to the handset, lead along the wall
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	b.rod([Vector3(-0.099, 1.62, 0.085), Vector3(-0.125, 1.53, 0.09), Vector3(-0.150, 1.36, 0.10), Vector3(-0.142, 1.24, 0.10), Vector3(-0.118, 1.21, 0.095), Vector3(-0.100, 1.26, 0.085), Vector3(-0.094, 1.42, 0.07)], 0.0038, Color(0.10, 0.045, 0.030, 0.95), 5)
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.rod([Vector3(0.06, 1.58, 0.022), Vector3(0.14, 1.66, 0.022), Vector3(0.14, 2.06, 0.022), Vector3(0.14, 2.62, 0.006)], 0.0045, Color(0.09, 0.085, 0.08, 0.8), 5)
	# two books of numbers, one on a chain, a pencil on a string, paper that others left
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	b.box(Transform3D(Basis(Vector3.UP, 0.10), Vector3(0.205, 1.060, 0.130)), Vector3(0.190, 0.034, 0.240), Color(0.23, 0.07, 0.05, 0.9))
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.box(Transform3D(Basis(Vector3.UP, 0.10), Vector3(0.202, 1.060, 0.133)), Vector3(0.188, 0.028, 0.244), PAPER)
	b.box(Transform3D(Basis(Vector3.UP, -0.06), Vector3(0.210, 1.085, 0.128)), Vector3(0.150, 0.016, 0.210), PAPER.darkened(0.12))
	b.uv2 = Vector2(6, 2)
	b.quad([Vector3(-0.300, 1.62, 0.0215), Vector3(-0.170, 1.615, 0.0215), Vector3(-0.167, 1.80, 0.0225), Vector3(-0.297, 1.805, 0.0225)], Vector3(0, 0, 1), PAPER)
	b.quad([Vector3(0.175, 1.44, 0.0215), Vector3(0.290, 1.450, 0.0215), Vector3(0.284, 1.60, 0.0245), Vector3(0.169, 1.59, 0.0245)], Vector3(0, 0, 1), PAPER.lightened(0.15))
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	b.rod(KvBuild.hang(Vector3(0.325, 1.40, 0.03), Vector3(0.265, 1.07, 0.235), 0.02, 5), 0.0012, Color(0.40, 0.36, 0.28, 0.9), 3)
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.rod([Vector3(0.265, 1.049, 0.235), Vector3(0.150, 1.049, 0.262)], 0.0036, Color(0.42, 0.10, 0.06, 0.4), 6)
	return b.mesh()


## The handset, lying along x, in its own middle: for the box, and for a hand (KvThings.material()).
static func handset_mesh() -> ArrayMesh:
	if _handset == null:
		var b := KvBuild.new()
		b.uv2 = Vector2(GLAZE, 0)
		var bow := []
		for k in 9:
			var a := (k - 4) / 4.0
			bow.append(Vector3(a * 0.078, 0.014 * (1.0 - a * a), 0))
		b.rod(bow, 0.0115, BLACK, 10)
		for s: float in [-1.0, 1.0]:
			var tilt := Transform3D(Basis(Vector3.BACK, s * 0.22), Vector3(s * 0.088, -0.010, 0))
			b.turned(tilt, [[0.002, 0.020], [0.016, 0.018], [0.024, 0.004], [0.030, -0.012], [0.030, -0.020], [0.026, -0.024], [0.002, -0.021]], BLACK, 16)
		_handset = b.mesh()
	return _handset
