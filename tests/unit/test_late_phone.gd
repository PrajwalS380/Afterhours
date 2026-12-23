extends "res://tests/test_case.gd"
## A phone that lost ticks gets its steering back (build 421).


func _packet(last: int) -> Array:
	var out := []
	for k in 3:
		var c := InputCommand.new()
		c.tick = last - 2 + k
		out.append(c)
	return out


func test_one_late_packet_changes_nothing() -> void:
	var l := LatePhone.new()
	assert_eq(l.after(_packet(98), 100), 100)
	for i in 20:
		assert_eq(l.after(_packet(101 + i), 100 + i), 100 + i, "on time")
		assert_eq(l.after(_packet(100 + i), 101 + i), 101 + i, "one slow packet in between")


## The server repeats the last command each tick; the phone is ten ticks behind and stays so.
func test_a_phone_that_stays_behind_is_heard_again() -> void:
	var l := LatePhone.new()
	var ack := 100
	var phone := 90
	var used := 0
	var first := -1
	for i in 60:
		phone += 1
		var from := l.after(_packet(phone), ack)
		if phone > from:                     # it's used
			ack = from + 1
			used += 1
			first = i if first < 0 else first
		else:
			ack += 1                          # stood in for
	assert_true(first >= 0 and first <= LatePhone.PATIENCE, "after a fifth of a second")
	assert_true(used > 50, "and from then on every command counts: %d" % used)
