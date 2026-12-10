extends Node
## Hero renders of six people (SYS-W15 AC1 / test plan): a full-body line-up, two chest-up portraits and an action
## shot, lit like a street at night (warm key, cool rim, a wet floor). For the owner's realism review on the phone.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/avatar_hero.tscn -- --out /tmp/hero [--tier low|medium|high] [--lod 1]
## `--lod 1` shows the far version (AVA-011) up close, to check it still reads as the same person.

const Cmdline := preload("res://game/core/cmdline.gd")
## Six looks: AvatarRecipe codes covering every skin range, both figures, each hair style, facial hair and every
## cut of top (AVA-007: kurta, jacket, hoodie, tee).
const LOOKS := ["v1-s0-h2-c3-f0-t4-p1-b0-g1-o3", "v1-s3-h0-c0-f1-t0-p0-b1", "v1-s5-h3-c0-f0-t5-p4-b1-g1-o2",
	"v1-s7-h4-c0-f2-t1-p2-b2-o1", "v1-s2-h1-c1-f3-t3-p3-b1-o2", "v1-s4-h2-c0-f0-t7-p1-b0-g1-o1"]

## AVA-007: bottoms (q), shoes (z), a jacket over the top (j, colour x), headwear (w), glasses (y), accessory (a).
const WARDROBE := ["v1-s2-h0-c0-f0-t6-p1-b1-o1-q1-z2-j1-x1", "v1-s5-h2-c1-f0-t7-p3-b0-g1-o1-q3-z0-y1-a3",
	"v1-s8-h1-c3-f2-t0-p0-b2-q2-z1-j2-x6-w1", "v1-s10-h3-c0-f0-t4-p2-b1-g1-o0-q0-z1-j1-x4-y3-a1",
	"v1-s3-h13-c2-f0-t5-p4-b1-g1-o2-q1-z2-w2-a2", "v1-s11-h10-c0-f5-t3-p0-b2-o3-q2-z1-j2-x5-y2"]

