extends Node3D
## A stay in Kalapur Central, played (DR-061 part 1, D-1117). Offline it is a practice stay of 12 minutes: every place
## works but nothing is saved. With a sentence from the city (the Prison page passes it) the clock is the real one
## (AC2: it counts while you're away too, so it is re-read when you come back).
## The HUD: time left (big), tokens and respect, how much time work can still cut, the place you're at and what USE
## does there, and a panel for the place: the workshop bench, the library desk, Bhola's counter, your bunk, the gate.
## Fists only on the touch buttons (JAB, HEAVY, BLOCK, SLIP); USE does the place's action (CLINCH in the yard ring).

const RigScene := preload("res://game/camera/camera_rig.tscn")
const C := preload("res://game/modes/prison/prison_config.gd")

## Set by the Prison page before opening the scene.
static var minutes_next := 0             ## the sentence (0 = a practice stay)
static var left_next := -1.0             ## seconds still to serve (from the city)
static var seed_next := 0
static var world_next := ""              ## the World whose sentence this is ("" = practice, nothing sent)

var game: PrisonMatch
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var practice := true
var sync: PrisonSync                     ## a real sentence: the city keeps the record (part 2)
var world_id := ""
var kept := false
var _layer: CanvasLayer
var time_label: Label
var stats_label: Label
var place_label: Label
var banner: Label
var _banner_t := 0.0
var panel: PanelContainer
var _panel_for := ""
var _panel_box: VBoxContainer
var _live: Label                         ## the panel's line that changes every frame (job clock, inspector)
var me_bars: ProgressBar
var them_bars: ProgressBar
var result_box: Control
var _hint_t := 9.0
var hint: Label


func _ready() -> void:
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	practice = minutes_next <= 0
	var minutes := C.PRACTICE_MINUTES if practice else minutes_next
	var left := left_next
	world_id = world_next if not practice else ""
	minutes_next = 0
	left_next = -1.0
	world_next = ""
	game = PrisonMatch.new()
	add_child(game)
	game.setup(seed_value, minutes, left, practice, str(Settings.get_value("profile", "avatar")))
	player = game.player
	if world_id != "":
		sync = PrisonSync.new()
		add_child(sync)
		sync.attach(game.day, world_id)
		sync.load_state()
	_controls()
	game.announced.connect(_on_announced)
	game.walked_out.connect(_on_walked_out)
	LiveOps.track("prison_open", {"practice": practice, "minutes": minutes})


func _controls() -> void:
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y + PI
	controller.extra_interact = func() -> String: return use_label(game.station(), game.bout)
	add_child(controller)
	if game.venue.weather:
		game.venue.weather.camera = rig
	_build_ui()


## What USE says at a place (also used by tests).
static func use_label(station: String, in_bout: bool) -> String:
	if in_bout:
		return UiKit.t("CLINCH")
	match station:
		"bunk": return UiKit.t("CELL")
		"workshop": return UiKit.t("WORK")
		"library": return UiKit.t("READ")
		"mess": return UiKit.t("TRADE")
		"gate": return UiKit.t("GATE")
	return ""


