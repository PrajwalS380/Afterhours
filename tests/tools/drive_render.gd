extends Node3D
## A vehicle with people in it: what the driver sees in first person, and from outside.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/drive_render.tscn -- --vehicle tuk --out /tmp/drive [--steer 0.4] \
##     [--shots "fpp;down;left;right;-2.6,1.6,-2.8,0,0.9,0"] [--tier low|medium|high]
## fpp = straight ahead, down = at the hands and controls, left/right = out of each side; or eye x,y,z,look-at x,y,z.
## Files: <vehicle>_1.png, _2.png … in the order of --shots. Prints DRAWS <n> <draw calls>.
const Cmdline := preload("res://game/core/cmdline.gd")
const HEAD := {"fpp": Vector3(0, -0.3, -1.0), "down": Vector3(0, -0.85, -0.75), "left": Vector3(-1, -0.25, -0.4), "right": Vector3(1, -0.25, -0.4)}


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://drive"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("graphics", "quality_tier", str(args.get("tier", "medium")))
	Graphics.refresh()
	Graphics.set_process(false)
	_set_stage()
	var id := str(args.get("vehicle", "tuk"))
	var steer := float(args.get("steer", 0.0))
	var v := Vehicle.create(load("res://game/data/vehicles/%s.tres" % id))
	add_child(v)
	var people: Array[PlayerBody] = []
	for i in mini(2, v.data.seats.size()):
		var p: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		p.display_name = "P%d" % i
		if i == 1:
			p.avatar_code = "v1"
		add_child(p)
		p.enter_vehicle(v, i)
		people.append(p)
	for f in 5:
		await get_tree().physics_frame
	v.set_physics_process(false)
	for f in 40:
		v.steer = steer
		await get_tree().process_frame
	var n := 0
	for s: String in str(args.get("shots", "fpp;down;left;right")).split(";", false):
		n += 1
		var c := Camera3D.new()
		add_child(c)
		if HEAD.has(s):
			c.near = 0.02
			c.fov = 70.0
			var eye := people[0].seated_eye()
			c.look_at_from_position(eye, eye + (HEAD[s] as Vector3))
		else:
			var q := s.split(",")
			c.fov = 55.0
			c.look_at_from_position(Vector3(float(q[0]), float(q[1]), float(q[2])), Vector3(float(q[3]), float(q[4]), float(q[5])))
		c.make_current()
		for f in 12:
			v.steer = steer
			await get_tree().process_frame
		print("DRAWS %d %d" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%d.png" % [id, n]))
	OS.kill(OS.get_process_id())


func _set_stage() -> void:
	var we := WorldEnvironment.new()
	we.environment = NightKit.environment("clear", Graphics.profile())
	we.environment.ambient_light_energy = 2.5
	add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 200, 0)
	key.light_energy = 1.3
	key.light_color = Color(1, 0.9, 0.78)
	add_child(key)
	var fill := OmniLight3D.new()
	fill.position = Vector3(-3, 3, -3)
	fill.omni_range = 9.0
	fill.light_energy = 1.2
	add_child(fill)
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	cs.shape = bs
	ground.add_child(cs)
	ground.position.y = -0.5
	add_child(ground)
	var slab := BoxMesh.new()
	slab.size = Vector3(60, 0.1, 60)
	NightKit.mesh(self, slab, NightKit.wet_road(0.62), Vector3(0, -0.05, 0))
