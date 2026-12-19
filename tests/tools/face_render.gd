extends Node
## Close-ups of the stand-in face (AVA-012 AC4 screenshot review): neutral, smile, laugh, surprise, sad, wink, side
## by side, with warm key light and cool fill (like a date at night).
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/face_render.tscn -- --out /tmp/faces [--tier low]

const Cmdline := preload("res://game/core/cmdline.gd")
const FACES := ["", "smile", "laugh", "surprise", "sad", "wink"]


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://faces"))
	DirAccess.make_dir_recursive_absolute(out)
	var tier := str(args.get("tier", "medium"))
	Settings.set_value("graphics", "quality_tier", tier)
	Graphics.refresh()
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
	key.rotation_degrees = Vector3(-25, -30, 0)
	add_child(key)
	var looks := [["a8785a", "16110e", "short"], ["6b4630", "0d0a08", "curly"], ["c99a78", "3a2a1e", "long"],
		["8a5a40", "120d0a", "buzz"], ["b07f60", "2a1d14", "bun"], ["5e3d2a", "0a0806", "short"]]
	var people := []
	for i in FACES.size():
		var h := StandInHuman.new()
		people.append(h)
		h.skin = Color(looks[i][0])
		h.hair = Color(looks[i][1])
		h.hair_style = looks[i][2]
		h.expression = FACES[i]
		add_child(h)
		h.position = Vector3((i - 2.5) * 0.34, 0, 0)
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
	print("RENDER faces ", tier)
	# A three-quarter portrait of two of them under the warm key from the side (D-1248: the face's relief).
	key.rotation_degrees = Vector3(-20, 60, 0)
	cam.fov = 30.0
	cam.position = Vector3(0.42, 1.78, -0.62)
	cam.look_at(Vector3(0.0, 1.74, 0))
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("portrait_%s.png" % tier))
	# The ear in profile (the buzz cut, so no hair covers it), everyone else hidden.
	for n: Node in get_children():
		if n is Label3D or (n is StandInHuman and n != people[3]):
			(n as Node3D).visible = false
	var ear_at := (people[3] as Node3D).position + Vector3(0.075, 1.745, 0.0)
	key.rotation_degrees = Vector3(-25, 120, 0)
	cam.fov = 22.0
	cam.position = ear_at + Vector3(0.32, 0.02, -0.08)
	cam.look_at(ear_at)
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("ear_%s.png" % tier))
	get_tree().quit()
