extends Node3D
## Left and right with a gun up, as people do in a fight (D-1868): how quick, how soft, and what the legs do.
##   … --resolution 1600x900 res://tests/tools/kv_jiggle_render.tscn -- --out DIR [--who gopi] [--kind rifle] [--turn] [--numbers]
## Moves by KvPace, as you do. Pictures every 0.06 s, from the front and from the side.

const DT := 1.0 / 60.0


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 200, 0)
	sun.light_energy = 1.5
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.42, 0.44, 0.46)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.74, 0.8)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var b := KvBody.new()
	b.who = str(a.get("who", "gopi"))
	add_child(b)
	b.place(Vector3.ZERO, 0.0)
	var f := KvFists.new()
	f.look = b
	var kind := str(a.get("kind", "rifle"))
	f.hold(kind)
	var g := KvGun.of(kind, b, 5, 5)
	g.aiming = false
	var pace := KvPace.new()
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	var face := 0.0
	var shots := []
	var was_foot := [Vector3.ZERO, Vector3.ZERO]
	var slip := 0.0
	var turned_in := []
	var since := 0.0
	var knee_min := 999.0
	var beat := float(a.get("beat", 0.55))
	for i in int(3.6 / DT):
		var s := i * DT
		var side := 0.0
		if a.has("turn"):
			face = 1.9 * smoothstep(0.6, 1.1, s) - 3.0 * smoothstep(1.7, 2.3, s)
		elif s > 0.5 and s < 0.5 + beat * 4.5:
			side = 1.0 if int((s - 0.5) / beat) % 2 == 0 else -1.0
		var wish := Vector3(cos(face), 0, -sin(face)) * side
		if i % 2 == 0:                       # as the body does: 30 times a second
			var to := pace.speed(absf(side), false, 0, 2 * DT)
			v = v.move_toward(wish * to, pace.accel(v.length(), to, v.normalized().dot(wish)) * 2 * DT)
		if side != 0.0:
			since = since + DT if v.dot(wish) < 2.7 else since
		if side != 0.0 and v.dot(wish) >= 2.7 and since > 0.0:
			turned_in.append(since)
			since = 0.0
		at += v * DT
		g.point()
		g.step(DT)
		var eye := b.bone_at("head") + Vector3(0, 0.05, 0) + Vector3(sin(face), 0, cos(face)) * 0.12
		g.pose(at, face, eye, Vector3(sin(face), 0, cos(face)))
		b.move(DT, at, face, v)
		for k in 2:
			var ft := b.steps.feet[k]
			if ft.planted and was_foot[k] != Vector3.ZERO:
				slip = maxf(slip, ft.spot.distance_to(was_foot[k]))
			was_foot[k] = ft.spot if ft.planted else Vector3.ZERO
		if a.has("numbers"):
			continue
		if s > 0.45 and i % 5 == 0 and shots.size() < 32:
			cam.position = at * 0.0 + Vector3(at.x, 1.15, 0) + Vector3(sin(0.55), 0.12, cos(0.55)) * 6.2
			cam.look_at(Vector3(at.x, 0.92, 0))
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var h := im.get_height()
			shots.append(im.get_region(Rect2i(im.get_width() / 2 - int(h * 0.30), 0, int(h * 0.60), h)))
	print("JIGGLE %s: full speed the other way after %s s, planted feet slip %.1f mm" % [kind, ", ".join(turned_in.map(func(x: float) -> String: return "%.2f" % x)), slip * 1000.0])
	if not shots.is_empty():
		var w: int = shots[0].get_width() / 2
		var h: int = shots[0].get_height() / 2
		var sheet := Image.create(w * 8, h * 4, false, shots[0].get_format())
		for i in shots.size():
			shots[i].resize(w, h, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i % 8 * w, i / 8 * h))
		sheet.save_png(str(a.get("out", "user://")).path_join("jiggle.png"))
	get_tree().quit()
