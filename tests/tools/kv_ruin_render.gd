extends Node3D
## How shelters fail (K-29), as pictures: -- --out <dir> [--tier 0..2] --shots "S3,x,z,yaw,pitch;…" [--at "1,2,3,0.25,0.9,9"]
## For each shelter one picture at each moment: 1, 2, 3 are the signs (after 4 s), the others s after it broke.


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	if a.has("--tier"):
		Graphics.force_tier(int(a[a.find("--tier") + 1]))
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
	n.rules.phase = "second"
	n.rules.wave.emit("second")
	for i in 40:
		n._process(0.5)
	n.set_physics_process(false)
	n.set_process(false)
	var moments: Array = (a[a.find("--at") + 1] if a.has("--at") else "1,2,3,0.25,0.9,9").split(",")
	for text in a[a.find("--shots") + 1].split(";"):
		var q := text.split(",")
		var ruin: KvRuin = n.shelters.ruins.all[q[0]]
		n.walker.place(Vector3(float(q[1]), n.lane.plan.level(float(q[1]), float(q[2])) + 0.05, float(q[2])), float(q[3]))
		n.walker.eye.pitch = float(q[4])
		n.walker.eye.first_person = true
		n.set_process(true)
		await _wait(40)
		n.set_process(false)
		var t := 0.0
		for m: String in moments:
			var late := float(m)
			if m in ["1", "2", "3"]:
				n.shelters._sign(q[0], int(m))
				await _wait(120)
			else:
				if ruin.stage < 4:
					n.shelters._fall(q[0])
				await _wait(roundi((late - t) * 30.0))
				t = late
			RenderingServer.render_loop_enabled = true
			for i in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [q[0], m]))
			print(q[0], " ", m, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " at ", n.walker.eye.global_position)
	get_window().size = Vector2i(160, 72)
	for i in 60:                                             # see kv_night_render.gd
		await RenderingServer.frame_post_draw
	get_tree().quit()


func _wait(ticks: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in ticks:
		await get_tree().physics_frame
