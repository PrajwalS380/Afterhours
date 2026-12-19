extends Node
## Picture of the rooftop date (DATE-002) for the owner's review: two people on the bench under the string lights,
## the city beyond.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/rooftop_render.tscn -- --out /tmp/roof [--tier low|medium|high] [--photo noir] [--spot bonfire]
## With --photo: a saved date photo (DATE-008) redrawn from its recipe with that filter, as the Memory Book shows it.

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://roof"))
	DirAccess.make_dir_recursive_absolute(out)
	var tier := str(args.get("tier", "medium"))
	Settings.set_value("graphics", "quality_tier", tier)
	Graphics.refresh()
	var world := Node3D.new()
	add_child(world)
	if args.has("photo"):
		var f := str(args.photo)
		PhotoView.build(world, {"filter": f, "cam": {"x": -1.9, "y": 1.25, "z": -6.3, "yaw": -2.45, "pitch": -0.06},
			"people": [{"id": "a", "spot": {"x": -0.55, "z": -4.05, "yaw": 0.0, "pose": "sit", "emote": "peace"}},
				{"id": "b", "spot": {"x": 0.55, "z": -4.05, "yaw": 0.0, "pose": "sit", "emote": "laugh"}}]}, {})
		var layer := CanvasLayer.new()
		add_child(layer)
		layer.add_child(PhotoFilter.overlay(f))
		Graphics.apply(self)
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("photo_%s.png" % f))
		print("RENDER photo ", f)
		get_tree().quit()
		return
	var spot := DateSpots.valid(str(args.get("spot", "rooftop")))
	DateSpots.build(world, spot)
	var seats := world.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n.is_in_group(PlayerBody.SEAT_GROUP))
	var people: Array[PlayerBody] = []
	for i in 2:
		var p: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		p.puppet = true
		world.add_child(p)
		p.global_position = seats[i].global_position
		p.rotation.y = seats[i].global_rotation.y
		p.seated = true
		people.append(p)
	people[1].emote = "laugh"
	if args.has("hold"):   # DATE-007: standing 1 m apart, holding hands, looking at the view
		var fwd0: Vector3 = -(seats[0] as Node3D).global_basis.z
		var side0 := fwd0.cross(Vector3.UP).normalized()
		var base: Vector3 = (seats[0].global_position + seats[1].global_position) * 0.5 + fwd0 * 1.2
		for i in 2:
			people[i].seated = false
			people[i].global_position = base + side0 * (0.5 if i == 0 else -0.5)
			people[i].emote = "hold_hands"
		for i in 30:
			await get_tree().process_frame
		for i in 2:
			var other := people[1 - i]
			people[i].human.reach_side = 1.0 if (other.global_position - people[i].global_position).dot(people[i].global_basis.x) >= 0.0 else -1.0
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 600.0
	world.add_child(cam)
	cam.make_current()
	Graphics.apply(self)
	var mid: Vector3 = (seats[0].global_position + seats[1].global_position) * 0.5
	var fwd: Vector3 = -(seats[0] as Node3D).global_basis.z
	var side := fwd.cross(Vector3.UP).normalized()
	var views := [["behind", mid - fwd * 2.2 + side * 1.2 + Vector3(0, 1.6, 0), mid + fwd * 10.0 + Vector3(0, 0.6, 0)],
		["front", mid + fwd * 2.4 - side * 1.6 + Vector3(0, 1.2, 0), mid + Vector3(0, 0.8, 0)]]
	if spot == "ferris_wheel":   # inside a cabin: from one seat across to the other, and out of the window
		var across: Vector3 = seats[1].global_position - seats[0].global_position
		views = [["behind", seats[0].global_position + Vector3(0, 1.15, 0) - across.normalized() * 0.1, seats[1].global_position + Vector3(0, 0.9, 0)],
			["front", Vector3(0.7, 1.55, 0.6), Vector3(-10, -9, -30)]]
		var ride := world.get_node("Outside")
		ride.set("clock", func() -> float: return 140.0)      # well up the wheel
		if args.has("wheel"):   # D-1276: the whole wheel from the fair, our cabin at the bottom
			views = [["wheel", Vector3(30.0, 5.0, -38.0), Vector3(0.0, 17.0, 6.0)], ["hub", Vector3(9.0, 22.0, -8.0), Vector3(0.0, 27.4, 6.0)]]
			ride.set("clock", func() -> float: return 0.0)
	for view in views:
		cam.global_position = view[1]
		cam.look_at(view[2])
		for i in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s_%s%s.png" % [spot, tier, view[0], "_hold" if args.has("hold") else ""]))
		print("RENDER ", spot, " ", view[0])
	get_tree().quit()
