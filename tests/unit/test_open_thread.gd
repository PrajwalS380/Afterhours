extends "res://tests/test_case.gd"
## L-523 (D-1602): one unfinished thing after a match, only when it is true.

const P := "user://test_thread_rivals.cfg"


func _rivals() -> Rivals:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P))
	return Rivals.open(P)


func test_nothing_open_says_nothing() -> void:
	assert_eq(OpenThread.pick([], null, [], {}), "")
	assert_eq(OpenThread.pick([], _rivals(), [], {"last": {"kills": 0}, "best": {"kills": 1}}), "")


func test_a_case_with_clues_comes_first() -> void:
	var r := _rivals()
	r.lost_to("Raven (bot)", "Docks", "Kestrel AR")
	var t := OpenThread.pick([{"status": "done", "synced": ["a"], "pending": []}, {"status": "open", "synced": ["a"], "pending": ["b"]}], r, [], {})
	assert_true(t.contains("2"), t)
	assert_true(OpenThread.pick([{"status": "open", "synced": [], "pending": []}], r, [], {}).contains("Raven"), "a case without clues is not a thread")


func test_a_rival_already_named_is_not_repeated() -> void:
	var r := _rivals()
	r.lost_to("Raven (bot)", "Docks", "Kestrel AR")
	assert_eq(OpenThread.pick([], r, ["Raven"], {}), "")
	assert_true(OpenThread.pick([], r, ["", "Kite"], {}).contains("Raven"))
	r.beat("Raven (bot)")
	assert_eq(OpenThread.pick([], r, [], {}), "", "settled is settled")


func test_close_to_your_best() -> void:
	assert_true(OpenThread.pick([], null, [], {"last": {"damage": 560}, "best": {"damage": 600}}).contains("600"))
	assert_eq(OpenThread.pick([], null, [], {"last": {"damage": 300}, "best": {"damage": 600}}), "", "far off is not close")
	assert_eq(OpenThread.pick([], null, [], {"last": {"damage": 600}, "best": {"damage": 600}}), "", "you did it")
