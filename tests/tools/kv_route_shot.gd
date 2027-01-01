extends Node3D
## Runs a way with sharp turns, stops and steps aside, filmed from beside and above: the worked-out legs of before and the
## recorded ones of now (D-1977).
##   … res://tests/tools/kv_route_shot.tscn -- --out a.png [--from 1.0] [--each 0.066] [--old 1] [--route turns|stop|aside|back|walk|sprint] [--who meera]
##   --film dir: both next to each other, every picture of the whole route

const LEGS := {                          ## [s, way in degrees, m/s, looks at (degrees), missing = along the way]
	"turns": [[1.4, 0, 4.5], [0.9, 90, 4.5], [0.8, -90, 4.5], [0.8, 0, 4.5], [0.9, 180, 4.5], [0.7, 45, 4.5], [0.7, 180, 4.5], [0.8, -60, 4.5]],
	"stop": [[1.4, 0, 4.5], [0.8, 0, 0], [0.9, 0, 4.5], [0.7, 0, 0], [0.9, 180, 4.5], [1.0, 180, 0]],
	"aside": [[0.8, 0, 4.5, 0], [1.0, 90, 4.0, 0], [1.0, -90, 4.0, 0], [0.9, 0, 4.5, 0], [0.9, 180, 3.4, 0], [0.8, 45, 4.5, 0], [0.8, -135, 3.4, 0]],
	"walk": [[1.6, 0, 1.6], [1.4, 90, 1.6], [1.5, -90, 1.6], [1.5, 90, 1.6, 0], [1.3, 180, 1.2, 0], [1.0, 0, 0, 0]],
	"sprint": [[2.2, 0, 6.3], [1.0, 40, 6.3], [1.0, -50, 6.3], [1.2, 130, 6.3], [1.0, 130, 0]],
}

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
	sun.rotation = Vector3(-0.9, 2.6, 0)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	add_child(sun)
	var film: String = a.get("film", "")
	var people: Array[KvBody] = []
	for i in 2 if film else 1:
		var b := KvBody.new()
		b.who = str(a.get("who", "arjun"))
		b.whole = i == 1 if film else not a.has("old")
		add_child(b)
		people.append(b)
	var apart := Vector3(1.9, 0, 0) if film else Vector3.ZERO
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(90, 90)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; varying vec3 w; void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment() { vec2 g = abs(fract(w.xz * 2.0) - 0.5); float l = smoothstep(0.47, 0.49, max(g.x, g.y)); ALBEDO = mix(vec3(0.30, 0.31, 0.30), vec3(0.48), l); ROUGHNESS = 0.9; }"
	floor_.material_override = m
	add_child(floor_)
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	if film:
		cam.fov = 30.0
	else:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 2.0
		get_window().size = Vector2i(240, 300)
	var route: Array = []
	for n: String in str(a.get("route", "turns")).split(","):
		route.append_array(LEGS[n])
	for i in people.size():
		people[i].place(apart * i, 0.0)
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	var yaw := 0.0
	var pace := KvPace.new()
	var eye := Vector3.ZERO
	var t := 0.0
	var next := float(a.get("from", 1.0))
	var each := float(a.get("each", 0.066))
	var k := 0
	var out := Image.create(240 * 8, 300 * 3, false, Image.FORMAT_RGB8)
	var worst := 0.0
	for part: Array in route:
		var way := deg_to_rad(float(part[1]))
		var looks := deg_to_rad(float(part[3])) if part.size() > 3 else way
		for i in roundi(float(part[0]) * 60.0):
			var wish := Vector3(sin(way), 0, cos(way))
			var acc: float = pace.accel(v.length(), float(part[2]), v.normalized().dot(wish) if v.length() > 0.3 else 1.0)
			v = v.move_toward(wish * float(part[2]), acc / 60.0)
			yaw = rotate_toward(yaw, looks, 9.0 / 60.0)
			at += v / 60.0
			t += 1.0 / 60.0
			for n in people.size():
				people[n].move(1.0 / 60.0, at + apart * n, yaw, v)
			for f in people[-1].steps.feet:
				worst = maxf(worst, Vector2(f.spot.x - at.x - apart.x * (people.size() - 1), f.spot.z - at.z).length())
			eye = eye.lerp(at, 1.0 - exp(-6.0 * 1.0 / 60.0)) if film else at
			if film:
				cam.look_at_from_position(eye + apart * 0.5 + Vector3(3.4, 2.1, 7.4), eye + apart * 0.5 + Vector3(0, 0.85, 0))
				if (roundi(t * 60.0)) % 2 == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [film, k], 0.93)
					k += 1
			elif t >= next and k < 24:
				cam.look_at_from_position(at + Vector3(3.4, 1.5, 2.2), at + Vector3(0, 0.84, 0))
				for w in 3:
					await RenderingServer.frame_post_draw
				var p := get_viewport().get_texture().get_image()
				p.convert(Image.FORMAT_RGB8)
				out.blit_rect(p, Rect2i(0, 0, 240, 300), Vector2i(k % 8 * 240, k / 8 * 300))
				k += 1
				next += each
			if not film and k >= 24:
				break
	if not film:
		out.save_png(str(a.get("out", "route.png")))
	print("furthest foot %.2f m" % worst)
	get_tree().quit()
