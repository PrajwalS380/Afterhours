extends "res://tests/test_case.gd"
## The Insider on the phone (DR-064, D-1123): the Notes app and its quick-hide, the copy at the planning table,
## meeting points, counter-intel and the accusation vote, against a fake city.


class FakeCity:
	var calls: Array = []
	var status := "none"
	var tasks: Array = []
	func insider_offer(_w: String) -> Dictionary:
		calls.append("offer")
		if status != "none":
			return {"ok": true, "data": {"offer": null, "status": status}}
		return {"ok": true, "data": {"status": "none", "offer": {"id": "o1", "handler": "Vik of the Tanners", "faction": "rival",
			"ask": "Copy your crew's plan for me. Quietly.", "pay": 800, "risk": "Every copy can leave a trace (15–40 %)."}}}
	func insider_answer(_w: String, id: String, a: String) -> Dictionary:
		calls.append("answer %s %s" % [id, a])
		status = "insider" if a == "accept" else ("double" if a == "tell_crew" else "none")
		tasks = [{"id": "plan:p1", "kind": "plan", "text": "Open the planning table and copy tonight's plan (hold COPY for 3 seconds)."},
			{"id": "war:w1", "kind": "war_target", "text": "Send your crew's war target through the notes app."}]
		return {"ok": true, "data": {"status": status}}
	func insider_tasks(_w: String) -> Dictionary:
		return {"ok": true, "data": {"status": status, "tasks": tasks if status != "none" else [], "leaks_left_week": 3, "handler": "Vik of the Tanners"}}
	func insider_quit(_w: String) -> Dictionary:
		status = "none"
		return {"ok": true, "data": {"status": "none"}}
	func info_copy(_w: String, kind: String) -> Dictionary:
		calls.append("copy " + kind)
		tasks = tasks.filter(func(t: Dictionary) -> bool: return t.kind != kind)
		return {"ok": true, "data": {"traced": kind == "plan", "paid": 800, "leaks_left_week": 2}}
	func crew_plan_get() -> Dictionary:
		return {"ok": true, "data": {"my_role": "officer", "plan": {"id": "p1", "target": "job", "status": "pinned",
			"start_at": int(Time.get_unix_time_from_system() * 1000.0) + 3600000, "slots": [], "by": {"username": "boss"}}, "targets": ["job"]}}
	func plan_variant_get(_w: String) -> Dictionary:
		calls.append("variant")
		return {"ok": true, "data": {"meet": {"place": "the old mill gate", "minutes_before": 15}}}
	func accuse_get(_w: String) -> Dictionary:
		return {"ok": true, "data": {"accusation": {"id": "a1", "accused": {"username": "rook"}, "evidence": ["l1", "view:1"],
			"voted": 1, "eligible": 3, "can_vote": true, "my_vote": "", "statement": "Not me.", "i_am_accused": false}}}
	func accuse_vote(_w: String, v: String) -> Dictionary:
		calls.append("vote " + v)
		return {"ok": true, "data": {}}
	func accuse_result(_w: String) -> Dictionary:
		return {"ok": true, "data": {}}
	func insider_board(_w: String) -> Dictionary:
		var now := int(Time.get_unix_time_from_system() * 1000.0)
		return {"ok": true, "data": {"marks_left_week": 2, "canaries_left_week": 1,
			"leaks": [{"id": "l1", "kind": "plan", "how": "marked_plan", "meet": {"place": "the old mill gate", "minutes_before": 15},
				"source": {"user_id": "u3", "username": "rook"}}, {"id": "l2", "kind": "war_target", "how": "", "source": null}],
			"views": [{"user": {"user_id": "u3", "username": "rook"}, "at": now - 120000}, {"user": {"user_id": "u4", "username": "jay"}, "at": now - 60000}],
			"trust": [{"user": {"user_id": "u3", "username": "rook"}, "trust": 22}, {"user": {"user_id": "u4", "username": "jay"}, "trust": 70}]}}
	func insider_mark_plan(_w: String) -> Dictionary:
		calls.append("mark")
		return {"ok": true, "data": {"marked": true}}
	func insider_canary(_w: String, who: String) -> Dictionary:
		calls.append("canary " + who)
		return {"ok": true, "data": {"ok": true}}
	func accuse_open(_w: String, who: String, ev: Array) -> Dictionary:
		calls.append("accuse %s %s" % [who, ",".join(ev)])
		return {"ok": true, "data": {}}


func test_the_notes_app_is_a_notepad_until_a_handler_calls() -> void:
	var n := NotesApp.new()
	var fake := FakeCity.new()
	n.api = fake
	n.world_id = "kalapur"
	add_child(n)
	for i in 3:
		await get_tree().process_frame
	assert_true(n.find_child("Pad", true, false) != null, "the disguise: a plain notepad")
	var offer := n.find_child("Offer", true, false)
	assert_true(offer != null, "the offer sits under Drafts")
	(n.find_child("Answer_accept", true, false) as Button).pressed.emit()
	for i in 3:
		await get_tree().process_frame
	assert_eq(fake.calls.slice(0, 2), ["offer", "answer o1 accept"])
	assert_true(n.find_child("Task_plan", true, false) != null)
	(n.find_child("SendWarTarget", true, false) as Button).pressed.emit()
	for i in 3:
		await get_tree().process_frame
	assert_true(fake.calls.has("copy war_target"))
	assert_true(n.find_child("Task_war_target", true, false) == null, "done")
	assert_true(NotesApp.copy_line({"paid": 800, "traced": true}).contains("trace"))
	n.queue_free()


