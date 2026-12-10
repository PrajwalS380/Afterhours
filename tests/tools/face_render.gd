extends Node
## Close-ups of the stand-in face (AVA-012 AC4 screenshot review): neutral, smile, laugh, surprise, sad, wink, side
## by side, with warm key light and cool fill (like a date at night).
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/face_render.tscn -- --out /tmp/faces [--tier low]

const Cmdline := preload("res://game/core/cmdline.gd")
const FACES := ["", "smile", "laugh", "surprise", "sad", "wink"]
## Close-up sheets (top row: neutral, smile, laugh; bottom: surprise, sad, wink) on a light and a deep tone.
const CLOSE_LOOKS := ["v1-s1-h2-c1-f0-t4-p1-b0-g1-o3", "v1-s7-h0-c0-f1-t0-p0-b1"]
const TILE := 400


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://faces"))
	DirAccess.make_dir_recursive_absolute(out)
	var tier := str(args.get("tier", "medium"))
	Settings.set_value("graphics", "quality_tier", tier)
	Graphics.refresh()
	Graphics.set_process(false)   # no automatic quality fallback on a slow (software) renderer: same light every run
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.35, 0.38, 0.45)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.82, 0.65)
	key.light_energy = 1.4
	key.rotation_degrees = Vector3(-25, 150, 0)   # from the front-right: the people face −z
	add_child(key)
	var looks := [["a8785a", "16110e", "short"], ["6b4630", "0d0a08", "curly"], ["c99a78", "3a2a1e", "long"],
		["8a5a40", "120d0a", "buzz"], ["b07f60", "2a1d14", "bun"], ["5e3d2a", "0a0806", "short"]]
	for i in FACES.size():
		var h := StandInHuman.new()
		h.skin = Color(looks[i][0])
		h.hair = Color(looks[i][1])
		h.hair_style = looks[i][2]
		h.expression = FACES[i]
		add_child(h)
		h.position = Vector3((2.5 - i) * 0.34, 0, 0)   # the camera looks along +z: +x is on the left
		var tag := Label3D.new()
		tag.text = FACES[i] if FACES[i] != "" else "neutral"
		tag.font_size = 28
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.pixel_size = 0.0007
		tag.position = h.position + Vector3(0, 1.45, -0.12)
		add_child(tag)
	var cam := Camera3D.new()
	cam.fov = 44.0
	add_child(cam)
	cam.position = Vector3(0, 1.72, -1.6)
	cam.look_at(Vector3(0, 1.66, 0))
	for i in 45:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("faces_%s.png" % tier))
	# Close-ups at full strength (AC4): every expression on two sculpted looks, a 3 × 2 sheet each.
	for c in get_children():
		if c is StandInHuman or c is Label3D:
			c.queue_free()
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.55, 0.65, 1.0)
	fill.light_energy = 0.6
	fill.omni_range = 4.0
	add_child(fill)
	fill.position = Vector3(-0.8, 1.8, -0.9)
	var backdrop := MeshInstance3D.new()   # a dark wall: the software renderer sometimes clears to grey
	var quad := QuadMesh.new()
	quad.size = Vector2(6, 6)
	backdrop.mesh = quad
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.05, 0.05, 0.07)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	backdrop.material_override = bm
	add_child(backdrop)
	backdrop.position = Vector3(0, 1.6, 1.2)
	for look in CLOSE_LOOKS:
		var sheet := Image.create(TILE * 3, TILE * 2, false, Image.FORMAT_RGBA8)
		for i in FACES.size():
			var h := StandInHuman.new()
			AvatarRecipe.from_code(look).apply_to(h)
			h.expression = FACES[i]
			add_child(h)
			cam.fov = 26.0
			cam.position = Vector3(0.12, 1.69, -0.62)
			cam.look_at(Vector3(0, 1.66, 0))
			for f in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			if OS.has_environment("FACE_RAW"):
				img.save_png(out.path_join("raw_%s_%d.png" % [look.substr(3, 2), i]))
			var side := mini(img.get_width(), img.get_height())
			var crop := img.get_region(Rect2i((img.get_width() - side) / 2, (img.get_height() - side) / 2, side, side))
			crop.resize(TILE, TILE)
			crop.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(crop, Rect2i(0, 0, TILE, TILE), Vector2i((i % 3) * TILE, (i / 3) * TILE))
			h.free()
		sheet.save_png(out.path_join("faces_close_%s_%s.png" % [look.substr(3, 2), tier]))
	print("RENDER faces ", tier)
	get_tree().quit()
