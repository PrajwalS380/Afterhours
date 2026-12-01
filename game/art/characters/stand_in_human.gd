class_name StandInHuman
extends Node3D
## A stand-in person built from simple shapes with real proportions (1.78 m) and a code-driven walk
## cycle: hips, knees, shoulders and elbows swing in time; the body bobs and sways. It is NOT final art:
## it shows scale, silhouette and how lighting falls on clothes and skin until real characters
## (rigged meshes) arrive. Feet are at the origin, facing -Z.

@export var walking := false
@export var speed := 1.35                 ## m/s, a relaxed walk
@export var jacket := Color("1d2230")
@export var trousers := Color("23252b")
@export var skin := Color("a8785a")
@export var hair := Color("16110e")
@export var accent := Color("ff3d7f")    ## e.g. a scarf or bag strap: helps tell people apart at night

var _phase := 0.0
var _joints := {}   ## name → Node3D pivot
var _torso: Node3D


func _ready() -> void:
	var cloth := _mat(jacket, 0.55)     # slightly shiny rain jacket
	var denim := _mat(trousers, 0.9)
	var skin_m := _mat(skin, 0.6)
	var hair_m := _mat(hair, 0.8)
	var shoe := _mat(Color("0d0d0f"), 0.35)
	var accent_m := _mat(accent, 0.5)

	var hips := _pivot("hips", self, Vector3(0, 0.95, 0))
	_torso = _pivot("torso", hips, Vector3.ZERO)
	_part(_torso, _capsule(0.17, 0.62), Vector3(0, 0.3, 0), cloth, Vector3(1.0, 1.0, 0.62))   # chest + belly
	_part(hips, _capsule(0.16, 0.34), Vector3(0, 0.0, 0), denim, Vector3(1.05, 1.0, 0.7))     # pelvis
	_part(_torso, _box(Vector3(0.05, 0.42, 0.02)), Vector3(0.07, 0.36, -0.105), accent_m)       # bag strap
	var neck := _pivot("neck", _torso, Vector3(0, 0.6, 0))
	_part(neck, _capsule(0.05, 0.14), Vector3(0, 0.04, 0), skin_m)
	var head := _pivot("head", neck, Vector3(0, 0.1, 0))
	_part(head, _sphere(0.105), Vector3(0, 0.1, -0.005), skin_m, Vector3(0.88, 1.08, 1.0))
	_part(head, _sphere(0.108), Vector3(0, 0.15, 0.02), hair_m, Vector3(0.92, 0.75, 1.0))     # hair cap

	for side in [-1.0, 1.0]:
		var s := "l" if side < 0 else "r"
		var shoulder := _pivot("shoulder_" + s, _torso, Vector3(0.2 * side, 0.52, 0))
		_part(shoulder, _capsule(0.055, 0.32), Vector3(0, -0.15, 0), cloth)
		var elbow := _pivot("elbow_" + s, shoulder, Vector3(0, -0.29, 0))
		_part(elbow, _capsule(0.045, 0.28), Vector3(0, -0.13, 0), cloth)
		_part(elbow, _sphere(0.045), Vector3(0, -0.29, 0), skin_m, Vector3(0.8, 1.1, 0.6))     # hand
		var hip := _pivot("hip_" + s, hips, Vector3(0.095 * side, -0.05, 0))
		_part(hip, _capsule(0.075, 0.46), Vector3(0, -0.21, 0), denim)
		var knee := _pivot("knee_" + s, hip, Vector3(0, -0.43, 0))
		_part(knee, _capsule(0.06, 0.44), Vector3(0, -0.2, 0), denim)
		_part(knee, _box(Vector3(0.1, 0.08, 0.26)), Vector3(0, -0.43, -0.04), shoe)


func _process(delta: float) -> void:
	if walking:
		_phase += delta * speed * 2.2          # ~1.4 strides per second at 1.35 m/s
		position += -global_transform.basis.z * speed * delta
	else:
		_phase += delta * 0.6                  # idle: slow breathing sway
	_pose()


## Sets every joint for the current phase of the cycle.
func _pose() -> void:
	var s := sin(_phase * TAU * 0.5)
	if walking:
		_rot("hip_l", s * 0.45)
		_rot("hip_r", -s * 0.45)
		_rot("knee_l", -maxf(0.0, -sin(_phase * TAU * 0.5 + 0.6)) * 0.8)
		_rot("knee_r", -maxf(0.0, sin(_phase * TAU * 0.5 + 0.6)) * 0.8)
		_rot("shoulder_l", -s * 0.35)
		_rot("shoulder_r", s * 0.35)
		_rot("elbow_l", 0.25 + maxf(0.0, -s) * 0.3)
		_rot("elbow_r", 0.25 + maxf(0.0, s) * 0.3)
		(_joints["hips"] as Node3D).position.y = 0.95 + absf(cos(_phase * TAU * 0.5)) * 0.03
		(_joints["hips"] as Node3D).rotation.y = s * 0.08
		_torso.rotation.y = -s * 0.12          # shoulders counter-rotate
	else:
		_torso.rotation.x = sin(_phase * TAU) * 0.01
		_rot("elbow_l", 0.12)
		_rot("elbow_r", 0.12)
		(_joints["head"] as Node3D).rotation.y = sin(_phase * 0.9) * 0.25   # looks around


func _rot(joint: String, x: float) -> void:
	(_joints[joint] as Node3D).rotation.x = x


func _pivot(id: String, parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = at
	parent.add_child(n)
	_joints[id] = n
	return n


func _part(parent: Node3D, mesh: Mesh, at: Vector3, m: Material, scale_by := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.scale = scale_by
	parent.add_child(mi)
	return mi


func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	c.radial_segments = 12
	c.rings = 4
	return c


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 8
	return s


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
