extends Node
## Picture of the Night Market hub (HUB-003) with people in it, for the owner's review. No server needed.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/hub_render.tscn -- --out /tmp/hub [--tier low|medium|high] [--view plaza|lane]

const Cmdline := preload("res://game/core/cmdline.gd")
const NAMES := ["nova", "kite_07", "moth", "raven", "juno", "wren", "ash", "lark", "sable", "echo", "rook", "vandal"]


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://hub"))
	var tier := str(args.get("tier", "medium"))
	var view := str(args.get("view", "plaza"))
	Settings.set_value("graphics", "quality_tier", tier)
	DirAccess.make_dir_recursive_absolute(out)
	var hub := HubScene.new()
	hub.auto_connect = false
	hub.leave_to = ""
	hub.send_event = func(_ev: Dictionary) -> void: pass
	hub.send_packet = func(_p: int, _d: PackedByteArray) -> void: pass
	add_child(hub)
	await get_tree().process_frame
	hub.on_event(1, {"type": "hub_join", "you": 100, "pos": Vector3(0.6, 0, 9.0) if view == "plaza" else Vector3(-2, 0, -12)})
	var roster := [{"id": 100, "name": "me"}]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in NAMES.size():
		roster.append({"id": i + 1, "name": NAMES[i], "user_id": "u%d" % i, "hidden": i == 5,
			"avatar": AvatarRecipe.random(rng).to_code()})
	hub.apply_roster(roster)
	var spots := [Vector3(-2.2, 0, 4.4), Vector3(-0.9, 0, 4.1), Vector3(3.4, 0, 3.6), Vector3(4.4, 0, 2.6), Vector3(-4.6, 0, -1.0),
		Vector3(-3.9, 0, -2.6), Vector3(1.0, 0, -4.4), Vector3(6.5, 0, -6.0), Vector3(-7.5, 0, -9.0), Vector3(2.0, 0, 6.6),
		Vector3(8.5, 0, 3.0), Vector3(-1.5, 0, -14.0)]
	var emotes := ["wave", "laugh", "", "clap", "toast", "", "fire", "", "shrug", "", "thanks", ""]
	var people := []
	for i in NAMES.size():
		var at: Vector3 = spots[i] if view == "plaza" else spots[i] + Vector3(0, 0, -14)
		var face := atan2(-(0.6 - at.x), -(9.0 - at.z)) if i < 2 else float(i) * 1.3
		people.append({"id": i + 1, "pos": HubDistrict.clamp_walkable(at), "yaw": face,
			"flags": HubProtocol.FLAG_SIT if i == 4 else 0, "emote": emotes[i], "line": 1 if i == 0 else (6 if i == 3 else 0)})
	hub.apply_snapshot({"tick": 1, "people": people})
	hub.player.rotation.y = 0.0
	if hub.train:                         # show the local train crossing beyond the arch
		hub.train.time_source = func() -> float: return Train.PERIOD * 2.0 + 140.0 / Train.SPEED
	hub.controller.yaw = 0.0
	for i in 60:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("hub_%s_%s.png" % [view, tier]))
	print("RENDER hub ", view, " ", tier)
	get_tree().quit()
