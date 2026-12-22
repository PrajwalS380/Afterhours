class_name ResultsScreen
extends PanelContainer
## LAST CALL results (LC-010): placement by Cash carried out, every duo's outcome, and your own
## stats with the XP breakdown. "Continue" leads to the Afterparty in Stage 2; for now: play again / menu.

signal play_again
signal back_to_menu
signal people_requested
signal afterparty_requested
signal moment_requested

## Online matches: show "People from this match" (connect, vouch, report — Step 2.7).
var show_people := false
## SP-006: a match played on the phone (vs bots, offline): the XP below is only a score; nothing is given or saved.
var practice := false
## L-522: there is a best moment to watch.
var show_moment := false
## L-526: this match against your last one (OwnRecord.add); empty when there is nothing to compare with.
var against_yourself := {}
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


## D-1320: a full-screen result like a broadcast: the night city dimmed on the left, a huge placement (#2 / 8), a
## headline for how your night ended, five stat tiles, the standings with your duo lit, and the actions bottom right.
func show_results(results: Dictionary, you: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var clear := StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", clear)
	var bg := ColorRect.new()
	bg.color = Color(0.01, 0.012, 0.02, 0.55)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)
	var city := PageBackdrop.new()
	city.shade_left = 1.0
	city.dim = 0.25
	city.modulate.a = 0.92
	bg.add_child(city)
	var outer := MarginContainer.new()
	add_child(outer)
	UiKit.apply_page_margins(outer)
	var frame := VBoxContainer.new()   # the scrolling result above, the actions pinned below
	frame.add_theme_constant_override("separation", 10)
	outer.add_child(frame)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	var clue_hunt: bool = str(results.get("mode", "")) in ["clue_hunt", "case_file"]
	var title := {"clue_hunt": "CLUE HUNT", "case_file": "CASE FILE"}
	box.add_child(_label(str(title.get(str(results.get("mode", "")), "LAST CALL")), 20, Color("ff3d7f")))

	var mine := {}
	var my_row := {}
	var my_clues := 0
	var teams: Array = results.get("teams", [])
	for row in teams:
		for m in row.members:
			if m.name == you:
				mine = m
				my_row = row
				my_clues = int(row.get("clues", 0))

	# The headline: placement and how the night ended.
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	box.add_child(head)
	if not my_row.is_empty():
		var place := HBoxContainer.new()
		place.add_theme_constant_override("separation", 2)
		place.alignment = BoxContainer.ALIGNMENT_END
		var big := UiKit.glow_label("#%d" % int(my_row.place), 96, UiKit.NEON if int(my_row.place) == 1 else UiKit.CYAN)
		place.add_child(big)
		var of := _label("/ %d" % teams.size(), 30, UiKit.MUTED)
		of.autowrap_mode = TextServer.AUTOWRAP_OFF
		of.size_flags_vertical = Control.SIZE_SHRINK_END
		place.add_child(of)
		head.add_child(place)
	var verdict := VBoxContainer.new()
	verdict.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	verdict.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	verdict.add_theme_constant_override("separation", 0)
	head.add_child(verdict)
	var status := str(mine.get("status", ""))
	var line_text := headline(status, int(my_row.get("place", 0)))
	verdict.add_child(_label(line_text, 40, Color.WHITE))
	if status != "":
		verdict.add_child(_label(status, 20, Color("7dff9a") if status.begins_with("Extracted") else UiKit.MUTED))
	if str(results.get("rival_line", "")) != "":   # D-1570: whoever beat you, or the score you settled
		box.add_child(_label(str(results.rival_line), 24, UiKit.CYAN))
	if results.has("case_file_found"):
		box.add_child(_label(UiKit.t("%d clue(s) → Evidence board")
			% int(results.case_file_found), 20, Color("fff1c9")))

	if not mine.is_empty():   # five tiles: the numbers that matter, big
		var tiles := HBoxContainer.new()
		tiles.add_theme_constant_override("separation", 10)
		box.add_child(tiles)
		for t: Array in [["ELIMINATIONS", str(mine.kills), "kills"], ["KNOCKS", str(mine.downs), "downs"], ["REVIVES", str(mine.revives), "revives"],
				["DAMAGE", str(mine.damage), "damage"], ["CASH OUT", "$%d" % int(mine.cash), "cash"]]:
			tiles.add_child(_tile(t[0], t[1], _small_print(t[2]), t[2] in against_yourself.get("best_yet", [])))
		if str(against_yourself.get("line", "")) != "":
			box.add_child(_label(str(against_yourself.line), 24, Color("ffd36b")))
		var xp: Dictionary = mine.xp
		var xp_head := (UiKit.t("Practice score") if practice else "XP") + "  %d" % int(xp.total)
		box.add_child(_label(xp_head + ("   ·   " + UiKit.t("no rewards") if practice else ""), 26, UiKit.MUTED if practice else Color("7dff9a")))
		box.add_child(_share_bar(xp))            # D-1616: where it came from, as a bar of coloured parts

	if str(results.get("open_thread", "")) != "":   # L-523: one thing still open, nothing more
		box.add_child(_label(str(results.open_thread), 20, Color(1, 1, 1, 0.9)))

	# Standings: one strip per duo, yours lit with a neon edge.
	box.add_child(_label(UiKit.t("STANDINGS"), 16, UiKit.MUTED))
	for row in teams:
		var names := ", ".join(row.members.map(func(m: Dictionary) -> String: return m.name))
		var outcome := ", ".join(row.members.map(func(m: Dictionary) -> String: return m.status))
		var is_you: bool = row.members.any(func(m: Dictionary) -> bool: return m.name == you)
		var line := "#%d   %s   —   $%d   ·   %s" % [row.place, names, row.cash, outcome]
		if clue_hunt:
			line += UiKit.t("   ·   %d clue(s) secured") % int(row.get("clues", 0))
		box.add_child(_strip(line, is_you))

	if clue_hunt:   # SYS-M4 step 7: extra rows for clues secured and clues stolen
		box.add_child(_label(UiKit.t("Clues %d / 5 · stolen %d") % [int(results.get("clues_secured", 0)),
			int(results.get("clue_steals", 0))], 20, Color("fff1c9")))
		var life := HideoutLife.life()
		if life != "":   # DR-010 AC6: what your life made of the clues you got out
			box.add_child(_label(life_line(life, my_clues), 20, Color("fff1c9")))

	if DataMeter.in_match:   # UX-008 AC3: mobile data this online match used
		var used := DataMeter.end_match()
		box.add_child(_label(DataMeter.match_line(used), 18, UiKit.MUTED))
		LiveOps.track("match_data", {"mb": int(used / 1048576), "low_data": DataMeter.low_data()})

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var choices := [["Menu", back_to_menu], ["Play again", play_again]]
	if show_people:
		choices.push_front(["Afterparty", afterparty_requested])   # B-19: a short room for the real players
		choices.push_front(["People", people_requested])
	if show_moment:
		choices.push_front(["▶ Best moment", moment_requested])
	for b in choices:
		var btn: Button = UiKit.primary_button(b[0], 24) if b[0] == "Play again" else UiKit.button(b[0], 22)
		btn.custom_minimum_size = Vector2(300 if b[0].length() > 12 else 220, 72)
		var sig: Signal = b[1]
		btn.pressed.connect(func() -> void: sig.emit())
		buttons.add_child(btn)
	_progress = _label("", 24, Color("7dff9a"))
	box.add_child(_progress)
	frame.add_child(buttons)


