extends Node3D
## The ten people of the lane, faces above, whole below, by day: -- --out <dir>


func _ready() -> void:
	var out := str(preload("res://game/core/cmdline.gd").current().get("out", "user://shots"))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.30, 0.32, 0.34)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	add_child(cam)
	var ids := KvLanePeople.ALL.map(func(p: Dictionary) -> String: return p.id)
	var sheet := Image.create(ids.size() * 200, 860, false, Image.FORMAT_RGB8)
	for i in ids.size():
		var b := KvBody.new()
		b.who = ids[i]
		b.steps.ground = func(p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		for k in 40:
			b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
		var head := b.bone_at("head") + Vector3(0, 0.05, 0.05)
		for view: Array in [[head + Vector3(0.35, 0.02, 1.05), head, 18.0, 0], [Vector3(0.9, 1.1, 4.2), Vector3(0, 0.88, 0), 27.0, 360]]:
			cam.global_position = view[0]
			cam.look_at(view[1])
			cam.fov = view[2]
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var pic := get_viewport().get_texture().get_image()
			pic.convert(Image.FORMAT_RGB8)
			var h: int = 360 if view[3] == 0 else 500
			var s := pic.get_size()
			var w := int(s.y * 200.0 / h)
			pic = pic.get_region(Rect2i((s.x - w) / 2, 0, w, s.y))
			pic.resize(200, h, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(0, 0, 200, h), Vector2i(i * 200, view[3]))
		b.queue_free()
		await get_tree().process_frame
	sheet.save_png(out.path_join("people.png"))
	await _holdup(cam, out)
	get_tree().quit()


## One robs another, with the answers around the thumb.
func _holdup(cam: Camera3D, out: String) -> void:
	var two := []
	for p: Array in [["bharucha", Vector3(0.4, 0, -1.6), 0.0], ["arjun", Vector3(-0.25, 0, 1.0), PI]]:
		var b := KvBody.new()
		b.who = p[0]
		b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		b.place(p[1], p[2])
		two.append([b, p[1], p[2]])
	two[0][0].hands_up = 1.0
	two[0][0].cold = 0.0
	two[1][0].aim = 1.0
	two[1][0].aim_way = (Vector3(0.4, 1.25, -1.6) - Vector3(-0.25, 1.4, 1.0)).normalized()
	for k in 60:
		for t: Array in two:
			t[0].move(1.0 / 30, t[1], t[2], Vector3.ZERO)
	var layer := CanvasLayer.new()
	add_child(layer)
	var r := KvRound.new()
	layer.add_child(r)
	for v: Array in [["holdup_robber", Vector3(0.55, 1.75, 3.2), Vector3(0.2, 1.2, -1.6), ["take", "search", "let_go"]], ["holdup_side", Vector3(4.6, 1.5, 0.2), Vector3(0, 1.0, -0.4), KvHoldup.ANSWERS]]:
		cam.fov = 46
		cam.global_position = v[1]
		cam.look_at(v[2])
		r.open(v[3], 4.0)
		r._process(1.2)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join(v[0] + ".png"))
