extends "res://tests/test_case.gd"
## Every word of KAALVANSH has its Hindi (AD-4), with the same numbers in the same order, also those that stand in no code.


func _po(path: String) -> Array:             # [[where, msgid, msgstr]]
	var out := []
	var at := ""
	var id := ""
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("#:"):
			at = line
		elif line.begins_with("msgid \""):
			id = line.trim_prefix("msgid \"").trim_suffix("\"")
		elif line.begins_with("msgstr \"") and id != "":
			out.append([at, id, line.trim_prefix("msgstr \"").trim_suffix("\"")])
	return out


func _holes(s: String) -> Array:
	var r := RegEx.create_from_string("%[ds]|\\{\\w+\\}")
	return r.search_all(s).map(func(m: RegExMatch) -> String: return m.get_string())


func test_no_word_of_the_game_is_left_in_english() -> void:
	var hindi := {}
	for q: Array in _po("res://translations/hi.po"):
		hindi[q[1]] = q[2]
	var n := 0
	for q: Array in _po("res://translations/afterhours.pot"):
		if "game/kv/" not in q[0]:
			continue
		n += 1
		var h := str(hindi.get(q[1], ""))
		assert_true(h != "", "no Hindi: " + str(q[1]))
		var a := _holes(q[1])
		var b := _holes(h)
		if str(q[1]).contains("{"):          # named: may stand in another order
			a.sort()
			b.sort()
		assert_eq(b, a, str(q[1]))
	assert_true(n > 600, "%d words" % n)


func test_islands_and_the_server_speak_hindi_too() -> void:
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var names := KvWords.islands()
	var said := KvWords.server()
	for i in range(1, 760):
		assert_true(str(KvSurvive.of_level(i).land) in names, str(KvSurvive.of_level(i).land))
	TranslationServer.set_locale("hi")
	for s: String in names + said:
		assert_true(KvWords.of(s) != s, s)
	assert_eq(KvWords.of(""), "")
	assert_eq(KvWords.of("Nobody has written this down."), "Nobody has written this down.")
	TranslationServer.set_locale(was)


## Read from the server's own code, so that a new sentence there can't reach a phone in English only.
func test_every_answer_of_a_room_is_written_down() -> void:
	var known := KvWords.server()
	var q := RegEx.create_from_string("\"([A-Z][^\"]*[.!])\"")
	var n := 0
	for path: String in ["res://server/src/rooms.ts", "res://server/src/rooms_kv.ts"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if "socError(" not in line and "socRateLimit(" not in line or "LAST CALL" in line:      # the old modes have pages of their own
				continue
			for m in q.search_all(line):
				n += 1
				assert_true(m.get_string(1) in known, "the server says it, KvWords doesn't know it: " + m.get_string(1))
	assert_true(n > 30, "%d answers" % n)
