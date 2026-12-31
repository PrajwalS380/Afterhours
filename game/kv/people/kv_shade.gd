class_name KvShade
extends RefCounted
## The body that throws a person's shadow at night: about 300 triangles instead of 28,000. The moon's picture of shadows drew
## everybody in full detail once for each of its steps, five times what one sees of them (D-1956).
##   KvShade.join(body)          # after the body is built; its own parts then throw none

const SIDES := 8
## [bone, half as wide, half as deep]: rings from one to the next
const TRUNK := [["spine05", 0.165, 0.120], ["spine03", 0.150, 0.110], ["spine01", 0.180, 0.120], ["neck01", 0.070, 0.065], ["head", 0.060, 0.065]]
const LIMBS := [[["upperarm01", 0.062], ["lowerarm01", 0.048], ["wrist", 0.034], ["finger3-1", 0.040], ["finger3-3", 0.014]],
	[["upperleg01", 0.100], ["lowerleg01", 0.066], ["foot", 0.050]], [["foot", 0.052], ["toes", 0.046]]]

static var wanted := false               ## nights set it; at the fireside a shadow has fingers
static var _made := {}


static func join(b: KvBody) -> void:
	if not _made.has(b.who):
		_made[b.who] = _make(b)
	for k: String in b._parts:
		(b._parts[k] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := MeshInstance3D.new()
	m.name = "shade"
	m.mesh = _made[b.who][0]
	m.skin = _made[b.who][1]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	m.extra_cull_margin = 0.6
	b.skeleton.add_child(m)
	m.skeleton = NodePath("..")


static func _make(b: KvBody) -> Array:
	var v := PackedVector3Array()
	var bones := PackedInt32Array()
	var idx := PackedInt32Array()
	var skin := Skin.new()
	var binds := {}
	var ring := func(bone: String, at: Vector3, right: Vector3, front: Vector3, joined: bool) -> void:
		if not binds.has(bone):
			binds[bone] = skin.get_bind_count()
			skin.add_bind(b._id[bone], b.skeleton.get_bone_global_rest(b._id[bone]).affine_inverse())
		var s := v.size()
		for k in SIDES:
			var a := TAU * k / SIDES
			v.append(at + right * cos(a) + front * sin(a))
			bones.append_array([binds[bone], 0, 0, 0])
		if joined:
			for k in SIDES:
				var o := (k + 1) % SIDES
				idx.append_array([s - SIDES + k, s + k, s - SIDES + o, s - SIDES + o, s + k, s + o])
	for i in TRUNK.size():
		ring.call(TRUNK[i][0], b.bone_rest(TRUNK[i][0]), Vector3.RIGHT * TRUNK[i][1], Vector3.BACK * TRUNK[i][2], i > 0)
	var head := b.bone_rest("head") + Vector3(0, 0.055, 0.035)
	for i in 5:
		var a := lerpf(-1.35, 1.35, i / 4.0)
		ring.call("head", head + Vector3.UP * 0.135 * sin(a), Vector3.RIGHT * 0.088 * cos(a), Vector3.BACK * 0.112 * cos(a), i > 0)
	for side: String in ["_L", "_R"]:
		for l: Array in LIMBS:
			for i in l.size():
				var at := b.bone_rest(l[i][0] + side)
				var on := (b.bone_rest(l[mini(i + 1, l.size() - 1)][0] + side) - b.bone_rest(l[mini(i, l.size() - 2)][0] + side)).normalized()
				var right := on.cross(Vector3.RIGHT if absf(on.z) > 0.7 else Vector3.BACK).normalized()
				ring.call(l[i][0] + side, at, right * l[i][1], right.cross(on) * l[i][1], i > 0)
	var weights := PackedFloat32Array()
	for i in v.size():
		weights.append_array([1.0, 0.0, 0.0, 0.0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var plain := StandardMaterial3D.new()
	plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, plain)
	return [mesh, skin]
