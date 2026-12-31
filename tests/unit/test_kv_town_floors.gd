extends "res://tests/test_case.gd"
## Computer players on the upper floors of the big island's streets (O-4, K-55).


func test_every_upper_room_has_a_way_up_and_down() -> void:
	var t: Dictionary = KvTowns.all()[1]
	var street: Vector3 = t.at * Vector3(8.5, 0.0, 3.75)
	assert_eq(KvTownFloors.up(street), "", "the street is no upper floor")
	var all: Array = KvTownFloors.spots("crates").filter(func(w: Transform3D) -> bool: return t.rect.has_point(Vector2(w.origin.x, w.origin.z)))
	assert_true(all.size() > 8, "%d places for crates upstairs" % all.size())
	for w: Transform3D in all:
		var to: Vector3 = w * Vector3(0, 0, 0.9)
		assert_true(KvTownFloors.up(to) != "", "it is upstairs")
		var b := KvTownFloors.between(street, to)
		assert_true(b.has("up") and b.up.size() > 2 and b.down.is_empty(), "a way up to %s" % to)
		assert_true(absf(b.up[0].y - street.y) < 0.4, "it begins in the street or a room beside it")
		for i in range(1, b.up.size()):
			var step: Vector3 = b.up[i] - b.up[i - 1]
			assert_true(absf(step.y) < 0.4 or Vector2(step.x, step.z).length() > absf(step.y) * 0.9, "no jump between floors")
		var back := KvTownFloors.between(to, street)
		assert_true(back.down.size() > 2 and absf(back.down[-1].y - street.y) < 0.4, "and down again")


func test_from_room_to_room_nobody_goes_down() -> void:
	var one := []
	for w: Transform3D in KvTownFloors.spots("crates"):
		if KvTownFloors.up(w.origin) == "T1M":
			one.append(w * Vector3(0, 0, 0.9))
	var b := KvTownFloors.between(one[0], one[1])
	assert_true(b.down.is_empty() and b.up.size() > 1)


func test_a_window_to_watch_from() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var t: Dictionary = KvTowns.all()[0]
	for i in 10:
		var w := KvTownFloors.window(t.at * Vector3(8.5, 0, 3.75), rng)
		assert_true(KvTownFloors.up(w[0]) != "", "it is upstairs")
		assert_true(absf(w[1].y) < 0.01 and absf(w[1].length() - 1.0) < 0.05, "and one looks level out of it")
	assert_eq(KvTownFloors.window(Vector3(50, 2, 0), rng), [], "there are none in the lane")
