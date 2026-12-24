extends Node3D
## Pictures of cover that breaks (K-33), in the survival night:
##   … res://tests/tools/kv_cover_render.tscn -- --out <dir> [--tier 1] --shots "x,z,height or 0,yaw,pitch,name,how;…"
## how: shots as "right:up:weight" in degrees from the middle of the picture, joined by "+". "g5" before a shot: five shots near there.


func _ready() -> void:
	KvSurfaces.unpack = true
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://shots"))
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvRuinSounds.wait()
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n._others_go(false)
	n.stopped.new_night(0, 0)
	n.rules.phase = "first"
	n.rules.wave.emit("first")
	for i in 40:
		n._process(0.5)
	n.set_physics_process(false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for text in str(a.shots).split(";"):
		var q := text.split(",")
		var at := Vector3(float(q[0]), float(q[2]) if float(q[2]) > 0.0 else n.lane.plan.level(float(q[0]), float(q[1])) + 0.05, float(q[1]))
		if q[0] == "crate":                                          # before the nth crate of the night
			var c: Dictionary = n.crates.all[int(q[1])]
			var way := (c.where as Transform3D).basis.z
			at = c.stand + way * 0.25
			q[3] = str(atan2(way.x, way.z))
		n.walker.place(at, float(q[3]))
		n.walker.eye.pitch = float(q[4])
		n.walker.eye.first_person = true
		RenderingServer.render_loop_enabled = false
		for i in 40:
			await get_tree().physics_frame
		var cam := get_viewport().get_camera_3d()
		for i in 80:                                                 # what is near gets ready beside the game
			n.cover.skins.look_from(cam.global_position)
			OS.delay_msec(4)
		n.cover.skins.finish()
		for s in q[6].split("+", false):
			var many := 1
			if s.begins_with("g"):
				many = int(s.substr(1).get_slice(":", 0))
				s = s.substr(s.find(":") + 1)
			var v := s.split(":")
			for k in many:
				var spread := 0.0 if k == 0 else 2.2
				var way := (cam.global_basis * Basis(Vector3.UP, -deg_to_rad(float(v[0]) + rng.randfn(0, spread))) * Basis(Vector3.RIGHT, deg_to_rad(float(v[1]) + rng.randfn(0, spread)))) * Vector3.FORWARD
				var hit := KvGuns.trace(get_world_3d().direct_space_state, cam.global_position, way, [], "me")
				var met := n.cover.shot(cam.global_position, way, hit, float(v[2]) if v.size() > 2 else 1.0)
				print("SHOT ", q[5], " cloth ", n.storm._holes.size(), " ", met.map(func(m: Dictionary) -> String: return "%s %.1f" % [m.kind, m.get("far", hit.far)]))
				await get_tree().physics_frame
		for i in 90:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[5] + ".png"))
		print(q[5], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_window().size = Vector2i(160, 72)
	for i in 60:
		await RenderingServer.frame_post_draw
	get_tree().quit()