var _people: Array[StandInHuman] = []


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://hero"))
	DirAccess.make_dir_recursive_absolute(out)
	var tier := str(args.get("tier", "high"))
	Settings.set_value("graphics", "quality_tier", tier)
	Graphics.refresh()
	_stage()
	for i in LOOKS.size():
		var h := StandInHuman.new()
		AvatarRecipe.from_code(LOOKS[i]).apply_to(h)
		h.accent = Color("ff3d7f") if i % 2 == 0 else Color("3dd6ff")
		add_child(h)
		h.position = Vector3((i - 2.5) * 0.72, 0, 0)
		_people.append(h)
		if str(args.get("lod", "0")) == "1":
			h.mesh_instance().mesh = h.far_instance().mesh
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.position = Vector3(0, 1.15, -6.2)
	cam.look_at(Vector3(0, 0.95, 0))
	await _shot(out, "hero_lineup_%s.png" % tier)
	for pair in [[0, 1], [3, 2]]:
		var mid: Vector3 = (_people[pair[0]].position + _people[pair[1]].position) * 0.5
		cam.fov = 30.0
		cam.position = mid + Vector3(0.12, 1.62, -1.55)
		cam.look_at(mid + Vector3(0, 1.5, 0))
		await _shot(out, "hero_portrait_%d_%s.png" % [pair[0], tier])
	for k in [0, 3]:
		var hp: Vector3 = _people[k].position
		cam.fov = 24.0
		cam.position = hp + Vector3(0.18, 1.76, -0.62)
		cam.look_at(hp + Vector3(0, 1.73, 0))
		await _shot(out, "hero_face_%d_%s.png" % [k, tier])
	# Action: one aiming in a crouch, one running past, one standing armed.
	_people[1].armed = true
	_people[1].pose = StandInHuman.Pose.CROUCH
	_people[2].walking = true
	_people[2].speed = 4.0
	_people[2].rotation_degrees.y = -90.0
	_people[4].armed = true
	cam.fov = 42.0
	cam.position = Vector3(-0.6, 1.3, -4.0)
	cam.look_at(Vector3(-0.2, 0.9, 0))
	await _shot(out, "hero_action_%s.png" % tier, 40)
	# AVA-003: six faces from the same base look with different sliders, side by side.
	for h in _people:
		h.queue_free()
	await get_tree().process_frame
	var shapes := [{}, {"jaw": 6, "cheeks": 1, "nose_length": 5, "brows": 6}, {"face_width": 1, "eye_size": 6, "lips": 5},
		{"chin": 6, "nose_width": 6, "eye_tilt": 2, "ears": 6}, {"cheeks": 6, "eye_tilt": 5, "lips": 2, "jaw": 1},
		{"asymmetry": 6, "nose_length": 1, "face_width": 6}]
	for i in shapes.size():
		var r := AvatarRecipe.from_code(LOOKS[i])
		r.facial = 0
		r.eye_color = i
		r.skin_detail = [0, 1, 0, 4, 2, 8][i]   # AVA-004: freckles, scar, moles, age lines
		r.undertone = i % 3
		if i == 2:
			r.skin = 11   # the deepest tone, under night light
		for k in shapes[i]:
			r.set_face(k, shapes[i][k])
		var h := StandInHuman.new()
		r.apply_to(h)
		add_child(h)
		h.position = Vector3((i - 2.5) * 0.3, 0, 0)
	cam.fov = 30.0
	cam.position = Vector3(0, 1.72, -1.75)
	cam.look_at(Vector3(0, 1.69, 0))
	await _shot(out, "hero_faces_%s.png" % tier)
	# AVA-005: every hair style (two sheets), turned a little so fringes, tails and buns show; facial hair cycles.
	for sheet in 2:
		for c in get_children():
			if c is StandInHuman:
				c.queue_free()
		await get_tree().process_frame
		var first := sheet * 8
		var n := mini(8, AvatarRecipe.HAIR_STYLES.size() - first)
		for k in n:
			var r := AvatarRecipe.from_code(LOOKS[k % LOOKS.size()])
			r.hair_style = first + k
			r.hair_color = (first + k) % 5
			r.facial = (first + k) % AvatarRecipe.FACIAL.size() if (first + k) % 2 == 0 else 0
			var h := StandInHuman.new()
			r.apply_to(h)
			add_child(h)
			h.position = Vector3((k - 3.5) * 0.36, 0, 0)
			h.rotation.y = 0.6 if k % 2 == 0 else -0.6
		cam.fov = 40.0
		cam.position = Vector3(0, 1.78, -2.9)
		cam.look_at(Vector3(0, 1.62, 0))
		await _shot(out, "hero_hair%d_%s.png" % [sheet, tier])
	# AVA-007 wardrobe: bottoms, shoes and a jacket over the top, full body.
	for c in get_children():
		if c is StandInHuman:
			c.queue_free()
	await get_tree().process_frame
	for k in WARDROBE.size():
		var h := StandInHuman.new()
		AvatarRecipe.from_code(WARDROBE[k]).apply_to(h)
		add_child(h)
		h.position = Vector3((2.5 - k) * 0.72, 0, 0)
		h.rotation.y = 0.35 if k % 2 == 0 else -0.35
	cam.fov = 40.0
	cam.position = Vector3(0, 1.1, -6.0)
	cam.look_at(Vector3(0, 0.9, 0))
	await _shot(out, "hero_wardrobe_%s.png" % tier)
	cam.fov = 30.0
	cam.position = Vector3(-0.9, 1.75, -2.9)
	cam.look_at(Vector3(0, 1.5, 0))
	await _shot(out, "hero_wardrobe_close_%s.png" % tier)
	# SYS-W15 AC5: the movement poses — stand, jump/fall, slide, ladder, climbing over, crouch — side on.
	for c in get_children():
		if c is StandInHuman:
			c.queue_free()
	await get_tree().process_frame
	var motions := ["", "air", "slide", "ladder", "mantle", "crouch"]
	for k in motions.size():
		var h := StandInHuman.new()
		AvatarRecipe.from_code(LOOKS[k]).apply_to(h)
		h.driven = true
		h.motion = motions[k] if motions[k] != "crouch" else ""
		if motions[k] == "crouch":
			h.pose = StandInHuman.Pose.CROUCH
		add_child(h)
		h.position = Vector3((2.5 - k) * 0.9, 0, 0)
		h.rotation.y = PI * 0.5   # side on to the camera
	cam.fov = 40.0
	cam.position = Vector3(0, 1.0, -6.5)
	cam.look_at(Vector3(0, 0.8, 0))
	await _shot(out, "hero_motion_%s.png" % tier)
	print("RENDER hero ", tier)
	get_tree().quit()


func _shot(out: String, file: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(file))


## A night street corner: wet floor, a wall behind, warm sodium key, cool rim from behind, soft fog.
func _stage() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.02, 0.025, 0.04)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.22, 0.25, 0.33)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.1
	e.fog_enabled = true
	e.fog_light_color = Color(0.12, 0.13, 0.18)
	e.fog_density = 0.02
	env.environment = e
	add_child(env)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.07, 0.07, 0.08)
	fm.roughness = 0.18
	fm.metallic = 0.1
	floor_mesh.material_override = fm
	add_child(floor_mesh)
	var wall := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(30, 8, 0.3)
	wall.mesh = wb
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.16, 0.15, 0.15)
	wm.roughness = 0.9
	wall.material_override = wm
	wall.position = Vector3(0, 4, 3.0)
	add_child(wall)
	var key := SpotLight3D.new()
	key.light_color = Color(1.0, 0.74, 0.48)
	key.light_energy = 9.0
	key.spot_range = 14.0
	key.spot_angle = 50.0
	key.shadow_enabled = true
	add_child(key)
	key.position = Vector3(-2.5, 4.2, -3.5)
	key.look_at(Vector3(0, 1.0, 0))
	var rim := SpotLight3D.new()
	rim.light_color = Color(0.45, 0.65, 1.0)
	rim.light_energy = 7.0
	rim.spot_range = 12.0
	rim.spot_angle = 60.0
	add_child(rim)
	rim.position = Vector3(3.0, 4.5, 2.4)
	rim.look_at(Vector3(0, 1.2, 0))
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.3, 0.55)
	fill.light_energy = 0.8
	fill.omni_range = 6.0
	fill.position = Vector3(2.5, 1.2, -2.0)
	add_child(fill)
