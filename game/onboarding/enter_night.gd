class_name EnterNight
extends Node3D
## Enter the Night (DR-004): the required steps played as short scenes in Kalapur. The door (age), the table
## (terms, privacy, rules, signature), the mirror (character), the wall (street name) and the jacket (out into the
## lane). Steps come from OnboardingFlow and can't be skipped or reordered (AC1); the server decides everything
## (DR-005, DR-006). Every scene uses the shared night look (NightKit) and respects reduced motion (D-1031).

const Step := OnboardingFlow.Step
const LOBBY := "res://game/scenes/boot/boot.tscn"
const SCENE := "res://game/onboarding/enter_night.tscn"
const CHECK_DELAY := 0.25              ## live name check after typing stops (AC10: answers within 500 ms)
const SPRAY_STYLES := [
	{"color": Color(1.5, 0.3, 0.7), "outline": Color("1a0610"), "size": 150},
	{"color": Color(0.25, 1.3, 1.5), "outline": Color("04161a"), "size": 140},
	{"color": Color(1.4, 1.15, 0.2), "outline": Color("1c1504"), "size": 160},
	{"color": Color(1.1, 1.1, 1.1), "outline": Color("101010"), "size": 130},
	{"color": Color(1.5, 0.45, 0.12), "outline": Color("200802"), "size": 150},
]
const LIGHT_PRESETS := ["neon", "rain", "sodium", "dawn"]

static var plan: Array = []            ## steps to play (set by boot through start())
static var status := {}                ## {adult, need, versions, …} from the server

var api = SocialApi.new()
var with_backend := true               ## tests: false (no server calls, no scene change)
var steps: Array = []
var step: int = -1
var reduced := false
var record := CharacterRecord.new()
var name_text := ""
var name_state := ""                   ## "", checking, available, warning, taken, blocked, offline, saved
var suggestions: Array = []
var spray_style := 0
var papers: Array = []
var ticks := {}
var opt_stats := false                 ## AC5: off unless chosen
var opt_news := false
var signed := false
var light_preset := "sodium"
var face_note := ""
var finished := false
var caption := ""

var _ui: CanvasLayer
var _panel: Control
var _caption_label: Label
var _message: Label
var _fade: ColorRect
var _cam: Camera3D
var _env: Environment
var _weather: Weather
var _stations := {}
var _door: Node3D
var _peephole: MeshInstance3D
var _wheels := {}
var _date_field: LineEdit
var _reader: Control
var _pad: SignaturePad
var _person: StandInHuman
var _key: OmniLight3D
var _rim: OmniLight3D
var _bulb: OmniLight3D
var _spray: Label3D
var _name_input: LineEdit
var _name_status: Label
var _suggest_row: HBoxContainer
var _check_timer: Timer
var _jacket: Node3D
var _lane_door: Node3D
var _lane_light: OmniLight3D
var _editor_tab := "face"


## Boot calls this with the server's answers; it opens the scene when anything is left to do.
static func start(tree: SceneTree, server_status: Dictionary) -> bool:
	var s := OnboardingFlow.steps(server_status)
	if s.is_empty():
		return false
	plan = s
	status = server_status
	tree.change_scene_to_file.call_deferred(SCENE)
	return true


func _ready() -> void:
	reduced = Settings.reduced_motion()
	steps = plan.duplicate()
	papers = OnboardingFlow.papers_to_show(status)
	for p in papers:
		ticks[p] = false
	_build_world()
	_build_ui()
	_check_timer = Timer.new()
	_check_timer.one_shot = true
	_check_timer.wait_time = CHECK_DELAY
	_check_timer.timeout.connect(check_name)
	add_child(_check_timer)
	if steps.is_empty():
		steps = [Step.JACKET]
	goto(steps[0])


func _process(delta: float) -> void:
	if _bulb and step == Step.MIRROR and not reduced:          # the flickering bulb over the mirror
		_bulb.light_energy = 1.4 if fmod(Time.get_ticks_msec() * 0.001, 2.9) > 0.08 else 0.2


# ---------------------------------------------------------------- steps

func goto(s: int) -> void:
	step = s
	_clear_panel()
	_say("")
	if _weather:
		_weather.visible = s in [Step.DOOR, Step.WALL, Step.JACKET]
	match s:
		Step.LOCKED: _show_lock()
		Step.DOOR: _show_door()
		Step.TABLE: _show_table()
		Step.MIRROR: _show_mirror()
		Step.WALL: _show_wall()
		Step.JACKET: _show_jacket()
	_place_camera(s)
	_cut()


## Moves on to the next step in the plan; after the last one, back to the lobby.
func next() -> void:
	var i := steps.find(step)
	if i >= 0 and i + 1 < steps.size():
		goto(steps[i + 1])
	else:
		finish()


func finish() -> void:
	finished = true
	plan = []
	if with_backend:
		get_tree().change_scene_to_file.call_deferred(next_scene())


## After the jacket: the first night (lane and garage) until it's done, then the lobby.
static func next_scene() -> String:
	return TutorialProgress.next_scene()


func _cut() -> void:
	if _fade == null:
		return
	_fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.35)


# ---------------------------------------------------------------- LOCKED (AC3)

