extends "res://tests/test_case.gd"
## D-1574: all bots together make at most one route search per physics tick, so searches never pile up into a hitch.


func test_one_search_per_tick() -> void:
	var a := BotBrain.new()
	var b := BotBrain.new()
	await get_tree().physics_frame
	assert_true(a._my_turn_to_search(), "the first bot searches")
	assert_false(b._my_turn_to_search(), "the second waits")
	await get_tree().physics_frame
	assert_true(b._my_turn_to_search(), "and gets the next tick")
	# A bot that always comes last still gets its turn within a few ticks.
	var waited := 0
	for i in 20:
		await get_tree().physics_frame
		a._my_turn_to_search()
		if b._my_turn_to_search():
			break
		waited += 1
	assert_true(waited <= BotBrain.SEARCH_WAIT, "waited %d ticks" % waited)
	a.free()
	b.free()
