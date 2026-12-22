extends "res://tests/test_case.gd"
## L-526 (D-1598): this match against your last one: honest numbers, kept on this phone.

const P := "user://test_own_record.cfg"


func _fresh() -> OwnRecord:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P))
	return OwnRecord.open(P)


func _row(kills: int, damage: int, cash := 0) -> Dictionary:
	return {"name": "You", "kills": kills, "downs": kills, "revives": 0, "damage": damage, "cash": cash, "status": "Eliminated",
		"xp": {"total": 0, "extracted": 0, "cash": 0, "eliminations": 0, "revives": 0, "damage": 0}}


func test_the_first_match_has_nothing_to_compare() -> void:
	assert_true(_fresh().add("bots_last_call", _row(2, 300)).is_empty())


func test_best_yet_comes_before_better_than_last_time() -> void:
	var r := _fresh()
	r.add("bots_last_call", _row(3, 300))
	r.add("bots_last_call", _row(1, 100))
	r = OwnRecord.open(P)                                   # the next time the game is opened
	var d := r.add("bots_last_call", _row(2, 310))
	assert_eq(int(d.last.kills), 1)
	assert_eq(d.best_yet, ["damage"], "2 eliminations beats last time, not the best (3)")
	assert_true(str(d.line).contains("310") and str(d.line).contains("300"), str(d.line))


func test_a_worse_match_says_nothing() -> void:
	var r := _fresh()
	r.add("bots_last_call", _row(3, 300))
	var d := r.add("bots_last_call", _row(0, 20))
	assert_eq(d.line, "", "it never scolds")
	assert_eq(d.best_yet, [])
	assert_eq(int(r.kinds.bots_last_call.best.kills), 3, "the best is kept")


func test_online_and_bot_matches_are_kept_apart() -> void:
	var r := _fresh()
	r.add(OwnRecord.kind_of("last_call", false), _row(9, 900))
	assert_true(r.add(OwnRecord.kind_of("last_call", true), _row(1, 90)).is_empty())
	assert_eq(OwnRecord.kind_of("", true), "online_last_call")


func test_a_broken_file_is_no_problem() -> void:
	var f := FileAccess.open(P, FileAccess.WRITE)
	f.store_string("[bots_last_call]\nn=\"x\"\nlast=[1,2]\nbest={\"kills\": \"lots\"}\n[b]\nn=2\nlast=7\nbest={\"kills\": -5}\n")
	f.close()
	var r := OwnRecord.open(P)
	assert_false(r.kinds.has("bots_last_call"))
	assert_eq(int(r.kinds.b.best.kills), 0)
	assert_true(r.add("b", _row(1, 1)).best_yet.has("kills"))


func test_the_results_screen_shows_it() -> void:
	var r := _fresh()
	r.add("bots_last_call", _row(1, 100))
	var mine := _row(4, 90)
	var s := ResultsScreen.new()
	s.against_yourself = r.add("bots_last_call", mine)
	add_child(s)
	s.show_results({"teams": [{"place": 2, "cash": 0, "members": [mine]}]}, "You")
	var said := ""
	for l: Label in s.find_children("*", "Label", true, false):
		said += l.text + "\n"
	assert_true(said.contains(str(s.against_yourself.line)) and str(s.against_yourself.line) != "", said)
	assert_true(said.contains(UiKit.t("Last time %d") % 100), said)
	s.free()
