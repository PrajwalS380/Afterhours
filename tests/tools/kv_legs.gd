extends Node3D
## The legs, straight from behind, in full light, with no coat over them: what the player looks at all the time (D-2000).
##   xvfb-run -a godot --path . --fixed-fps 60 --resolution 240x330 res://tests/tools/kv_legs.tscn -- --out a.png [--only "walk,run"] [--who arjun] [--front]
## Eight moments of a stride a row. Says for each: where the hips point, where the knees do, how far apart the feet stand, and how
## often one foot is on the other one's side. Headless it only says the numbers.
## --moves "stop,left to right": what lies between: sixteen moments, a fifteenth of a second apart, two lines each. With the real acceleration
## of the game (KvPace), the gun up. --kind revolver|none: a pistol, or nothing in the hands.

const ROWS := {"walk": ["kestrel", Vector3(0, 0, 1.9), 0.0, 0.0], "walk with gun up": ["kestrel", Vector3(0, 0, 1.9), 1.0, 0.0], "run": ["kestrel", Vector3(0, 0, 4.7), 0.0, 0.0], "run with gun up": ["kestrel", Vector3(0, 0, 4.7), 1.0, 0.0],
	"sprint": ["kestrel", Vector3(0, 0, 6.5), 0.0, 0.0], "left ahead": ["kestrel", Vector3(3.3, 0, 3.3), 1.0, 0.0], "right ahead": ["kestrel", Vector3(-3.3, 0, 3.3), 1.0, 0.0], "left": ["kestrel", Vector3(4.2, 0, 0), 1.0, 0.0],
	"right": ["kestrel", Vector3(-4.2, 0, 0), 1.0, 0.0], "back": ["kestrel", Vector3(0, 0, -3.5), 1.0, 0.0], "low": ["kestrel", Vector3(0, 0, 2.0), 0.0, 1.0], "pistol walk": ["revolver", Vector3(0, 0, 1.9), 1.0, 0.0],
	"pistol run": ["revolver", Vector3(0, 0, 4.7), 1.0, 0.0], "empty walk": ["", Vector3(0, 0, 1.4), 0.0, 0.0], "empty run": ["", Vector3(0, 0, 4.7), 0.0, 0.0]}

## Ahead and sidewards on the stick before, and after; how far the person turns; jumps
const Tuning := preload("res://game/sim/movement_tuning.gd")
const MOVES := {"start": [Vector2(0, 0), Vector2(0, 1), 0.0], "stop": [Vector2(0, 1), Vector2(0, 0), 0.0], "left to right": [Vector2(-1, 0), Vector2(1, 0), 0.0], "ahead to back": [Vector2(0, 1), Vector2(0, -1), 0.0],
	"ahead to left": [Vector2(0, 1), Vector2(-1, 0), 0.0], "turn 90": [Vector2(0, 0), Vector2(0, 0), 90.0], "turn 180": [Vector2(0, 0), Vector2(0, 0), 180.0], "turn right 180": [Vector2(0, 0), Vector2(0, 0), -179.0], "run and turn 90": [Vector2(0, 1), Vector2(0, 1), 90.0],
	"jump": [Vector2(0, 0), Vector2(0, 0), 0.0], "run and jump": [Vector2(0, 1), Vector2(0, 1), 0.0]}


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
	var rows: Array = str(a.only).split(",") if a.has("only") else ROWS.keys() if not a.has("moves") else []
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
	if a.has("moves"):
		all = await _moves(a, cam, draws)
	if all:
		all.save_png(str(a.out))
	OS.kill(OS.get_process_id()) if draws else get_tree().quit()


