extends "res://tests/test_case.gd"
## Who carries the note falls asleep at the fire. A patient hand takes it, a clumsy one wakes him.


func _asleep() -> KvNight:
	KvWake.wanted = false
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_sleeper.json"
	get_tree().root.add_child(n)
	await get_tree().physics_frame
	await get_tree().physics_frame
	n.sleeper.set_process(false)
	n.fire.set_process(false)
	n.minute = 3.0
	n.folk.minute = 3.0
	n.fire.here = true
	n.fire.met = true
	n.fire._t = KvFire.READY_S
	if n.case.carrier in ["", "farid"]:
		n.case.carrier = "javed"
		n.case.carried = n.case.where.keys()[0] if n.case.carried == "" else n.case.carried
	n.walker.place(Vector3(23.1, 3.05, -11.9), 0.0)
	n.sleeper._process(0.1)
	return n


func _walk_in(n: KvNight) -> void:
	n.folk.again(n.sleeper.who)               # only the clock runs here, not his legs
	for i in 80:
		n.minute += 0.01
		n.folk.minute = n.minute
		n.sleeper._process(0.1)


func test_a_patient_hand_takes_the_note() -> void:
	await get_tree().process_frame
	var n: KvNight = await _asleep()
	var s := n.sleeper
	assert_eq(s.state, "", "not before your tea")
	n.fire.drunk = true
	n.fire._t = KvSleeper.COMES_S + 0.1
	s._process(0.1)
	assert_eq(s.state, "comes")
	var id := s.who
	assert_eq(id, n.case.carrier)
	var r: KvResident = n.folk.people[id]
	assert_true(r.where(n.minute).at.distance_to(KvSleeper.WAY[0]) < 0.5, "out of the alley, not through a wall")
	_walk_in(n)
	assert_true(r.where(n.minute).at.distance_to(KvSleeper.WAY[-1]) < 0.01)
	assert_eq(s.state, "sleeps")
	assert_eq(s.options()[0].verb, "take")
	s._t = 0.5
	assert_true(s.deep())
	var had := n.case.book.clues.size()
	n.fire._chosen({"id": "sleeper"})
	assert_true(s.taken)
	assert_eq(n.case.book.clues.size(), had + 1, "the note is a clue")
	assert_eq(n.case.carrier, "")
	assert_true(s.options().is_empty())
	s._t = KvSleeper.DEEP_S + 0.5
	s._process(0.1)
	assert_eq(s.state, "sleeps", "he hasn't noticed")
	n.walker.body.global_position = Vector3(50, 5, 0)
	s._process(0.1)
	assert_true(s.state == "" and r._away.is_empty(), "the timetable has him again")
	n.free()


func test_a_clumsy_hand_wakes_him_and_he_leaves() -> void:
	await get_tree().process_frame
	var n: KvNight = await _asleep()
	var s := n.sleeper
	n.fire.drunk = true
	n.fire._t = KvSleeper.COMES_S + 0.1
	s._process(0.1)
	_walk_in(n)
	assert_eq(s.state, "sleeps")
	var hand := n.walker.screen.hand
	hand._down = true
	hand._locked = {"id": "sleeper"}
	s._t = KvSleeper.DEEP_S + 0.6
	s._process(0.01)
	hand._down = false
	hand._locked = {}
	assert_eq(s.state, "awake")
	assert_eq(n.case._busy_with, s.who, "he asks what you want")
	n.case._choose("let_go")
	for i in 60:
		s._process(0.1)
	assert_eq(s.state, "leaves")
	assert_true(n.case.carrier == s.who, "with his note: you can still find him")
	n.minute += 1.0
	s._process(0.1)
	assert_eq(s.state, "")
	s._process(0.1)
	assert_eq(s.state, "", "once a night")
	n.free()
