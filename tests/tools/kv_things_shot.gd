extends Node3D
## The ten things of KvStreetThings side by side: -- --out file [--plain]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Graphics.force_tier(1)
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	var plan := KvLanePlan.make(true)
	var b := KvBuild.new()
	var seen := {}
	var i := 0
	for q: KvLanePlan.Block in plan.blocks:
		if KvStreetThings.covers(q) and not seen.has(q.name):
			seen[q.name] = true
			KvStreetThings.draw(b, q.name, Transform3D(Basis(Vector3.UP, 0.45), Vector3((i % 5 - 2) * 2.9, 0, (i / 5) * 3.0)), KvStreetThings.size_of(q), i * 7 + 2, not "--plain" in a)
			i += 1
	print("TRIS ", b.count)
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.box(KvBuild.at(Vector3(0, -0.05, 1)), Vector3(30, 0.1, 20), Color(0.16, 0.16, 0.165, 0.7))
	var m := MeshInstance3D.new()
	m.mesh = b.mesh()
	m.material_override = KvThings.material()
	add_child(m)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.10, 0.12, 0.16)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.58, 0.7)
	we.environment.ambient_light_energy = 0.55
	we.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.8, 0.7, 0)
	l.light_energy = 1.9
	l.light_color = Color(1.0, 0.86, 0.68)
	l.shadow_enabled = true
	add_child(l)
	var c := Camera3D.new()
	c.fov = 40
	add_child(c)
	c.look_at_from_position(Vector3(0, 5.2, 14.0), Vector3(0, 0.5, 1.4))
	for k in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[a.find("--out") + 1])
	get_tree().quit()
