class_name StandInHuman
extends Node3D
## A stand-in person built from simple shapes with real proportions (1.78 m) and code-driven animation:
## walk/run cycle timed to the real ground speed (no foot sliding), crouch, prone crawl, downed, and a
## two-handed weapon hold that follows the aim. It is NOT final art: it gives matches readable people
## (scale, silhouette, what they are doing) until rigged characters arrive. Feet at the origin, facing -Z.
##
## Two ways to use it:
##   • walking = true: it walks forward by itself (art corner);
##   • driven = true: a PlayerBody moves it; it measures its own speed and copies `pose`, `armed`,
##     `aim_pitch` (Step 1.11).

enum Pose { STAND, CROUCH, PRONE, DOWNED }

const STRIDE := 1.5            ## m per full walk cycle (two steps)

@export var walking := false
@export var speed := 1.35                 ## m/s when walking by itself
@export var jacket := Color("1d2230")
@export var trousers := Color("23252b")
@export var skin := Color("a8785a")
@export var hair := Color("16110e")
@export var accent := Color("ff3d7f")    ## scarf/strap colour (team colour in matches)

var driven := false
var pose: Pose = Pose.STAND
var armed := false
var aim_pitch := 0.0
var sprinting := false
var animate := true                       ## false = frozen (far away, not worth animating)

var _phase := 0.0
var _idle := 0.0
var _speed := 0.0
var _last_pos := Vector3.INF
var _joints := {}   ## name → Node3D pivot
var _torso: Node3D
var _hips: Node3D
var _gun: Node3D
var _accent_mat: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []


func _ready() -> void:
	var cloth := _mat(jacket, 0.55)     # slightly shiny rain jacket
	var denim := _mat(trousers, 0.9)
	var skin_m := _mat(skin, 0.6)
	var hair_m := _mat(hair, 0.8)
	var shoe := _mat(Color("0d0d0f"), 0.35)
	_accent_mat = _mat(accent, 0.5)
	_accent_mat.emission_enabled = true
	_accent_mat.emission = accent
	_accent_mat.emission_energy_multiplier = 0.6

	_hips = _pivot("hips", self, Vector3(0, 0.95, 0))
	_torso = _pivot("torso", _hips, Vector3.ZERO)
	_part(_torso, _capsule(0.17, 0.62), Vector3(0, 0.3, 0), cloth, Vector3(1.0, 1.0, 0.62))   # chest + belly
	_part(_hips, _capsule(0.16, 0.34), Vector3(0, 0.0, 0), denim, Vector3(1.05, 1.0, 0.7))     # pelvis
	_part(_torso, _box(Vector3(0.05, 0.42, 0.02)), Vector3(0.07, 0.36, -0.105), _accent_mat)    # strap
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
		var hip := _pivot("hip_" + s, _hips, Vector3(0.095 * side, -0.05, 0))
		_part(hip, _capsule(0.075, 0.46), Vector3(0, -0.21, 0), denim)
		var knee := _pivot("knee_" + s, hip, Vector3(0, -0.43, 0))
		_part(knee, _capsule(0.06, 0.44), Vector3(0, -0.2, 0), denim)
		_part(knee, _box(Vector3(0.1, 0.08, 0.26)), Vector3(0, -0.43, -0.04), shoe)

	# A generic long gun held at the chest (fictional; the real weapon models come with the art pass).
	_gun = _pivot("gun", _torso, Vector3(0.1, 0.4, -0.18))
	_part(_gun, _box(Vector3(0.06, 0.11, 0.72)), Vector3(0, 0, -0.28), _mat(Color("1a1b1e"), 0.4))
	_part(_gun, _box(Vector3(0.05, 0.16, 0.06)), Vector3(0, -0.11, -0.12), _mat(Color("1a1b1e"), 0.4))
	_gun.visible = false


## Team colour on the strap (like the visor on the capsule).
func set_accent(c: Color) -> void:
	accent = c
	if _accent_mat:
		_accent_mat.albedo_color = c
		_accent_mat.emission = c


## Render layers for every part (the owner's own body is hidden from the first-person camera).
func set_layers(mask: int) -> void:
	for m in _meshes:
		m.layers = mask


## Hidden beyond `d` metres from the camera (a simpler stand-in takes over there).
func set_far_range(d: float) -> void:
	for m in _meshes:
		m.visibility_range_end = d
		m.visibility_range_end_margin = 2.0


func set_shadows(on: bool) -> void:
	for m in _meshes:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func current_speed() -> float:
	return _speed


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var measured := speed
	if walking:
		position += -global_transform.basis.z * speed * delta
	elif driven:
		var p := global_position
		measured = 0.0 if _last_pos == Vector3.INF else Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length() / delta
		_last_pos = p
	else:
		measured = 0.0
	_speed = lerpf(_speed, minf(measured, 9.0), 1.0 - exp(-10.0 * delta))
	if not animate:
		return
	_phase = fposmod(_phase + _speed * delta / (STRIDE * (1.25 if sprinting else 1.0)), 1.0)
	_idle += delta
	_pose(delta)


