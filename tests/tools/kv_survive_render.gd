extends Node3D
## Pictures of the survival night (K-30): -- --out <dir> [--tier 0..2] [--taken 7] [--level 6] --shots "x,z,height or 0 for the street,yaw,pitch,phase,name;…"
## phase: search, first, second, bell, still, storm, call, closed. Others stay away, except those who sit at the fire ("closed").


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	if a.has("--tier"):
		Graphics.force_tier(int(a[a.find("--tier") + 1]))
	KvSurviveNight.level = int(a[a.find("--level") + 1]) if a.has("--level") else 1
	KvSurviveNight.opening_wanted = false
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
	var taken := int(a[a.find("--taken") + 1]) if a.has("--taken") else 0
	var was := ""
	for text in a[a.find("--shots") + 1].split(";"):
		var q := text.split(",")
		if q[5] != was:
			was = q[5]
			_to(n, was)
			for i in 40:                                     # let doors swing and the air change
				n._process(0.5)
				n.hall._process(0.1)
				n.hall.look._process(0.1)
			if was in ["storm", "call", "closed"]:
				n.rules.taken = taken
				for i in 60:
					n.hall._process(0.1)
					n.hall.look._process(0.1)
		n.set_physics_process(false)
		var at := Vector3(float(q[0]), float(q[2]) if float(q[2]) > 0.0 else n.lane.plan.level(float(q[0]), float(q[1])) + 0.05, float(q[1]))
		n.walker.place(at, float(q[3]))
		n.walker.eye.pitch = float(q[4])
		n.walker.eye.first_person = true
		RenderingServer.render_loop_enabled = false
		for i in 60:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[6] + ".png"))
		print(q[6], " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " at ", n.walker.eye.global_position)
	get_window().size = Vector2i(160, 72)
	for i in 60:                                             # see kv_night_render.gd
		await RenderingServer.frame_post_draw
	get_tree().quit()


func _to(n: KvSurviveNight, what: String) -> void:
	if what in ["bell", "call"]:
		n.rules.phase = "second" if what == "bell" else "storm"
		n.rules.wave.emit(what)
		return
	n.rules.phase = what
	n.rules.wave.emit("bell")
	n.rules.wave.emit(what)
