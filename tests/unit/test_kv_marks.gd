extends "res://tests/test_case.gd"
## K-03: the seven shared contracts are read and checked, and marks can be asked for by distance.

const House := preload("res://tests/kv/marks_house.gd")
const SEAT := {"kind": "seat", "id": "N4/seat/1", "height": 0.45, "what": "seat"}


func _says(problems: PackedStringArray, words: String) -> void:
	assert_true(not problems.is_empty() and words in "\n".join(problems), "should say '%s', said: %s" % [words, problems])


func _with(base: Dictionary, change: Dictionary) -> Dictionary:
	var d := base.duplicate()
	d.merge(change, true)
	return d


func test_the_copies_are_the_same_as_the_contracts() -> void:
	for c: String in KvContracts.FILES:
		var f := "%d_%s.json" % [KvContracts.FILES[c], c]
		assert_true(FileAccess.get_file_as_string(KvContracts.DIR + f) == FileAccess.get_file_as_string("res://docs/kaalvansh/contracts/" + f),
			"%s differs: copy docs/kaalvansh/contracts/%s to game/kv/contracts/ again" % [f, f])


func test_all_seven_files_are_well_formed() -> void:
	for c: String in KvContracts.FILES:
		assert_eq(KvContracts.check_file(c, KvContracts.file(c)), PackedStringArray(), c)


func test_a_broken_file_is_refused() -> void:
	var data := KvContracts.file("marks").duplicate(true)
	data.kinds.door.width.erase("unit")
	_says(KvContracts.check_file("marks", data), "marks.kinds.door.width: the unit is missing.")
	data = KvContracts.file("light").duplicate(true)
	data.lamp.lumen.type = "number"
	_says(KvContracts.check_file("light", data), "'number' is not a known type")
	data = KvContracts.file("marks").duplicate(true)
	data.kinds.seat.height.erase("max")
	_says(KvContracts.check_file("marks", data), "a lowest and a highest value")


func test_a_wrong_mark_is_refused_with_a_clear_sentence() -> void:
	assert_eq(KvContracts.check_mark(SEAT), PackedStringArray())
	_says(KvContracts.check_mark(_with(SEAT, {"kind": "chair"})), "'chair' is not a kind of mark. The kinds are: door, hold")
	_says(KvContracts.check_mark(_with(SEAT, {"colour": "red"})), "N4/seat/1: there is no field 'colour'. The fields are: height, what.")
	_says(KvContracts.check_mark({"kind": "seat", "id": "N4/seat/1", "what": "bed"}), "'height' is missing (in m).")
	_says(KvContracts.check_mark(_with(SEAT, {"height": 45})), "'height' is 45 m. Allowed is 0.2 to 1.1.")
	_says(KvContracts.check_mark(_with(SEAT, {"height": "45 cm"})), "must be a number in m, not '45 cm'")
	_says(KvContracts.check_mark(_with(SEAT, {"height": NAN})), "must be a real number")
	_says(KvContracts.check_mark(_with(SEAT, {"what": "sofa"})), "Allowed are: seat, bed, counter, lean")
	_says(KvContracts.check_mark(_with(SEAT, {"id": "seat one"})), "the id must be house/kind/number")
	_says(KvContracts.check_mark(_with(SEAT, {"id": "N4/door/1"})), "the id says 'door', but the mark is a seat")
	_says(KvContracts.check_mark({}), "is not a kind of mark")


func test_a_default_may_be_left_out_but_nothing_else() -> void:
	var door := {"kind": "door", "id": "N4/door/1", "width": 0.8, "height": 2.0, "hinge": "left", "opens": "in", "to": "lane", "surface": "wood"}
	assert_eq(KvContracts.check_mark(door), PackedStringArray(), "lock and noise have a default")
	_says(KvContracts.check_mark(_with(door, {"lock": 2.5})), "must be a whole number")
	assert_eq(KvContracts.check_mark(_with(door, {"lock": 2.0})), PackedStringArray(), "JSON gives whole numbers as 2.0")


func test_the_example_house_holds_all_twelve_kinds() -> void:
	var marks := KvMarks.from_json(House.marks())
	assert_eq(marks.problems, PackedStringArray())
	var kinds := {}
	for m in marks.all:
		kinds[m.data.kind] = true
	assert_eq(kinds.size(), 12)
	assert_eq(KvContracts.kinds().size(), 12)
	assert_eq(KvContracts.check_marks(marks.all.map(func(m: KvMarks.Mark) -> Dictionary: return m.data), {"N4": "enter"}), PackedStringArray())


func test_a_house_without_enough_marks_is_refused() -> void:
	var two: Array = [SEAT, SEAT]
	var said := KvContracts.check_marks(two, {"N4": "enter", "N5": "front", "N6": "open"})
	_says(said, "N4/seat/1: this id is used twice.")
	_says(said, "N4: it has 0 of 'spot' and needs at least 6.")
	_says(said, "N4: it has 0 of 'ways_out' and needs at least 2.")
	_says(said, "N5: it has 0 of 'way_past' and needs at least 1.")
	_says(said, "N6: a house is 'enter' or 'front', not 'open'.")


