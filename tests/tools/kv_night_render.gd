extends Node3D
## Pictures of the lane at night with its people: -- --out <dir> [--tier 0..2] [--tram 24] [--flood 3.2|after] [--ambient 0.55,0.3] [--shots "x,z,height or 0 for the street,yaw,pitch,minute,name;…"]


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	if a.has("--tier"):
		Graphics.force_tier(int(a[a.find("--tier") + 1]))
	var n := KvNight.new()
	add_child(n)
	Graphics.set_process(false)
	if a.has("--tram"):                                  # seconds since the gates began to open (K-23)
		n.lane.line.minute = KvTramLine.FIRST
		for k in int(float(a[a.find("--tram") + 1]) * 30.0):
			n.lane.line.step(1.0 / 30.0)
		n.lane.line.still = true
		n.lane.line.wet(1.0)
		print("TRAM at %.1f, %.1f m/s" % [n.lane.line.at, n.lane.line.speed])
	if a.has("--flood"):                                 # metres above low tide, or "after" (K-21)
		var flood := KvFlood.new()
		flood.setup(n.lane.plan, n.wet, n.far, n.lane)
		n.add_child(flood)
		var how: String = a[a.find("--flood") + 1]
		if how == "after":
			flood.leave()
		else:
			flood.stand_at(float(how))
	# [x, z, yaw, pitch, first person, minute, name]
	var shots: Array = []
	if a.has("--shots"):
		for text in a[a.find("--shots") + 1].split(";"):
			var q := text.split(",")
			shots.append([float(q[0]), float(q[1]), float(q[3]), float(q[4]), true, float(q[5]), q[6], float(q[2])])
	var lights: PackedStringArray = a[a.find("--ambient") + 1].split(",") if a.has("--ambient") else PackedStringArray([""])       # each view once for each strength
	for s: Array in shots if shots else [[13.0, 0.3, -PI / 2, 0.0, false, 10.2, "stall"], [17.2, 0.1, -PI / 2 + 0.75, -0.05, true, 21.9, "farid"], [47.0, 0.2, -PI / 2, 0.0, false, 0.2, "middle"], [90.0, 0.0, -PI / 2, 0.05, false, 4.0, "steps"], [34.0, 0.3, PI / 2, 0.0, false, 24.6, "down"], [28.9, 0.9, 0.0, 0.0, true, 2.0, "tailor"]]:
		n.minute = s[5]
		n.walker.place(Vector3(s[0], (s[7] if s.size() > 7 and s[7] > 0.0 else n.lane.plan.street(s[0]) + 0.05), s[1]), s[2])
		n.walker.eye.pitch = s[3]
		n.walker.eye.first_person = s[4]
		n.walker.screen.move = Vector2(0, 0.45) if s[6] in ["stall", "steps"] else Vector2.ZERO
		RenderingServer.render_loop_enabled = false      # only the pictures are drawn: software drawing is slow
		for i in 75:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for e in lights:
			if e != "":
				n._air.ambient_light_energy = float(e)
			for q in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join(s[6] + e + ".png"))
		print(s[6], " bodies ", n.folk.bodies.keys(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
