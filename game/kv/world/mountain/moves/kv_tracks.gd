class_name KvTracks
extends MultiMeshInstance3D
## Steps that stay in the snow (K-44): boots, paws, and the trough somebody ploughs through snow up to the knee. One draw for all.
##   var t := KvTracks.new(); add_child(t)
##   t.boot(at, yaw, left, deep)            deep: how far one sinks in, 0.03 … 0.45 m
##   t.paw(at, yaw, wide, deep)             the White Bear: 0.30 m wide
##   t.wipe(where)                          where the snow has gone, its steps go too
## at: where the foot stands; yaw as KvWalker's (0 looks to -z). The oldest goes when there are too many. Same steps, same picture.

const MANY := [160, 360, 700]             ## Low, Middle, High
const KIND := {"boot": 0.0, "paw": 1.0}

var up_at := Callable()                   ## func(x, z) -> Vector3: which way the ground looks. Without it: up
var made := 0
var spots := PackedVector3Array()         ## where they are; number `made % size` is the oldest. INF: gone. Whoever hunts can follow them


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	multimesh.mesh = q
	multimesh.instance_count = MANY[clampi(Graphics.tier, 0, 2)]
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16000.0               # its box would have to be worked out again with every step
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/mountain/moves/kv_tracks.gdshader")
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	material_override = m


func boot(at: Vector3, yaw: float, left: bool, deep := 0.12) -> void:
	_put(at, yaw, 0.62, "boot", -1.0 if left else 1.0, deep)


func paw(at: Vector3, yaw: float, wide := 0.30, deep := 0.10) -> void:
	_put(at, yaw, wide * 2.1, "paw", 1.0, deep)


func _put(at: Vector3, yaw: float, size: float, kind: String, side: float, deep: float) -> void:
	var up: Vector3 = up_at.call(at.x, at.z) if up_at.is_valid() else Vector3.UP
	var ahead := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	ahead = (ahead - up * ahead.dot(up)).normalized()
	var b := Basis(ahead.cross(up), up, -ahead)
	var i := made % multimesh.instance_count
	if i < spots.size():
		spots[i] = at
	else:
		spots.append(at)
	made += 1
	multimesh.visible_instance_count = mini(made, multimesh.instance_count)
	multimesh.set_instance_transform(i, global_transform.affine_inverse() * Transform3D(b.scaled_local(Vector3(size, 1, size)), at + up * 0.012))
	multimesh.set_instance_custom_data(i, Color(KIND[kind], side, deep / size, fposmod(at.x * 7.13 + at.z * 3.37, 1.0)))


## The snow there has gone, and its steps with it: a lid that fell in, an avalanche. `where`: func(place) -> bool.
func wipe(where: Callable) -> void:
	for i in spots.size():
		if spots[i] != Vector3.INF and where.call(spots[i]):
			spots[i] = Vector3.INF
			multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO))


func clear() -> void:
	made = 0
	spots.clear()
	multimesh.visible_instance_count = 0
