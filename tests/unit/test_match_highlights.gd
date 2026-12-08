extends "res://tests/test_case.gd"
## PRO-006: shared matches in the Memory Book carry a highlight.


func test_highlights_in_words() -> void:
	assert_eq(MemoryBookScreen.highlight_text("won"), "★ Won it together")
	assert_eq(MemoryBookScreen.highlight_text("revived_each_other"), "★ Picked each other up")
	assert_eq(MemoryBookScreen.highlight_text("unknown"), "", "unknown kinds are left out")
	var m := {"placement": 1, "teams": 6, "extracted": {"me": true, "them": true}, "highlight": "won"}
	assert_eq(MemoryBookScreen.match_text(m), "#1 of 6 · both got out  ·  ★ Won it together")
	m.erase("highlight")
	assert_eq(MemoryBookScreen.match_text(m), "#1 of 6 · both got out", "no highlight, no extra text")
