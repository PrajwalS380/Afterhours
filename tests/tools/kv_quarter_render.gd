extends Node3D
## Pictures of the port quarter (K-37) in the survival night, and what they cost:
##   … res://tests/tools/kv_quarter_render.tscn -- --out <dir> [--tier 1] [--seed 5] [--level 6] [--t 60] [--plain] --shots "x,z,yaw,pitch,name[,third][,y7.6][,t33];…"
## --plain: without KvQuarterLook, as it was before. Prints draws, and draws with the quarter's looks hidden.


func _ready() -> void:
	KvSurfaces.unpack = true
	var args := OS.get_cmdline_user_args()
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(a.get("out", "user://shots"))
	Graphics.force_tier(int(a.get("tier", 1)))
	KvSurviveNight.level = int(a.get("level", 6))
	KvSurviveNight.opening_wanted = false
	KvQuarterLook.off = "--plain" in args
	var t0 := Time.get_ticks_msec()
	var n := KvSurviveNight.new()
	n.seed_ = int(a.get("seed", 5))
	add_child(n)
	print("NIGHT built in %d ms" % (Time.get_ticks_msec() - t0))
	Graphics.set_process(false)
	n._awake = 20.0
	n.feel.lids = 0.0
	n.walker.hold_eye = false
	n.walker.unseen = false
	n.walker.rest = false
	n._others_go(false)
	n.stopped.new_night(0, 0)
	RenderingServer.render_loop_enabled = false
	for i in 6:
		await get_tree().physics_frame
	if a.has("t"):
		n.rules.t = float(a.t)
		n.rules.step(0.001)
		for i in 30:
			n._process(0.5)
	for id in str(a.get("out_lamps", "")).split(",", false):
		n.lane.lights.put_out("quarter/lamp/" + id, Vector3(1, 0, 0))
	for text in str(a.shots).split(";"):
		var q := text.split(",")
		var x := float(q[0])
		var z := float(q[1])
		var high := float(q[5].substr(1)) if q.size() > 5 and q[5].begins_with("y") else n.lane.plan.level(x, z)      # "y7.6": on a deck or a roof
		n.walker.eye.first_person = true
		var y: float = n.lane.plan.level(x, z)
		for more: String in q.slice(5):          # "y7.6": stand that high, "t33": so many seconds into the night, "third": see yourself
			if more == "third":
				n.walker.eye.first_person = false
			elif more[0] == "y":
				y = float(more.substr(1))
			elif more[0] == "t":
				n.rules.t = float(more.substr(1)) - 1.4
		n.walker.place(Vector3(x, y + 0.05, z), float(q[2]))
		n.walker.eye.yaw = float(q[2])
		n.walker.eye.pitch = float(q[3])
		for i in 40:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[4] + ".png"))
		var all := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var look: Node3D = n.lane.quarter_look
		if look:
			look.visible = false
			for i in 3:
				await RenderingServer.frame_post_draw
			look.visible = true
			print("%s draws %d, of them the quarter's %d" % [q[4], all, all - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		else:
			print("%s draws %d" % [q[4], all])
		RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	get_window().size = Vector2i(160, 72)
	for i in 60:
		await RenderingServer.frame_post_draw
	get_tree().quit()