func _show_lock() -> void:
	var box := _center_box(720)
	var t := UiKit.label("AFTERHOURS is for adults (18+)", 34, UiKit.TEXT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var m := UiKit.label("Come back when you're older.", 22, UiKit.MUTED)
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(m)
	if _peephole:
		_peephole.visible = false


# ---------------------------------------------------------------- DOOR: age (step 1, AC2)

func _show_door() -> void:
	_say(UiKit.t("Kalapur doesn't let kids in after dark. When were you born?"))
	_peephole.visible = true
	var box := _center_box(620, 70)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var now_year := int(Time.get_datetime_dict_from_system().year)
	var month_names := [UiKit.t("JAN"), UiKit.t("FEB"), UiKit.t("MAR"), UiKit.t("APR"), UiKit.t("MAY"), UiKit.t("JUN"),
		UiKit.t("JUL"), UiKit.t("AUG"), UiKit.t("SEP"), UiKit.t("OCT"), UiKit.t("NOV"), UiKit.t("DEC")]
	var specs := {"d": [UiKit.t("Day"), 1, 31, 1, []], "m": [UiKit.t("Month"), 1, 12, 1, month_names],
		"y": [UiKit.t("Year"), 1900, now_year, now_year - 20, []]}
	_wheels.clear()
	for k in OnboardingFlow.locale_order(OS.get_locale()):
		var w := FlipWheel.new()
		w.title = specs[k][0]
		w.min_value = specs[k][1]
		w.max_value = specs[k][2]
		w.start = specs[k][3]
		w.value = specs[k][3]
		w.names = specs[k][4]
		w.changed.connect(func(_v: int) -> void: _fit_days())
		row.add_child(w)
		_wheels[k] = w
	var alt := CheckButton.new()
	alt.text = UiKit.t("Type the date instead")
	alt.add_theme_font_size_override("font_size", 18)
	box.add_child(alt)
	_date_field = LineEdit.new()
	_date_field.placeholder_text = UiKit.t("YYYY-MM-DD")
	_date_field.visible = false
	_date_field.custom_minimum_size = Vector2(0, 56)
	_date_field.add_theme_font_size_override("font_size", 22)
	box.add_child(_date_field)
	alt.toggled.connect(func(on: bool) -> void:
		_date_field.visible = on
		row.visible = not on)
	var go := UiKit.button("Confirm", 24, func() -> void: await confirm_age())
	go.custom_minimum_size = Vector2(0, 64)
	box.add_child(go)
	_message = UiKit.label("", 18, UiKit.MUTED)
	box.add_child(_message)


## The day wheel never offers a day the month doesn't have (no 31 June, 29 Feb only in leap years).
func _fit_days() -> void:
	var y: int = _wheels.y.value if _wheels.y.touched else 2000
	var m: int = _wheels.m.value if _wheels.m.touched else 1
	_wheels.d.set_range(1, OnboardingFlow.days_in(m, y))


## The date chosen as [y, m, d], or [] when it isn't complete or real.
func chosen_date() -> Array:
	if _date_field and _date_field.visible:
		return OnboardingFlow.parse_iso(_date_field.text)
	for k in ["d", "m", "y"]:
		if not (_wheels[k] as FlipWheel).touched:
			return []
	var y: int = _wheels.y.value
	var m: int = _wheels.m.value
	var d: int = _wheels.d.value
	return [y, m, d] if OnboardingFlow.valid_date(y, m, d) else []


func pick_date(y: int, m: int, d: int) -> void:
	_wheels.y.set_value(y)
	_wheels.m.set_value(m)
	_fit_days()
	_wheels.d.set_value(d)


func confirm_age() -> void:
	var dt := chosen_date()
	if dt.is_empty():
		UiKit.set_message(_message, "Turn all three wheels to your date of birth.", UiKit.WARN)
		return
	var r: Dictionary = await api.age_confirm(OnboardingFlow.iso(dt[0], dt[1], dt[2]))
	if not r.ok:
		var offline := int(r.get("code", -1)) == 0
		UiKit.set_message(_message, UiKit.t("You need the internet to check your age.") if offline else str(r.error), UiKit.BAD)
		return
	if bool(r.data.get("adult", false)):
		await _open_door(_door)
		next()
	else:
		var now := int(Time.get_unix_time_from_system() * 1000.0)
		OnboardingFlow.save_lock(OnboardingFlow.lock_from_server(int(r.data.get("blocked_until", 0)), now))
		_say(UiKit.t("Come back when you're older."))
		goto(Step.LOCKED)


func _open_door(d: Node3D) -> void:
	if reduced or not is_inside_tree():
		d.rotation.y = -1.6
		return
	var tw := create_tween()
	tw.tween_property(d, "rotation:y", -1.6, 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished


# ---------------------------------------------------------------- TABLE: papers and signature (step 2, AC4–AC6)

func _show_table() -> void:
	_say(UiKit.t("Three papers and a pen. Read them, tick them, sign."))
	var box := _side_box(560)
	for p: String in papers:
		var card := UiKit.card()
		var col := VBoxContainer.new()
		card.add_child(col)
		col.add_child(UiKit.label(LegalTexts.title(p), 22, UiKit.TEXT))
		var line := UiKit.label(LegalTexts.summary_line(p), 17, UiKit.MUTED)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(line)
		var row := HBoxContainer.new()
		col.add_child(row)
		var read := UiKit.button("Read", 18, func() -> void: open_paper(p))
		read.custom_minimum_size = Vector2(120, 52)
		row.add_child(read)
		var tick := CheckBox.new()
		tick.text = UiKit.t("I agree")
		tick.add_theme_font_size_override("font_size", 18)
		tick.toggled.connect(func(on: bool) -> void: ticks[p] = on)
		tick.name = "tick_" + p
		row.add_child(tick)
		box.add_child(card)
	var stats := CheckBox.new()
	stats.text = UiKit.t("Share anonymous stats to improve the game (optional)")
	stats.add_theme_font_size_override("font_size", 16)
	stats.toggled.connect(func(on: bool) -> void: opt_stats = on)
	box.add_child(stats)
	var news := CheckBox.new()
	news.text = UiKit.t("Send me news about AFTERHOURS (optional)")
	news.add_theme_font_size_override("font_size", 16)
	news.toggled.connect(func(on: bool) -> void: opt_news = on)
	box.add_child(news)
	box.add_child(UiKit.label("Sign with your finger on the line:", 17, UiKit.TEXT))
	_pad = SignaturePad.new()
	_pad.signed.connect(func() -> void: await sign_papers())
	box.add_child(_pad)
	var sign := UiKit.button("Sign", 20, func() -> void: _pad.sign_now())
	sign.custom_minimum_size = Vector2(0, 56)
	box.add_child(sign)
	box.add_child(UiKit.label(LegalTexts.DRAFT_NOTE, 14, UiKit.MUTED))
	_message = UiKit.label("", 17, UiKit.MUTED)
	box.add_child(_message)


func all_ticked() -> bool:
	for p in papers:
		if not ticks.get(p, false):
			return false
	return true


func open_paper(p: String) -> void:
	if _reader and is_instance_valid(_reader):
		_reader.queue_free()
	var page := UiKit.page(LegalTexts.title(p))
	_reader = page.root
	_ui.add_child(_reader)
	(page.back as Button).pressed.connect(func() -> void: _reader.queue_free())
	var body: VBoxContainer = page.body
	var top := UiKit.label(LegalTexts.summary_line(p), 22, UiKit.OK)
	top.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(top)
	var text := RichTextLabel.new()
	text.text = LegalTexts.full_text(p)
	text.selection_enabled = true                 # AC4: selectable
	text.fit_content = true
	text.scroll_active = false
	text.add_theme_font_size_override("normal_font_size", 20)
	text.custom_minimum_size = Vector2(0, 200)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.name = "FullText"
	body.add_child(text)


## Signing sends the consent record: the papers' versions and the two optional ticks (AC5).
func sign_papers() -> void:
	if not all_ticked():
		_pad.clear()
		UiKit.set_message(_message, "Tick \"I agree\" on each paper first.", UiKit.WARN)
		return
	signed = true
	var versions: Dictionary = status.get("versions", {})
	var r: Dictionary = await api.consent_set(versions, opt_stats, opt_news)
	if not r.ok:
		signed = false
		_pad.clear()
		UiKit.set_message(_message, str(r.error), UiKit.BAD)
		return
	LiveOps.set_analytics_allowed(opt_stats)
	next()


# ---------------------------------------------------------------- MIRROR: character (step 3, AC7–AC9, AC13)

func _show_mirror() -> void:
	_clear_panel()   # presets, tabs and choices rebuild the panel: drop the old one instead of stacking another
	_say(UiKit.t("They know your face. Change it."))
	_rebuild_person()
	var box := _side_box(540)
	var choose := HBoxContainer.new()
	choose.add_theme_constant_override("separation", 10)
	box.add_child(choose)
	var face := UiKit.button("Use my face", 18, use_my_face)
	face.custom_minimum_size = Vector2(0, 56)
	choose.add_child(face)
	choose.add_child(UiKit.label("or start from a stranger:", 16, UiKit.MUTED))
	_message = UiKit.label(face_note, 16, UiKit.MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_message)
	var grid := GridContainer.new()
	grid.columns = 4
	box.add_child(grid)
	var presets := CharacterRecord.presets()
	for i in presets.size():
		var b := UiKit.button(CharacterRecord.PRESET_NAMES[i], 15, func() -> void: use_preset(i))
		b.custom_minimum_size = Vector2(120, 48)
		grid.add_child(b)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for t in [["face", "Face"], ["skin", "Skin"], ["hair", "Hair"], ["body", "Body"], ["outfit", "Outfit"], ["marks", "Marks"]]:
		var tb := UiKit.button(t[1], 16, func() -> void:
			_editor_tab = t[0]
			_show_mirror())
		tb.custom_minimum_size = Vector2(80, 48)
		tb.disabled = _editor_tab == t[0]
		tabs.add_child(tb)
	box.add_child(_editor_rows(_editor_tab))
	var lights := HBoxContainer.new()
	box.add_child(lights)
	lights.add_child(UiKit.label("Light:", 16, UiKit.MUTED))
	for lp: String in LIGHT_PRESETS:
		var lb := UiKit.button(lp.capitalize(), 15, func() -> void: set_light(lp))
		lb.disabled = light_preset == lp
		lights.add_child(lb)
	var done := UiKit.button("This is me", 22, func() -> void: await save_look())
	done.custom_minimum_size = Vector2(0, 60)
	box.add_child(done)


## The layers of the editor (AC9). Sliders and choices write straight into the record.
func _editor_rows(tab: String) -> Control:
	var col := VBoxContainer.new()
	match tab:
		"face":
			for s: String in CharacterRecord.FACE_SLIDERS:
				col.add_child(_slider(s.replace("_", " ").capitalize(), "face/" + s, -1.0, 1.0))
		"skin":
			col.add_child(_slider("Tone", "skin/tone", 0.0, 1.0))
			col.add_child(_choice("Undertone", "skin/undertone", CharacterRecord.UNDERTONES))
			col.add_child(_slider("Wrinkles", "skin/wrinkles", 0.0, 1.0))
			col.add_child(_slider("Freckles", "skin/freckles", 0.0, 1.0))
		"hair":
			col.add_child(_choice("Style", "hair/style", CharacterRecord.HAIR_STYLES))
			col.add_child(_choice("Colour", "hair/color", CharacterRecord.HAIR_COLORS))
			col.add_child(_slider("Density", "hair/density", 0.0, 1.0))
			col.add_child(_choice("Facial hair", "hair/facial", CharacterRecord.FACIAL))
		"body":
			col.add_child(UiKit.label("Body shape changes only how you look; everyone has the same hitbox.", 15, UiKit.MUTED))
			for b in ["height", "fat", "muscle", "shoulders"]:
				col.add_child(_slider(b.capitalize(), "body/" + b, 0.0, 1.0))
		"outfit":
			col.add_child(_choice("Outfit", "outfit/outfit", CharacterRecord.OUTFITS))
		"marks":
			col.add_child(UiKit.label("Tattoos and piercings are off unless you add them.", 15, UiKit.MUTED))
			for kind in [["tattoos", CharacterRecord.TATTOOS], ["piercings", CharacterRecord.PIERCINGS]]:
				var row := HFlowContainer.new()
				for id: String in kind[1]:
					var b := CheckButton.new()
					b.text = id.substr(4).replace("_", " ")
					b.button_pressed = id in record.data.marks[kind[0]]
					b.toggled.connect(func(_on: bool) -> void: record.toggle_mark(kind[0], id))
					row.add_child(b)
				col.add_child(row)
	return col


func _slider(title: String, path: String, lo: float, hi: float) -> Control:
	var row := HBoxContainer.new()
	var l := UiKit.label(title, 15, UiKit.TEXT)
	l.custom_minimum_size = Vector2(150, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = float(record.get_value(path))
	s.custom_minimum_size = Vector2(300, 40)
	s.value_changed.connect(func(v: float) -> void:
		record.set_value(path, v)
		_rebuild_person())
	row.add_child(s)
	return row


func _choice(title: String, path: String, options: Array) -> Control:
	var col := VBoxContainer.new()
	col.add_child(UiKit.label(title, 15, UiKit.TEXT))
	var row := HFlowContainer.new()
	for o: String in options:
		var b := UiKit.button(o.replace("hair_", "").replace("outfit_basic_", "").replace("_", " "), 14, func() -> void:
			record.set_value(path, o)
			_rebuild_person()
			_show_mirror())
		b.disabled = str(record.get_value(path)) == o
		row.add_child(b)
	col.add_child(row)
	return col


## "Use my face" (AC7, AC8). On-device face analysis is not built yet (P1, D-1032), so nothing is asked for and
## nothing is captured: the player is told why and picks a stranger instead. No camera, no upload, no file.
func use_my_face() -> void:
	face_note = UiKit.t("Your photo would stay on this phone; only shape settings are saved. Face scan isn't ready yet, so pick a stranger for now.")
	if _message:
		UiKit.set_message(_message, face_note, UiKit.WARN)


func use_preset(i: int) -> void:
	record = CharacterRecord.presets()[i]
	_rebuild_person()
	_show_mirror()


## The four light setups at the mirror (DR-004 step 3, AC13): neon, rain, sodium streetlight, dawn.
func set_light(p: String) -> void:
	light_preset = p
	match p:
		"neon":
			_key.light_color = Color(1.0, 0.25, 0.6)
			_key.light_energy = 2.2
			_rim.light_color = Color(0.2, 0.85, 1.0)
			_rim.light_energy = 2.0
		"rain":
			_key.light_color = Color(0.55, 0.68, 0.9)
			_key.light_energy = 1.3
			_rim.light_color = Color(0.8, 0.85, 1.0)
			_rim.light_energy = 0.8
		"sodium":
			_key.light_color = NightKit.SODIUM
			_key.light_energy = 2.0
			_rim.light_color = Color(0.4, 0.45, 0.6)
			_rim.light_energy = 0.6
		"dawn":
			_key.light_color = Color(1.0, 0.78, 0.6)
			_key.light_energy = 1.8
			_rim.light_color = Color(0.7, 0.8, 1.0)
			_rim.light_energy = 1.0
	if step == Step.MIRROR:
		_show_mirror()


func _rebuild_person() -> void:
	var at: Vector3 = _stations[Step.MIRROR]
	if _person and is_instance_valid(_person):
		_person.queue_free()
	_person = StandInHuman.new()
	record.apply_to(_person)
	_person.position = at + Vector3(-0.7, 0, 0)
	_person.rotation.y = PI                       # facing the mirror (the camera), not the tiles
	_person.scale = Vector3.ONE * record.height_scale()
	add_child(_person)


func save_look() -> void:
	var code := record.to_code()
	Settings.set_value("profile", "avatar", code)
	if api.signed_in():
		var r: Dictionary = await api.appearance_set(record.to_dict())
		if not r.ok:
			UiKit.set_message(_message, str(r.error), UiKit.BAD)
			return
		await api.profile_update({"avatar_id": code})
	next()


# ---------------------------------------------------------------- WALL: street name (step 4, AC10)

func _show_wall() -> void:
	_say(UiKit.t("What does the city call you?"))
	var box := _bottom_box()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	_name_input = LineEdit.new()
	_name_input.placeholder_text = UiKit.t("Your street name")
	_name_input.max_length = 20
	_name_input.custom_minimum_size = Vector2(420, 60)
	_name_input.add_theme_font_size_override("font_size", 24)
	_name_input.text_changed.connect(type_name)
	_name_input.text = name_text
	row.add_child(_name_input)
	var go := UiKit.button("Spray it", 22, func() -> void: await claim_name())
	go.custom_minimum_size = Vector2(160, 60)
	row.add_child(go)
	_name_status = UiKit.label("", 17, UiKit.MUTED)
	box.add_child(_name_status)
	_suggest_row = HBoxContainer.new()
	box.add_child(_suggest_row)
	var styles := HBoxContainer.new()
	box.add_child(styles)
	styles.add_child(UiKit.label("Style:", 16, UiKit.MUTED))
	for i in SPRAY_STYLES.size():
		var b := UiKit.button(str(i + 1), 16, func() -> void: set_spray_style(i))
		b.custom_minimum_size = Vector2(52, 48)
		styles.add_child(b)
	_paint()


## Each key press paints the wall at once (AC10); the server check runs shortly after typing stops.
func type_name(t: String) -> void:
	name_text = t.strip_edges()
	name_state = ""
	suggestions = []
	_paint()
	_show_name_state()
	if _check_timer and is_inside_tree() and name_text.length() >= 3:
		_check_timer.start()


func set_spray_style(i: int) -> void:
	spray_style = clampi(i, 0, SPRAY_STYLES.size() - 1)
	_paint()


func _paint() -> void:
	if _spray == null:
		return
	var st: Dictionary = SPRAY_STYLES[spray_style]
	_spray.text = name_text
	_spray.modulate = st.color
	_spray.outline_modulate = st.outline
	_spray.font_size = int(st.size)


func check_name() -> void:
	var asked := name_text
	if asked.length() < 3:
		return
	name_state = "checking"
	var r: Dictionary = await api.name_check(asked)
	if asked != name_text:
		return                                        # the player kept typing; a newer check follows
	_take_name_answer(r)


func _take_name_answer(r: Dictionary) -> void:
	if not r.ok:
		if int(r.get("code", -1)) == 0:
			name_state = "offline"                    # AC10: hold the name, check it when online
			Settings.set_value("profile", "pending_name", name_text)
		else:
			name_state = "blocked"
			_name_hint(str(r.error), UiKit.BAD)
			return
	else:
		name_state = str(r.data.get("status", "available"))
		suggestions = r.data.get("suggestions", [])
	_show_name_state()


func _show_name_state() -> void:
	if _name_status == null:
		return
	for c in _suggest_row.get_children():
		c.queue_free()
	match name_state:
		"available": _name_hint(UiKit.t("Free. Spray it."), UiKit.OK)
		"warning": _name_hint(UiKit.t("This looks like a real full name. A street name keeps you private."), UiKit.WARN)
		"taken":
			_name_hint(UiKit.t("Someone already has that name. Try one of these:"), UiKit.WARN)
			for s in suggestions.slice(0, 3):
				_suggest_row.add_child(UiKit.button(str(s), 17, func() -> void:
					_name_input.text = str(s)
					type_name(str(s))))
		"blocked": _name_hint(UiKit.t("That name isn't allowed. Pick another one."), UiKit.BAD)
		"offline": _name_hint(UiKit.t("We'll check your name when you're online."), UiKit.MUTED)
		_: _name_hint("", UiKit.MUTED)


func _name_hint(text: String, c: Color) -> void:
	if _name_status:
		_name_status.text = text
		_name_status.add_theme_color_override("font_color", c)


func claim_name() -> void:
	if name_text.length() < 3:
		_name_hint(UiKit.t("At least 3 characters."), UiKit.WARN)
		return
	var r: Dictionary = await api.name_set(name_text)
	if not r.ok:
		_take_name_answer(r)
		if name_state == "offline":
			next()                                    # held on the phone; the lobby asks again when online
		return
	if not bool(r.data.get("ok", true)):
		name_state = "taken"
		suggestions = r.data.get("suggestions", [])
		_show_name_state()
		return
	name_state = "saved"
	Settings.set_value("profile", "pending_name", "")
	NetService.player_name = name_text
	next()


# ---------------------------------------------------------------- JACKET (step 5)

func _show_jacket() -> void:
	var box := _center_box(420, 140)
	var grab := UiKit.button("Grab the jacket", 24, func() -> void: await grab_jacket())
	grab.custom_minimum_size = Vector2(0, 72)
	box.add_child(grab)


func grab_jacket() -> void:
	_clear_panel()
	_jacket.visible = false
	_lane_light.light_energy = 3.0
	await _open_door(_lane_door)
	if bool(Settings.get_value("controls", "haptics")):
		Input.vibrate_handheld(250)                  # the phone buzzes
	_say(UiKit.t("Good. Now you look like nobody. Meet me at the docks before 4."))
	if is_inside_tree() and with_backend:
		await get_tree().create_timer(3.5).timeout
	finish()


# ---------------------------------------------------------------- UI helpers

## Caption from `left` to `right` px around the screen's centre line.
func _caption_span(left: float, right: float) -> void:
	if _caption_label == null:
		return
	_caption_label.custom_minimum_size = Vector2.ZERO
	_caption_label.offset_left = left
	_caption_label.offset_right = right
	_caption_label.offset_top = 24
	_caption_label.offset_bottom = 90


func _say(t: String) -> void:
	caption = t
	if _caption_label:
		_caption_label.text = t


func _clear_panel() -> void:
	_caption_span(-450.0, 450.0)
	if _panel:
		for c in _panel.get_children():
			_panel.remove_child(c)
			c.queue_free()


func _center_box(width: float, y := 0.0) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(width, 0)
	box.position = Vector2(-width / 2.0, -160 + y)
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)
	return box


func _side_box(width: float) -> VBoxContainer:
	_caption_span(-620.0, 620.0 - width - 40.0)               # the caption moves left of the panel
	var bg := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.05, 0.82)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	bg.offset_left = -width
	_panel.add_child(bg)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	return box


func _bottom_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.custom_minimum_size = Vector2(640, 0)
	box.position = Vector2(-320, -250)
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	return box


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_panel)
	_caption_label = UiKit.label("", 24, UiKit.TEXT)
	_caption_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ui.add_child(_caption_label)
	_caption_span(-450.0, 450.0)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)


