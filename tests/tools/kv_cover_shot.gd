extends Node
## The things of O-4 near by, in soft light, and how many triangles each has:
##   xvfb-run -a godot --path . --resolution 1500x1000 res://tests/tools/kv_cover_shot.tscn -- --out DIR [--fine 1]


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	KvSurfaces.unpack = true
	var fine := int(a.get("fine", 1)) == 1
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color(0.10, 0.12, 0.15)
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color(0.5, 0.6, 0.75)
	w.environment.ambient_light_energy = 0.7
	w.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(w)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 38, 0)
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 2.2
	sun.shadow_enabled = true
	add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(60, 60)
	floor_.material_override = KvSurfaces.material("slab", true, true)
	add_child(floor_)
	var spots := {"boat": Vector3(-2.6, 0, -2.6), "boat over": Vector3(2.4, 0, -2.8), "nets": Vector3(-4.0, 0, 1.4), "cart": Vector3(-0.5, 0, 0.6), "trough": Vector3(2.2, 0, 0.5), "crates": Vector3(4.6, 0, -0.4)}
	for k: String in KvCoverThings.KINDS:
		var m := MeshInstance3D.new()
		m.mesh = KvCoverThings.shape(k, fine)
		m.material_override = KvThings.material()
		m.position = spots[k]
		m.rotation.y = 0.35
		add_child(m)
		print("SHAPE %-10s %d / %d triangles, %s" % [k, KvCoverThings.shape(k, true).get_faces().size() / 3, KvCoverThings.shape(k, false).get_faces().size() / 3, m.mesh.get_aabb().size])
	var c := Camera3D.new()
	c.fov = 48.0
	add_child(c)
	c.look_at_from_position(Vector3(0.6, 2.9, 7.6), Vector3(0.4, 0.45, -0.6))
	for i in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/cover_%s.png" % [a.get("out", "user://"), "fine" if fine else "far"])
	OS.kill(OS.get_process_id())
