extends Node3D
## Pictures of the far city from the godown's roof: -- --out <dir>


func _ready() -> void:
	KvSurfaces.unpack = true
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var n := KvNight.new()
	add_child(n)
	Graphics.set_process(false)
	n.walker.screen.visible = false
	n.offers.on = false
	var top: float = n.lane.plan.data.heights.godown
	print("houses ", n.far.houses, " lamps ", n.far.lamps, " points ", n.far._v.size())
	RenderingServer.render_loop_enabled = false
	n.walker.place(Vector3(84.0, top + 0.05, 6.0), 0.6)
	for i in 10:
		await get_tree().physics_frame
	n.walker.place(Vector3(79.2, top + 0.05, 3.2), 0.3)
	var was := 0
	for at: int in [40, 47, 75, 150, 260]:          # frames of the title moment
		for i in at - was:
			await get_tree().process_frame
		was = at
		RenderingServer.render_loop_enabled = true
		for q in 3:
			await RenderingServer.frame_post_draw
			was += 1
		get_viewport().get_texture().get_image().save_png(out.path_join("t%d.png" % at))
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
