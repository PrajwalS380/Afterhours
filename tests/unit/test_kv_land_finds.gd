extends "res://tests/test_case.gd"
## Coats, places to wake and crates on the big island's open land (chapter 70).


func test_enough_and_everywhere() -> void:
	var f := KvLandFinds.the()
	assert_between(f.wakes.size(), 24, 90, "places to wake")
	assert_true(f.coats.size() >= f.wakes.size(), "a coat for each")
	assert_between(f.crates.size(), 14, 120, "places for crates")
	var quarters := {}
	for w in f.wakes:
		quarters[Vector2i(floori((w.x + 36) / 213.4), floori((w.y + 320) / 213.4))] = true
	assert_true(quarters.size() >= 6, "in %d of nine parts" % quarters.size())


func test_everybody_finds_a_coat_and_a_street() -> void:
	var was := KvGroundPlan.wanted
	KvGroundPlan.wanted = true
	var g := KvGround.at_level(6)
	var f := KvLandFinds.the()
	var land := KvGroundPlan.the()
	assert_true(g.wakes.size() % 5 != 0, "the night counts round in fives: %d" % g.wakes.size())
	for i in f.wakes.size():
		var w := f.wakes[i]
		var c := Vector2(f.coats[i][1], f.coats[i][2])
		assert_true(w.distance_to(c) < 17.0, "its coat is near")
		assert_true(absf(land.level(w.x, -w.y) - land.level(c.x, -c.y)) < 3.0, "and not far up: %s" % w)
		var on := g.way(w, Vector2(50, 0))
		assert_true(on.size() > 2 and on[-1].distance_to(Vector2(50, 0)) < 1.0, "a way to the lane from %s" % w)
	KvGroundPlan.wanted = was
