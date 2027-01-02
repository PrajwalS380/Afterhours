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
	assert_eq(go.call(41), range(42 - KvLink.ALL_AGAIN, 42), "silent: everything that may still count")
	assert_eq(KvLink.ALL_AGAIN, KvGuest.QUEUE, "no more than the server lets wait")
	l._confirmed(12)                             # an answer from before the silence: the others are still missing
	assert_eq(go.call(42).size(), KvLink.ALL_AGAIN)
	l._confirmed(41)
	assert_eq(go.call(43), [41, 42, 43])
	l.free()


## "I work at this lid" came late because the line was silent: the time it was silent counts, and not a tick more.
func test_work_begun_while_the_line_was_silent_counts() -> void:
	var g := KvGuest.new()
	g.gap_from = 1000                            # silent from here on; their phone had sent its step 500 then
	g.gap_ack = 500
	assert_eq(g.began(503, 1024), 1003, "three ticks into the silence")
	assert_eq(g.began(503, 1110), 1050, "the word itself was lost three times: it still counts, two seconds at the most")
	assert_eq(g.began(503, 1200), 1200, "a silence long over proves nothing")
	assert_eq(g.began(499, 1024), 1024, "begun before the silence: then the word would have come")
	assert_eq(g.began(501, 1080), 1020, "two seconds are the most")
	assert_eq(g.began(503, 1093, 92), 1003, "a heavy lid takes three: then three")
	assert_eq(g.began(9000, 1024), 1024, "nobody begins in the future")
	assert_eq(g.began(0, 1024), 1024)
	g.gap_from = -1000
	assert_eq(g.began(503, 1024), 1024, "a good line: from when the word came")
	g.free()


## On a silent line the stick counts less and less, then no step is made: nothing that would be thrown back.
func test_you_stand_when_the_line_is_silent() -> void:
	var l := KvLink.new()
	l.on = true
	l._silent = 100
	assert_eq(l.stick(), 1.0, "nothing heard yet: the first step makes the server speak")
	l.latest = 50
	l._silent = 8
	assert_eq(l.stick(), 1.0, "a tremble is no silence")
	l._silent = 14
	assert_near(l.stick(), 0.5, 0.01)
	l._silent = KvLink.STOPS
	assert_eq(l.stick(), 0.0)
	assert_true(KvLink.STOPS < KvGuest.QUEUE, "the server can make up every step that was made")
	l.on = false
	assert_eq(l.stick(), 1.0, "without a line you play your own night")
	l.free()


func test_no_step_is_made_when_the_stick_counts_nothing() -> void:
	var w := KvWalker.new()
	add_child(w)
	w.set_physics_process(false)
	w.drive = func(c: InputCommand) -> void: c.move = Vector2(0, 1)
	var sent: Array = []
	w.commanded.connect(func(c: InputCommand) -> void: sent.append([c.tick, c.move.length()]))
	w._physics_process(1.0 / 30.0)
	w.stick = func() -> float: return 0.5
	w._physics_process(1.0 / 30.0)
	w.stick = func() -> float: return 0.0
	var at := w.body.global_position
	for i in 5:
		w._physics_process(1.0 / 30.0)
	assert_eq(w.body.global_position, at)
	w.stick = Callable()
	w._physics_process(1.0 / 30.0)
	assert_eq(sent.map(func(x: Array) -> int: return x[0]), [1, 2, 3], "and the server misses none")
	assert_near(sent[1][1], 0.5, 0.02)
	w.queue_free()
	await get_tree().process_frame


## The line is back, and somebody went on meanwhile: they glide there, and no step of it is a leap (AD-6, 11).
func test_others_glide_and_never_leap() -> void:
	for way: float in [0.9, 2.5, 9.5]:
		var slip := Vector3(way, 0, 0)
		var s := 0.0
		while slip.length() > 0.05 and s < 5.0:
			var was := slip
			slip = KvPeer.glided(slip, 1.0 / 30.0)
			assert_true(was.distance_to(slip) <= KvPeer.GLIDES_MS / 30.0 + 0.001, "%.2f m in a tick" % was.distance_to(slip))
			s += 1.0 / 30.0
		assert_true(s < 0.5 + way / KvPeer.GLIDES_MS, "%.1f m are made up in %.1f s" % [way, s])
