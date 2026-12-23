extends "res://tests/test_case.gd"
## The case on the phone: the book, the wall, accusing (piece 20). The server is a small fake with the same answers.

const FILE := "user://test_kv_case.json"
var srv := {}
var online := true
var calls: Array = []


func _ask(name_: String, p: Dictionary) -> Dictionary:
	calls.append(name_)
	await get_tree().process_frame
	if not online:
		return {"ok": false, "error": "No connection."}
	match name_:
		"kv_case_board":
			if p.version != srv.board.version:
				return {"ok": false, "error": "Your wall was changed on another phone."}
			srv.board = {"version": p.version + 1, "cards": p.cards, "threads": p.threads}
			return {"ok": true, "data": {"version": srv.board.version}}
		"kv_case_accuse":
			var r := "right" if p.who == "farid" and "c1" in p.proofs else "wrong_person"
			if r == "right":
				srv.state = "solved"
				srv.truth = {"who": "farid", "why": "I was paid."}
			else:
				srv.tries_left -= 1
				if srv.tries_left == 0:
					srv.state = "unsolved"
			return {"ok": true, "data": {"result": r, "state": srv.state, "tries_left": srv.tries_left, "truth": srv.get("truth", {})}}
	return {"ok": true, "data": JSON.parse_string(JSON.stringify(srv))}


func _book(fresh := true) -> KvCaseBook:
	if fresh:
		DirAccess.remove_absolute(FILE)
		online = true
		calls = []
		srv = {"level": 1, "state": "open", "tries_left": 3, "board": {"version": 0, "cards": [], "threads": []},
			"suspects": [{"id": "farid", "name": "Farid"}, {"id": "gopi", "name": "Gopi"}, {"id": "sen", "name": "Dr Sen"}],
			"clues": [{"id": "c0", "sense": "felt", "text": "A key"}, {"id": "c1", "sense": "seen", "text": "A clinic slip: Gopi, both hands wrapped"}, {"id": "c2", "sense": "heard", "text": "A tape"}]}
	var b := KvCaseBook.new()
	b.file = FILE
	b.ask = _ask
	return b


func test_the_wall_is_kept_and_sent() -> void:
	var b := _book()
	assert_true(await b.open())
	b.pin("c1", Vector2(.5, 7))
	b.pin("c9", Vector2.ZERO)
	b.pin("c0", Vector2(.1, .1))
	b.tie("c1", "gopi")
	b.tie("c1", "c0")
	b.tie("c2", "c0")
	assert_eq(b.cards.size(), 2, "only clues you have")
	assert_eq(b.cards.c1, Vector2(.5, 1))
	assert_eq(b.threads, [["c1", "gopi"], ["c1", "c0"]], "no thread from a clue that isn't pinned")
	await b.tick(1.0)
	assert_false("kv_case_board" in calls, "waits until the player stops")
	await b.tick(1.0)
	assert_eq(srv.board.version, 1)
	var again := _book(false)
	await again.open()
	assert_eq(again.cards.size(), 2)
	assert_eq(again.threads.size(), 2)
	b.tie("c0", "c1")
	assert_eq(b.threads.size(), 1, "the same thread again takes it off, from either end")
	b.unpin("c1")
	assert_eq(b.threads, [])


func test_without_a_connection() -> void:
	var b := _book()
	await b.open()
	online = false
	b.pin("c0", Vector2(.3, .3))
	await b.send_wall()
	var later := _book(false)
	assert_false(await later.open())
	assert_eq(later.cards.size(), 1, "the wall is still there")
	assert_eq(later.clues.size(), 3)
	assert_eq(await later.accuse("farid", ["c1", "c0"]), "", "accusing needs the server")
	assert_eq(later.tries_left, 3)
	assert_eq(later.state, "open")
	online = true
	await later.open()
	assert_eq(later.cards.size(), 1, "coming back doesn't lose it")
	await later.send_wall()
	assert_eq(srv.board.cards.size(), 1)


func test_another_phone_was_here() -> void:
	var b := _book()
	await b.open()
	srv.board = {"version": 4, "cards": [{"clue": "c2", "x": .2, "y": .2}], "threads": []}
	b.pin("c0", Vector2(.3, .3))
	await b.send_wall()
	assert_eq(b.cards.keys(), ["c2"])
	assert_eq(srv.board.version, 4, "nothing written over")


func test_threads_sag_only_by_words_you_have_read() -> void:
	var b := _book()
	await b.open()
	for id in ["c0", "c1"]:
		b.pin(id, Vector2(.5, .5))
	assert_false(b.sags(["c1", "gopi"]))
	assert_true(b.sags(["c1", "farid"]), "the slip is about Gopi")
	assert_false(b.sags(["c0", "farid"]), "a clue without a name can belong to anyone")
	assert_false(b.sags(["c0", "c1"]))