func _moves(a: Dictionary, cam: Camera3D, draws: bool) -> Image:
	var rows: Array = MOVES.keys() if str(a.moves) in ["1", "true", "all"] else Array(str(a.moves).split(","))
	var all: Image
	for r in rows.size():
		var q: Array = MOVES[rows[r]]
		var b := KvBody.new()
		b.who = str(a.get("who", "arjun"))
		add_child(b)
		b.wear([])
		var kind := str(a.get("kind", "kestrel"))      # --kind none: empty hands
		b.hold("" if kind == "none" else kind)
		b.at_ease = 0.0
		b.aim = 0.0 if kind == "none" else 1.0
		b.aim_way = Vector3.BACK
		var pace := KvPace.new()
		var limbs := KvLimbs.new()
		var p: PlayerBody = KvWalker.PlayerScene.instantiate()
		p.pace = pace
		add_child(p)
		p.process_mode = Node.PROCESS_MODE_DISABLED
		await get_tree().process_frame
		var at := Vector3.ZERO
		var v := Vector3.ZERO
		var yaw := 0.0
		var taken := 0
		var up := 0.0
		var was := []
		var worst := 0.0
		var cross := 1.0
		var crossed := 0
		for i in 160:
			var s: Vector2 = q[0] if i < 90 else q[1]
			if i >= 90:
				yaw = move_toward(yaw, deg_to_rad(q[2]), deg_to_rad(float(a.get("fast", 360.0))) / 60.0)
			var wish := Basis(Vector3.UP, yaw) * Vector3(-s.x, 0, s.y)
			var to := KvPace.RUNS * s.length() * KvPace.toward(s)
			var g := v * Vector3(1, 0, 1)
			if at.y <= 0.0:
				g = g.move_toward(wish * to, pace.accel(g.length(), to, g.normalized().dot(wish) if g.length() > 0.3 else 1.0) / 60.0)
			if str(rows[r]).contains("jump") and i == 92:
				up = pace.jump()
			if up != 0.0 or at.y > 0.0:
				up -= Tuning.GRAVITY / 60.0
			v = Vector3(g.x, up, g.z)
			at += v / 60.0
			if at.y <= 0.0:
				at.y = 0.0
				up = 0.0
			p.global_position = at
			p.velocity = v
			b.aim_way = Basis(Vector3.UP, yaw) * Vector3.BACK
			limbs.air = at.y > 0.0
			limbs.update(p, b, at, 1.0 / 60.0)
			b.move(1.0 / 60.0, at, yaw, Vector3(v.x, 0, v.z))
			if i > 90:                           # seen from behind you: how far a foot is on the other one's side
				var d_ := (b.bone_at("foot_L") - b.bone_at("foot_R")).dot(Vector3(cos(yaw), 0, -sin(yaw)))
				cross = minf(cross, d_)
				crossed += 1 if d_ < -0.02 else 0
			var flat := Vector3(at.x, 0, at.z)
			cam.position = flat + Basis(Vector3.UP, yaw) * Vector3(0, 1.45, -4.3)
			cam.look_at(flat + Vector3(0, 0.95 + 0.6 * at.y, 0))
			if a.has("list") and b.steps.motion == null and i >= 88 and i % 2 == 0:      # on the spot: where each foot is, points, stands
				var hips_: float = measure(b, yaw)[0]
				var say := "  %3d yaw %4.0f hips %4.0f" % [i - 90, rad_to_deg(yaw), hips_]
				for k in 2:
					var f: KvSteps.Foot = b.steps.feet[k]
					var bone := b.bone_at("foot_L" if k == 0 else "foot_R")
					say += "  | %s %s spot %.2f %.2f yaw %4.0f bone %.2f %.2f %.2f" % ["LR"[k], "on " if f.planted else "air", f.spot.x, f.spot.z, rad_to_deg(f.yaw), bone.x, bone.y, bone.z]
				print(say)
			if a.has("list") and b.steps.motion and i >= 88 and i % 3 == 0:
				var m: KvMotion = b.steps.motion
				var g2 := measure(b, yaw + (atan2(wish.x, wish.z) - yaw if wish != Vector3.ZERO else 0.0))
				var foot := [Basis(Vector3.UP, -yaw) * (b.bone_at("foot_L") - at), Basis(Vector3.UP, -yaw) * (b.bone_at("foot_R") - at)]
				print("  %3d %-7s clip %3d at %5.0f %4.1f m/s warp %5.2f hips %4.0f knees %4.0f %4.0f  feet L %5.2f %5.2f R %5.2f %5.2f on %s" % [i - 90, m.book, m._of[int(m.at)] if m.at >= 0.0 else -1, m.at, v.length(), m._warp, g2[0], g2[1], g2[2], foot[0].x, foot[0].z, foot[1].x, foot[1].z, m.on])
			var now := [b.bone_at("foot_L"), b.bone_at("foot_R")]
			if i > 90 and not was.is_empty():
				for k in 2:                       # a foot on the ground that glides
					if now[k].y < 0.105 and was[k].y < 0.105 and b.steps.feet[k].planted:
						worst = maxf(worst, Vector2(now[k].x - was[k].x, now[k].z - was[k].z).length() * 60.0)
			was = now
			if draws and i >= 88 and taken < 16 and i % 4 == 0:
				RenderingServer.render_loop_enabled = true
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var pic := get_viewport().get_texture().get_image()
				pic.convert(Image.FORMAT_RGB8)
				if all == null:
					all = Image.create(pic.get_width() * 8, pic.get_height() * rows.size() * 2, false, Image.FORMAT_RGB8)
				all.blit_rect(pic, Rect2i(Vector2i.ZERO, pic.get_size()), Vector2i(pic.get_width() * (taken % 8), pic.get_height() * (r * 2 + taken / 8)))
				taken += 1
				RenderingServer.render_loop_enabled = false
		var ends := []
		for f: KvSteps.Foot in b.steps.feet:
			ends.append(rad_to_deg(wrapf(f.yaw - yaw, -PI, PI)) * f.side)
		print("MOVE %-16s the fastest a foot on the ground glides: %.1f m/s; at the end the toes point out %.0f and %.0f degrees; feet at the closest %.0f cm apart, crossed for %.2f s" % [rows[r], worst, ends[0], ends[1], cross * 100.0, crossed / 60.0])
		b.free()
		p.free()
	return all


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
