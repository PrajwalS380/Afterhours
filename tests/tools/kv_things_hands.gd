extends Node3D
## Real hands of the Lead's people at our things (K-10): does a palm fit where the thing says it goes?
##   xvfb-run -a godot --path . --resolution 480x480 res://tests/tools/kv_things_hands.tscn -- --out <dir> --only kettle,cup [--who arjun]

## How far fingers 2 to 5 bend at each joint, and the thumb, for each form of the hand (chapter 45).
const BEND := {"fist": [1.15, 0.5], "hook": [1.2, 0.0], "rope": [1.15, 0.5], "cup": [0.55, 0.35], "pinch": [0.6, 0.45], "pen": [0.7, 0.45], "flat": [0.06, 0.05], "two_flat": [0.2, 0.1], "none": [0.1, 0.0]}


func _arg(key: String, other: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(key) + 1] if key in a else other


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.render_loop_enabled = false
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.25)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var man: Node3D = (load("res://game/kv/people/models/%s.glb" % _arg("--who", "arjun")) as PackedScene).instantiate()
	add_child(man)
	var sk: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
	var cam := Camera3D.new()
	cam.fov = 30
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	for n in _arg("--only", "kettle").split(","):
		var hands: Dictionary = KvThings.table()[n].hands
		var hand := _bend(sk, hands.form)
		var t := KvThings.make(n)
		add_child(t)
		t.global_transform = hand * KvThings.grip(n).affine_inverse()
		var r := clampf(t.mesh.get_aabb().size.length() * 0.4, 0.11, 0.3)
		for side in 2:                                    # from the thumb's side, and at the palm
			var from := (-hand.basis.z * 0.9 + hand.basis.x * 0.45 + hand.basis.y * 0.25) if side == 0 else (-hand.basis.y * 0.9 - hand.basis.z * 0.5 + hand.basis.x * 0.2)
			var mid := hand.origin.lerp(t.global_transform * t.mesh.get_aabb().get_center(), 0.35)
			cam.look_at_from_position(mid + from.normalized() * r / sin(deg_to_rad(15)), mid, hand.basis.y)
			await get_tree().process_frame
			RenderingServer.force_draw()
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_arg("--out", "/tmp"), n, side])
		t.free()
	print("HANDS DONE")
	get_tree().quit()


## Bends the right hand's fingers and says where its palm is: -y looks out of the palm, -z to the thumb, as KvThings.grip does.
func _bend(sk: Skeleton3D, form: String) -> Transform3D:
	var at := func(bone: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(bone + "_R")).origin
	var wrist: Vector3 = at.call("wrist")
	var along: Vector3 = (at.call("finger3-1") - wrist).normalized()
	var across: Vector3 = at.call("finger2-1") - at.call("finger5-1")                  # from the small finger to the first one
	across = (across - along * across.dot(along)).normalized()
	var palm := across.cross(along)                                                     # the right hand: that way the fingers close
	var bend: Array = BEND[form]
	for f in range(1, 6):
		for j in range(1, 4):
			var i := sk.find_bone("finger%d-%d_R" % [f, j])
			var home := sk.get_bone_global_rest(i).basis.orthonormalized()
			var own := home.inverse() * (across if f > 1 else along)                    # the axis in the bone's own space
			var c: float = bend[0] if f > 1 else bend[1]
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(own.normalized(), c if f > 1 else -c * 0.6))
	sk.force_update_all_bone_transforms()
	var middle: Vector3 = wrist.lerp(at.call("finger3-1"), 0.78) + palm * 0.026
	if form in ["pinch", "pen"]:                         # held by the tips of the thumb and the first finger
		var tip := func(bone: String) -> Vector3:
			var b := sk.get_bone_global_pose(sk.find_bone(bone + "-3_R"))
			return b.origin + (b.origin - sk.get_bone_global_pose(sk.find_bone(bone + "-2_R")).origin) * 0.7
		middle = tip.call("finger1").lerp(tip.call("finger2"), 0.5)
	return sk.global_transform * Transform3D(Basis((-palm).cross(-across), -palm, -across), middle)
