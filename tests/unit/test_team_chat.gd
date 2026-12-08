extends "res://tests/test_case.gd"
## PHN-003 (D-111): free team chat is off unless switched on, limited to 120 characters, and a message that can't be
## checked is never sent.


func test_say_only_when_switched_on_and_within_limits() -> void:
	assert_eq(ServerMatch.clean_say({"type": "say", "text": "go left"}, false), {}, "off by default")
	assert_eq(ServerMatch.clean_say({"type": "say", "text": "  go left  "}, true), {"type": "say", "text": "go left"})
	assert_eq(ServerMatch.clean_say({"type": "say", "text": "x".repeat(121)}, true), {}, "over 120 characters")
	assert_eq(ServerMatch.clean_say({"type": "say", "text": "   "}, true), {})
	assert_eq(ServerMatch.clean_say({"type": "say", "text": 42}, true), {}, "not text")


func test_free_text_is_never_a_quick_chat_event() -> void:
	assert_eq(ServerMatch.clean_team_event({"type": "chat", "text": "hello there stranger"}), {}, "quick chat stays presets only")


func test_chat_report_carries_tickets_and_the_partners_last_lines() -> void:
	var heard := ["a", "b", "c", "d", "e", "x".repeat(300)]
	var p := ServerMatch.report_chat_payload("tok", "me.sig", "mate.sig", "harassment", heard)
	assert_eq(p.token, "tok")
	assert_eq(p.reporter, "me.sig")
	assert_eq(p.target, "mate.sig")
	assert_eq(p.category, "harassment")
	assert_eq(p.texts.size(), ServerMatch.REPORT_KEEP, "only the last few lines")
	assert_eq(p.texts[0], "b")
	assert_eq(str(p.texts[-1]).length(), ServerMatch.TEAM_TEXT_MAX, "each line cut to the chat limit")
	assert_true(not "cheating" in ServerMatch.REPORT_CATEGORIES, "chat reasons only")
