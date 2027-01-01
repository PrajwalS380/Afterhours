extends "res://tests/test_case.gd"
## Graphics lives as long as the game. A lambda joined to one of its signals stays when its node is gone and then calls into
## nothing ("Lambda capture at index 0 was freed", phone build 460). A node's own method goes with the node.

func test_nobody_joins_a_lambda_to_graphics() -> void:
	var found: Array[String] = []
	var seen := _look("res://game", found)
	assert_true(seen > 200, "looked through the game: %d scripts" % seen)
	assert_eq(found, [] as Array[String], "these would call into nothing")


func _look(dir: String, found: Array[String]) -> int:
	var n := 0
	var bad := RegEx.create_from_string("\\bGraphics\\.\\w+\\.connect\\(func")
	for d in DirAccess.get_directories_at(dir):
		n += _look(dir + "/" + d, found)
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			n += 1
			for line in FileAccess.get_file_as_string(dir + "/" + f).split("\n"):
				if bad.search(line):
					found.append(f + ": " + line.strip_edges())
	return n
