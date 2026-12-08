extends "res://tests/test_case.gd"
## The 8 PM radio briefing (DR-049 AC5, D-1083).


func test_lines_from_tonights_data() -> void:
	var b := {"night": 4, "prime": true, "narrator": "meera", "weather": "heavy rain", "my_heat": 2, "bounties_open": 3,
		"bounty_on_you": false}
	var ls := RadioBriefing.lines(b, "Cold store at 11:30")
	assert_eq(ls.size(), 5)
	assert_true(ls[0].begins_with("Evening. Meera here."))
	assert_eq(ls[1], "Tonight: heavy rain, so the roads will be slick. And it's Prime Night, so the streets will be busy.")
	assert_eq(ls[2], "Police have you at 2 stars. Keep your head down.")
	assert_eq(ls[3], "3 bounties are open across the city.")
	assert_eq(ls[4], "Your crew's plan: Cold store at 11:30.")


func test_quiet_night_and_kabir() -> void:
	var ls := RadioBriefing.lines({"narrator": "kabir", "weather": "clear", "my_heat": 0, "bounties_open": 0})
	assert_true(ls[0].begins_with("Kabir"))
	assert_eq(ls[1], "Tonight: clear skies.")
	assert_eq(ls[2], "Police aren't looking for you. Keep it that way.")
	assert_eq(ls[3], "The midnight event gets announced at 11:58. Stay close to the radio.", "no plan: when the event is told")
	assert_eq(ls.size(), 4)
	var mine := RadioBriefing.lines({"bounty_on_you": true, "my_heat": 4, "bounties_open": 1})
	assert_eq(mine[2], "Careful: there's a price on your head tonight.")
	assert_eq(mine[3], "One bounty is open across the city.")


func test_never_names_the_secret_event() -> void:
	# The server doesn't send it, and no template has a slot for it.
	for l in RadioBriefing.lines({"weather": "drizzle", "type": "harbour_fire", "location": "pier4_yard"}):
		assert_false(l.to_lower().contains("harbour") or l.to_lower().contains("pier"), l)


func test_at_most_15_seconds_and_skippable() -> void:
	var r := RadioBriefing.new()
	r.brief = {"narrator": "meera", "weather": "drizzle", "my_heat": 1, "bounties_open": 2, "prime": false}
	r.plan_text = "Docks"
	add_child(r)
	assert_true(r.line_count() * RadioBriefing.LINE_S <= 15.0, "AC5: 15 s at most")
	var done := [false]
	r.finished.connect(func() -> void: done[0] = true)
	var first := r.current_line()
	r._process(RadioBriefing.LINE_S + 0.01)
	assert_true(r.current_line() != first, "next line after 3 s")
	(r.find_child("Skip", true, false) as Button).pressed.emit()
	assert_true(done[0], "one tap skips it")


func test_ends_by_itself() -> void:
	var r := RadioBriefing.new()
	r.brief = {"narrator": "kabir", "weather": "clear"}
	add_child(r)
	var done := [false]
	r.finished.connect(func() -> void: done[0] = true)
	for i in 6:
		r._process(RadioBriefing.LINE_S + 0.01)
	assert_true(done[0])
