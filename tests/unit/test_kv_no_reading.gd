extends "res://tests/test_case.gd"
## D-1761 (Confirmed by the owner): nobody has to read to play on. Everything a case or a person says has a picture.


func test_every_piece_has_a_picture() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KvTongue.FILE))
	assert_eq(d.lines.size(), d.pics.size())
	for c: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(KvPractice.FILE)):
		for q: Dictionary in c.clues:
			var p := KvPicture.of(q.text, q.sense)
			assert_true(p.kind != "", "known: " + q.text)
			assert_true(p.signs.all(func(s: String) -> bool: return KvSigns.LINES.has(s)), "drawn: %s %s" % [q.text, p.signs])
			var named: Array = c.suspects.filter(func(s: Dictionary) -> bool: return s.name in q.text)
			if not named.is_empty():
				assert_eq(p.who, named[0].id, "the photo of the one it names")
			if not q.clears.is_empty():              # a clue that clears somebody shows why
				assert_true(p.breaks in KvPicture.START or p.signs[0] in ["hand_left", "hand_right"], q.text)
		assert_true(KvPicture.of(c.truth.why).kind.begins_with("motive/"), c.truth.why)
	for q: Dictionary in KvLanePeople.ALL:
		assert_true(KvPicture.photo(q.id) != null, "a photo of " + q.name)
		assert_true(KvSigns.LINES.has("item_" + q.id), "what they lose: " + q.name)


## Every line in the game's own code comes with its signs.
func test_no_line_without_signs() -> void:
	var n := 0
	for dir: String in ["res://game/kv/case/", "res://game/kv/play/"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var no := 0
			for l in FileAccess.get_file_as_string(dir + f).split("\n"):
				no += 1
				if not "say.line(" in l or 'say.line("", "")' in l:
					continue
				n += 1
				assert_true("[\"" in l or "book.suspects.map" in l or ".signs)" in l or "_family()" in l, "%s:%d says something without a picture" % [f, no])
	assert_true(n > 30, "looked at %d lines" % n)
	var find := RegEx.create_from_string("\\[(\"[a-z_/\", ]+\")\\]\\)")
	for f in ["case/kv_case_night.gd", "play/kv_chase.gd", "play/kv_night.gd", "play/kv_wake.gd", "play/kv_doorway.gd", "play/kv_corner.gd", "play/kv_offers.gd"]:
		for l in FileAccess.get_file_as_string("res://game/kv/" + f).split("\n"):
			if "say.line(" in l and find.search(l):
				for s: String in JSON.parse_string("[" + find.search(l).get_string(1) + "]"):
					assert_true(KvSigns.LINES.has(s), "%s: no sign called %s" % [f, s])


func test_words_are_off_until_somebody_wants_them() -> void:
	assert_false(bool(Settings.DEFAULTS["accessibility"]["kv_words"]))
	assert_true(KvSay.seconds("a very long sentence that nobody will ever see on the screen") < 3.0, "a look, not a read")


## Your own thread darkens a face and says why, also when you're wrong about what it means.
func test_a_thread_shows_why_not() -> void:
	var b := KvCaseBook.new()
	b.file = "user://test_kv_no_reading.json"
	b.state = "open"
	b.suspects = [{"id": "gopi", "name": "Gopi"}, {"id": "farid", "name": "Farid"}]
	b.clues = [{"id": "c1", "sense": "seen", "text": "The operator's slip from that Tuesday: Gopi, line 2, from 3:10 to 3:21"}]
	b.pin("c1", Vector2(.5, .5))
	var w := KvWall.new(b)
	assert_eq(w.cleared_by("gopi"), "")
	b.tie("c1", "gopi")
	assert_eq(w.cleared_by("gopi"), "telephone")
	b.tie("c1", "farid")
	assert_eq(w.cleared_by("farid"), "", "it isn't about Farid")
	w.free()
