extends Node3D
## The powers of a Living gun that leave the gun (K-51): the flame on its wire at six moments, the touch on a wall at five ages, and its sounds as files.
##   xvfb-run -a godot --path . --resolution 1280x720 res://tests/tools/kv_living_powers.tscn -- --who cloudburst --out DIR


class Strip extends Control:
	var who := ""
	func _draw() -> void:
		for i in 6:
			var o := Vector2(40 + (i % 3) * 420, 90 + (i / 3) * 150)
			draw_line(o, o + Vector2(330, 0), Color(0.7, 0.6, 0.45), 2.0, true)
			for x: float in [0.0, 330.0]:
				draw_circle(o + Vector2(x, 26), 20, Color(0.5, 0.36, 0.2), false, 3.0, true)
			KvGunLook.flame(who, self, o + Vector2(330, 26), o + Vector2(0, 26), [0.10, 0.28, 0.42, 0.58, 0.74, 0.88][i])


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	var a := OS.get_cmdline_user_args()
	var who: String = a[a.find("--who") + 1]
	var out: String = a[a.find("--out") + 1]
	for what: String in KvLivingVoice.SAYS[who]:
		var t := Time.get_ticks_usec()
		var w := KvLivingVoice.sound(who, what)
		print("SOUND %s %.1f ms" % [what, (Time.get_ticks_usec() - t) / 1000.0])
		w.save_to_wav("%s/%s_%s.wav" % [out, who, what])
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.03, 0.03, 0.04)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.5, 0.55, 0.7)
	e.environment.ambient_light_energy = 0.35
	add_child(e)
	var wall := MeshInstance3D.new()
	wall.mesh = QuadMesh.new()
	wall.mesh.size = Vector2(6, 3)
	wall.material_override = KvSurfaces.material("lime_wash")
	add_child(wall)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.42, 2.6)
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	for i in 5:
		var t := KvGunLook.touch(who, Vector3(-1.3 + 0.65 * i, 0.0, 0.0), Vector3.BACK)
		add_child(t)
		t.set_process(false)
		t.set_instance_shader_parameter("told", Vector2([0.04, 0.16, 0.34, 0.56, 0.8][i], 0.13 * i))
	var s := Strip.new()
	s.who = who
	add_child(s)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/powers.png")
	print("POWERS DONE")
	get_tree().quit()
