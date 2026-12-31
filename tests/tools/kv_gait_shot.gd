extends Node3D
## Steps worked out (upper row) and as recorded from real people (lower row), eight moments of one step, from the side or the front:
##   xvfb-run -a godot --path . --fixed-fps 60 --resolution 1600x620 res://tests/tools/kv_gait_shot.tscn -- --out a.png [--speed 1.4] [--back] [--front] [--who meera]

func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.46, 0.50)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.7 if not a.has("front") else 2.6, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var speed := float(a.get("speed", 1.4))
	var pictures: Array[Image] = []
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.15
	add_child(cam)
	cam.make_current()
	get_window().size = Vector2i(200, 310)
	for recorded: bool in [false, true]:
		var b := KvBody.new()
		b.who = str(a.get("who", "arjun"))
		add_child(b)
		b.recorded = recorded
		var at := Vector3.ZERO
		var v := Vector3(0, 0, -speed if a.has("back") else speed)
		b.place(at, 0.0)
		var taken := 0
		var was := 0.0
		for i in 900:
			at += v / 60.0
			b.move(1.0 / 60.0, at, 0.0, v)
			cam.position = at + (Vector3(4, 0.95, 0) if not a.has("front") else Vector3(0.0, 0.95, 4))
			cam.look_at(at + Vector3(0, 0.95, 0))
			var p := b.steps.phase
			if i > 200 and (taken > 0 or p < was) and floori(p * 8.0) == taken % 8 and taken < 8:
				taken += 1
				for q in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				pictures.append(get_viewport().get_texture().get_image())
			was = p
			if taken == 8:
				break
		b.free()
	var w := pictures[0].get_width()
	var h := pictures[0].get_height()
	var all := Image.create(w * 8, h * 2, false, pictures[0].get_format())
	for i in pictures.size():
		all.blit_rect(pictures[i], Rect2i(0, 0, w, h), Vector2i(w * (i % 8), h * (i / 8)))
	all.save_png(str(a.out))
	OS.kill(OS.get_process_id())