## The line under the clock: where I am and what I can do (also used by tests).
static func place_line(station: String, day: PrisonDay, in_bout: bool) -> String:
	if day.in_solitary():
		return UiKit.t("Solitary: %d s until the guards take you back.") % int(ceil(day.solitary_left))
	if in_bout:
		return UiKit.t("Yard fight: fists only. Knock them down to earn respect.")
	match station:
		"bunk": return UiKit.t("Your cell. USE: your sentence, your contacts, a safe cell.")
		"workshop": return UiKit.t("The workshop. USE: take a job that cuts your time.")
		"library": return UiKit.t("The library. USE: a short lesson that teaches a skill.")
		"mess": return UiKit.t("The mess hall. USE: trade with Bhola in prison tokens.")
		"yard": return UiKit.t("The yard ring. Step in and someone will fight you.")
		"gate": return UiKit.t("The gate. USE: walk out when your time is served.") if day.can_leave() else UiKit.t("The gate. You'll walk out here when your time is served.")
	return UiKit.t("Workshop and library at the front, cells and mess hall at the back, the yard outside.")


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "interact":
			use())
	for b in [["fire", "JAB"], ["fire_left", "JAB"], ["reload", "HEAVY"], ["ads", "BLOCK"], ["crouch", "SLIP"]]:
		touch.set_button_label(b[0], UiKit.t(b[1]))
	for id in ["swap", "prone", "jump"]:
		touch.set_button_visible(id, false)
	var top := VBoxContainer.new()
	top.name = "Clock"
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.custom_minimum_size = Vector2(760, 0)
	top.position.y = 10
	top.add_theme_constant_override("separation", 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(top)
	top.add_child(_centered(UiKit.t("KALAPUR CENTRAL") if not practice else UiKit.t("KALAPUR CENTRAL · PRACTICE STAY"), 14, UiKit.MUTED))
	time_label = _centered("", 32, UiKit.TEXT)
	time_label.name = "Time"
	top.add_child(time_label)
	stats_label = _centered("", 16, UiKit.MUTED)
	stats_label.name = "Stats"
	top.add_child(stats_label)
	place_label = _centered("", 18, UiKit.WARN)
	place_label.name = "Place"
	place_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(place_label)
	var bars := HBoxContainer.new()
	bars.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bars.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bars.position.y = 150
	bars.add_theme_constant_override("separation", 30)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(bars)
	me_bars = _bar(UiKit.OK)
	them_bars = _bar(UiKit.BAD)
	bars.add_child(me_bars)
	bars.add_child(them_bars)
	banner = UiKit.label("", 26, UiKit.TEXT)
	banner.name = "Banner"
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.position.y = 176
	banner.custom_minimum_size = Vector2(860, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_layer.add_child(banner)
	hint = UiKit.label(UiKit.t("Walk to a place and press USE. JAB, HEAVY, BLOCK and SLIP are your fists: only the yard ring is for fighting."), 18, UiKit.TEXT)
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.custom_minimum_size = Vector2(620, 0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.position.y -= 150
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(hint)


func _centered(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _glass() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.04, 0.62)
	sb.set_content_margin_all(12)
	sb.set_corner_radius_all(8)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(1)
	return sb


func _bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(260, 12)
	b.max_value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	b.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	b.add_theme_stylebox_override("background", bg)
	return b


func _process(dt: float) -> void:
	if game == null or player == null or time_label == null:
		return
	var d := game.day
	time_label.text = (UiKit.t("Time served. The gate is open.") if d.left_s <= 0.0 else UiKit.t("Time left %s") % PrisonDay.clock(d.left_s))
	stats_label.text = stats_line(d)
	var st := game.station()
	place_label.text = place_line(st, d, game.bout)
	me_bars.visible = game.bout
	them_bars.visible = game.bout
	if game.bout:
		me_bars.value = player.vitals.health
		them_bars.value = game.challenger.vitals.health
	if game.venue.weather:
		game.venue.weather.indoors = not PrisonVenue.in_yard(rig.global_position)
	if panel and (st != _panel_for or d.in_solitary()):
		_close_panel()
	if _live and is_instance_valid(_live):
		_live.text = live_line(d)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""
	_hint_t -= dt
	hint.visible = _hint_t > 0.0


static func stats_line(d: PrisonDay) -> String:
	var line := UiKit.t("Tokens %d · Respect %d") % [d.tokens, d.respect]
	if d.work_off_left() > 0:
		line += " · " + UiKit.t("work can cut %d min") % d.work_off_left()
	if d.has_contraband():
		line += " · " + UiKit.t("carrying contraband")
	return line


## The job's or lesson's clock line (also used by tests).
static func live_line(d: PrisonDay) -> String:
	if not d.job.is_empty():
		if d.job.state == "inspect":
			return UiKit.t("The foreman checks your units… %d s") % int(ceil(C.JOB_MIN_S - d.job.t))
		return UiKit.t("Unit %d of %d · mistakes %d of %d · %d s") % [int(d.job.unit) + 1, int(d.job.units), int(d.job.mistakes), C.MISTAKE_LIMIT, int(d.job.t)]
	if not d.lesson.is_empty():
		return UiKit.t("Reading for %d s") % int(d.lesson.t)
	return ""


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.OK if kind == "good" else (UiKit.BAD if kind in ["bad", "guard"] else UiKit.TEXT))
	_banner_t = 4.5
	if kind == "guard":
		Haptics.buzz(120, 0.6)
	if panel:
		_open_panel(_panel_for)


# ---------------------------------------------------------------- the places' panels

## USE: opens the panel for the place I'm at (also from tests).
func use() -> void:
	var st := game.station()
	if st == "" or st == "yard" or game.bout:
		return
	if panel and _panel_for == st:
		_close_panel()
		return
	_open_panel(st)


func _close_panel() -> void:
	if panel:
		_layer.remove_child(panel)
		panel.queue_free()
	panel = null
	_panel_for = ""
	_live = null


func _open_panel(st: String) -> void:
	if panel:   # (a button in the old panel may still be emitting: take it out now, free it later)
		_layer.remove_child(panel)
		panel.queue_free()
	_panel_for = st
	panel = PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(620, 0)
	panel.add_theme_stylebox_override("panel", _glass())
	_layer.add_child(panel)
	_panel_box = VBoxContainer.new()
	_panel_box.add_theme_constant_override("separation", 8)
	panel.add_child(_panel_box)
	_live = null
	match st:
		"workshop": _workshop_panel()
		"library": _library_panel()
		"mess": _mess_panel()
		"bunk": _bunk_panel()
		"gate": _gate_panel()
	var close := UiKit.button(UiKit.t("Close"), 18, _close_panel)
	close.name = "Close"
	_panel_box.add_child(close)


func _title(text: String) -> void:
	_panel_box.add_child(UiKit.label(text, 24, UiKit.TEXT))


func _text(text: String, color := UiKit.MUTED, size := 17) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_box.add_child(l)
	return l


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	_panel_box.add_child(r)
	return r


func _workshop_panel() -> void:
	var d := game.day
	_title(UiKit.t("The workshop"))
	if d.job.is_empty():
		_text(UiKit.t("Build what the blueprint shows, part by part. A finished job takes %d minutes off your time (work can cut at most 30 %% of a sentence) and pays %d tokens.") % [C.JOB_MINUTES_OFF, C.JOB_TOKENS])
		for kind in C.JOBS:
			var k: String = kind
			var b := UiKit.button(UiKit.t(C.JOBS[k].name), 20, func() -> void:
				if game.day.start_job(k):
					_open_panel("workshop"))
			b.name = "Job_" + k
			_panel_box.add_child(b)
		return
	_text(UiKit.t(C.JOBS[d.job.kind].name), UiKit.TEXT, 19)
	var blueprint := _row()
	blueprint.name = "Blueprint"
	if d.job.state == "build":
		for i in (d.job.order as Array).size():
			var part: String = d.job.order[i]
			var l := UiKit.label(("✓ " if i < d.job.step else ("▶ " if i == d.job.step else "")) + UiKit.t(C.PART_NAMES[part]), 17,
				UiKit.OK if i < d.job.step else (UiKit.WARN if i == d.job.step else UiKit.MUTED))
			blueprint.add_child(l)
		var parts := _row()
		parts.name = "Parts"
		for part in C.JOBS[d.job.kind].parts:
			var p: String = part
			var b := UiKit.button(UiKit.t(C.PART_NAMES[p]), 20, func() -> void:
				var r := game.day.pick(p)
				if r == "wrong":
					_on_announced(UiKit.t("Wrong part. Start this unit again."), "bad")
				else:
					_open_panel("workshop"))
			b.name = "Part_" + p
			b.custom_minimum_size = Vector2(140, 64)
			parts.add_child(b)
	_live = _text(live_line(d), UiKit.WARN)
	_live.name = "Live"


func _library_panel() -> void:
	var d := game.day
	_title(UiKit.t("The library"))
	if d.lesson.is_empty():
		_text(UiKit.t("Short lessons from the volunteer teacher. Read, then answer two questions. A skill you learn here stays with your character."))
		for id in C.LESSONS:
			var l: String = id
			var learned := d.skills.has(C.LESSONS[l].skill)
			var b := UiKit.button((UiKit.t("Learned: ") if learned else "") + UiKit.t(C.LESSONS[l].name), 20, func() -> void:
				if game.day.start_lesson(l):
					_open_panel("library"))
			b.name = "Lesson_" + l
			b.disabled = learned
			_panel_box.add_child(b)
		return
	var id: String = d.lesson.id
	_text(UiKit.t(C.LESSONS[id].name), UiKit.TEXT, 19)
	if int(d.lesson.q) < 0:
		var pages := PrisonDay.lesson_pages(id)
		_text("%d / %d" % [int(d.lesson.page) + 1, pages.size()])
		var page := _text(str(pages[int(d.lesson.page)]), UiKit.TEXT, 20)
		page.name = "Page"
		var nxt := UiKit.button(UiKit.t("Next"), 20, func() -> void:
			game.day.lesson_next()
			_open_panel("library"))
		nxt.name = "Next"
		_panel_box.add_child(nxt)
	else:
		var q: Array = PrisonDay.lesson_quiz(id)[int(d.lesson.q)]
		_text(str(q[0]), UiKit.TEXT, 20)
		for i in (q[1] as Array).size():
			var choice := i
			var b := UiKit.button(str(q[1][i]), 19, func() -> void:
				game.day.lesson_answer(choice)
				if panel:
					_open_panel("library"))
			b.name = "Answer_%d" % i
			_panel_box.add_child(b)
	_live = _text(live_line(d), UiKit.MUTED)


func _mess_panel() -> void:
	var d := game.day
	_title(UiKit.t("Bhola's counter"))
	_text(UiKit.t("Prison tokens only: you earn them in the workshop and the yard. Guards search people; contraband they find is taken and you go to solitary."))
	for item in C.GOODS:
		var it: String = item
		var g: Dictionary = C.GOODS[it]
		var label := UiKit.t("%s · %d tokens") % [UiKit.t(g.name), int(g.price)] + (" · " + UiKit.t("contraband") if g.contraband else "")
		var b := UiKit.button(label, 19, func() -> void:
			if game.day.buy(it):
				_on_announced(UiKit.t("Bhola slides it across the counter."), "info")
			else:
				_on_announced(UiKit.t("Not enough tokens."), "bad"))
		b.name = "Buy_" + it
		b.disabled = d.tokens < int(g.price)
		_panel_box.add_child(b)
	if int(d.carrying.get("tea", 0)) > 0:
		var tea := UiKit.button(UiKit.t("Drink the tea (breath back)"), 19, func() -> void:
			if game.day.drink_tea():
				player.melee.stamina = MeleeConfig.STAMINA_MAX
				_open_panel("mess"))
		tea.name = "Tea"
		_panel_box.add_child(tea)
	_text(carrying_line(d), UiKit.TEXT)


static func carrying_line(d: PrisonDay) -> String:
	var parts: Array[String] = []
	for k in d.carrying:
		parts.append("%s × %d" % [UiKit.t(C.GOODS[k].name) if C.GOODS.has(k) else str(k), int(d.carrying[k])])
	return UiKit.t("You carry: %s") % (", ".join(parts) if not parts.is_empty() else UiKit.t("nothing"))


func _bunk_panel() -> void:
	var d := game.day
	_title(UiKit.t("Your cell"))
	_text(UiKit.t("Sentence: %d minutes. Time left %s.") % [d.sentence_minutes, PrisonDay.clock(d.left_s)], UiKit.TEXT)
	_text(UiKit.t("Work has cut %d minutes; it can cut %d more.") % [d.worked_off_min, d.work_off_left()])
	_text(carrying_line(d))
	_panel_box.add_child(UiKit.label(UiKit.t("Contacts"), 19, UiKit.TEXT))
	if d.contacts.is_empty():
		_text(UiKit.t("Nobody trusts you yet. Respect from the yard and the workshop opens doors."))
	for id in d.contacts:
		var c := PrisonDay.contact(id)
		_text("%s, %s: %s" % [c.name, UiKit.t(c.role), UiKit.t(c.job)], UiKit.OK)
	var safe := UiKit.button(UiKit.t("I feel targeted: ask for a safe cell"), 18, func() -> void:
		if sync == null:
			_on_announced(UiKit.t("In a real sentence this moves you to the protected wing and a moderator reads it."), "info")
		elif await sync.safe_cell():
			_on_announced(UiKit.t("Noted. A guard moves you to the protected wing tonight, and a moderator reads your request."), "info"))
	safe.name = "SafeCell"
	_panel_box.add_child(safe)


func _gate_panel() -> void:
	var d := game.day
	_title(UiKit.t("The gate"))
	if not d.can_leave():
		_text(UiKit.t("The guard checks the board: %s still to serve.") % PrisonDay.clock(d.left_s), UiKit.TEXT)
		return
	_text(UiKit.t("Your time is served. Your things are in a paper bag at the window."), UiKit.TEXT)
	var out := UiKit.button(UiKit.t("Walk out"), 24, func() -> void: game.walk_out())
	out.name = "WalkOut"
	out.custom_minimum_size = Vector2(0, 64)
	_panel_box.add_child(out)


# ---------------------------------------------------------------- leaving

## The stay in a few lines (also used by tests).
static func summary_lines(d: PrisonDay, is_practice: bool) -> Array[String]:
	var out: Array[String] = [UiKit.t("You walked out of Kalapur Central.")]
	out.append(UiKit.t("Jobs done: %d (%d minutes off)") % [int(d.stats.jobs), int(d.stats.minutes_off)])
	out.append(UiKit.t("Lessons learned: %d") % int(d.stats.lessons))
	out.append(UiKit.t("Yard fights won: %d of %d · respect %d") % [int(d.stats.wins), int(d.stats.fights), d.respect])
	if not d.contacts.is_empty():
		var names: Array[String] = []
		for id in d.contacts:
			names.append(str(PrisonDay.contact(id).name))
		out.append(UiKit.t("Contacts with work for you: %s") % ", ".join(names))
	if is_practice:
		out.append(UiKit.t("A practice stay: nothing is saved."))
	return out


func _on_walked_out() -> void:
	_close_panel()
	result_box = PanelContainer.new()
	result_box.name = "Results"
	result_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	result_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	result_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	result_box.add_theme_stylebox_override("panel", _glass())
	_layer.add_child(result_box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	result_box.add_child(col)
	for i in summary_lines(game.day, practice).size():
		col.add_child(UiKit.label(summary_lines(game.day, practice)[i], 26 if i == 0 else 19, UiKit.TEXT if i == 0 else UiKit.MUTED))
	if not practice:   # AC9: the moment is the player's to keep
		var keep := UiKit.button(UiKit.t("Keep this in my Memory Book"), 20, func() -> void: keep_moment())
		keep.name = "Keep"
		col.add_child(keep)
	col.add_child(UiKit.button(UiKit.t("Back to the city"), 22, _leave))
	if sync:
		var r: Dictionary = await sync.leave()
		if r.get("first", false) and is_instance_valid(col):
			col.add_child(UiKit.label(UiKit.t("Your crew knows you're out."), 17, UiKit.OK))
	LiveOps.track("prison_leave", {"practice": practice, "jobs": game.day.stats.jobs, "lessons": game.day.stats.lessons,
		"fights": game.day.stats.fights, "searches": game.day.stats.searches})


## The gate moment in my Memory Book (once).
func keep_moment() -> void:
	if kept:
		return
	kept = true
	MemoryMoments.add("prison", UiKit.t("Out of Kalapur Central"), moment_text(game.day))
	_on_announced(UiKit.t("Kept in your Memory Book."), "good")


static func moment_text(d: PrisonDay) -> String:
	var text := UiKit.t("%d minutes inside. Out through the gate into the rain.") % d.sentence_minutes
	if d.stats.wins > 0:
		text += " " + UiKit.t("The yard remembers %d wins.") % int(d.stats.wins)
	if not d.contacts.is_empty():
		text += " " + UiKit.t("%s has work for you.") % str(PrisonDay.contact(d.contacts[-1]).name)
	return text


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
