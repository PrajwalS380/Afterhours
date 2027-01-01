extends Node3D
## Somebody turns on the spot, twelve moments from the front and above (chapter 72, M-4):
##   xvfb-run -a godot --path . --fixed-fps 60 res://tests/tools/kv_turn_shot.tscn -- --out a.png [--right] [--seconds 1.1] [--who meera]
## With --hit "x,z" nobody turns: they are struck that way (m/s), as a shot or a fist does it.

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
	sun.rotation = Vector3(-0.8, 2.6, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.1
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.6, 4.0), Vector3(0, 0.86, 0))
	cam.make_current()
	get_window().size = Vector2i(240, 380)
	var b := KvBody.new()
	b.who = str(a.get("who", "arjun"))
	add_child(b)
	b.place(Vector3.ZERO, 0.0)
	for i in 60:
		b.move(1.0 / 60.0, Vector3.ZERO, 0.0, Vector3.ZERO)
	var long := float(a.get("seconds", 1.1))
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	if a.has("hit"):
		var q := str(a.hit).split(",")
		v = Vector3(float(q[0]), 0, float(q[1]))
		b.jolt(v * 1.6)
	var out := Image.create(240 * 6, 380 * 2, false, Image.FORMAT_RGB8)
	for k in 12:
		for i in roundi(long * 1.35 * 60.0 / 12.0):
			var t := (k * roundi(long * 1.35 * 60.0 / 12.0) + i) / 60.0
			if a.has("hit"):
				v = v.move_toward(Vector3.ZERO, 5.0 / 60.0)
				at += v / 60.0
				b.move(1.0 / 60.0, at, 0.0, v)
				continue
			b.move(1.0 / 60.0, Vector3.ZERO, (-1.0 if a.has("right") else 1.0) * smoothstep(0.0, long, t) * PI / 2.0, Vector3.ZERO)
		for i in 3:
			await RenderingServer.frame_post_draw
		var p := get_viewport().get_texture().get_image()
		p.convert(Image.FORMAT_RGB8)
		out.blit_rect(p, Rect2i(0, 0, 240, 380), Vector2i(k % 6 * 240, k / 6 * 380))
	out.save_png(str(a.get("out", "turn.png")))
	get_tree().quit()