func test_few_words_on_a_paper() -> void:
	assert_eq(KvWall.short("Under board 1: a key in a tin"), "Under board 1")
	assert_eq(KvWall.short("The conductor: \"Gopi slept\""), "The conductor")
	assert_eq(KvWall.short("One two three four five six seven"), "One two three four five")
	assert_eq(KvWall.short("A plaster cast cut in two, heel to hip"), "A plaster cast cut")
	assert_eq(KvWall.short("A rent tag with no number"), "A rent tag")
	assert_eq(KvWall.short("The"), "The")
	assert_eq(KvWall.short(""), "")


func test_a_broken_file_or_answer_does_no_harm() -> void:
	var b := _book()
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string("{\"clues\": 7")
	f.close()
	srv = {"nonsense": true}
	await b.open()
	assert_eq(b.state, "")
	assert_false(b.can_accuse("farid", ["c1", "c0"]))


func _on(c: Control) -> void:
	add_child(c)
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.size = Vector2(1600, 720)


func test_the_wall_with_a_finger() -> void:
	var b := _book()
	await b.open()
	var w := KvWall.new(b)
	_on(w)
	var seen := []
	w.accuse_pressed.connect(func(s: String) -> void: seen.append(s))
	assert_eq(w.loose(), ["c0", "c1", "c2"], "new clues lie on the ledge")
	var from := w.rect_of("c1").position + Vector2(20, 100)
	w.finger_down(0, from)
	w.finger_move(0, Vector2(700, 380))
	w.finger_down(1, Vector2(100, 100))
	w.finger_up(0, Vector2(700, 380))
	assert_true(b.cards.has("c1"))
	assert_true(w.rect_of("c1").position.distance_to(Vector2(680, 280)) < 2.0, "it stays where the finger left it: %s" % w.rect_of("c1").position)
	w.finger_down(0, w.nail_of("c1"))
	w.finger_move(0, w.face_pos(1))
	w.finger_up(0, w.face_pos(1))
	assert_eq(b.threads, [["c1", "gopi"]])
	w.finger_down(0, w.rect_of("c1").get_center())
	w.finger_up(0, w.rect_of("c1").get_center())
	assert_eq(w.reading, "c1", "a touch holds it close")
	w.finger_down(0, Vector2(5, 5))
	w.finger_up(0, Vector2(5, 5))
	assert_eq(w.reading, "", "and anywhere puts it back")
	w.finger_down(0, w.face_pos(2))
	w.finger_up(0, w.face_pos(2))
	assert_eq(seen, ["sen"])
	w.finger_down(0, w.rect_of("c1").get_center())
	w.finger_move(0, Vector2(600, 700))
	w.finger_up(0, Vector2(600, 700))
	assert_eq(b.cards, {}, "down on the ledge takes it off the wall")
	w.queue_free()
	for i in 5:
		await get_tree().process_frame
	assert_true("kv_case_board" in calls, "closing the wall sends it")


func _hold(a: KvAccuse, seconds: float) -> void:
	a.finger_down(0, a.seal_rect().get_center())
	for i in roundi(seconds * 30):
		a._process(1.0 / 30)
	a.finger_up(0)
	for i in 6:
		await get_tree().process_frame


func test_accusing() -> void:
	var b := _book()
	await b.open()
	var a := KvAccuse.new(b, "farid")
	_on(a)
	await _hold(a, 2.0)
	assert_eq(a.result, "", "the seal is cold without two proofs")
	a.choose("c0")
	a.choose("c0")
	assert_eq(a.proofs, [])
	for id in ["c0", "c2", "c1"]:
		a.choose(id)
	assert_eq(a.proofs, ["c2", "c1"], "a third takes the oldest one's place")
	await _hold(a, .5)
	assert_false("kv_case_accuse" in calls, "a short touch says nothing")
	await _hold(a, 2.0)
	assert_eq(calls.count("kv_case_accuse"), 1)
	assert_eq(a.result, "right")
	assert_eq(b.truth.why, "I was paid.")
	a.queue_free()


func test_three_wrong_people() -> void:
	var b := _book()
	await b.open()
	for i in 3:
		assert_eq(await b.accuse("gopi", ["c0", "c2"]), "wrong_person")
	assert_eq(b.state, "unsolved")
	assert_eq(await b.accuse("farid", ["c1", "c0"]), "", "it has ended")
	assert_eq(calls.count("kv_case_accuse"), 3)
