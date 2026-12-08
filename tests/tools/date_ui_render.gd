extends Node
## Picture of a date with its on-screen controls (DATE-002/005/006) for the owner's review, against a fake server.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/date_ui_render.tscn -- --out /tmp/ui [--spot bonfire] [--challenge escape|cans|lights]

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://date_ui"))
	DirAccess.make_dir_recursive_absolute(out)
	var api = load("res://tests/unit/test_date_challenges.gd").Api.new()
	api.room.state = "live"
	api.room.present.them = true
	var spot := str(args.get("spot", "bonfire"))
	var d := RooftopDate.new()
	d.api = api
	d.date = {"date_id": "d1", "spot": spot, "with": {"user_id": "x", "username": "nova"}}
	d.send_every = 0.0
	d.leave_to = ""
	add_child(d)
	await get_tree().process_frame
	api.them_at = {"x": -1.6, "z": 1.0, "yaw": 0.4, "pose": "stand", "emote": "wave"}
	await d.sync()
	var kind := str(args.get("challenge", "escape"))
	d.toggle_challenges(true)
	await d.challenges.start(kind)
	if kind == "escape":
		d.challenges.add_piece("7")
		d.challenges.add_piece("2")
	for i in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("date_%s_%s.png" % [spot, kind]))
	print("RENDER ", spot, " ", kind)
	get_tree().quit()
