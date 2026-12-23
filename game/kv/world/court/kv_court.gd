class_name KvCourt
extends Node3D
## Farid's place in the back court (K-20, chapters 44 and 47): a tarpaulin on two bamboo posts, below it an open fire with a
## kettle, crates to sit on, glasses, wood that stays dry. Three draws.
##   lane.court.fire                                  # Node3D in the group "kv_fire": it warms and dries whoever sits near
##   lane.lights.dim("lane/lamp/21", 0.0, 2.0)        # the fire goes out
## The flames follow the clock of KvLamps, so they stand still at 3:17.

const STANDS_IN := ["tarpaulin", "bamboo"]                 ## blocks of the plan that are drawn here
const FIRE := Vector3(24.0, KvLanePlan.COURT, -12.4)
const LAMP := 21
const BAMBOO := Color(0.42, 0.33, 0.15, 0.6)
const IRON := Color(0.055, 0.05, 0.047, 0.6)
const CHAR := Color(0.022, 0.018, 0.016, 0.95)
const ROPE := Color(0.40, 0.32, 0.19, 0.95)
const BLUE := Color(0.045, 0.15, 0.29, 0.38)
## Crates that one can sit on: [x, z, turn]
const SEATS := [[23.12, -11.92, 0.5], [24.92, -12.62, -1.2], [23.62, -13.32, 2.9]]
const THINGS := [["cup_stand", 24.72, 0.27, -11.50, 0.3], ["sugar_tin", 24.98, 0.27, -11.42, 1.0], ["strainer", 24.90, 0.27, -11.60, 2.1], ["water_can", 25.32, 0.0, -11.75, 0.6],
	["matchbox", 24.62, 0.27, -11.38, 0.5]]

var tent := MeshInstance3D.new()
var place := MeshInstance3D.new()
var flames := MeshInstance3D.new()
var fire := Node3D.new()
var _b: KvBuild
var _lane: KvLane


func setup(lane: KvLane) -> void:
	_lane = lane
	name = "Court"
	_b = KvBuild.new()
	_tent()
	_put(tent, "tent")
	_b = KvBuild.new()
	_hearth()
	_sitting()
	_put(place, "place")
	flames.name = "flames"
	flames.mesh = _flames()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/court/kv_fire.gdshader")
	KvFog.join(m)
	flames.material_override = m
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	fire.name = "fire"
	fire.position = FIRE + Vector3(0, 0.2, 0)
	fire.add_to_group("kv_fire")
	add_child(fire)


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

func _hearth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	_b.uv2 = Vector2(KvBuild.RUST, 0)
	_b.box(Transform3D(Basis(Vector3.UP, 0.12), FIRE + Vector3(0, 0.026, 0)), Vector3(0.84, 0.006, 0.80), Color(0.16, 0.09, 0.055, 0.8))      # a tin sheet saves the mat
	_b.uv2 = Vector2(KvBuild.MATT, 0)
	for k in 9:                                               # bricks from the burnt house
		var a := TAU * (k + 0.2) / 9.0
		var turn := Basis(Vector3.UP, -a + PI / 2 + rng.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05))
		var red := Color(0.24, 0.085, 0.05, 0.92).lerp(Color(0.05, 0.04, 0.038, 0.95), rng.randf_range(0.2, 0.7))
		_b.box(Transform3D(turn, FIRE + Vector3(cos(a) * 0.285, 0.062, sin(a) * 0.285)), Vector3(rng.randf_range(0.13, 0.19), 0.068, 0.095), red)
	_b.turned(KvBuild.at(FIRE + Vector3(0, 0.03, 0)), [[0.003, 0.035], [0.12, 0.028], [0.24, 0.004]], Color(0.20, 0.19, 0.18, 0.98), 14)      # ash
	_b.uv2 = Vector2(KvBuild.WOOD, 0)
	for k in 6:
		var a := TAU * k / 6.0 + 0.35
		var out := Vector3(cos(a), 0, sin(a))
		_b.rod([FIRE + out * 0.31 + Vector3(0, 0.125, 0), FIRE + out * 0.20 + Vector3(0, 0.10, 0)], 0.021, Color(0.15, 0.10, 0.065, 0.9), 7)
		_b.rod([FIRE + out * 0.20 + Vector3(0, 0.10, 0), FIRE + out * 0.03 + Vector3(0, 0.085, 0)], 0.019, CHAR, 7)
	# three rods, a chain, a hook, and the kettle on it
	_b.uv2 = Vector2(KvBuild.RUST, 0)
	var top := FIRE + Vector3(0, 1.12, 0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.9
		_b.rod([FIRE + Vector3(cos(a) * 0.46, 0.0, sin(a) * 0.46), top + Vector3(-cos(a) * 0.03, 0.07, -sin(a) * 0.03)], 0.008, IRON, 6)
	_b.rod([top + Vector3(0.02, 0.0, 0), top + Vector3(-0.02, 0.012, 0.01), top + Vector3(0.0, 0.004, -0.02)], 0.009, IRON, 5)
	for k in 9:
		var y := top.y - 0.012 - k * 0.030
		var flat := Vector3(0.007, 0, 0) if k % 2 else Vector3(0, 0, 0.007)
		_b.rod([Vector3(FIRE.x, y, FIRE.z) + flat, Vector3(FIRE.x, y - 0.030, FIRE.z) + flat, Vector3(FIRE.x, y - 0.030, FIRE.z) - flat, Vector3(FIRE.x, y, FIRE.z) - flat, Vector3(FIRE.x, y, FIRE.z) + flat], 0.0022, IRON, 3)
	_b.rod([Vector3(FIRE.x, top.y - 0.28, FIRE.z), Vector3(FIRE.x, top.y - 0.345, FIRE.z)], 0.004, IRON, 4)
	_b.thing("kettle", Transform3D(Basis(Vector3.UP, 0.7), Vector3(FIRE.x, top.y - 0.345 - 0.222, FIRE.z)))


func _sitting() -> void:
	for s: Array in SEATS:
		_b.crate(Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], KvLanePlan.COURT + 0.02, s[1])))
		_b.box(Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], KvLanePlan.COURT + 0.297, s[1])), Vector3(0.46, 0.014, 0.32), Color(0.24, 0.20, 0.155, 0.8))      # turned over: its bottom is the seat
	_b.uv2 = Vector2(KvBuild.CLOTH, 5)
	_b.box(Transform3D(Basis(Vector3.UP, SEATS[0][2]), Vector3(SEATS[0][0], KvLanePlan.COURT + 0.315, SEATS[0][1])), Vector3(0.36, 0.022, 0.27), Color(0.30, 0.10, 0.06, 0.95))
	_b.crate(Transform3D(Basis(Vector3.UP, 0.15), Vector3(24.80, KvLanePlan.COURT, -11.48)))
	_b.box(Transform3D(Basis(Vector3.UP, 0.15), Vector3(24.80, KvLanePlan.COURT + 0.262, -11.48)), Vector3(0.54, 0.016, 0.36), Color(0.20, 0.17, 0.14, 0.8))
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
	_b.uv2 = Vector2(KvBuild.METAL, 0)
	_b.rod([Vector3(24.34, KvLanePlan.COURT + 0.03, -12.86), Vector3(24.62, KvLanePlan.COURT + 0.032, -13.10)], 0.005, IRON, 5)      # what he pokes it with


