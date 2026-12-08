extends "res://tests/test_case.gd"
## LIVE-002: the owner's retention dashboard reads well on a phone (AC1 D1/D7/D30, AC2 funnel, AC4).


class FakeApi:
	extends RefCounted
	var asked: Array = []
	var admin := true

	func retention_dashboard(days := 30) -> Dictionary:
		asked.append(days)
		if not admin:
			return {"ok": false, "error": "Not allowed."}
		return {"ok": true, "data": {"small": true,
			"cohorts": [
				{"day": "2026-11-01", "installs": 120, "d1": 50, "d7": 22, "d30": 9, "d1_pct": 41.7, "d7_pct": 18.3, "d30_pct": 7.5},
				{"day": "2026-12-02", "installs": 8, "d1": 3, "d7": 0, "d30": 0, "d1_pct": null, "d7_pct": null, "d30_pct": null}],
			"funnel": [{"step": "install", "count": 128, "pct_of_installs": 100.0},
				{"step": "intro_done", "count": 96, "pct_of_installs": 75.0},
				{"step": "new_step_later", "count": 4, "pct_of_installs": 3.1}],
			"consent": {"counted_in_retention": 128, "installs_in_funnel": 140, "note": ""}}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()).map(func(l: Label) -> String: return l.text)


func test_cohort_lines_show_percent_counts_and_not_yet_due() -> void:
	var big := {"day": "2026-11-01", "installs": 120, "d1": 50, "d7": 22, "d30": 9, "d1_pct": 41.7, "d7_pct": 18.3, "d30_pct": 7.5}
	assert_eq(RetentionScreen.cohort_line(big, "2026-12-03"), "2026-11-01 · 120 new · D1 41.7% · D7 18.3% · D30 7.5%")
	var small := {"day": "2026-12-01", "installs": 8, "d1": 3, "d1_pct": null}
	assert_eq(RetentionScreen.cohort_line(small, "2026-12-03"), "2026-12-01 · 8 new · D1 3 · D7 — · D30 —", "counts only; D7/D30 not due")


func test_screen_shows_cohorts_funnel_and_notes() -> void:
	var api := FakeApi.new()
	var s := RetentionScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.any(func(t: String) -> bool: return t.begins_with("2026-11-01 · 120 new · D1 41.7%")), "AC1")
	assert_true(labels.has("Installed · 100.0%") and labels.has("Watched the intro · 75.0%"), "AC2 funnel in words")
	assert_true(labels.has("new_step_later · 3.1%"), "unknown steps still show")
	assert_true(labels.has("Few players: percentages are hidden under 20 and only counts are shown."))
	assert_true(labels.has("Retention counts only players who allowed analytics (128 of 140 installs)."))
	assert_eq(s.find_children("*", "ProgressBar", true, false).size(), 3)
	assert_eq(api.asked, [30])
	s.days = 7
	await s.reload()
	assert_eq(api.asked, [30, 7], "7 / 30 / 90 days")
	s.queue_free()


func test_non_admins_see_the_server_answer() -> void:
	var api := FakeApi.new()
	api.admin = false
	var s := RetentionScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	assert_true(_labels(s).has("Not allowed."))
	s.queue_free()


func test_fits_the_phone_screen() -> void:
	var s := RetentionScreen.new()
	s.api = FakeApi.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var width := get_viewport().get_visible_rect().size.x
	for l in s.find_children("*", "Label", true, false):
		assert_true((l as Label).get_global_rect().end.x <= width + 1.0, "no label runs off the screen: " + (l as Label).text)
	s.queue_free()
