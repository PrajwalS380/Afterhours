extends "res://tests/test_case.gd"
## HUB-006: the news board — season and news posts come from the server (remote config), no app update needed.

const DAY := 86400000


class Api:
	extends RefCounted
	var data := {"season": null, "news": [], "events": []}

	func events_get() -> Dictionary:
		return {"ok": true, "data": data}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _now() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


func test_board_shows_season_and_news() -> void:
	var api := Api.new()
	api.data = {"season": {"id": "s1", "name": "Season 1", "start": 0, "end": _now() + 40 * DAY + 5000},
		"news": [{"id": "patch_12", "title": "Patch 12 is live", "body": "Rain nights are back.", "start": 0}], "events": []}
	var s := EventsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var l := _labels(s)
	assert_true(l.has("Season 1 · 40 days left"), str(l))
	assert_true(l.has("Patch 12 is live") and l.has("Rain nights are back."))
	assert_false(l.has("Nothing new right now."))
	s.free()


func test_lobby_banner_prefers_a_running_event() -> void:
	var now := _now()
	var d := {"news": [{"title": "Patch 12 is live"}], "events": []}
	assert_eq(EventsScreen.lobby_banner(d, now), "What's new: Patch 12 is live")
	d.events = [{"name": "Rain Weekend", "active": true, "end": now + 2 * DAY + 5000}]
	assert_eq(EventsScreen.lobby_banner(d, now), "Rain Weekend · ends in 2 days")
	assert_eq(EventsScreen.lobby_banner({"news": [], "events": []}, now), "", "nothing → no banner")


func test_empty_board() -> void:
	var s := EventsScreen.new()
	s.api = Api.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_labels(s).has("Nothing new right now."))
	s.free()
