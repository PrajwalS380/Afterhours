extends Node
## Full-body hero renders of six people (SYS-W15 AC1 and test plan): standing, walking, crouched, armed, sitting
## and waving, in warm key light and cool fill, from the front and from a three-quarter view.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/people_render.tscn -- --out /tmp/people [--tier low]

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://people"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "medium")))
	Graphics.refresh()
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.05, 0.05, 0.07)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.3, 0.33, 0.4)
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.82, 0.65)
	key.light_energy = 1.5
	key.shadow_enabled = true
	key.rotation_degrees = Vector3(-30, -35, 0)
	add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.5, 0.65, 1.0)
	rim.light_energy = 0.35
	rim.rotation_degrees = Vector3(-15, 150, 0)
	add_child(rim)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(200, 200)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.08, 0.08, 0.09)
	fm.roughness = 0.6
	var fl := MeshInstance3D.new()
	fl.mesh = floor_mesh
	fl.material_override = fm
	add_child(fl)
	# [skin, hair, style, facial, jacket, trousers, build, what they do]
	var people := [
		["a8785a", "16110e", "short", "stubble", "1d2230", "23252b", "regular", "stand"],
		["6b4630", "0d0a08", "curly", "none", "5a2a22", "2c3340", "slim", "walk"],
		["c99a78", "3a2a1e", "long", "none", "d8d2c4", "1e1f24", "slim", "wave"],
		["8a5a40", "120d0a", "buzz", "beard", "2f3a2a", "3a3226", "broad", "armed"],
		["b07f60", "2a1d14", "bun", "none", "3a2440", "202028", "regular", "crouch"],
		["5e3d2a", "0a0806", "short", "moustache", "7a6a50", "2a2a2e", "regular", "laugh"],
	]
	for i in people.size():
		var p: Array = people[i]
		var h := StandInHuman.new()
		h.skin = Color(p[0])
		h.hair = Color(p[1])
		h.hair_style = p[2]
		h.facial_hair = p[3]
		h.jacket = Color(p[4])
		h.trousers = Color(p[5])
		h.build = p[6]
		h.top_cut = BodyLoft.CUTS[i % 4]   # jacket, tee, hoodie, kurta, jacket, tee
		add_child(h)
		h.position = Vector3((i - 2.5) * 0.85, 0, 0)
		h.rotation.y = PI   # face the camera (people face −Z)
		match p[7]:
			"walk":
				h.walking = true
			"wave", "laugh":
				h.play_emote(p[7])
			"armed":
				h.armed = true
			"crouch":
				h.pose = StandInHuman.Pose.CROUCH
	# A second row: the other hair styles, heads only (SYS-W15 part 3).
	var styles := ["side_part", "wavy", "ponytail", "undercut", "braid", "long"]
	for i in styles.size():
		var h := StandInHuman.new()
		h.skin = Color(["c99a78", "8a5a40", "e0b48f", "6e452c", "a8785a", "553420"][i])
		h.hair = Color(["16110e", "3a2516", "6a4325", "16110e", "0d0a08", "a27445"][i])
		h.hair_style = styles[i]
		add_child(h)
		h.position = Vector3((i - 2.5) * 0.6, 0, -40.0)
		h.rotation.y = PI * (0.75 if i % 2 == 0 else 1.25)
	# A third row: the wardrobe slots (AVA-007, D-1200), full body.
	var looks := [{"headwear": "beanie", "eyewear": "shades", "shoes": "boot", "accessory": "chain", "hair_style": "long"},
		{"headwear": "cap", "eyewear": "glasses", "shoes": "trainer", "accessory": "watch", "hair_style": "short"},
		{"headwear": "headband", "shoes": "loafer", "accessory": "earrings", "hair_style": "ponytail"},
		{"eyewear": "glasses", "shoes": "boot", "accessory": "chain", "hair_style": "undercut", "top_cut": "tee"},
		{"headwear": "beanie", "shoes": "loafer", "accessory": "watch", "hair_style": "curly", "top_cut": "kurta"}]
	for i in looks.size():
		var h := StandInHuman.new()
		h.skin = Color(["a8785a", "e0b48f", "6e452c", "c99a78", "553420"][i])
		h.hair = Color(["16110e", "3a2516", "0d0a08", "6a4325", "16110e"][i])
		h.jacket = Color(["2a1730", "1d2230", "5a1d22", "d9d4c7", "1f3a2b"][i])
		h.accent = Color(["7a2a3a", "2e4b8f", "d9622b", "ff3d7f", "c9a46a"][i])
		for k in looks[i]:
			h.set(k, looks[i][k])
		add_child(h)
		h.position = Vector3((i - 2.0) * 0.85, 0, -80.0)
		h.rotation.y = PI
	# A fourth and fifth row (D-1267): one stride walking and one running, eight frames each, seen from the side.
	var strips := []
	for row in 2:
		for i in 8:
			var h := StandInHuman.new()
			h.top_cut = "tee"
			add_child(h)
			h.position = Vector3((i - 3.5) * 0.75, 0, -120.0 - row * 10.0)
			h.rotation.y = PI * 0.5   # walking to the left of the picture
			strips.append([h, 1.4 if row == 0 else 4.6, i / 8.0])
	await get_tree().process_frame
	for st: Array in strips:
		var h: StandInHuman = st[0]
		h.animate = false
		for k in 20:
			h._speed = st[1]
			h._phase = st[2]
			h._pose(0.5)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	var only := str(args.get("shots", ""))
	var shots := {"front": [Vector3(0, 1.05, 6.4), Vector3(-4, 0, 0)], "three_quarter": [Vector3(3.6, 1.4, 4.4), Vector3(-9, 38, 0)],
		"close": [Vector3(-1.3, 1.35, 2.2), Vector3(-6, 0, 0)], "hair": [Vector3(0, 1.62, -37.6), Vector3(-2, 0, 0)],
		"hair_back": [Vector3(0, 1.75, -42.6), Vector3(-6, 180, 0)],
		"hair_back_short": [Vector3(-1.5, 1.72, -40.75), Vector3(-8, 180, 0)],
		"hair_back_long": [Vector3(1.5, 1.68, -40.85), Vector3(-6, 180, 0)],
		"wardrobe": [Vector3(0, 1.0, -74.8), Vector3(-4, 0, 0)], "wardrobe_close": [Vector3(-0.85, 1.5, -78.3), Vector3(-4, 0, 0)],
		"wardrobe_feet": [Vector3(0.4, 0.35, -78.0), Vector3(-12, 0, 0)], "shoes": [Vector3(-0.4, 0.42, -79.0), Vector3(-28, 0, 0)],
		"shoes_side": [Vector3(0.95, 0.28, -79.35), Vector3(-14, 55, 0)],
		"hands": [Vector3(-0.9, 0.93, -79.45), Vector3(-8, 17, 0)],
		"face": [Vector3(0.12, 1.74, -79.62), Vector3(-2, 16, 0)],
		"armed_side": [Vector3(1.55, 1.45, 1.25), Vector3(-6, 45, 0)], "armed_back": [Vector3(0.9, 1.75, -2.4), Vector3(-12, 168, 0)],
		"walk_strip": [Vector3(0, 0.95, -112.0), Vector3(-2, 0, 0)], "run_strip": [Vector3(0, 0.95, -122.0), Vector3(-2, 0, 0)]}
	for name in shots:
		if only != "" and not (name in only.split(",")):
			continue
		cam.position = shots[name][0]
		cam.rotation_degrees = shots[name][1]
		for f in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("saved ", out.path_join(name + ".png"))
	get_tree().quit()
