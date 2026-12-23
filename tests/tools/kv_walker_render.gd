extends Node3D
## Pictures of the joined walker in the grey lane: -- --out <dir>
var _w: KvWalker
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[a.find("--out") + 1]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0)
	sun.shadow_enabled = true
	add_child(sun)
	add_child(KvGreyLane.new())
	_w = KvWalker.new()
	_w.position = Vector3(0, 0.02, 3)
	add_child(_w)
	# [seconds, stick, sprint, yaw, first person, name]
	for s: Array in [[1.5, Vector2(0, 0.55), false, 0.0, false, "a_walk"], [1.6, Vector2(0, 1), true, 0.0, false, "b_sprint"],
			[1.2, Vector2(-0.6, 0.6), false, 0.5, false, "c_turn"], [2.0, Vector2(0.1, 0.9), false, 0.0, false, "d_slope"],
			[3.0, Vector2(0, 0.55), false, 0.0, false, "e_stairs"], [1.0, Vector2.ZERO, false, 0.0, false, "f_stand"],
			[0.7, Vector2(0, 0.55), false, 0.0, true, "g_eyes", -1.2], [0.5, Vector2(0, 0.55), false, 0.6, true, "h_eyes", -0.7], [0.4, Vector2(0, 0.0), false, 0.6, true, "i_eyes", 0.0]]:
		_w.eye.first_person = s[4]
		_w.eye.yaw = s[3]
		if s[4]:
			_w.eye.pitch = s[6]
		_w.screen.move = s[1]
		_w.screen.sprinting = s[2]
		for i in int(s[0] * 30.0):
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(s[5] + ".png"))
		print(s[5], " ", _w.body.global_position, " ", _w.eye.global_position)
	get_tree().quit()
