extends Node
## Picture of the private room screen (MM-007) for the owner's review, against a fake server.
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path . --resolution 1280x720 \
##     res://tests/tools/room_render.tscn -- --out /tmp/ui [--join]

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://room_ui"))
	DirAccess.make_dir_recursive_absolute(out)
	var api = load("res://tests/unit/test_private_room.gd").FakeApi.new()
	var s := PrivateRoomScreen.new()
	s.api = api
	s.poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	var name := "room_lobby"
	if not args.has("join"):
		await s.create()
		api.room.members.append({"user_id": "c", "username": "kite_07", "team": 0, "owner": false, "here": true})
		api.room.members.append({"user_id": "d", "username": "moth", "team": 2, "owner": false, "here": true})
		api.room.members[1].here = true
		await s.reload()
		name = "room_owner"
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("RENDER ", name)
	get_tree().quit()
