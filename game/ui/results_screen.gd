class_name ResultsScreen
extends PanelContainer
## LAST CALL results (LC-010): placement by Cash carried out, every duo's outcome, and your own
## stats with the XP breakdown. "Continue" leads to the Afterparty in Stage 2; for now: play again / menu.

signal play_again
signal back_to_menu
signal people_requested
signal afterparty_requested

## Online matches: show "People from this match" (connect, vouch, report — Step 2.7).
var show_people := false
## SP-006: a match played on the phone (vs bots, offline): the XP below is only a score; nothing is given or saved.
var practice := false
var _progress: Label


## "+700 XP · Level up! Lv 6" from the progress before and after the match.
static func progress_text(before: Dictionary, after: Dictionary) -> String:
	var gained := int(after.get("xp", 0)) - int(before.get("xp", 0))
	var text := "+%d XP" % gained
	if int(after.get("level", 0)) > int(before.get("level", 0)):
		text += " · Level up! Lv %d" % int(after.level)
	return text


## Online: what the server credited for this match, e.g. "+700 XP · Level up! Lv 6" (PRG-001, Agent B's B-8).
func show_progress(text: String) -> void:
	if _progress:
		_progress.text = text


func show_results(results: Dictionary, you: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(980, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.08, 0.95)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(26)
	add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	var clue_hunt: bool = str(results.get("mode", "")) in ["clue_hunt", "case_file"]
	var title := {"clue_hunt": "CLUE HUNT — 4:00 AM", "case_file": "CASE FILE — case closed for tonight"}
	box.add_child(_label(str(title.get(str(results.get("mode", "")), "LAST CALL — 4:00 AM")), 36, Color("ff3d7f")))
	if results.has("case_file_found"):
		box.add_child(_label(UiKit.t("You got out with %d clue(s). Open Case Files → Evidence board to work out who did it.")
			% int(results.case_file_found), 20, Color("fff1c9")))

	var mine := {}
	var my_clues := 0
	for row in results.teams:
		var names := ", ".join(row.members.map(func(m: Dictionary) -> String: return m.name))
		var outcome := ", ".join(row.members.map(func(m: Dictionary) -> String: return m.status))
		var is_you: bool = row.members.any(func(m: Dictionary) -> bool: return m.name == you)
		var line := "#%d   %s   —   $%d   ·   %s" % [row.place, names, row.cash, outcome]
		if clue_hunt:
			line += UiKit.t("   ·   %d clue(s) secured") % int(row.get("clues", 0))
		box.add_child(_label(line, 19, Color("3de0ff") if is_you else Color(1, 1, 1, 0.85)))
		if is_you:
			my_clues = int(row.get("clues", 0))
		for m in row.members:
			if m.name == you:
				mine = m

	if clue_hunt:   # SYS-M4 step 7: extra rows for clues secured and clues stolen
		box.add_child(_label(UiKit.t("Clues secured this match: %d of 5 · taken from rivals: %d") % [int(results.get("clues_secured", 0)),
			int(results.get("clue_steals", 0))], 20, Color("fff1c9")))
		var life := HideoutLife.life()
		if life != "":   # DR-010 AC6: what your life made of the clues you got out
			box.add_child(_label(life_line(life, my_clues), 20, Color("fff1c9")))
	if not mine.is_empty():
		box.add_child(_label(" ", 8, Color.WHITE))
		box.add_child(_label("You: %d eliminations · %d knocks · %d revives · %d damage · $%d carried out" % [
			mine.kills, mine.downs, mine.revives, mine.damage, mine.cash], 22, Color.WHITE))
		var xp: Dictionary = mine.xp
		var head := (UiKit.t("Practice score") if practice else "XP") + "  %d" % int(xp.total)
		box.add_child(_label(head + "   (extraction %d · Cash %d · eliminations %d · revives %d · damage %d)" % [
			xp.extracted, xp.cash, xp.eliminations, xp.revives, xp.damage], 20, UiKit.MUTED if practice else Color("7dff9a")))
	if practice:
		box.add_child(_label(UiKit.t("Practice match: no XP, coins or rank are given, and nothing is saved."), 20, Color("fff1c9")))

	if DataMeter.in_match:   # UX-008 AC3: mobile data this online match used
		var used := DataMeter.end_match()
		box.add_child(_label(DataMeter.match_line(used), 18, UiKit.MUTED))
		LiveOps.track("match_data", {"mb": int(used / 1048576), "low_data": DataMeter.low_data()})

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	var choices := [["Play again", play_again], ["Menu", back_to_menu]]
	if show_people:
		choices.push_front(["Afterparty", afterparty_requested])   # B-19: a short room for the real players
		choices.push_front(["People from this match", people_requested])
	for b in choices:
		var btn := Button.new()
		btn.text = b[0]
		btn.custom_minimum_size = Vector2(300 if b[0].length() > 12 else 240, 76)
		btn.add_theme_font_size_override("font_size", 26)
		var sig: Signal = b[1]
		btn.pressed.connect(func() -> void: sig.emit())
		buttons.add_child(btn)
	box.add_child(buttons)
	_progress = _label("", 24, Color("7dff9a"))
	box.add_child(_progress)
	box.move_child(_progress, box.get_child_count() - 2)   # just above the buttons


## "Police · 2 clues · Logged as evidence", or the life's objective if none got out.
static func life_line(life: String, clues: int) -> String:
	var i := HideoutLife.info(life)
	if clues > 0:
		return UiKit.t("%s · %d clue(s) · %s") % [i.name, clues, i.done]
	return UiKit.t("%s · nothing got out tonight · %s") % [i.name, i.twist]


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