# ---------------------------------------------------------------- the five sets

func _place_camera(s: int) -> void:
	if s == Step.LOCKED:
		s = Step.DOOR
	var at: Vector3 = _stations[s]
	var eye: Vector3
	var target: Vector3
	match s:
		Step.DOOR:
			eye = at + Vector3(0.3, 1.65, 3.4)
			target = at + Vector3(0, 1.5, 0)
		Step.TABLE:
			eye = at + Vector3(-0.6, 1.75, 1.3)
			target = at + Vector3(-0.2, 0.8, -0.1)
		Step.MIRROR:                                  # the camera is the mirror, looking back at you
			eye = at + Vector3(0, 1.62, 1.55)
			target = at + Vector3(-0.15, 1.45, 0)
		Step.WALL:
			eye = at + Vector3(0, 1.6, 4.5)
			target = at + Vector3(0, 2.0, 0)
		Step.JACKET:
			eye = at + Vector3(-0.8, 1.6, 2.6)
			target = at + Vector3(0.3, 1.3, 0)
	_cam.global_transform = Transform3D(Basis.looking_at(target - eye), eye)
	_cam.current = true


func _box(parent: Node3D, pos: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return NightKit.mesh(parent, b, m, pos)


## A PartKit look under `parent` (D-1456), built once per key and shared.
func _part(parent: Node3D, key: String, at: Vector3, build: Callable, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 30.0, key)
	return n


func _build_world() -> void:
	var we := WorldEnvironment.new()
	_env = NightKit.environment("steady rain", Graphics.profile())
	we.environment = _env
	add_child(we)
	_cam = Camera3D.new()
	_cam.fov = 60.0
	add_child(_cam)
	for i in OnboardingFlow.ORDER.size():
		_stations[OnboardingFlow.ORDER[i]] = Vector3(i * 40.0, 0, 0)
	_build_door(_stations[Step.DOOR])
	_build_table(_stations[Step.TABLE])
	_build_mirror(_stations[Step.MIRROR])
	_build_wall(_stations[Step.WALL])
	_build_jacket(_stations[Step.JACKET])
	_weather = Weather.new()
	_weather.auto_lightning = false
	_weather.lit_streaks = true
	_weather.camera = _cam
	add_child(_weather)


## The rooftop stair-room door, a steel door with a peephole that slides open.
func _build_door(at: Vector3) -> void:
	var room := Node3D.new()
	room.position = at
	add_child(room)
	var roof := NightKit.wet_road(0.45)
	roof.set_shader_parameter("base_color", Color(0.09, 0.09, 0.095))
	_box(room, Vector3(0, -0.1, 1.5), Vector3(10, 0.2, 9), roof)
	var wall := NightKit.plaster(Color(0.42, 0.4, 0.36), 0.0, 0.6)
	_box(room, Vector3(-2.0, 1.4, -0.1), Vector3(3.0, 2.8, 0.25), wall)
	_box(room, Vector3(2.0, 1.4, -0.1), Vector3(3.0, 2.8, 0.25), wall)
	_box(room, Vector3(0, 2.55, -0.1), Vector3(1.0, 0.5, 0.25), wall)
	var steel := NightKit.paint(Color("3b4046"), 0.42, 0.85)
	_door = Node3D.new()
	_door.position = Vector3(0.48, 0, -0.05)
	room.add_child(_door)
	_box(_door, Vector3(-0.48, 1.15, 0), Vector3(0.95, 2.3, 0.06), steel)
	_part(_door, "onb_roof_door", Vector3.ZERO, OnboardingParts.roof_door)
	_part(room, "onb_door_frame", Vector3.ZERO, OnboardingParts.door_frame)
	_peephole = _box(_door, Vector3(-0.48, 1.62, 0.04), Vector3(0.22, 0.05, 0.02), NightKit.glow_mat(Color(1.0, 0.7, 0.4), 3.0))
	_peephole.visible = false
	# A caged bulkhead lamp over the door: the only light on the roof.
	var lamp_at := Vector3(0, 2.62, 0.16)
	_part(room, "onb_bulkhead", lamp_at, func(k: PartKit) -> void: OnboardingParts.bulkhead(k, NightKit.SODIUM))
	var bulk := OmniLight3D.new()
	bulk.position = lamp_at + Vector3(0, -0.1, 0.3)
	bulk.light_color = NightKit.SODIUM
	bulk.light_energy = 2.4
	bulk.omni_range = 7.0
	bulk.shadow_enabled = true
	room.add_child(bulk)
	var h := NightKit.halo(NightKit.SODIUM, 1.1, 0.5)
	h.position = lamp_at + Vector3(0, 0, 0.1)
	room.add_child(h)
	NightKit.set_road_lights(roof, [{"pos": room.position + lamp_at, "color": NightKit.SODIUM, "energy": 1.4}])


## A dim room: a table, a lamp, three folded papers and a pen.
func _build_table(at: Vector3) -> void:
	var room := Node3D.new()
	room.position = at
	add_child(room)
	var oxide := NightKit.concrete(Color(0.3, 0.13, 0.1))
	oxide.set_shader_parameter("polished", true)   # D-1533: a red-oxide room floor (as pavement, dark puddles on red read as blood)
	_box(room, Vector3(0, -0.1, 0), Vector3(5, 0.2, 5), oxide)
	var wall := NightKit.plaster(Color(0.28, 0.3, 0.33), 0.0, 0.4)
	_box(room, Vector3(0, 1.5, -2.0), Vector3(5, 3, 0.2), wall)
	_box(room, Vector3(-2.4, 1.5, 0), Vector3(0.2, 3, 5), wall)
	_part(room, "onb_table", Vector3(0, 0, -0.3), OnboardingParts.table)
	for i in 3:          # three folded papers, a pen
		_part(room, "onb_paper_%d" % i, Vector3(-0.45 + i * 0.42, 0.79, -0.25 + (i % 2) * 0.06),
			func(k: PartKit) -> void: OnboardingParts.paper(k, i), (i - 1) * 0.12)
	_part(room, "onb_pen", Vector3(0.55, 0.79, 0.0), OnboardingParts.pen, 0.4)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(-0.5, 1.6, -0.4)
	lamp.rotation_degrees = Vector3(-80, 0, 0)
	lamp.light_color = Color(1.0, 0.78, 0.5)
	lamp.light_energy = 6.0
	lamp.spot_range = 3.0
	lamp.spot_angle = 40.0
	lamp.shadow_enabled = true
	room.add_child(lamp)
	_part(room, "onb_table_lamp", Vector3(-0.5, 1.62, -0.4),
		func(k: PartKit) -> void: OnboardingParts.hanging_lamp(k, Color(1.0, 0.78, 0.5), 3.0 - 1.62))
	var bulb := NightKit.halo(Color(1.0, 0.78, 0.5), 0.35, 0.5)
	bulb.position = Vector3(-0.5, 1.58, -0.4)
	room.add_child(bulb)


## A cracked bathroom mirror and a flickering bulb; the player stands in front of it.
func _build_mirror(at: Vector3) -> void:
	var room := Node3D.new()
	room.position = at
	add_child(room)
	var tiles := NightKit.plaster(Color(0.62, 0.68, 0.66), 0.0, 0.25)
	var mosaic := NightKit.concrete(Color(0.36, 0.36, 0.38))
	mosaic.set_shader_parameter("mosaic", true)   # D-1533: mosaic tiles indoors, no rain puddles
	mosaic.set_shader_parameter("slab", 0.45)
	_box(room, Vector3(0, -0.1, 0), Vector3(4, 0.2, 5), mosaic)
	_box(room, Vector3(0, 1.5, -1.2), Vector3(4, 3, 0.2), tiles)
	_box(room, Vector3(-1.9, 1.5, 0.5), Vector3(0.2, 3, 4), tiles)
	_box(room, Vector3(1.9, 1.5, 0.5), Vector3(0.2, 3, 4), tiles)
	_part(room, "onb_bathroom", Vector3(0, 0, -1.1), func(k: PartKit) -> void: OnboardingParts.bathroom_wall(k, Color(0.62, 0.68, 0.66)))
	_key = OmniLight3D.new()
	_key.position = Vector3(-1.4, 2.0, 1.2)
	_key.omni_range = 5.0
	room.add_child(_key)
	_rim = OmniLight3D.new()
	_rim.position = Vector3(0.8, 2.1, -0.8)
	_rim.omni_range = 4.0
	room.add_child(_rim)
	_bulb = OmniLight3D.new()
	_bulb.position = Vector3(0, 2.6, 0.9)
	_bulb.light_color = Color(1.0, 0.92, 0.8)
	_bulb.light_energy = 1.4
	_bulb.omni_range = 4.0
	room.add_child(_bulb)
	set_light("sodium")


## A lane wall to spray the street name on, under a sodium lamp.
func _build_wall(at: Vector3) -> void:
	var room := Node3D.new()
	room.position = at
	add_child(room)
	var road := NightKit.wet_road(0.42)
	_box(room, Vector3(0, -0.1, 3), Vector3(14, 0.2, 10), road)
	_box(room, Vector3(0, 2.5, -0.15), Vector3(12, 5, 0.3), NightKit.brick(Color(0.45, 0.22, 0.15), 0.0, false))
	_part(room, "onb_lane_wall", Vector3.ZERO, OnboardingParts.lane_wall)
	var lamp := NightKit.street_lamp(room, Vector3(-4.2, 0, 1.6), NightKit.SODIUM, 4.6, -1.0, 0.6)
	var wash := OmniLight3D.new()                        # the lamp's light across the wall
	wash.position = Vector3(-1.5, 3.6, 1.6)
	wash.light_color = NightKit.SODIUM
	wash.light_energy = 1.6
	wash.omni_range = 8.0
	room.add_child(wash)
	NightKit.set_road_lights(road, [{"pos": lamp.pos, "color": NightKit.SODIUM, "energy": 1.4}])
	_spray = Label3D.new()
	_spray.position = Vector3(0.6, 2.2, 0.02)
	_spray.pixel_size = 0.008
	_spray.outline_size = 24
	_spray.shaded = true                                 # paint on brick: lit by the lamp like the wall
	_spray.double_sided = false
	room.add_child(_spray)


## The hook by the door with the jacket; the door opens onto the wet lane.
func _build_jacket(at: Vector3) -> void:
	var room := Node3D.new()
	room.position = at
	add_child(room)
	var oxide := NightKit.concrete(Color(0.3, 0.13, 0.1))
	oxide.set_shader_parameter("polished", true)   # D-1533: a red-oxide room floor (as pavement, dark puddles on red read as blood)
	_box(room, Vector3(0, -0.1, 0), Vector3(5, 0.2, 5), oxide)
	var wall := NightKit.plaster(Color(0.33, 0.5, 0.49), 0.0, 0.4)
	_box(room, Vector3(-1.15, 1.5, -0.6), Vector3(2.5, 3, 0.2), wall)
	_box(room, Vector3(1.9, 1.5, -0.6), Vector3(1.4, 3, 0.2), wall)
	_box(room, Vector3(0.65, 2.6, -0.6), Vector3(1.1, 0.8, 0.2), wall)
	_box(room, Vector3(-2.4, 1.5, 1.0), Vector3(0.2, 3, 3.4), wall)
	_box(room, Vector3(2.6, 1.5, 1.0), Vector3(0.2, 3, 3.4), wall)
	_box(room, Vector3(0, 3.0, 1.0), Vector3(5, 0.1, 3.4), NightKit.plaster(Color(0.7, 0.68, 0.62), 0.0, 0.2))
	_lane_door = Node3D.new()
	_lane_door.position = Vector3(1.2, 0, -0.55)
	room.add_child(_lane_door)
	_box(_lane_door, Vector3(-0.5, 1.1, 0), Vector3(1.0, 2.2, 0.05), NightKit.paint(Color("4a3020"), 0.7))
	_part(_lane_door, "onb_lane_door", Vector3.ZERO, OnboardingParts.lane_door)
	_part(room, "onb_lane_frame", Vector3(0.65, 0, -0.5), OnboardingParts.lane_frame)
	_part(room, "onb_coat_hook", Vector3(-1.2, 1.75, -0.5), OnboardingParts.coat_hook)
	_jacket = Node3D.new()
	_jacket.position = Vector3(-1.2, 1.3, -0.4)
	room.add_child(_jacket)
	_part(_jacket, "onb_jacket", Vector3.ZERO, OnboardingParts.jacket)   # an olive field jacket on the hook
	_lane_light = OmniLight3D.new()
	_lane_light.position = Vector3(0.6, 1.8, -2.4)
	_lane_light.light_color = NightKit.SODIUM
	_lane_light.light_energy = 0.0
	_lane_light.omni_range = 7.0
	room.add_child(_lane_light)
	var bulb := OmniLight3D.new()
	bulb.position = Vector3(0, 2.6, 1.0)
	bulb.light_color = Color(1.0, 0.9, 0.75)
	bulb.light_energy = 1.6
	bulb.omni_range = 5.0
	room.add_child(bulb)
