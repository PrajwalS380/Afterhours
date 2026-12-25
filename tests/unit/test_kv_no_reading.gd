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


## D-1785 (Confirmed by the owner): during play nothing is written on the screen, unless somebody wants subtitles.
func test_nothing_is_written_on_the_screen() -> void:
	for f in ["kv_say", "kv_screen", "kv_round", "kv_guide"]:
		var t := FileAccess.get_file_as_string("res://game/kv/face/%s.gd" % f)
		assert_false("KvPicture.card" in t or "KvPicture.face" in t, f + " shows a card or a photo")
		for part in t.split("\nfunc "):
			if "draw_string(" in part or ".draw(get_canvas_item()" in part:
				# numbers that somebody switched on in the settings (D-1880) are off for everybody else
				# how many rounds and tins are left is a number, never a word (D-1904)
				var digits := true
				for line in part.split("\n"):
					if "draw_string" in line and not ("str(d.rounds)" in line or "str(d.spare)" in line or "str(n)" in line):
						digits = false
				assert_true(digits and not ".draw(get_canvas_item()" in part or "words_on()" in part or 'KvPrefs.v("fps")' in part or 'KvPrefs.v("ammo")' in part, "%s writes in %s" % [f, part.get_slice("(", 0)])


func test_words_are_off_until_somebody_wants_them() -> void:
	assert_eq([KvPrefs.standard("ammo"), KvPrefs.standard("fps")], ["dots", false])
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
