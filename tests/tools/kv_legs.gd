extends Node3D
## The legs, straight from behind, in full light, with no coat over them: what the player looks at all the time (D-2000).
##   xvfb-run -a godot --path . --fixed-fps 60 --resolution 240x330 res://tests/tools/kv_legs.tscn -- --out a.png [--only "walk,run"] [--who arjun] [--front]
## Eight moments of a stride a row. Says for each: where the hips point, where the knees do, how far apart the feet stand, and how
## often one foot is on the other one's side. Headless it only says the numbers.

const ROWS := {"walk": ["kestrel", Vector3(0, 0, 1.9), 0.0, 0.0], "walk with gun up": ["kestrel", Vector3(0, 0, 1.9), 1.0, 0.0], "run": ["kestrel", Vector3(0, 0, 4.7), 0.0, 0.0], "run with gun up": ["kestrel", Vector3(0, 0, 4.7), 1.0, 0.0],
	"sprint": ["kestrel", Vector3(0, 0, 6.5), 0.0, 0.0], "left ahead": ["kestrel", Vector3(3.3, 0, 3.3), 1.0, 0.0], "right ahead": ["kestrel", Vector3(-3.3, 0, 3.3), 1.0, 0.0], "left": ["kestrel", Vector3(4.2, 0, 0), 1.0, 0.0],
	"right": ["kestrel", Vector3(-4.2, 0, 0), 1.0, 0.0], "back": ["kestrel", Vector3(0, 0, -3.5), 1.0, 0.0], "low": ["kestrel", Vector3(0, 0, 2.0), 0.0, 1.0], "pistol walk": ["revolver", Vector3(0, 0, 1.9), 1.0, 0.0],
	"pistol run": ["revolver", Vector3(0, 0, 4.7), 1.0, 0.0], "empty walk": ["", Vector3(0, 0, 1.4), 0.0, 0.0], "empty run": ["", Vector3(0, 0, 4.7), 0.0, 0.0]}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(1)
	var draws: bool = a.has("out") and DisplayServer.get_name() != "headless"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.70)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.93, 1.0)
	env.environment.ambient_light_energy = 1.1
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, PI + 0.6 if not a.has("front") else 0.6, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(400, 400)
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; varying vec3 w; void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; } void fragment(){ vec2 g=abs(fract(w.xz+0.5)-0.5); ALBEDO=vec3(0.36)-0.14*step(min(g.x,g.y),0.012); ROUGHNESS=1.0; }"
	floor_.material_override = m
	add_child(floor_)
	var cam := Camera3D.new()
	cam.fov = 32.0
	add_child(cam)
	cam.make_current()
	var rows: Array = str(a.only).split(",") if a.has("only") else ROWS.keys()
	var all: Image
	for r in rows.size():
		var q: Array = ROWS[rows[r]]
		var b := KvBody.new()
		b.who = str(a.get("who", "arjun"))
		add_child(b)
		b.wear([])
		b.hold(q[0])
		b.at_ease = 1.0 - float(q[2])
		b.aim = q[2]
		b.aim_way = Vector3.BACK
		b.crouch = q[3]
		await get_tree().process_frame
		var at := Vector3.ZERO
		var way: float = atan2(q[1].x, q[1].z)
		var said := [0.0, 0.0, 0.0, 0.0, 0.0]
		var n := 0
		var taken := 0
		for i in 210:
			var v: Vector3 = q[1] * smoothstep(0.0, 0.5, i / 60.0)
			at += v / 60.0
			cam.position = at + Vector3(0, 1.45, -4.3 if not a.has("front") else 4.3)
			cam.look_at(at + Vector3(0, 0.88, 0))
			b.move(1.0 / 60.0, at, 0.0, v)
			if i < 90:
				continue
			n += 1
			var g := measure(b, way)
			for k in 5:
				said[k] += g[k]
			if draws and i >= 120 and taken < 8 and i % 5 == 0:
				for k in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var p := get_viewport().get_texture().get_image()
				p.convert(Image.FORMAT_RGB8)
				if all == null:
					all = Image.create(p.get_width() * 8, p.get_height() * rows.size(), false, Image.FORMAT_RGB8)
				all.blit_rect(p, Rect2i(Vector2i.ZERO, p.get_size()), Vector2i(p.get_width() * taken, p.get_height() * r))
				taken += 1
		print("LEGS %-14s hips %4.0f  knees left %4.0f right %4.0f  degrees to the left; feet %3.0f cm apart, crossed %2.0f %%" % [rows[r], said[0] / n, said[1] / n, said[2] / n, said[3] / n * 100.0, said[4] / n * 100.0])
		b.free()
	if all:
		all.save_png(str(a.out))
	OS.kill(OS.get_process_id()) if draws else get_tree().quit()


## [hips, left knee, right knee: degrees to the left of ahead; m the left foot is to the left of the right one, seen along the hips; 1 when it is on the wrong side]
static func measure(b: KvBody, way: float) -> Array:
	var h := [b.bone_at("upperleg01_L"), b.bone_at("upperleg01_R")]
	var across: Vector3 = h[0] - h[1]
	var hips := atan2(-across.z, across.x)
	var out := [rad_to_deg(hips)]
	for i in 2:
		var e: String = ["_L", "_R"][i]
		var k := b.bone_at("lowerleg01" + e)
		var f := b.bone_at("foot" + e)
		var on: Vector3 = (h[i] as Vector3).lerp(f, clampf((k - h[i]).dot((f - h[i]).normalized()) / (h[i] as Vector3).distance_to(f), 0.0, 1.0))
		var o := k - on
		out.append(rad_to_deg(atan2(o.x, o.z)) if Vector2(o.x, o.z).length() > 0.03 else out[0])
	var d := b.bone_at("foot_L") - b.bone_at("foot_R")
	var side := d.dot(Vector3(cos(way), 0, -sin(way))) * (1.0 if cos(hips - way) >= 0.0 else -1.0)
	return out + [side, 1.0 if side < 0.0 else 0.0]
