extends Node3D
## Pictures of the survival night (K-30): -- --out <dir> [--tier 0..2] [--taken 7] [--level 6] [--pair 20] --shots "x,z,height or 0 for the street,yaw,pitch,phase,name;…"
## --pair: that many m ahead stand one of the Stopped (left) and one who lives (right), K-34.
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
		if a.has("--pair"):
			_pair(n, float(q[0]), float(q[3]), float(a[a.find("--pair") + 1]))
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


var _living: KvBody

func _pair(n: KvSurviveNight, x: float, yaw: float, far: float) -> void:
	var up := -signf(sin(yaw))                               # the way you look, along x
	var at := x + up * far
	var o := n.stopped.people[0]
	n.stopped._unbody(o)
	n.stopped.people = [o]
	o.i = int(at) % 2 * 10                                   # looks at the sky, or hand before the mouth
	o.at = Vector2(at, -0.55 * up)
	o.yaw = -up * PI / 2
	if _living == null:
		_living = KvBody.new()
		_living.who = "p_dev"
		_living.steps.ground = func(p: Vector3) -> Dictionary: return {"y": KvPasserPlan.height(n.lane.plan, p.x, p.z), "n": Vector3.UP}
		n.add_child(_living)
		var a := OS.get_cmdline_user_args()
		KvPasserLook.dress(_living, KvPasserLook.ALL[int(a[a.find("--lives") + 1]) if a.has("--lives") else 0])
	var h := Vector3(at, n.lane.plan.level(at, 0.0), 0.55 * up)
	_living.place(h, o.yaw)
	for j in 60:
		_living.move(1.0 / 60, h, o.yaw, Vector3.ZERO)


func _to(n: KvSurviveNight, what: String) -> void:
	if what in ["bell", "call"]:
		n.rules.phase = "second" if what == "bell" else "storm"
		n.rules.wave.emit(what)
		return
	n.rules.phase = what
	n.rules.wave.emit("bell")
	n.rules.wave.emit(what)
