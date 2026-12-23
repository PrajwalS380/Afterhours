extends Node3D
## Pictures of your room at night (K-13): -- --out <dir> [--tier 0..2] [--big] --shots "x,z,yaw,pitch,how,name;…"
## x and z in the house's metres (x from the alley, z into the depth). how: lamp, weak, flash, past, watch (the eight seconds, after 4 s), open:<wax|lever|knot>:<left|right>


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	if a.has("--tier"):
		Graphics.force_tier(int(a[a.find("--tier") + 1]))
	var n := KvNight.new()
	add_child(n)
	Graphics.set_process(false)
	n.case.layer.visible = false
	n.walker.screen.visible = false
	var h := n.lane.plan.plot("N3")
	for text in a[a.find("--shots") + 1].split(";"):
		var q := text.split(",")
		var how := q[4].split(":")
		n.minute = 1.0
		n.walker.place(KvLanePlan.in_lane(h, float(q[0]), KvRoom.FLOOR + 0.02, -float(q[1])), float(q[2]))
		n.walker.eye.pitch = float(q[3])
		n.walker.eye.first_person = true
		RenderingServer.render_loop_enabled = false
		for i in 40:
			await get_tree().physics_frame
		n.lane.bulb = {"flash": 0.0, "weak": 0.1}.get(how[0], 1.0)
		n.lane.room.flash(1.0 if how[0] == "flash" else 0.0)
		n.lane.room.open(1.0 if how[0] == "open" else 0.0)
		if how[0] == "open":
			n.lane.room.evidence(how[1], how[2], true)
		if how[0] in ["past", "watch"]:
			if how[0] == "watch":
				n.past.start("promise", "wax", "left", KvPlaces.at(KvPlaces.ROOM, "c0", n.lane))
			n.lane.room.past(true)
			for i in 120 if how[0] == "watch" else 2:
				await get_tree().physics_frame
				await get_tree().process_frame
			if q.size() > 6:                                  # look where you want again
				n.walker.eye.yaw = float(q[2])
				n.walker.eye.pitch = float(q[3])
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(q[5] + ".png"))
		print("ROOM %s: %d draws, %d triangles" % [q[5], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		n.lane.room.scale = Vector3.ONE * 0.0001
		for i in 2:
			await RenderingServer.frame_post_draw
		print("ROOM %s without: %d triangles" % [q[5], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		n.lane.room.scale = Vector3.ONE
		if n.past.on:
			n.past._stop(false)
		n.lane.room.past(false)
	get_tree().quit()
