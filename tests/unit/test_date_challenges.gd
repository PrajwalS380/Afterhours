extends "res://tests/test_case.gd"
## DATE-005 (D-1064): duo date challenges in the date scene — picking one, the escape room's split clues and answer
## pad, the tin-can run, lights out with only my half pressable, Quit always on screen, and the Memory Book line.


class Api:
	extends "res://tests/unit/test_rooftop_date.gd".Api
	var acts: Array = []

	func date_challenge_start(id: String, kind: String) -> Dictionary:
		acts.append(["start", kind])
		var ch := {"id": "c1", "kind": kind, "state": "on", "score": 0, "mine": "a"}
		match kind:
			"escape":
				ch.merge({"stage": 0, "stages": 3, "title": "The padlock on the cash box", "hint": "Four digits.",
					"clues": ["The 1st digit is 3 + 4.", "The 3rd digit is 1 + 1."], "wrong": 0})
			"cans":
				ch.merge({"seed": 42, "count": 20, "my_hits": null, "their_hits": null})
			"lights":
				ch.merge({"grid": [1, 0, 0, 1, 0, 1, 1, 0, 0, 0, 0, 0, 1, 0, 0, 1], "cols": [0, 1], "moves": 0})
		room["challenge"] = ch
		return {"ok": true, "data": room.duplicate(true)}

	func date_challenge_act(id: String, act: Dictionary) -> Dictionary:
		acts.append(["act", act])
		var ch: Dictionary = room.challenge
		if act.has("hits"):
			ch.my_hits = act.hits
		if act.has("cell"):
			ch.moves += 1
		if act.has("answer"):
			ch.stage += 1
		return {"ok": true, "data": room.duplicate(true)}

	func date_challenge_quit(id: String) -> Dictionary:
		acts.append(["quit"])
		room.challenge.state = "quit"
		return {"ok": true, "data": room.duplicate(true)}


func _open(api: Api) -> RooftopDate:
	var d := RooftopDate.new()
	d.api = api
	d.date = api.dates[0]
	d.send_every = 0.0
	d.leave_to = ""
	add_child(d)
	await get_tree().physics_frame
	await get_tree().process_frame
	return d


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(c: Node) -> bool:
		return not c.is_queued_for_deletion() and c.is_visible_in_tree()).map(func(c: Button) -> String: return c.text)


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(c: Node) -> bool:
		return not c.is_queued_for_deletion() and c.is_visible_in_tree()).map(func(c: Label) -> String: return c.text)


func test_menu_then_escape_room() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	d.toggle_challenges(true)
	await get_tree().process_frame
	var b := _buttons(d.challenges)
	assert_true(b.has("Escape room for two") and b.has("Tin cans") and b.has("Lights out together"), str(b))
	await d.challenges.start("escape")
	await get_tree().process_frame
	assert_true(_labels(d.challenges).has("• The 1st digit is 3 + 4."), "my clues")
	assert_true(_buttons(d.challenges).has("Quit"), "Quit always there (AC3)")
	assert_true(_buttons(d).has("End date"), "and End date")
	for p in ["7", "2", "2", "9"]:
		d.challenges.add_piece(p)
	d.challenges.add_piece("5")
	assert_eq(d.challenges.entry.size(), 4, "four pieces at most")
	await d.challenges.try_answer()
	assert_eq(api.acts[-1], ["act", {"answer": "7229"}])
	await get_tree().process_frame
	assert_true(_labels(d.challenges).any(func(l: String) -> bool: return l.begins_with("Lock 2 of 3")))
	d.challenges.add_piece("moon")
	d.challenges.add_piece("star")
	d.challenges.add_piece("fish")
	d.challenges.add_piece("key")
	await d.challenges.try_answer()
	assert_eq(api.acts[-1], ["act", {"answer": "moon,star,fish,key"}], "symbols go comma-separated")
	await d.challenges.act_quit()
	await get_tree().process_frame
	assert_eq(api.acts[-1], ["quit"])
	assert_true(_labels(d.challenges).has("Challenge stopped. No problem — pick another any time."))
	d.free()


func test_tin_cans_run() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	d.toggle_challenges(true)
	await d.challenges.start("cans")
	await get_tree().process_frame
	var game := d.challenges.play_cans()
	await get_tree().process_frame
	assert_eq(CansGame.plan(42), CansGame.plan(42), "the same cans for both of you")
	assert_eq(game.spots.size(), CansGame.COUNT)
	game.hit(0)
	game.hit(0)
	game.hit(5)
	assert_eq(game.hits, 2, "a can only counts once")
	game.finish()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(api.acts[-1], ["act", {"hits": 2}])
	assert_true(_labels(d.challenges).any(func(l: String) -> bool: return l.begins_with("You: 2 · nova: still to play")), str(_labels(d.challenges)))
	d.free()


func test_lights_only_my_half() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	d.toggle_challenges(true)
	await d.challenges.start("lights")
	await get_tree().process_frame
	var mine := d.challenges.find_child("Light1", true, false) as Button
	var theirs := d.challenges.find_child("Light2", true, false) as Button
	assert_false(mine.disabled)
	assert_true(theirs.disabled, "their side")
	await d.challenges.press(1)
	assert_eq(api.acts[-1], ["act", {"cell": 1}])
	d.free()


func test_partner_starts_one_and_it_opens() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	assert_false(d.challenges.visible)
	api.room["challenge"] = {"id": "c9", "kind": "lights", "state": "on", "score": 0, "grid": [], "cols": [2, 3], "moves": 0}
	await d.sync()
	assert_true(d.challenges.visible, "you see what your partner started")
	d.free()


func test_memory_book_line() -> void:
	assert_eq(MemoryBookScreen.entry_text({"type": "challenge", "data": {"kind": "escape", "score": 280}}),
		"Escape room for two: 280 points together")
