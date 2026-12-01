extends "res://tests/test_case.gd"
## Slow Reveal + number sharing (B-13 client) against a fake server.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var level := 2
	var mine := 2

	func reveal_get(_w: String) -> Dictionary:
		var out := {"level": level, "mine": mine, "theirs_waiting": false, "first_name": "Asha",
			"unlocked": {"numbers": level >= 5}}
		if level == 2 and mine == 2:
			out.capped_by = "verification"
		if level >= 5:
			out.numbers_asked = true
		return {"ok": true, "data": out}

	func reveal_set(w: String, l: int) -> Dictionary:
		calls.append(["set", w, l])
		var pending := l > level
		mine = l
		if not pending:
			level = l
		return {"ok": true, "data": {"ok": true, "level": level, "mine": mine, "pending": pending}}

	func identity_set(n: String) -> Dictionary:
		calls.append(["first", n])
		return {"ok": true, "data": {"ok": true}}

	func numbers_respond(w: String, a: bool) -> Dictionary:
		calls.append(["respond", w, a])
		return {"ok": true, "data": {"ok": true}}

	func numbers_share(w: String, n: String, c: bool) -> Dictionary:
		calls.append(["share", w, n, c])
		return {"ok": true, "data": {"ok": true}}


func _screen(api: FakeApi) -> RevealScreen:
	var s := RevealScreen.new()
	s.api = api
	s.other_id = NOVA
	s.other_name = "nova"
	add_child(s)
	await get_tree().process_frame
	return s


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_raise_asks_lower_is_instant() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	assert_true(_labels(s).has("You share Level 2: First name and voice calls"))
	assert_true(_labels(s).has("Their first name: Asha"))
	assert_true(_labels(s).has(RevealScreen.CAPS.verification))
	await s.set_level(3)
	assert_eq(s._message.text, "Asked nova — it applies when they agree.")
	assert_true(_labels(s).has("You asked for Level 3 — waiting for nova."))
	await s.set_level(1)
	assert_eq(s._message.text, "Saved.")
	assert_true(_labels(s).has("You share Level 1: Avatar, username and chat"))
	await s.save_first_name("  Ravi ")
	assert_eq(api.calls.back(), ["first", "Ravi"])
	s.free()


func test_numbers_need_the_cant_take_back_tick() -> void:
	var api := FakeApi.new()
	api.level = 5
	api.mine = 5
	var s := await _screen(api)
	assert_true(_labels(s).has("nova asked to swap numbers."))
	await s.respond_numbers(true)
	await s.share_number("+91 98765 43210", false)
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "share"), "nothing sent without the tick")
	await s.share_number(" +91 98765 43210 ", true)
	assert_eq(api.calls.back(), ["share", NOVA, "+91 98765 43210", true])
	s.free()
