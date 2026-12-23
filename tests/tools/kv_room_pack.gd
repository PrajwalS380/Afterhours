extends "res://tests/tools/kv_things_pack.gd"
## Packs your room (K-13): python3 tools/kv/room/make.py --out /tmp/room, then
## godot --headless --path . res://tests/tools/kv_room_pack.tscn -- --in /tmp/room


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var from: String = args[args.find("--in") + 1]
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/room.json"))
	DirAccess.make_dir_recursive_absolute(KvRoom.DIR + "shapes")
	for n: String in told.pieces:
		var path := KvRoom.DIR + "shapes/" + n + ".res"
		if ResourceSaver.save(_shape(from + "/" + n, n), path, ResourceSaver.FLAG_COMPRESS) != OK:
			push_error("not saved: " + path)
		print("ROOM %s %d triangles, %d KB" % [n, told.pieces[n], FileAccess.get_file_as_bytes(path).size() / 1024])
	FileAccess.open(KvRoom.DIR + "room.json", FileAccess.WRITE).store_string(JSON.stringify(told, "", false))
	get_tree().quit()
