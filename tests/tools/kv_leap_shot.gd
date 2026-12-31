extends Node3D
## A leap as recorded from real people (KvLeap), moment by moment from the side; above up from standing, below out of a run:
##   xvfb-run -a godot --path . --fixed-fps 60 --resolution 1600x620 res://tests/tools/kv_leap_shot.tscn -- --out a.png [--who meera] [--front] [--gun shikra]
## With --stop: above out of a run to standing, below out of a run and straight back.
## With --fall: above knocked out while standing, below out of a run. With --low: crouched, slowly and quickly.

const N := 12
const G := 9.8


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
	var line := MeshInstance3D.new()
	line.mesh = BoxMesh.new()
	line.mesh.size = Vector3(1, 0.02, 60)
	line.position.y = -0.01
	add_child(line)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	add_child(cam)
	cam.make_current()
	get_window().size = Vector2i(230, 330)
	var pictures: Array[Image] = []
	var stops := a.has("stop") or a.has("fall") or a.has("low")
	for speed: float in [0.0, 4.5] if not stops else [4.5, 4.6] if not a.has("low") else [1.2, 2.4]:
		var b := KvBody.new()
		b.who = str(a.get("who", "arjun"))
		add_child(b)
		var limbs := KvLimbs.new()
		var p := PlayerBody.new()
		var at := Vector3.ZERO
		var v := Vector3(0, 0, speed)
		b.place(at, 0.0)
		var from := 100
		var most := 0.0
		var was := Vector3.ZERO
		for i in 170:
			if a.has("fall"):
				v.z = move_toward(v.z, speed if i < from and speed > 4.55 else 0.0, (12.0 if i < from else 9.0) / 60.0)
				if i == from and speed < 4.55:
					b.jolt(Vector3(0, 0, -2))          # shot from the front
				b.lie = clampf((i - from) / 54.0, 0.0, 1.0)
			elif a.has("low"):
				v.z = speed
				b.crouch = 1.0
			elif stops:
				v.z = move_toward(v.z, speed if i < from else 0.0 if speed < 4.55 else -3.4, (12.0 if i < from else 20.0) / 60.0)
			elif i == from:
				v.y = 3.6
			if v.y != 0.0 or at.y > 0.0:
				v.y -= G / 60.0
			at += v / 60.0
			if at.y <= 0.0:
				at.y = 0.0
				v.y = 0.0
			p.velocity = v
			limbs.air = at.y > 0.0
			limbs.update(p, b, at, 1.0 / 60.0)
			b.move(1.0 / 60.0, at, 0.0, v)
			var hand := b.bone_at("wrist_L") - at
			if i > from - 30:
				most = maxf(most, hand.distance_to(was) * 60.0)
			was = hand
			var mid := at * Vector3(1, 0, 1) + Vector3(0, 1.2, 0)
			cam.position = mid + (Vector3(4, 0, 0) if not a.has("front") else Vector3(0, 0, 4))
			cam.look_at(mid)
			var k := (i - from + 6) / 6.0
			if k >= 0.0 and k == floorf(k) and k < N:
				for q in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				pictures.append(get_viewport().get_texture().get_image())
		print("LEAP at %.1f m/s: the hand goes %.1f m/s at most" % [speed, most])
		b.free()
		p.free()
	var w := pictures[0].get_width()
	var h := pictures[0].get_height()
	var all := Image.create(w * N, h * 2, false, pictures[0].get_format())
	for i in pictures.size():
		all.blit_rect(pictures[i], Rect2i(0, 0, w, h), Vector2i(w * (i % N), h * (i / N)))
	all.save_png(str(a.out))
	OS.kill(OS.get_process_id())
