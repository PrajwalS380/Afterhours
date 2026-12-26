extends Node3D
## A nest shut, half open, open and going (K-51), as somebody sees it who stands before it.
##   xvfb-run -a godot --path . --resolution 1280x640 res://tests/tools/kv_nest_shot.tscn -- --who cloudburst --out DIR [--design 0]


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.012, 0.014, 0.02)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.45, 0.55, 0.7)
	e.environment.ambient_light_energy = 0.3
	e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(e)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(8, 8)
	floor_.material_override = KvSurfaces.material("lime_wash")
	add_child(floor_)
	var l := OmniLight3D.new()
	l.position = Vector3(1.4, 1.9, 1.3)
	l.light_color = Color(1.0, 0.80, 0.55)
	l.light_energy = 1.6
	l.omni_range = 7.0
	l.shadow_enabled = true
	add_child(l)
	var n := KvGunLook.nest(a[a.find("--who") + 1], int(a[a.find("--design") + 1]) if "--design" in a else 0)
	add_child(n)
	n.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 38
	add_child(cam)
	cam.make_current()
	for q: Array in [["shut", 0.0, -1.0, Vector3(0.5, 0.75, 1.65)], ["half", 0.5, -1.0, Vector3(0.5, 0.75, 1.65)], ["open", 1.0, -1.0, Vector3(0.25, 1.45, 1.25)], ["gone", 1.0, 0.55, Vector3(0.5, 0.75, 1.65)], ["far", 0.0, -1.0, Vector3(3.5, 1.6, 11.6)]]:
		n.opens(q[1])
		n._flash = 0.6 if q[0] == "half" else 0.0
		n._gone = q[2]
		n._tell()
		cam.position = q[3]
		cam.look_at(Vector3(0, 0.24, 0))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/nest_%s.png" % [out, q[0]])
	print("NEST DONE")
	get_tree().quit()
