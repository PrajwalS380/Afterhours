class_name KvCourt
extends Node3D
## Farid's place in the back court (K-20, chapters 44 and 47): a tarpaulin on two bamboo posts, crates, dry wood. Two draws.
## The fire below it, with its warmth, tea and guests, is KvFire. Who sits there sits on the ground, so crates stand back.

const STANDS_IN := ["tarpaulin", "bamboo"]                 ## blocks of the plan that are drawn here
const FIRE := Vector3(23.9, KvLanePlan.COURT, -13.05)      ## as KvFire.AT
const BAMBOO := Color(0.42, 0.33, 0.15, 0.6)
const IRON := Color(0.055, 0.05, 0.047, 0.6)
const CHAR := Color(0.022, 0.018, 0.016, 0.95)
const ROPE := Color(0.40, 0.32, 0.19, 0.95)
const BLUE := Color(0.045, 0.15, 0.29, 0.38)
## Crates that one can sit on: [x, z, turn]
const SEATS := [[22.78, -12.42, 1.25], [25.36, -12.02, -0.95]]
const TABLE := Vector3(24.98, KvLanePlan.COURT, -13.52)
const THINGS := [["sugar_tin", 25.10, 0.27, -13.46, 1.0], ["strainer", 24.90, 0.27, -13.60, 2.1], ["matchbox", 24.84, 0.27, -13.42, 0.5], ["water_can", 25.34, 0.0, -13.02, 0.6]]

var tent := MeshInstance3D.new()
var place := MeshInstance3D.new()
var _b: KvBuild
var _lane: KvLane


func setup(lane: KvLane) -> void:
	_lane = lane
	name = "Court"
	_b = KvBuild.new()
	_tent()
	_put(tent, "tent")
	_b = KvBuild.new()
	_sitting()
	_put(place, "place")


func _put(m: MeshInstance3D, what: String) -> void:
	m.name = what
	m.mesh = _b.mesh()
	m.material_override = KvThings.material()
	m.set_instance_shader_parameter("dust", 0.1)
	add_child(m)


# ---------------------------------------------------------------- the tarpaulin

## Where the cloth hangs: u along x, v from the wall outwards, both 0 … 1. It sags between its ropes, and more where water stands in it.
func cloth(u: float, v: float) -> Vector3:
	var x := lerpf(22.36, 25.64, u)
	var z := lerpf(-10.62, -13.72, v)
	var y := lerpf(5.63, 5.33, v)
	y -= 0.13 * sin(PI * u) * sin(PI * clampf(v * 0.92 + 0.06, 0.0, 1.0))
	y -= 0.05 * exp(-(pow((u - 0.62) * 5.0, 2.0) + pow((v - 0.66) * 4.0, 2.0)))
	y -= 0.045 * sin(PI * u) * smoothstep(0.75, 1.0, v)
	y += 0.010 * sin(u * 31.0 + v * 9.0) * (1.0 - v * 0.4) + 0.006 * sin(v * 27.0 - u * 14.0)
	z += 0.07 * sin(PI * u) * v
	return Vector3(x, y, z)


