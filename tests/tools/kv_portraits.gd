extends Node3D
## The small photos of the ten people for the case wall and the speech bubbles (game/ui/faces): -- --out <dir>


func _ready() -> void:
	Graphics.set_process(false)
	var args: Dictionary = preload("res://game/core/cmdline.gd").current()
	var out := str(args.get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 6.0
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 15.0
	cam.near = 0.1
	add_child(cam)
	var ids := str(args.get("who", "kale,farid,dsouza,javed,rukmini,sohan,sen,bharucha,gopi,hari")).split(",")
	for i in ids.size():
		var b := KvBody.new()
		b.who = ids[i]
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		b.look_at_point = Vector3(0.1, 1.55, 3.0)
		for k in 40:
			b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
		var head := b.bone_at("head") + Vector3(0, 0.05, 0.05)
		env.environment.background_color = Color(0.20, 0.19, 0.17)
		env.environment.ambient_light_color = Color(0.72, 0.66, 0.58)
		env.environment.ambient_light_energy = 0.55
		sun.light_color = Color(1.0, 0.86, 0.68)
		sun.light_energy = 1.7
		sun.rotation_degrees = Vector3(-30, 40, 0)
		cam.global_position = head + Vector3(0.22, 0.02, 1.45)
		cam.look_at(head + Vector3(0, -0.02, 0))
		for q in 3:
			await RenderingServer.frame_post_draw
		var pic := get_viewport().get_texture().get_image()
		pic.convert(Image.FORMAT_RGB8)
		var g := pic.get_size()
		var w := int(g.y * 192.0 / 224.0)
		pic = pic.get_region(Rect2i((g.x - w) / 2, 0, w, g.y))
		pic.resize(192, 224, Image.INTERPOLATE_LANCZOS)
		pic.save_webp(out.path_join(ids[i] + ".webp"), true, 0.86)
		b.queue_free()
		await get_tree().process_frame
	get_tree().quit()