func _flames() -> ArrayMesh:
	var b := KvBuild.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var card := func(foot: Vector3, wide: float, high: float, what: float) -> void:
		b.uv2 = Vector2(what, rng.randf())
		for j: Vector2 in [Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
			b.corner(foot, Vector3.UP, Color(wide, high, 0.0), j)
	for f: Array in [[0.0, 0.0, 0.18, 0.50], [0.09, 0.05, 0.13, 0.36], [-0.08, 0.06, 0.14, 0.40], [0.03, -0.10, 0.11, 0.28], [-0.07, -0.07, 0.09, 0.24], [0.12, -0.04, 0.08, 0.20]]:
		card.call(FIRE + Vector3(f[0], 0.055, f[1]), f[2], f[3], 0.0)
	for k in 9:
		card.call(FIRE + Vector3(0, 0.12, 0), 0.0045, 0.009, 2.0)
	for k in 6:
		card.call(FIRE + Vector3(0.10, 0.74, -0.09), 0.055, 0.12, 3.0)
	b.uv2 = Vector2(1.0, 0.5)
	for k in 6:                                               # the inner ends of the wood, and what fell off them
		var a := TAU * k / 6.0 + 0.35
		var out := Vector3(cos(a), 0, sin(a))
		b.rod([FIRE + out * 0.21 + Vector3(0, 0.101, 0), FIRE + out * 0.03 + Vector3(0, 0.086, 0)], 0.0205, Color(1, 1, 1, 1.0), 7)
	b.turned(KvBuild.at(FIRE + Vector3(0, 0.034, 0)), [[0.003, 0.038], [0.11, 0.030], [0.20, 0.008]], Color(1, 1, 1, 0.5), 14)
	var mesh := b.mesh()
	mesh.custom_aabb = AABB(FIRE - Vector3(0.7, 0.1, 0.7), Vector3(1.4, 1.6, 1.4))
	return mesh


# ---------------------------------------------------------------- each picture

func look_from(eye: Vector3) -> void:
	var gap := eye - FIRE
	var high := eye.y > KvLanePlan.COURT + 3.0
	var sees := eye.z < -9.0 or high                           # from the lane the houses stand before it; from the roofs you see its light
	var far: float = {"weak": 22.0, "middle": 40.0, "strong": 60.0}[KvHouse.level]
	tent.visible = sees and gap.length() < far * 1.5
	place.visible = eye.z < -9.0 and gap.length() < far * 0.6
	flames.visible = sees and gap.length() < far


func _process(_dt: float) -> void:
	if not flames.visible or _lane.lights == null:
		return
	var m := flames.material_override as ShaderMaterial
	m.set_shader_parameter("t", fmod(_lane.lights.clock, 3000.0))
	m.set_shader_parameter("burns", clampf(_lane.lights.level("lane/lamp/%d" % LAMP), 0.0, 1.0))
