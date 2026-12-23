extends Node3D
## Pictures of a shared night: -- --out <dir>. Server and phone in one program, through the real packets.


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	seed(4)
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(out)
	var n := KvNight.new()
	add_child(n)
	n.share()
	var island := KvIsland.new()
	island.in_street = true
	island.bots = 16
	island.visible = false
	add_child(island)
	var me := island._seat(0, "")
	me.heard = true
	n.link._event(1, {"type": "night", "seat": me.seat, "at": Vector3(24, n.lane.plan.street(24) + 0.05, 0.3), "yaw": -PI / 2, "minute": 5.0})
	RenderingServer.render_loop_enabled = false
	for k in 2:
		for i in 90:
			me.body.global_position = n.walker.body.global_position
			me.last.yaw = n.walker.eye.yaw
			island.look_around(me)
			var others := []
			for s: int in me.knows:
				others.append({"seat": s, "body": island.guests[s].body})
			if island.tick % 2 == 0:
				n.link._packet(1, KvWire.encode(island.tick, 0, 5.0, me.body, others))
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("shared%d.png" % k))
		print("here ", n.link.here().size(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