func test_quick_hide_is_instant_and_leaves_nothing_secret() -> void:
	var n := NotesApp.new()
	var fake := FakeCity.new()
	fake.status = "insider"
	fake.tasks = [{"kind": "plan", "text": "Copy the plan."}]
	n.api = fake
	n.world_id = "kalapur"
	add_child(n)
	for i in 3:
		await get_tree().process_frame
	assert_true(n.find_child("Task_plan", true, false) != null)
	var closed := []
	n.closed.connect(func() -> void: closed.append(true))
	var drag := InputEventScreenDrag.new()
	drag.velocity = Vector2(0, 2600)
	var t0 := Time.get_ticks_usec()
	n._gui_input(drag)
	var took_ms := (Time.get_ticks_usec() - t0) / 1000.0
	assert_false(n.visible, "a fast swipe down hides it")
	assert_true(took_ms < 200.0, "AC1: under 200 ms (%.2f ms)" % took_ms)
	assert_eq(n.find_child("Drafts", true, false).get_child_count(), 0, "the secret part is gone in the same frame")
	assert_eq(closed.size(), 1)
	n.visible = true
	var two := InputEventScreenTouch.new()
	two.pressed = true
	two.index = 1
	n._gui_input(two)
	assert_false(n.visible, "a two-finger tap hides it too")
	n.queue_free()


func test_the_planning_table_shows_my_meeting_point_and_the_insider_copies() -> void:
	var t := PlanningTableScreen.new()
	var fake := FakeCity.new()
	fake.status = "insider"
	fake.tasks = [{"id": "plan:p1", "kind": "plan", "text": "Copy."}]
	t.api = fake
	t.world_id = "kalapur"
	add_child(t)
	for i in 4:
		await get_tree().process_frame
	assert_true(fake.calls.has("variant"), "opening the table is logged")
	assert_eq((t.find_child("Meet", true, false) as Label).text, "Meet at the old mill gate, 15 min before the start.")
	assert_true(t.find_child("Copy", true, false) != null)
	assert_true(t.find_child("Accusation", true, false) != null, "the open vote is on the table")
	assert_true(t.find_child("CounterIntelButton", true, false) != null, "officers get counter-intel")
	t.copy_hold(1.0)
	t.copy_hold(1.0)
	assert_false(fake.calls.has("copy plan"), "not before 3 s")
	t.copy_hold(1.1)
	for i in 4:
		await get_tree().process_frame
	assert_true(fake.calls.has("copy plan"))
	assert_true(t.find_child("Copy", true, false) == null, "the task is done")
	(t.find_child("Vote_guilty", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("vote guilty"))
	t.queue_free()


func test_a_member_without_tasks_never_sees_a_copy_button() -> void:
	var t := PlanningTableScreen.new()
	var fake := FakeCity.new()
	t.api = fake
	t.world_id = "kalapur"
	add_child(t)
	for i in 4:
		await get_tree().process_frame
	assert_true(t.find_child("Copy", true, false) == null)
	assert_true(t.find_child("Meet", true, false) != null, "everyone sees their own meeting point")
	t.queue_free()


func test_counter_intel_reads_leaks_sets_traps_and_accuses_with_evidence() -> void:
	var c := CounterIntelScreen.new()
	var fake := FakeCity.new()
	c.api = fake
	c.world_id = "kalapur"
	add_child(c)
	for i in 4:
		await get_tree().process_frame
	var l0 := (c.find_child("Leak_0", true, false) as Label).text
	assert_true(l0.contains("old mill gate") and l0.contains("shown only to rook"), l0)
	assert_true((c.find_child("Leak_1", true, false) as Label).text.contains("Compare meeting points"))
	(c.find_child("MarkPlan", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("mark"))
	(c.find_child("Canary_jay", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("canary u4"))
	var opts := CounterIntelScreen.evidence_options(fake.insider_board("").data, "u3")
	assert_eq(opts.size(), 3, "two leaks and rook's own plan-board visit")
	c.accusation = {}
	c._render()
	c.suspect = "u3"
	c.evidence.assign(["l1", str(opts[2][0])])
	await c.accuse()
	assert_eq(fake.calls.back(), "accuse u3 l1,%s" % str(opts[2][0]))
	assert_true(AccusationCard.headline({"i_am_accused": true}).contains("you"))
	c.queue_free()


func test_offers_can_be_switched_off_in_settings() -> void:
	var s := SettingsPanel.new()
	add_child(s)
	await get_tree().process_frame
	var cb := s.find_child("HandlerOffers", true, false) as CheckButton
	assert_true(cb != null, "AC8: a switch in Settings")
	s.queue_free()
