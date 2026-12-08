extends "res://tests/test_case.gd"
## Night report, "happening now" card and today's play time (DR-049 AC7–AC9, D-1081).

const MIN := 60000
const START := 1_800_000_000_000
const LEN := 120 * MIN

var _saved := {}


func _save() -> void:
	for k in ["play_day", "play_today_s", "night_now_seen"]:
		_saved[k] = Settings.get_value("profile", k)


func _restore() -> void:
	for k in _saved:
		Settings.set_value("profile", k, _saved[k])


func _clock(city_min: int, extra := {}) -> NightClock:
	var c := NightClock.new()
	var now := START + int(LEN * city_min / 480.0)
	var d := {"night": 7, "now": now, "starts_at": START, "ends_at": START + LEN,
		"phase": {"id": "night", "price": 1.1, "police": 0.8, "reward": 1.1, "heat": 1},
		"midnight": {"at": START + LEN / 2}, "next": {"id": "midnight", "at": START + LEN / 2}}
	d.merge(extra, true)
	c.apply_state(d, 0, 0)
	return c


func test_report_summary() -> void:
	var r := {"night": 6, "money_change": 1250, "items": [{"type": "turf", "text": "Your crew took the pier."},
		{"type": "clue", "text": "You found a clue."}, {"type": "heat", "text": "Heat went up."},
		{"type": "turf_take", "text": "A point was taken."}, {"type": "war_state", "text": "War declared."}]}
	var s := NightReportCard.summary(r)
	assert_eq([s.money, s.turf, s.clues, s.heat, s.events], [1250, 2, 1, 1, 5])
	assert_true(NightReportCard.has_content(r))
	assert_false(NightReportCard.has_content({"night": 6, "items": [], "money_change": 0}), "an empty night isn't shown")
	assert_eq(NightReportCard.money_text(1250), "+1250")
	assert_eq(NightReportCard.money_text(-40), "-40")


func test_report_card_shows_own_numbers_and_highlight() -> void:
	_save()
	Settings.set_value("profile", "play_day", PlayToday.today())
	Settings.set_value("profile", "play_today_s", 600)
	var card := NightReportCard.new()
	card.report = {"night": 6, "money_change": -40, "items": [{"type": "clue", "text": "You found a clue at the docks."}]}
	add_child(card)
	assert_eq((card.find_child("Title", true, false) as Label).text, "Dawn · Night 6 report")
	assert_eq((card.find_child("Money", true, false) as Label).text, "Money: -40")
	assert_eq((card.find_child("Highlight", true, false) as Label).text, "You found a clue at the docks.")
	assert_true(card.find_child("HealthyNote", true, false) == null, "no note after 10 minutes")
	var closed := [false]
	card.closed.connect(func() -> void: closed[0] = true)
	(card.find_child("Close", true, false) as Button).pressed.emit()
	assert_true(closed[0])
	_restore()


func test_healthy_note_after_three_hours_only_and_no_pressure() -> void:
	_save()
	# AC9 / D-48: one gentle line after ~3 hours today; nothing about streaks or losing anything.
	PlayToday.add(0, "2026-12-01")
	Settings.set_value("profile", "play_today_s", 0)
	PlayToday.add(2 * 3600, "2026-12-01")
	assert_eq(PlayToday.healthy_note("2026-12-01"), "")
	PlayToday.add(3600, "2026-12-01")
	assert_eq(PlayToday.healthy_note("2026-12-01"), "The city will still be here tomorrow.")
	assert_eq(PlayToday.seconds_today("2026-12-02"), 0, "a new real day starts from zero")
	PlayToday.add(300, "2026-12-02")
	assert_eq(PlayToday.seconds_today("2026-12-02"), 300)
	Settings.set_value("profile", "play_day", PlayToday.today())
	Settings.set_value("profile", "play_today_s", 4 * 3600)
	var card := NightReportCard.new()
	card.report = {"night": 1, "money_change": 10, "items": []}
	add_child(card)
	assert_true(card.find_child("HealthyNote", true, false) != null)
	for l in card.find_children("*", "Label", true, false):
		var t := (l as Label).text.to_lower()
		assert_false(t.contains("streak") or t.contains("lose") or t.contains("miss"), "no pressure words: " + t)
	card.queue_free()
	_restore()


func test_happening_now_after_830_once_per_night() -> void:
	_save()
	Settings.set_value("profile", "night_now_seen", {})
	assert_false(NightNowCard.should_show(_clock(20), 0, "w"), "8:20 PM: just arrived at the start, no card")
	var c := _clock(150)   # 10:30 PM
	assert_true(NightNowCard.should_show(c, 0, "w"))
	NightNowCard.mark_seen(c, "w")
	assert_false(NightNowCard.should_show(c, 0, "w"), "once per night")
	assert_true(NightNowCard.should_show(c, 0, "other_world"))
	assert_true(NightNowCard.should_show(_clock(150, {"night": 8}), 0, "w"), "next night shows again")
	_restore()


func test_happening_now_lines() -> void:
	var c := _clock(150)
	var ls := NightNowCard.lines(c, 0, "Rob the cold store")
	assert_eq(ls[0], "10:30 PM · Working night")
	assert_eq(ls[1], "×1.1 rewards · ×0.8 police")
	assert_eq(ls[2], "Midnight event in 23 min")
	assert_eq(ls[3], "Your crew's plan: Rob the cold store")
	var after := _clock(242, {"phase": {"id": "midnight", "price": 1.2, "police": 1, "reward": 1.3, "heat": 1.2},
		"midnight": {"at": START + LEN / 2, "type": "harbour_fire"}})
	assert_true(NightNowCard.lines(after, 0).has("Tonight's big event: Harbour Fire"))


func test_happening_now_closes_within_ten_seconds() -> void:
	var card := NightNowCard.new()
	card.clock = _clock(150)
	card.fake_ms = 0
	add_child(card)
	var closed := [false]
	card.closed.connect(func() -> void: closed[0] = true)
	card._process(9.0)
	assert_false(closed[0])
	card._process(1.1)
	assert_true(closed[0], "gone after 10 s")