func _tent() -> void:
	_b.uv2 = Vector2(KvBuild.CLOTH, 0)
	var nx := 22
	var nz := 16
	var skin := func(u: float, v: float) -> Array:
		var e := 0.01
		var n: Vector3 = (cloth(u, v + e) - cloth(u, v - e)).cross(cloth(u + e, v) - cloth(u - e, v)).normalized()
		n = n if n.y > 0.0 else -n
		var c := BLUE
		var fold := minf(absf(fposmod(u * 4.0 + 0.5, 1.0) - 0.5), absf(fposmod(v * 4.0 + 0.5, 1.0) - 0.5))      # it lay folded for years
		c = c.lightened(0.16 * (1.0 - smoothstep(0.0, 0.10, fold)))
		c = c.darkened(0.30 * smoothstep(0.70, 1.0, v) * absf(sin(u * 17.0)))
		c.a = BLUE.a
		return [cloth(u, v), n, c, Vector2(u * 3.3, v * 3.1)]
	for i in nx:
		for k in nz:
			var q := [skin.call(float(i) / nx, float(k) / nz), skin.call(float(i + 1) / nx, float(k) / nz), skin.call(float(i + 1) / nx, float(k + 1) / nz), skin.call(float(i) / nx, float(k + 1) / nz)]
			for j: int in [0, 2, 1, 0, 3, 2]:                      # from above, then from below
				_b.corner(q[j][0], q[j][1], q[j][2], q[j][3])
			for j: int in [0, 1, 2, 0, 2, 3]:
				_b.corner(q[j][0] - q[j][1] * 0.003, -q[j][1], q[j][2], q[j][3])
			_b.count += 4
	# a hem with a rope in it, brass eyes, ropes to the wall and to pegs between the stones
	var hem := []
	for i in 23:
		hem.append(cloth(i / 22.0, 1.0))
	_b.rod(hem, 0.008, BLUE.darkened(0.4), 5)
	for i in 9:
		var p := cloth(i / 8.0, 0.012)
		_b.uv2 = Vector2(KvBuild.METAL, 0)
		_b.turned(KvBuild.at(p + Vector3(0, 0.003, 0)), [[0.007, 0.002], [0.017, 0.003], [0.019, 0.0]], Color(0.55, 0.40, 0.17, 0.35), 8)
		_b.uv2 = Vector2(KvBuild.CLOTH, 0)
		_b.rod([p, Vector3(p.x + 0.02, p.y + 0.07, -10.605)], 0.004, ROPE, 4)
	for px: float in [22.5, 25.5]:
		var s := -1.0 if px < 24.0 else 1.0
		var foot := Vector3(px, KvLanePlan.COURT, -13.615)
		var top := Vector3(px, 5.40, -13.615)
		_b.uv2 = Vector2(KvBuild.WOOD, 0)
		_b.rod([foot, foot.lerp(top, 0.5) + Vector3(0.012 * s, 0, 0.01), top], 0.034, BAMBOO, 8)
		for k in 8:                                               # knots
			_b.turned(KvBuild.at(foot.lerp(top, (k + 0.6) / 8.4) + Vector3(0.012 * s * (1.0 - absf(k - 3.5) / 3.5), 0, 0.004)), [[0.034, 0.012], [0.039, 0.0], [0.034, -0.012]], BAMBOO.darkened(0.35), 8)
		_b.uv2 = Vector2(KvBuild.CLOTH, 0)
		var end := cloth(0.0 if s < 0.0 else 1.0, 1.0)
		for k in 4:
			_b.turned(KvBuild.at(top - Vector3(0, 0.05 + k * 0.011, 0)), [[0.036, 0.011], [0.042, 0.005], [0.036, 0.0]], ROPE, 8)
		_b.rod([end, top - Vector3(0, 0.04, 0)], 0.005, ROPE, 4)
		var peg := Vector3(px + s * 0.55, KvLanePlan.COURT, -14.75)
		_b.rod(KvBuild.hang(top - Vector3(0, 0.04, 0), peg + Vector3(0, 0.10, 0), 0.03, 6), 0.005, ROPE, 4)
		_b.uv2 = Vector2(KvBuild.RUST, 0)
		_b.rod([peg + Vector3(s * 0.05, 0.14, -0.04), peg - Vector3(0, 0.05, 0)], 0.011, IRON, 5)


# ---------------------------------------------------------------- the fire and who sits there

func _sitting() -> void:
	for s: Array in SEATS:
		_b.crate(Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], KvLanePlan.COURT, s[1])))
		_b.box(Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], KvLanePlan.COURT + 0.277, s[1])), Vector3(0.46, 0.014, 0.32), Color(0.24, 0.20, 0.155, 0.8))      # turned over: its bottom is the seat
	_b.uv2 = Vector2(KvBuild.CLOTH, 5)
	_b.box(Transform3D(Basis(Vector3.UP, SEATS[0][2]), Vector3(SEATS[0][0], KvLanePlan.COURT + 0.295, SEATS[0][1])), Vector3(0.36, 0.022, 0.27), Color(0.30, 0.10, 0.06, 0.95))
	_b.crate(Transform3D(Basis(Vector3.UP, 0.35), TABLE))
	_b.box(Transform3D(Basis(Vector3.UP, 0.35), TABLE + Vector3(0, 0.262, 0)), Vector3(0.54, 0.016, 0.36), Color(0.20, 0.17, 0.14, 0.8))
	for t: Array in THINGS:
		_b.thing(t[0], Transform3D(Basis(Vector3.UP, t[4]), Vector3(t[1], KvLanePlan.COURT + t[2], t[3])))
	# split wood, dry behind him against the wall
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	_b.uv2 = Vector2(KvBuild.WOOD, 0)
	for row in 4:
		for k in 9 - row:
			var p := Vector3(22.72 + k * 0.095 + row * 0.047 + rng.randf_range(-0.01, 0.01), KvLanePlan.COURT + 0.045 + row * 0.080, -10.86 + rng.randf_range(-0.03, 0.03))
			var turn := Basis(Vector3.BACK, rng.randf_range(0.0, 3.0))
			_b.turned(Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, rng.randf_range(0.0, 3.0)), p), [[0.002, 0.19], [0.044, 0.19], [0.040, -0.19], [0.002, -0.19]], Color(0.19, 0.125, 0.075, 0.9).darkened(rng.randf_range(0.0, 0.4)), 5)


# ---------------------------------------------------------------- each picture

func look_from(eye: Vector3) -> void:
	var gap := eye - FIRE
	var high := eye.y > KvLanePlan.COURT + 3.0
	var sees := eye.z < -9.0 or high                           # from the lane the houses stand before it; from the roofs you see its light
	var far: float = {"weak": 22.0, "middle": 40.0, "strong": 60.0}[KvHouse.level]
	tent.visible = sees and gap.length() < far * 1.5
	place.visible = eye.z < -9.0 and gap.length() < far * 0.6

