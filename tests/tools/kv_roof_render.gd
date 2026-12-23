extends Node3D
## Pictures of the body on the roofs: pipe, ladder, leap, window: -- --out <dir>


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var n := KvNight.new()
	add_child(n)
	Graphics.set_process(false)
	n.walker.screen.visible = false
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 2.4, 0)
	sun.light_energy = 1.2
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	var w := n.walker
	var r: Dictionary = n.lane.plan.data.heights
	# [start, yaw, thumb, jump, seconds, camera from the body, name]
	for s: Array in [
			[Vector3(36.5, 3.0, -11.15), PI, Vector2(0, 1), false, 1.6, Vector3(-1.6, 0.5, -1.7), "ladder1"], [Vector3(36.5, 3.0, -11.15), PI, Vector2(0, 1), false, 2.05, Vector3(-1.6, 0.5, -1.7), "ladder2"],
			[Vector3(77.2, r.burnt, 1.83), -PI / 2, Vector2(0, 1), false, 1.8, Vector3(-1.2, 0.4, -2.0), "pipe1"], [Vector3(77.2, r.burnt, 1.83), -PI / 2, Vector2(0, 1), false, 2.2, Vector3(-1.2, 0.4, -2.0), "pipe2"],
			[Vector3(46.5, r.S5, 4.6), -PI / 2, Vector2.ZERO, true, 0.30, Vector3(0.8, 0.2, -2.8), "leap1"], [Vector3(46.5, r.S5, 4.6), -PI / 2, Vector2.ZERO, true, 0.62, Vector3(0.8, 0.2, -2.8), "leap2"],
			[Vector3(18.95, r.wing, -4.95), 0.0, Vector2.ZERO, true, 0.45, Vector3(-1.4, 0.5, -2.2), "window"], [Vector3(31.5, r.N4, -10.3), 0.0, Vector2.ZERO, true, 0.75, Vector3(-1.7, 0.4, -1.6), "down"]]:
		RenderingServer.render_loop_enabled = false      # only the pictures are drawn: software drawing is slow
		w.screen.move = Vector2.ZERO
		w.place(s[0] + Vector3(0, 0.03, 0), s[1])
		for i in 12:
			await get_tree().physics_frame
		w.screen.move = s[2]
		if s[3]:
			w.leap()
		for i in int(s[4] * 30.0):
			await get_tree().physics_frame
		var at := w.body.global_position + Vector3(0, 0.95, 0)
		cam.global_position = at + s[5]
		cam.look_at(at)
		cam.current = true
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(s[6] + ".png"))
		w.eye.current = true
		print(s[6], " ", w.body.global_position, " ", w.body.climb_kind(), " ", w.body.way_now)
	sun.light_energy = 0.0
	for c: Dictionary in n.corner.places:
		RenderingServer.render_loop_enabled = false
		n.corner.stand()
		w.place(c.at + Vector3(0, 0.05, 0), 0.0)
		n.corner.sit(c.id)
		for i in 60:
			await get_tree().physics_frame
		cam.global_position = c.at + c.out * 2.6 + (c.out as Vector3).cross(Vector3.UP) * -1.3 + Vector3(0, 1.1, 0)
		cam.look_at(c.at + Vector3(0, 0.5, 0))
		cam.current = true
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("corner_%s.png" % str(c.id).get_slice("/", 0)))
	get_tree().quit()
