extends Node
## Picture of the rooftop date (DATE-002) for the owner's review: two people on the bench under the string lights,
## the city beyond.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/rooftop_render.tscn -- --out /tmp/roof [--tier low|medium|high] [--photo noir]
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
	RooftopDate.build_world(world)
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
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 600.0
	world.add_child(cam)
	cam.make_current()
	Graphics.apply(self)
	for view in [["behind", Vector3(1.6, 1.7, -0.6), Vector3(-0.6, 0.9, -12)], ["front", Vector3(-2.2, 1.3, -6.2), Vector3(0, 0.9, -3.9)]]:
		cam.global_position = view[1]
		cam.look_at(view[2])
		for i in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [tier, view[0]]))
		print("RENDER ", view[0])
	get_tree().quit()
