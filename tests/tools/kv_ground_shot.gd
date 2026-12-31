extends Node3D
## The big island's ground alone (chapter 70), quick to look at:
##   … res://tests/tools/kv_ground_shot.tscn -- --out <dir> [--tier 1] [--day] --shots "x,z,yaw°,pitch°,name[,h2.0]…;…"
## Prints draws and triangles of each picture.


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var day := "--day" in OS.get_cmdline_user_args()
	Graphics.force_tier(int(a.get("tier", 1)))
	KvGroundPlan.wanted = true
	var t0 := Time.get_ticks_msec()
	var look := KvGroundLook.new()
	add_child(look)
	print("GROUND built in %d ms" % (Time.get_ticks_msec() - t0))
	var parts: Array = [look]
	if ResourceLoader.exists("res://game/kv/world/island/kv_growth.gd"):
		var g: Node3D = load("res://game/kv/world/island/kv_growth.gd").new()
		add_child(g)
		parts.append(g)
	KvFog.thick = KvFog.LEFT / (900.0 if day else 166.0)
	KvFog.colour = Color(0.62, 0.68, 0.72) if day else KvFog.COLOUR
	KvFog.tell({})
	for w in KvFog._all:
		if w.get_ref():
			KvFog._give(w.get_ref())
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = KvFog.colour
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.70, 0.85)
	e.ambient_light_energy = 0.55 if day else 0.16
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 50, 0)
	sun.light_energy = 1.5 if day else 0.35
	sun.light_color = Color(1.0, 0.93, 0.82) if day else Color(0.7, 0.8, 1.0)
	sun.shadow_enabled = day
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)
	var sea := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(3000, 3000)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.05, 0.12, 0.14)
	m.roughness = 0.12
	p.material = m
	sea.mesh = p
	sea.position = Vector3(300, 1.0, 0)
	add_child(sea)
	var cam := Camera3D.new()
	cam.far = 1500.0
	cam.fov = 62.0
	add_child(cam)
	for text in str(a.shots).split(";"):
		var q := text.split(",")
		var high := 1.7
		for more: String in q.slice(5):
			high = float(more.substr(1))
		cam.position = Vector3(float(q[0]), KvGroundPlan.the().level(float(q[0]), float(q[1])) + high, float(q[1]))
		cam.rotation_degrees = Vector3(float(q[3]), float(q[2]), 0)
		for part: Node3D in parts:
			if part is KvGroundLook:
				part.see(cam.position)
			else:
				part.see(cam.position, Vector2(-cam.basis.z.x, -cam.basis.z.z))
			if part.has_method("weather"):
				part.call("weather", 0.25 if day else 0.65)
		for i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(a.get("out", "user://")).path_join(q[4] + ".png"))
		print("%s draws %d triangles %d" % [q[4], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	get_tree().quit()
