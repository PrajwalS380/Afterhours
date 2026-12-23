extends "res://tests/test_case.gd"
## The night in Hindi (D-1732): every line a case can hold has a translation, with its names, days and hands inside.


func _in_hindi(what: Callable) -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("hi")
	what.call()
	TranslationServer.set_locale(before)


func _english_left(text: String) -> bool:
	return RegEx.create_from_string("[A-Za-z{}]").search(text) != null


func test_every_line_of_the_practice_cases_is_hindi() -> void:
	_in_hindi(func() -> void:
		var left := {}
		for c: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://game/kv/case/practice.json")):
			var lines := [c.truth.why]
			lines.append_array((c.clues as Array).map(func(q: Dictionary) -> String: return q.text))
			lines.append_array((c.suspects as Array).map(func(s: Dictionary) -> String: return s.name))
			for l: String in lines:
				if _english_left(KvTongue.say(l)):
					left[l] = KvTongue.say(l)
		assert_eq(left, {}, "no English is left"))


func test_every_piece_is_hindi_and_keeps_its_open_places() -> void:
	_in_hindi(func() -> void:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KvTongue.FILE))
		for piece: String in d.lines:
			var hi := String(TranslationServer.translate(piece))
			assert_true(hi != piece, "translated: " + piece)
			for name: String in d.words:
				assert_eq(hi.count("{%s}" % name), piece.count("{%s}" % name), "%s in: %s" % [name, piece])
		for name: String in d.words:
			for word: String in d.words[name]:
				assert_false(_english_left(String(TranslationServer.translate(word))), "translated: " + word))


func test_what_people_say_is_hindi() -> void:
	_in_hindi(func() -> void:
		for id: String in KvLanePeople.SAYS:
			for l: String in KvLanePeople.SAYS[id]:
				assert_false(_english_left(KvTongue.say(l)), "translated: " + l))


func test_the_right_words_go_in() -> void:
	_in_hindi(func() -> void:
		var l := KvTongue.say("A clinic slip from that Tuesday: Mrs D'Souza, both hands wrapped, two weeks")
		assert_true("मिसेज़ डिसूज़ा" in l and "उस मंगलवार" in l, l)
		assert_true("14" in KvTongue.say("Under board 14: a key in a tin of buttons. Someone climbed three floors to put it there at 3:16, with bare fingers, humming"))
		assert_true("दाएँ" in KvTongue.say("A lever mark on the edge a right hand would use"))
		assert_eq(KvTongue.say("A line nobody knows"), "A line nobody knows")
		assert_eq(KvTongue.say(""), ""))


func test_english_stays_as_it_is() -> void:
	var before := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_eq(KvTongue.say("Baba Kale"), "Baba Kale")
	TranslationServer.set_locale(before)
