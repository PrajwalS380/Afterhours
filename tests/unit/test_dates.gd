extends "res://tests/test_case.gd"
## Dates (B-14 client): invites, the date room with cards, and End date (plain / block / report).

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var dates: Array = [{"date_id": "d1", "with": {"user_id": NOVA, "username": "nova"}, "spot": "rooftop", "at": 0, "status": "scheduled"}]

	func date_list() -> Dictionary:
		return {"ok": true, "data": {"dates": dates, "invites": [
			{"invite_id": "i1", "from": {"user_id": NOVA, "username": "nova"}, "spot": "rooftop", "at": 0, "expires_at": 0}]}}

	func date_respond(id: String, accept: bool) -> Dictionary:
		calls.append(["respond", id, accept])
		return {"ok": true, "data": {"ok": true}}

	func date_prompts(id: String) -> Dictionary:
		return {"ok": true, "data": {"cards": [{"id": 1, "type": "this_or_that", "text": "Chai or coffee?", "deck": 1},
			{"id": 2, "type": "question", "text": "Best street food in your city?", "deck": 1}]}}

	func date_end(id: String, report := {}, block := false) -> Dictionary:
		calls.append(["end", id, report, block])
		dates = []
		return {"ok": true, "data": {"ok": true}}


func _screen(api: FakeApi) -> DatesScreen:
	var s := DatesScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	return s


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_when_text_and_tonight() -> void:
	var now := 1796256000000   # 2026-12-03 00:00 UTC
	assert_eq(DatesScreen.when_text(now, now), "now")
	assert_eq(DatesScreen.when_text(now + 21 * 3600000, now), "today 21:00")
	assert_eq(DatesScreen.when_text(now + 21 * 3600000, now, 330), "4/12 02:30", "IST is 5:30 ahead")
	# 9 PM in India (UTC+5:30) = 15:30 UTC the same day
	assert_eq(DatesScreen.next_evening_ms(now, 330), now + int(15.5 * 3600000))
	assert_eq(DatesScreen.next_evening_ms(now + 16 * 3600000, 330), now + int((24 + 15.5) * 3600000), "after 9 PM → tomorrow")


func test_invites_room_and_cards() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	assert_true(_labels(s).has("nova invited you: Rooftop, now"))
	await s.respond("i1", true)
	assert_eq(api.calls[0], ["respond", "i1", true])
	await s.open_date(api.dates[0])
	assert_true(_labels(s).has("Chai or coffee?"))
	assert_true(_buttons(s).has("End date"), "End date is always on screen in a date")
	s.card_index = 1
	s._render()
	await get_tree().process_frame
	assert_true(_labels(s).has("Best street food in your city?"))
	s.free()


func test_end_date_plain_block_and_report() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	await s.open_date(api.dates[0])
	s._show_report_choices()
	await s.end_date({"category": "harassment"}, false)
	assert_eq(api.calls.back(), ["end", "d1", {"category": "harassment"}, false])
	assert_eq(s._message.text, "Date ended and reported. Take care.")
	assert_true(s.current.is_empty(), "back to the list")
	await get_tree().process_frame
	assert_false(_buttons(s).has("End date"))
	s.free()