## Moves every joint towards the pose for this moment (smoothly, so stance changes blend).
func _pose(delta: float) -> void:
	var t := {}   # target values
	var s := sin(_phase * TAU)
	var c := cos(_phase * TAU)
	var move := clampf(_speed / 4.0, 0.0, 1.0)   # 0 standing … 1 running
	var arm_aim := armed and pose != Pose.DOWNED
	t.hips_y = 0.95
	t.hips_x = 0.0
	t.hips_yaw = s * 0.08 * move
	t.torso_x = -0.08 * move
	t.torso_yaw = -s * 0.12 * move
	t.head_yaw = 0.0 if move > 0.1 else sin(_idle * 0.9) * 0.2
	var swing := lerpf(0.15, 0.6, move) if _speed > 0.25 else 0.0
	t.hip_l = s * swing
	t.hip_r = -s * swing
	t.knee_l = -maxf(0.0, -sin(_phase * TAU + 0.6)) * (0.4 + 0.9 * move) if _speed > 0.25 else 0.0
	t.knee_r = -maxf(0.0, sin(_phase * TAU + 0.6)) * (0.4 + 0.9 * move) if _speed > 0.25 else 0.0
	t.shoulder_l = -s * swing * 0.7
	t.shoulder_r = s * swing * 0.7
	t.elbow_l = 0.2 + maxf(0.0, -s) * 0.4 * move
	t.elbow_r = 0.2 + maxf(0.0, s) * 0.4 * move
	if _speed > 0.25:
		t.hips_y += absf(c) * 0.035 * (0.5 + move)

	match pose:
		Pose.CROUCH:
			t.hips_y = 0.62 + (absf(c) * 0.02 if _speed > 0.25 else 0.0)
			t.torso_x = -0.35
			t.hip_l = 1.05 + s * swing * 0.6
			t.hip_r = 1.05 - s * swing * 0.6
			t.knee_l = -1.75 + maxf(0.0, s) * 0.3
			t.knee_r = -1.75 + maxf(0.0, -s) * 0.3
		Pose.PRONE:
			t.hips_y = 0.16
			t.hips_x = -PI * 0.5 + 0.06        # lying face down, head forward
			t.torso_x = 0.0
			t.hip_l = 0.15 + s * 0.25 * clampf(_speed, 0.0, 1.0)
			t.hip_r = 0.15 - s * 0.25 * clampf(_speed, 0.0, 1.0)
			t.knee_l = -0.25 - maxf(0.0, s) * 0.6 * clampf(_speed, 0.0, 1.0)
			t.knee_r = -0.25 - maxf(0.0, -s) * 0.6 * clampf(_speed, 0.0, 1.0)
			t.head_yaw = 0.0
		Pose.DOWNED:
			t.hips_y = 0.2
			t.hips_x = -1.1                    # half lying, propped up
			t.torso_x = 0.5
			t.hip_l = 1.2 + s * 0.2
			t.hip_r = 1.0 - s * 0.2
			t.knee_l = -0.6
			t.knee_r = -0.9
			t.shoulder_l = 0.7
			t.shoulder_r = 0.4 + s * 0.3
			t.elbow_l = 1.2
			t.elbow_r = 0.6
	if arm_aim:
		var lean: float = t.hips_x + t.torso_x
		var up := clampf(aim_pitch, -1.2, 1.2) - lean   # keep the gun on the aim whatever the body does
		t.shoulder_r = 1.15 + up * 0.85
		t.elbow_r = 0.55
		t.shoulder_l = 1.35 + up * 0.85
		t.elbow_l = 0.35
	# Head keeps looking forward (and follows the aim a little) whatever the body is doing.
	var aim_look := clampf(aim_pitch, -0.8, 0.8) * 0.5 if arm_aim else 0.0
	t.head_x = clampf(aim_look - (t.hips_x + t.torso_x), -0.7, 1.4)
	_gun.visible = arm_aim

	var k := 1.0 - exp(-14.0 * delta)
	_hips.position.y = lerpf(_hips.position.y, t.hips_y, k)
	_hips.rotation.x = lerp_angle(_hips.rotation.x, t.hips_x, k)
	_hips.rotation.y = lerp_angle(_hips.rotation.y, t.hips_yaw, k)
	_torso.rotation.x = lerp_angle(_torso.rotation.x, t.torso_x, k)
	_torso.rotation.y = lerp_angle(_torso.rotation.y, t.torso_yaw, k)
	var head := _joints["head"] as Node3D
	head.rotation.y = lerp_angle(head.rotation.y, t.head_yaw, k)
	head.rotation.x = lerp_angle(head.rotation.x, t.head_x, k)
	for j in ["hip_l", "hip_r", "knee_l", "knee_r", "shoulder_l", "shoulder_r", "elbow_l", "elbow_r"]:
		var n := _joints[j] as Node3D
		n.rotation.x = lerp_angle(n.rotation.x, t[j], k)
	if arm_aim:
		_gun.rotation.x = lerp_angle(_gun.rotation.x, clampf(aim_pitch, -1.2, 1.2) - t.hips_x - t.torso_x, k)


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
	_meshes.append(mi)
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
