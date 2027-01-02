extends "res://tests/test_case.gd"
## Sure messages wait while a phone stands still, and until the line is known again (LB-6).


func test_waits_while_they_build_and_until_the_line_is_known() -> void:
	var h := LineHold.new()
	h.wait(PackedByteArray([1]))
	assert_true(h.holds(50000, false), "they still build, however long")
	h.moves(60000)
	h.moves(61000)                           # only the first step counts
	assert_true(h.holds(60100, false), "the late answers aren't in yet")
	assert_true(h.holds(61000, true), "ENet still believes in a slow line")
	assert_true(not h.holds(61000, false), "it knows better: out with them")
	assert_true(not h.holds(63000, true), "a line that really is slow waits no longer than 3 s")
	h.wait(PackedByteArray([2]))
	h.stands(70000)
	assert_true(h.holds(90000, false), "still once more")
	assert_eq(h.take(), [PackedByteArray([1]), PackedByteArray([2])] as Array[PackedByteArray], "all of them, in order")
	assert_eq(h.take().size(), 0, "and once")


## Back after a lost line, with the night still standing: nothing was late, so nothing waits.
func test_who_did_not_stand_still_waits_for_nothing() -> void:
	var h := LineHold.new(5000)
	assert_true(h.holds(5200, false), "their first step isn't here yet")
	h.moves(5300)
	assert_true(not h.holds(5300, true), "and now it is")
