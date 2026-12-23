extends "res://tests/test_case.gd"
## Answers around the thumb.


func _round(what: Array) -> KvRound:
	var r := KvRound.new()
	add_child(r)
	r.set_anchors_preset(Control.PRESET_TOP_LEFT)
	r.size = Vector2(1600, 720)
	r.open(what, 4.0)
	return r


func test_every_answer_can_be_reached_and_none_overlap() -> void:
	for mirrored in [false, true]:
		for what: Array in [KvHoldup.ANSWERS, KvHoldup.ASKS, ["take", "search", "let_go"]]:
			var r := _round(what)
			r.mirrored = mirrored
			for i in what.size():
				var p := r.place(i)
				var m := KvRound.R * 720.0
				assert_true(p.x > m and p.x < 1600 - m and p.y > m and p.y < 720 - m, "%s inside the screen: %s" % [what[i], p])
				assert_true(KvSigns.LINES.has(what[i]) and KvSigns.word(what[i]) != "", what[i] + " has a sign and a word")
				for j in i:
					assert_true(p.distance_to(r.place(j)) > 2.3 * m, "%s and %s apart" % [what[i], what[j]])
			r.free()


func test_tap_chooses_slide_doesnt() -> void:
	var r := _round(KvHoldup.ANSWERS)
	var got := []
	r.chosen.connect(func(id: String) -> void: got.append(id))
	r.finger_up(3, r.place(0))
	assert_true(got.is_empty(), "a finger from before chooses nothing")
	r.finger_down(1, r.place(1))
	r.finger_up(1, Vector2(200, 200))
	assert_true(got.is_empty() and r.is_open(), "slid off: still thinking")
	r.finger_down(1, r.place(2))
	r.finger_up(1, r.place(2), true)
	assert_true(got.is_empty(), "a phone call isn't an answer")
	r.finger_down(1, r.place(2))
	r.finger_up(1, r.place(2))
	assert_eq(got, ["stall"], "a real tap")
	assert_true(not r.is_open(), "once")
	r.free()


func test_time_runs_out_once() -> void:
	var r := _round(KvHoldup.ASKS)
	var n := [0]
	r.ran_out.connect(func() -> void: n[0] += 1)
	r._process(3.9)
	assert_eq(n[0], 0, "not yet")
	r._process(0.2)
	r._process(9.0)
	assert_eq(n[0], 1, "once")
	r.free()
