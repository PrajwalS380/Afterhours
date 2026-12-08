extends "res://tests/test_case.gd"
## Night Shift (FUT-001, D-1078): the round clock and the between-rounds screen.


class FakeApi:
	extends RefCounted
	var state := "playing"
	var picks_sent := []
	var left := false
	func _view() -> Dictionary:
		return {"id": "s1", "round": 2, "rounds": 5, "state": state, "partner": {"user_id": "u2", "username": "nova"},
			"match": {"host": "h", "port": 1, "token": "tok2", "cert": "", "ticket": "t", "duo": "d", "mode": "night_shift"} if state == "playing" else null,
			"picks": [{"round": 1, "partner": {"user_id": "u3", "username": "rook"}, "picked": null}],
			"mutual": [{"user_id": "u3", "username": "rook"}] if picks_sent.has(1) else []}
	func ns_find() -> Dictionary:
		return {"ok": true, "data": {"session": _view()}}
	func ns_get() -> Dictionary:
		return {"ok": true, "data": {"session": _view()}}
	func ns_pick(round: int, yes: bool) -> Dictionary:
		picks_sent.append(round)
		return {"ok": true, "data": {"ok": true, "mutual": yes}}
	func ns_leave() -> Dictionary:
		left = true
		return {"ok": true, "data": {"ok": true}}


func test_round_clock_starts_late_without_announcement_spam() -> void:
	var rules := LastCallRules.new()
	add_child(rules)
	var bodies: Array[PlayerBody] = []
	rules.start(7, bodies, null)
	var said := []
	rules.announced.connect(func(text: String, _k: String) -> void: said.append(text))
	rules.skip_to(LastCallConfig.NIGHT_SHIFT_START)
	assert_eq(rules.time, LastCallConfig.NIGHT_SHIFT_START)
	var due := LastCallConfig.POWER_CUT_TIMES.filter(func(t: float) -> bool: return t <= LastCallConfig.NIGHT_SHIFT_START).size()
	assert_eq(rules.cut_sectors.size(), due, "earlier power cuts already happened")
	rules._power_cuts()
	assert_true(said.all(func(t: String) -> bool: return not t.contains("gone dark")), "no burst of old announcements")
	assert_near(LastCallConfig.NIGHT_SHIFT_END - LastCallConfig.NIGHT_SHIFT_START, 240.0, 0.1, "a 4-minute round")
	rules.queue_free()


func test_screen_joins_the_round_and_picks_privately() -> void:
	var s := NightShiftScreen.new()
	s.poll_every = 0.0
	s.api = FakeApi.new()
	var joined := []
	s.join.connect(func(m: Dictionary) -> void: joined.append(m))
	add_child(s)
	await get_tree().process_frame
	assert_eq(joined.size(), 1, "the round's match is handed to the menu to join")
	assert_true(NightShiftScreen.open_on_menu, "after the round, the menu comes back here")
	assert_true((s.find_child("Status", true, false) as Label).text.contains("nova"))
	await s.poll()
	assert_eq(joined.size(), 1, "the same round is never joined twice")
	var yes := s.find_child("Pick_1_yes", true, false) as Button
	assert_true(yes != null, "a private pick for last round's partner")
	yes.pressed.emit()
	for i in 3:
		await get_tree().process_frame
	assert_true((s.api as FakeApi).picks_sent.has(1))
	var texts := s.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.any(func(t: String) -> bool: return t.contains("rook")), "mutual pick shown")
	s.leave()
	assert_true((s.api as FakeApi).left)
	assert_false(NightShiftScreen.open_on_menu)
	s.queue_free()
	await get_tree().process_frame
