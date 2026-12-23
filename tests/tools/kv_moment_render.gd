extends Node3D
## The man with your face: -- --out <dir>


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var n := KvNight.new()
	n.case.book.file = "user://render_case.json"
	add_child(n)
	Graphics.set_process(false)
	n.walker.place(Vector3(24, n.lane.plan.street(24) + 0.05, 0.2), -PI / 2)
	n.minute = 26.999
	for i in 400:
		await get_tree().physics_frame
		if n.moment.man:
			break
	var to: Vector3 = n.moment._at - n.walker.body.global_position
	n.walker.eye.yaw = atan2(-to.x, -to.z)
	for i in 80:
		await get_tree().physics_frame
	for k in 2:
		if k == 1:
			var cam := Camera3D.new()
			add_child(cam)
			var h := n.moment.man.bone_at("head")
			var way := (n.walker.body.global_position - n.moment._at).normalized()
			cam.look_at_from_position(h + way * 1.1 + Vector3(0.25, 0, 0.35), h - Vector3.UP * 0.12)
			cam.fov = 45
			cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("m%d.png" % k))
	get_tree().quit()