func test_all_spots_within_ten_metres() -> void:
	# 3,000 marks spread over the lane: the quick answer is the same as looking at every mark
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var marks := KvMarks.new()
	for i in 3000:
		var p := Vector3(rng.randf_range(-10, 130), rng.randf_range(-1, 18), rng.randf_range(-20, 20))
		var data := _with(SEAT, {"id": "L/seat/%d" % (i + 1)}) if i % 3 else {"kind": "rope", "id": "L/rope/%d" % (i + 1), "strength": 100}
		assert_true(marks.add(data, Transform3D(Basis.IDENTITY, p)))
	for ask: Array in [[Vector3(60, 3, 0), 10.0, "rope"], [Vector3(0.0, 0.0, 0.0), 8.0, "seat"], [Vector3(24, 3, -8), 25.0, ""], [Vector3(60, 0, 0), 900.0, "rope"], [Vector3(500, 0, 0), 10.0, ""]]:
		var got := marks.near(ask[0], ask[1], ask[2])
		var want := marks.all.filter(func(m: KvMarks.Mark) -> bool:
			return m.at.origin.distance_to(ask[0]) <= ask[1] and (ask[2] == "" or m.data.kind == ask[2])).size()
		assert_eq(got.size(), want, str(ask))
		for i in range(1, got.size()):
			assert_true(got[i - 1].away <= got[i].away, "nearest first")


func test_marks_are_read_from_the_nodes_of_a_place() -> void:
	var lane := Node3D.new()
	var house := Node3D.new()
	house.position = Vector3(27, 3.6, 0)
	house.rotation.y = PI * 0.5
	lane.add_child(house)
	house.add_child(KvMarks.node(SEAT, Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))))
	house.add_child(KvMarks.node({"kind": "seat", "id": "N4/seat/2", "height": 9, "what": "seat"}, Transform3D.IDENTITY))
	var bare := Node3D.new()
	bare.name = "Bare"
	bare.add_to_group(KvMarks.GROUP)
	lane.add_child(bare)
	for inside in [false, true]:          # both before and after the place is part of the game
		if inside:
			add_child(lane)
		var marks := KvMarks.read(lane)
		assert_eq(marks.all.size(), 1)
		assert_true(marks.by_id("N4/seat/1").at.origin.is_equal_approx(Vector3(27, 3.6, -1)), "turned and moved with its house")
		assert_eq(marks.problems.size(), 2)
		_says(marks.problems, "'height' is 9 m")
		_says(marks.problems, "Bare: it is in the group kv_mark but carries no mark.")
	lane.queue_free()


func test_a_mark_faces_out_of_the_wall() -> void:
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(3, 1, -2)]:
		assert_true((-KvMarks.facing(d).z).is_equal_approx(d.normalized()), str(d))
	var bad := KvMarks.from_json([{"at": [1, 2], "mark": SEAT}, 5])
	assert_eq(bad.problems.size(), 2)


func test_lamps_things_rooms_and_weather() -> void:
	var lamp := {"id": "N3/lamp/2", "group": "house", "kelvin": 1900, "lumen": 12, "reach": 6.0, "shadow": true, "reason": "Farid doesn't trust the wire", "meter": ""}
	assert_eq(KvContracts.check_lamp(lamp), PackedStringArray(), "an oil lamp has no meter")
	_says(KvContracts.check_lamp(_with(lamp, {"reason": ""})), "'reason' is empty")
	_says(KvContracts.check_lamp(_with(lamp, {"kelvin": 300})), "Allowed is 1500 to 9000")
	var cup := {"mass": 0.12, "size": [0.06, 0.09, 0.06], "grips": [{"at": [0, 0.04, 0.03], "out": [0, 0, 1]}], "form": "cup", "surface": "glass", "drop_db": 62, "belongs": "N3", "takeable": true, "wet": false}
	assert_eq(KvContracts.check_thing("glass", cup), PackedStringArray())
	_says(KvContracts.check_thing("glass", _with(cup, {"grips": []})), "it has 0 grips")
	_says(KvContracts.check_thing("glass", _with(cup, {"size": [0.06, 0, 0.06]})), "must be larger than 0")
	var room := {"volume": 40.0, "hard": 0.4, "height": 2.85, "openings": [{"width": 0.9, "height": 1.2, "to": "lane", "shut": false}]}
	assert_eq(KvContracts.check_room("3-A", room), PackedStringArray())
	_says(KvContracts.check_room("3-A", _with(room, {"openings": [{"width": 1}]})), "opening 1 needs width, height, to and shut")
	_says(KvContracts.check_weather({"rain": 2}), "'rain' is 2. Allowed is 0 to 1.")


func test_every_kind_has_a_shape() -> void:
	var marks := KvMarks.from_json(House.marks())
	var show := KvMarksShow.make(marks)
	assert_eq(show.get_child_count(), marks.all.size() * 3, "a shape, a direction and a name each")
	show.free()
	show = KvMarksShow.make(marks, ["spot"], false)
	assert_eq(show.get_child_count(), 12, "six spots")
	show.free()
	for k: String in KvContracts.kinds():
		assert_true(KvMarksShow.COLOURS.has(k), k)
