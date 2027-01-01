extends "res://tests/test_case.gd"
## What a bad line may cost (AD-6, LB-11). The whole thing with real phones: tests/robot/bad_line.sh.

## Others stand still while nothing is heard, and nobody is ever shown an earlier moment again.
func test_the_picture_of_others_never_goes_back() -> void:
	var show_ := 0.0
	var latest := 6
	for i in 60:
		latest += 1
		show_ = KvLink.show_next(show_, latest)
	assert_near(latest - show_, KvLink.LATE - 1.0, 1.1, "0.2 s behind")
	var was := show_
	for i in 60:                                 # two seconds without a word
		show_ = KvLink.show_next(show_, latest)
		assert_true(show_ >= was, "%f after %f" % [show_, was])
		was = show_
	assert_near(show_, latest + 2.0, 0.01, "waits just past the last news")
	latest += 60
	show_ = KvLink.show_next(show_, latest)
	assert_near(show_, latest - KvLink.LATE, 0.01, "and is there again at once")
	assert_near(KvLink.show_next(5000.0, 3), 3 - KvLink.LATE, 0.01, "another server counts from the beginning")


func test_steps_the_server_never_confirmed_are_all_sent_again() -> void:
	var l := KvLink.new()
	var go := func(tick: int) -> Array:
		var c := InputCommand.new()
		c.tick = tick
		return l._to_send(c).map(func(x: InputCommand) -> int: return x.tick)
	for i in range(1, 11):
		var sent: Array = go.call(i)
		assert_true(sent.size() <= KvLink.AGAIN and sent[-1] == i, "%s while all is well" % [sent])
		l._confirmed(i)
	for i in range(11, 41):
		go.call(i)
	assert_eq(go.call(41), range(22, 42), "silent: everything that may still count")
	assert_eq(KvLink.ALL_AGAIN, KvGuest.QUEUE, "no more than the server lets wait")
	l._confirmed(40)
	assert_eq(go.call(42), [40, 41, 42])
	l.free()


## "I work at this lid" came late because the line was silent: the time it was silent counts, and not a tick more.
func test_work_begun_while_the_line_was_silent_counts() -> void:
	var g := KvGuest.new()
	g.gap_from = 1000                            # silent from here on; their phone had sent its step 500 then
	g.gap_ack = 500
	assert_eq(g.began(503, 1024), 1003, "three ticks into the silence")
	assert_eq(g.began(503, 1100), 1100, "a silence long over proves nothing")
	assert_eq(g.began(499, 1024), 1024, "begun before the silence: then the word would have come")
	assert_eq(g.began(501, 1080), 1020, "two seconds are the most")
	assert_eq(g.began(9000, 1024), 1024, "nobody begins in the future")
	assert_eq(g.began(0, 1024), 1024)
	g.gap_from = -1000
	assert_eq(g.began(503, 1024), 1024, "a good line: from when the word came")
	g.free()
