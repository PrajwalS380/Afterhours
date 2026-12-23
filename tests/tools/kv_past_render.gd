extends Node3D
## The eight seconds: -- --out <dir>


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var n := KvNight.new()
	n.case.book.file = "user://render_case.json"
	add_child(n)
	Graphics.set_process(false)
	for i in 5:
		await get_tree().physics_frame
	var board := KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)
	var k := 0
	for s: Array in [["promise", "wax", "right"], ["alone", "lever", "left"], ["last_week", "knot", "left"], ["alone", "wax", ""]]:
		n.walker.place(Vector3(board.x + 1.5, board.y + 0.05, board.z - 0.2), atan2(1.5, -0.2))
		n.walker.eye.pitch = -0.32
		n.past.start(s[0], s[1], s[2], board)
		for i in 170:
			await get_tree().physics_frame
		for view in 2:
			if view == 1:
				var cam := Camera3D.new()
				add_child(cam)
				var f := Vector3(sin(n.past._way), 0, cos(n.past._way))
				cam.look_at_from_position(board + f * 1.25 + Vector3(0, 0.95, 0) + f.cross(Vector3.UP) * 0.5, board - f * 0.35 + Vector3.UP * 0.35)
				cam.fov = 50
				cam.current = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("w%d%d.png" % [k, view]))
		n.walker.eye.current = true
		n.past._stop(true)
		await get_tree().physics_frame
		k += 1
	get_tree().quit()
