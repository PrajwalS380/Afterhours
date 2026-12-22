extends "res://tests/test_case.gd"
## D-1570: rivals: bots who beat you are remembered on this phone until you settle it. Never real people.

const P := "user://test_rivals.cfg"


func _fresh() -> Rivals:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P))
	return Rivals.open(P)


func test_a_loss_is_remembered_and_a_win_settles_it() -> void:
	var r := _fresh()
	r.start_match()
	assert_true(r.lost_to("Raven (bot)", "Docks", "Kestrel AR"))
	r = Rivals.open(P)                       # the next time the game is opened
	assert_eq(r.in_match(["You", "Kite (bot)", "Raven (bot)"]), "Raven")
	assert_true(r.briefing("Raven").contains("Docks"), r.briefing("Raven"))
	assert_true(r.beat("Raven (bot)"), "that settles it")
	assert_eq(r.in_match(["Raven (bot)"]), "", "no open score any more")
	assert_eq(r.briefing("Raven"), "")
	assert_false(r.beat("Raven (bot)"), "nothing left to settle")


func test_real_people_and_partners_are_never_rivals() -> void:
	var r := _fresh()
	for n in ["Raven", "Priya", "Meera (partner bot)", "Kite (partner bot)", "Someone (bot)", ""]:
		assert_false(r.lost_to(n, "Docks", ""), n)
	assert_eq(r.list.size(), 0)


func test_only_a_few_are_kept_and_open_scores_stay_longest() -> void:
	var r := _fresh()
	r.start_match()
	r.lost_to("Raven (bot)", "", "")
	r.lost_to("Kite (bot)", "", "")
	r.beat("Kite (bot)")
	for n in ["Nova", "Echo", "Vandal", "Moth", "Juno"]:
		r.start_match()
		r.lost_to(n + " (bot)", "", "")
	assert_eq(r.list.size(), Rivals.KEEP)
	assert_true(r.list.has("Raven") and not r.list.has("Kite"), "the settled one was forgotten first")


func test_a_broken_file_is_ignored() -> void:
	var c := ConfigFile.new()
	c.set_value("rivals", "list", {"Raven": 5, "Evil": {"lost": 3}, "Kite": {"lost": -4}})
	c.save(P)
	var r := Rivals.open(P)
	assert_false(r.list.has("Raven") or r.list.has("Evil"))
	assert_eq(int(r.list["Kite"].lost), 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P))


func test_in_a_real_match_the_rival_is_announced_and_settled() -> void:
	var r := _fresh()
	r.start_match()
	for n in LastCallMatch.BOT_NAMES:
		r.lost_to(n + " (bot)", "Docks", "")      # whoever turns up is a rival
	var lc: Node = (load("res://game/modes/last_call/last_call.tscn") as PackedScene).instantiate()
	lc.rivals = r
	add_child(lc)
	for i in 5:
		await get_tree().physics_frame
	assert_eq(r.match_no, 2, "the match counts")
	assert_true(lc.hud._feed.any(func(f: Array) -> bool: return str(f[1]).contains("is here tonight")), "tonight's rival is announced")
	var foes: Array = lc.bodies.filter(func(b: PlayerBody) -> bool: return Rivals.bot_name(b.display_name) != "" and r.is_open(Rivals.bot_name(b.display_name)))
	assert_true(foes.size() >= 2, "rivals are in the match")
	var a := Rivals.bot_name(foes[0].display_name)
	foes[0].died.emit(lc.player)
	assert_false(r.is_open(a), "taking them out settles it")
	var b := Rivals.bot_name(foes[1].display_name)
	var before := int(r.list[b].lost)
	lc.player.died.emit(foes[1])
	assert_eq(int(r.list[b].lost), before + 1, "and being beaten is remembered")
	assert_eq(lc._rival_lost, b)
	lc.queue_free()
	await get_tree().physics_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P))