## The big line at the top: how your night ended.
static func headline(status: String, place: int) -> String:
	if status.begins_with("Extracted"):
		return UiKit.t("FIRST OUT. BEST NIGHT IN THE CITY.") if place == 1 else UiKit.t("YOU GOT OUT")
	if status == "Eliminated":
		return UiKit.t("ELIMINATED")
	if status != "":
		return UiKit.t("LOST AT 4:00 AM")
	return UiKit.t("NIGHT OVER")


## Under a tile's number: "Best yet" or what it was last time.
func _small_print(number: String) -> String:
	if against_yourself.is_empty():
		return ""
	if number in against_yourself.best_yet:
		return UiKit.t("Best yet")
	return UiKit.t("Last time %d") % int(against_yourself.last[number])


func _tile(head: String, value: String, small := "", best := false) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.06, 0.07, 0.11, 0.85)
	st.border_color = Color(1, 1, 1, 0.08)
	st.set_border_width_all(1)
	st.border_width_top = 2
	st.border_color = Color("ffd36b") if best else Color(UiKit.CYAN, 0.5)
	st.set_corner_radius_all(4)
	st.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size = Vector2(150, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	p.add_child(v)
	v.add_child(_label(value, 34, Color.WHITE))
	v.add_child(_label(UiKit.t(head), 14, UiKit.MUTED))
	if small != "":
		v.add_child(_label(small, 14, Color("ffd36b") if best else Color(1, 1, 1, 0.55)))
	return p


const SHARES := [["extracted", "boat", Color("7dff9a")], ["cash", "bag", Color("ffd36b")], ["eliminations", "enemy", Color("ff7a5c")],
	["revives", "help", Color("7cc4ff")], ["damage", "fire", Color("d9a5ff")]]


## The score as one bar: each part as wide as its share, with its icon and number.
func _share_bar(xp: Dictionary) -> Control:
	var c := Control.new()
	c.name = "ScoreBar"
	c.custom_minimum_size = Vector2(0, 52)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.accessibility_name = ", ".join(SHARES.map(func(s: Array) -> String: return "%s %d" % [s[0], int(xp.get(s[0], 0))]))
	c.draw.connect(func() -> void:
		var total := 0.0
		for s: Array in SHARES:
			total += maxf(float(xp.get(s[0], 0)), 0.0)
		var x := 0.0
		c.draw_rect(Rect2(0, 0, c.size.x, 10), Color(1, 1, 1, 0.08))
		for s: Array in SHARES:
			var v := maxf(float(xp.get(s[0], 0)), 0.0)
			if v <= 0.0:
				continue
			var w := c.size.x * v / total
			c.draw_rect(Rect2(x, 0, maxf(w - 3.0, 2.0), 10), s[2])
			if w > 64.0:
				HudIcons.draw(c, s[1], Vector2(x + 12, 32), 11.0, s[2], 1.8)
				c.draw_string(c.get_theme_default_font(), Vector2(x + 30, 38), str(int(v)), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.85))
			x += w)
	return c


func _strip(text: String, mine_row: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(UiKit.CYAN, 0.12) if mine_row else Color(0.05, 0.06, 0.09, 0.7)
	st.border_width_left = 4
	st.border_color = UiKit.CYAN if mine_row else Color(1, 1, 1, 0.08)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", st)
	p.add_child(_label(text, 18, Color.WHITE if mine_row else Color(1, 1, 1, 0.82)))
	return p


## "Police · 2 clues · Logged as evidence", or the life's objective if none got out.
static func life_line(life: String, clues: int) -> String:
	var i := HideoutLife.info(life)
	if clues > 0:
		return UiKit.t("%s · %d clue(s) · %s") % [i.name, clues, i.done]
	return UiKit.t("%s · nothing got out") % i.name


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
