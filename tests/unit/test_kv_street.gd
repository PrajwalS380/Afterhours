extends "res://tests/test_case.gd"
## The proof street (K-55): its files are there and small, its houses stop what they show, its stairs can be climbed.

const DIR := "res://game/kv/world/street/"


func test_every_piece_is_there_and_small() -> void:
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "looks/street.json"))
	assert_true(told.files.size() > 30, "rooms and sides are apart")
	for f: String in told.files:
		var p := DIR + "looks/" + f + ".res"
		assert_true(ResourceLoader.exists(p), f)
		assert_true(FileAccess.get_file_as_bytes(p).size() <= 204800, f + " is under 200 KB")
	for n: String in KvStreet.LAYERS:
		for kind: String in ["_colour", "_form"]:
			assert_true(ResourceLoader.exists(DIR + "pictures/" + n + kind + ".webp"), n + kind)


func test_every_surface_says_where_it_is_from() -> void:
	var said := FileAccess.get_file_as_string("res://docs/kaalvansh/sources.md")
	if said.is_empty():                                  # docs aren't in an export
		return
	assert_eq(said.count("The proof street (K-55)"), KvStreet.LAYERS.size(), "one line for each photographed surface")
	assert_eq(said.count("Photographed surface"), said.count("CC0: free for any use"), "all are free")


func test_the_street_builds_and_changes_its_hour() -> void:
	var s := KvStreet.new()
	add_child(s)
	var n := 0
	for m: MeshInstance3D in s.parts.values():
		n += (m.mesh.surface_get_array_index_len(0)) / 3
		assert_true(m.layers == KvStreet.HOUSES, "lamps for people leave the houses alone")
	assert_true(n > 100000 and n < 340000, "%d triangles in all" % n)
	for h: String in KvStreet.HOURS:
		s.hour(h)
		assert_eq(s.look.get_shader_parameter("wet"), KvStreet.HOURS[h].wet, h)
	assert_true(s.lamps.size() > 8, "lamps")
	s.queue_free()
	await get_tree().process_frame


func test_both_houses_stand_on_both_sides() -> void:
	var a := 0
	var b := 0
	for q: Array in KvStreet.blocks():
		assert_true(q[1].x > 0.0 and q[1].y > 0.0 and q[1].z > 0.0, "a block has a size")
		if q[0].z < 0.0:
			a += 1
		elif q[0].z > KvStreet.WIDE:
			b += 1
	assert_true(a > 100 and b > 60, "%d and %d blocks" % [a, b])
	assert_eq(KvStreet.eyes(Vector3(5, 1.6, 3.7)), 1.0, "the street is bright")
	assert_true(KvStreet.eyes(Vector3(5, 1.6, -9)) > 1.5, "a hall is dim: eyes open")


## A person who follows the stairs of both houses gets to the top without a step higher than 0.5 m.
func test_stairs_go_up_in_small_steps() -> void:
	for id: String in ["merchant", "works"]:
		var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json"))
		var tops := []
		for b: Dictionary in q.boxes:
			if b.name in ["step", "landing", "floor"]:
				tops.append(float(b.y1))
		tops.sort()
		var last := 0.0
		for y: float in tops:
			assert_true(y - last < 0.5, "%s: from %.2f to %.2f" % [id, last, y])
			last = maxf(last, y)
