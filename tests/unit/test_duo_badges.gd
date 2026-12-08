extends "res://tests/test_case.gd"
## TRU-004: duo milestones and cosmetic duo badges in the Memory Book (only the pair can open it).


class Api:
	extends RefCounted

	func memory_book(with_user: String) -> Dictionary:
		return {"ok": true, "data": {"with": {"user_id": with_user, "username": "nova"}, "since": 1796000000000,
			"chemistry": {"percent": 55, "matches": 12, "extractions": 9}, "matches": [],
			"badges": ["duo_wins_1", "duo_matches_10", "duo_chemistry_50"],
			"entries": [{"type": "wins_together", "at": 1796100000000, "data": {"count": 1}}]}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_badge_and_entry_words() -> void:
	assert_eq(MemoryBookScreen.duo_badge_text("duo_wins_1"), "First Win")
	assert_eq(MemoryBookScreen.duo_badge_text("duo_wins_5"), "5 Wins")
	assert_eq(MemoryBookScreen.duo_badge_text("duo_chemistry_50"), "50% Chemistry")
	assert_eq(MemoryBookScreen.duo_badge_text("duo_extractions_1"), "First Extraction")
	assert_eq(MemoryBookScreen.duo_badge_text("duo_matches_25"), "25 Matches")
	assert_eq(MemoryBookScreen.entry_text({"type": "wins_together", "data": {"count": 1}}), "First win together")
	assert_eq(MemoryBookScreen.entry_text({"type": "wins_together", "data": {"count": 10}}), "10 wins together")


func test_duo_badges_shown_in_the_book() -> void:
	var s := MemoryBookScreen.new()
	s.api = Api.new()
	s.other_id = "11111111-1111-1111-1111-111111111111"
	s.other_name = "nova"
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.has("★ First Win") and labels.has("★ 10 Matches") and labels.has("★ 50% Chemistry"), str(labels))
	assert_true(labels.any(func(l: String) -> bool: return l.ends_with("First win together")), "AC2: the milestone entry")
	s.free()
