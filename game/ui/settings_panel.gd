class_name SettingsPanel
extends PanelContainer
## In-match settings for aim feel (CBT-011, CBT-012; first part of HUB-007).
## Everything is saved on the phone immediately.

signal closed

## On-screen controls of the current scene; when set, "Customize buttons" opens the layout editor.
var touch: TouchControls

const SLIDERS := [
	["look_sensitivity", "Look sensitivity", 0.2, 3.0],
	["ads_look_sensitivity", "Aiming (ADS) look sensitivity", 0.2, 3.0],
	["gyro_sensitivity", "Gyro sensitivity", 0.2, 4.0],
	["gyro_ads_sensitivity", "Gyro sensitivity while aiming", 0.2, 4.0],
	["ads_look_reddot", "Look: red dot", 0.1, 3.0],      # CBT-011 AC2: each scope has its own
	["ads_look_2x", "Look: 2× scope", 0.1, 3.0],
	["ads_look_4x", "Look: 4× scope", 0.1, 3.0],
	["gyro_reddot", "Gyro: red dot", 0.1, 4.0],
	["gyro_2x", "Gyro: 2× scope", 0.1, 4.0],
	["gyro_4x", "Gyro: 4× scope", 0.1, 4.0],
]
var _sliders := {}                 ## setting key → HSlider (reset_aim moves them back)
const GYRO_MODES := [["off", "Gyro off"], ["always", "Gyro always"], ["ads", "Gyro only when aiming"]]


var _scroll: ScrollContainer


func _ready() -> void:
	# Centred on screen and growing evenly both ways, so it never slides off an edge (owner's phone test,
	# 2026-12-12: it opened bottom-right with "Done" out of reach).
	custom_minimum_size = Vector2(760, 0)
	resized.connect(_centre)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.97)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)

	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 14)
	add_child(frame)
	# Header stays put while the list scrolls: the title and a close button on the right.
	var header := HBoxContainer.new()
	var title := _label("Aim settings", 30)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var x := CloseButton.new()
	x.name = "Close"
	x.tooltip_text = UiKit.t("Close")
	x.pressed.connect(func() -> void: closed.emit())
	header.add_child(x)
	frame.add_child(header)

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(760, 600)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(box)
	_fit()
	get_viewport().size_changed.connect(_fit)

	for s in SLIDERS:
		var row := HBoxContainer.new()
		var name_label := _label(s[1], 22)
		name_label.custom_minimum_size = Vector2(380, 0)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = s[2]
		slider.max_value = s[3]
		slider.step = 0.01   # fine enough for every default (the 4× scope is 0.32)
		slider.value = float(Settings.get_value("controls", s[0]))
		slider.custom_minimum_size = Vector2(240, 56)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value_label := _label("%.2f" % slider.value, 22)
		value_label.custom_minimum_size = Vector2(70, 0)
		var key: String = s[0]
		slider.value_changed.connect(func(v: float) -> void:
			value_label.text = "%.2f" % v
			Settings.set_value("controls", key, v))
		row.add_child(slider)
		row.add_child(value_label)
		box.add_child(row)
		_sliders[key] = slider
	# CBT-012 edge case: one tap puts every aim slider back to its default.
	var reset := Button.new()
	reset.name = "ResetAim"
	reset.text = UiKit.t("Reset aim to defaults")
	reset.custom_minimum_size = Vector2(0, 64)
	reset.add_theme_font_size_override("font_size", 20)
	reset.pressed.connect(reset_aim)
	box.add_child(reset)

	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 10)
	var group := ButtonGroup.new()
	var current := str(Settings.get_value("controls", "gyro_mode"))
	for m in GYRO_MODES:
		var b := Button.new()
		b.text = m[1]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = current == m[0]
		b.custom_minimum_size = Vector2(0, 64)
		b.add_theme_font_size_override("font_size", 20)
		var mode: String = m[0]
		b.pressed.connect(func() -> void: Settings.set_value("controls", "gyro_mode", mode))
		modes.add_child(b)
	box.add_child(modes)

	var invert := CheckButton.new()
	invert.text = UiKit.t("Invert gyro up/down")
	invert.add_theme_font_size_override("font_size", 22)
	invert.button_pressed = bool(Settings.get_value("controls", "gyro_invert_y"))
	invert.toggled.connect(func(on: bool) -> void: Settings.set_value("controls", "gyro_invert_y", on))
	box.add_child(invert)
	var invert_x := CheckButton.new()     # CBT-011 AC3: each axis
	invert_x.name = "GyroInvertX"
	invert_x.text = UiKit.t("Invert gyro left/right")
	invert_x.add_theme_font_size_override("font_size", 22)
	invert_x.button_pressed = Settings.get_value("controls", "gyro_invert_x") == true
	invert_x.toggled.connect(func(on: bool) -> void: Settings.set_value("controls", "gyro_invert_x", on))
	box.add_child(invert_x)

	var replay_intro := UiKit.button("Replay intro", 20, func() -> void:   # DR-003 AC9
		IntroScene.replay = true
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/intro/intro.tscn"))
	replay_intro.custom_minimum_size = Vector2(0, 60)
	box.add_child(replay_intro)
	var check := UiKit.button("Device check", 20, func() -> void:   # D-1174: measure this phone (HUB-001, GFX-003)
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/device_check/device_check.tscn"))
	check.name = "DeviceCheck"
	check.custom_minimum_size = Vector2(0, 60)
	box.add_child(check)
	var calm := CheckButton.new()
	calm.text = UiKit.t("Reduced motion and flashes")
	calm.add_theme_font_size_override("font_size", 22)
	calm.button_pressed = Settings.reduced_motion()
	calm.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "reduced_motion", on))
	box.add_child(calm)
	var words := CheckButton.new()        # UX-009: icons and people speak for themselves; words for whoever wants them
	words.name = "WordsUnderIcons"
	words.text = UiKit.t("Words under icons")
	words.add_theme_font_size_override("font_size", 22)
	words.button_pressed = Settings.get_value("accessibility", "words_under_icons") == true
	words.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "words_under_icons", on))
	box.add_child(words)
	var story := CheckButton.new()        # D-1761: people and clues speak in pictures; sentences for whoever wants them
	story.name = "StoryWords"
	story.text = UiKit.t("Words in the story")
	story.add_theme_font_size_override("font_size", 22)
	story.button_pressed = Settings.get_value("accessibility", "kv_words") == true
	story.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "kv_words", on))
	box.add_child(story)
	var blood := CheckButton.new()        # CBT-017: hits show a grey puff instead of red mist (Normal is the default)
	blood.name = "ReducedBlood"
	blood.text = UiKit.t("Reduced blood")
	blood.add_theme_font_size_override("font_size", 22)
	blood.button_pressed = ShotFx.reduced_blood()
	blood.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "reduced_blood", on))
	box.add_child(blood)
	var offers := CheckButton.new()       # DR-064 AC8: handler offers can be switched off entirely
	offers.name = "HandlerOffers"
	offers.text = UiKit.t("Secret offers from handlers (the Insider game)")
	offers.add_theme_font_size_override("font_size", 22)
	offers.button_pressed = Settings.get_value("privacy", "insider_offers") != false
	offers.toggled.connect(func(on: bool) -> void:
		Settings.set_value("privacy", "insider_offers", on)
		SocialApi.new().insider_prefs(on))
	box.add_child(offers)
	var classic := CheckButton.new()      # DR-010 AC2: the same features as a plain list
	classic.text = UiKit.t("Classic menu (instead of the hideout room)")
	classic.add_theme_font_size_override("font_size", 22)
	classic.button_pressed = bool(Settings.get_value("accessibility", "classic_menu"))
	classic.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "classic_menu", on))
	box.add_child(classic)
	_add_colour_modes(box)
	_add_volumes(box)
	var low := CheckButton.new()          # UX-008: nothing downloads by itself; data per match on the results screen
	low.name = "LowData"
	low.text = UiKit.t("Low-data mode (nothing downloads without asking)")
	low.add_theme_font_size_override("font_size", 22)
	low.button_pressed = DataMeter.low_data()
	low.toggled.connect(func(on: bool) -> void: DataMeter.set_low_data(on))
	box.add_child(low)
	box.add_child(UiKit.label(UiKit.t("Data used this session: %s") % DataMeter.pretty(DataMeter.session_bytes), 18, UiKit.MUTED))

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 10)
	var lang_group := ButtonGroup.new()
	for l in [["en", "English"], ["hi", "हिन्दी (beta)"], ["hinglish", "Hinglish"]]:
		var lb := Button.new()
		lb.text = l[1]
		lb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # language names stay in their own script
		lb.toggle_mode = true
		lb.button_group = lang_group
		lb.button_pressed = str(Settings.get_value("profile", "language")) == l[0]
		lb.custom_minimum_size = Vector2(0, 60)
		lb.add_theme_font_size_override("font_size", 20)
		var code: String = l[0]
		lb.pressed.connect(func() -> void:
			Settings.set_value("profile", "language", code)
			Settings.apply_language()
			Settings.sync_language_to_server()
			# Screens translate when they're built: rebuild the lobby now; in a match it applies from the next screen.
			var scene := get_tree().current_scene
			if scene and scene.scene_file_path in Graphics.MENU_SCENES:
				get_tree().reload_current_scene.call_deferred())
		lang_row.add_child(lb)
	box.add_child(lang_row)

	var vib := CheckButton.new()
	vib.text = UiKit.t("Vibrate when you hit or get hit")
	vib.add_theme_font_size_override("font_size", 22)
	vib.button_pressed = bool(Settings.get_value("controls", "haptics"))
	vib.toggled.connect(func(on: bool) -> void: Settings.set_value("controls", "haptics", on))
	box.add_child(vib)
	var vib_strength := HSlider.new()
	vib_strength.min_value = 0.2
	vib_strength.max_value = 1.0
	vib_strength.step = 0.1
	vib_strength.custom_minimum_size = Vector2(0, 48)
	vib_strength.value = float(Settings.get_value("controls", "haptic_strength"))
	vib_strength.value_changed.connect(func(v: float) -> void: Settings.set_value("controls", "haptic_strength", v))
	box.add_child(vib_strength)
	var sounds := CheckButton.new()
	sounds.text = UiKit.t("Show sound directions (gunshots red, footsteps white)")
	sounds.add_theme_font_size_override("font_size", 22)
	sounds.button_pressed = bool(Settings.get_value("audio", "sound_indicators"))
	sounds.toggled.connect(func(on: bool) -> void: Settings.set_value("audio", "sound_indicators", on))
	box.add_child(sounds)
	# FUT-009: squad voice. Voice with players you didn't queue with stays off unless you turn it on (AC3).
	for row in [["squad_voice", UiKit.t("Squad voice in matches")], ["voice_ptt", UiKit.t("Push to talk (hold the mic button)")],
			["voice_strangers", UiKit.t("Voice with players not in my party")]]:
		var vb := CheckButton.new()
		vb.name = "Voice_" + str(row[0])
		vb.text = str(row[1])
		vb.add_theme_font_size_override("font_size", 22)
		vb.button_pressed = bool(Settings.get_value("audio", str(row[0])))
		vb.toggled.connect(func(on: bool) -> void: Settings.set_value("audio", str(row[0]), on))
		box.add_child(vb)

	if touch and BackendService.status == BackendService.Status.CONNECTED:
		var phone := Button.new()   # PHN-001: in a match the phone is read only
		phone.text = UiKit.t("Phone (read only in a match)")
		phone.custom_minimum_size = Vector2(0, 64)
		phone.add_theme_font_size_override("font_size", 20)
		phone.pressed.connect(open_phone)
		box.add_child(phone)

	if touch:
		var customize := Button.new()
		customize.text = UiKit.t("Customize buttons (move, size, opacity, 3 layouts)")
		customize.custom_minimum_size = Vector2(0, 64)
		customize.add_theme_font_size_override("font_size", 20)
		customize.pressed.connect(open_hud_editor)
		box.add_child(customize)

	box.add_child(_label(tr("Text and button size"), 30))   # UX-005
	var scale_row := HBoxContainer.new()
	scale_row.add_theme_constant_override("separation", 10)
	var scale_group := ButtonGroup.new()
	var scale_names := [tr("Normal"), tr("Large"), tr("Extra large")]   # Settings.UI_SCALE_LABELS, translatable
	var scale_now := Settings.ui_scale_of(Settings.get_value("ui", "scale"))
	for i in Settings.UI_SCALES.size():
		var b := Button.new()
		b.text = scale_names[i]
		b.toggle_mode = true
		b.button_group = scale_group
		b.button_pressed = is_equal_approx(scale_now, Settings.UI_SCALES[i])
		b.custom_minimum_size = Vector2(0, 60)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		var v: float = Settings.UI_SCALES[i]
		b.pressed.connect(func() -> void: set_ui_scale(v))
		scale_row.add_child(b)
	box.add_child(scale_row)

	box.add_child(_label("Graphics", 30))
	var tiers := HBoxContainer.new()
	tiers.add_theme_constant_override("separation", 10)
	var tier_group := ButtonGroup.new()
	var current_tier := str(Settings.get_value("graphics", "quality_tier"))
	for t in [["auto", "Auto (%s)" % Graphics.tier_name(Graphics.detected)], ["low", "Low"], ["medium", "Medium"], ["high", "High"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_group = tier_group
		b.button_pressed = current_tier == t[0]
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 20)
		var value: String = t[0]
		b.pressed.connect(func() -> void:
			Settings.set_value("graphics", "quality_tier", value)
			Graphics.refresh())
		tiers.add_child(b)
	box.add_child(tiers)
	var fps_row := HBoxContainer.new()
	fps_row.add_theme_constant_override("separation", 10)
	var fps_group := ButtonGroup.new()
	var cap := int(Settings.get_value("graphics", "fps_cap"))
	for f in [[0, "FPS: tier default"], [30, "30 FPS (cooler phone)"], [60, "60 FPS"]]:
		var b := Button.new()
		b.text = f[1]
		b.toggle_mode = true
		b.button_group = fps_group
		b.button_pressed = cap == f[0]
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 20)
		var v: int = f[0]
		b.pressed.connect(func() -> void:
			Settings.set_value("graphics", "fps_cap", v)
			Graphics.refresh())
		fps_row.add_child(b)
	box.add_child(fps_row)
	box.add_child(_label(UiKit.t("Brightness"), 20))
	var bright := HSlider.new()   # D-1355
	bright.name = "Brightness"
	bright.min_value = 0
	bright.max_value = 100
	bright.step = 5
	bright.custom_minimum_size = Vector2(0, 48)
	bright.value = int(Settings.get_value("graphics", "brightness"))
	bright.value_changed.connect(func(v: float) -> void: Graphics.set_brightness(int(v)))
	box.add_child(bright)
	var saver := CheckButton.new()
	saver.text = UiKit.t("Battery saver (30 FPS)")
	saver.add_theme_font_size_override("font_size", 22)
	saver.button_pressed = bool(Settings.get_value("graphics", "battery_saver"))
	saver.toggled.connect(func(on: bool) -> void:
		Settings.set_value("graphics", "battery_saver", on)
		Graphics.refresh())
	box.add_child(saver)
	var perf := CheckButton.new()
	perf.text = UiKit.t("Show performance (FPS, draw calls)")
	perf.add_theme_font_size_override("font_size", 22)
	perf.button_pressed = bool(Settings.get_value("graphics", "show_performance"))
	perf.toggled.connect(func(on: bool) -> void: Settings.set_value("graphics", "show_performance", on))
	box.add_child(perf)
	box.add_child(_label("Detected: %s" % Graphics.detected_reason, 16))

	var rules := Button.new()   # SAF-014 AC5
	rules.text = UiKit.t("Community rules")
	rules.custom_minimum_size = Vector2(0, 64)
	rules.add_theme_font_size_override("font_size", 20)
	rules.pressed.connect(open_rules)
	box.add_child(rules)
	var tutorial := Button.new()   # ACC-007 AC4
	tutorial.text = UiKit.t("Replay tutorial")
	tutorial.custom_minimum_size = Vector2(0, 64)
	tutorial.add_theme_font_size_override("font_size", 20)
	tutorial.pressed.connect(func() -> void: TutorialGuide.replay(get_tree()))
	box.add_child(tutorial)

	var close := Button.new()
	close.text = UiKit.t("Done")
	close.custom_minimum_size = Vector2(0, 72)
	close.add_theme_font_size_override("font_size", 26)
	close.pressed.connect(func() -> void: closed.emit())
	box.add_child(close)


## The list is as tall as the screen allows (header and margins stay visible), at most 600.
func _fit() -> void:
	if _scroll == null or not is_inside_tree():
		return
	var h := get_viewport_rect().size.y
	_scroll.custom_minimum_size.y = clampf(h - 56.0 - 72.0 - 14.0 - 48.0, 240.0, 600.0)
	reset_size()
	_centre()


func _centre() -> void:
	if is_inside_tree():
		position = ((get_viewport_rect().size - size) / 2.0).round()


## A round "✕" drawn with lines, so it shows on every font.
class CloseButton extends Button:
	func _init() -> void:
		custom_minimum_size = Vector2(72, 72)
		flat = true
		focus_mode = Control.FOCUS_NONE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.42
		draw_circle(c, r, Color(1, 1, 1, 0.22 if is_hovered() or button_pressed else 0.12))
		var d := r * 0.45
		var col := Color(1, 1, 1, 0.95)
		draw_line(c + Vector2(-d, -d), c + Vector2(d, d), col, 4.0, true)
		draw_line(c + Vector2(d, -d), c + Vector2(-d, d), col, 4.0, true)


## UX-005: saved on the phone and applied at once to every screen.
func set_ui_scale(v: float) -> void:
	Settings.set_value("ui", "scale", v)
	Settings.apply_ui_scale()


## Hides this panel and opens the button layout editor over the live controls; comes back when it closes.
func open_phone() -> PhoneShell:
	var phone := PhoneShell.new()
	phone.in_match = true
	add_child(phone)
	phone.closed.connect(phone.queue_free)
	return phone


func open_hud_editor() -> HudEditor:
	var editor := HudEditor.new()
	editor.setup(touch)
	visible = false
	get_parent().add_child(editor)
	editor.closed.connect(func() -> void:
		editor.queue_free()
		visible = true)
	return editor


## SAF-014 AC5: the current Community rules, over the panel.
func open_rules() -> GuidelinesView:
	var g := GuidelinesView.new()
	visible = false
	get_parent().add_child(g)
	g.closed.connect(func() -> void:
		g.queue_free()
		visible = true)
	return g


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l


## UX-004: colour-blind presets with a live preview of the marks the game uses (each with its own shape too).


func _add_colour_modes(box: VBoxContainer) -> void:
	box.add_child(UiKit.label(UiKit.t("Colour mode"), 22, UiKit.TEXT))
	var row := HFlowContainer.new()
	row.name = "ColourModes"
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 10)
	box.add_child(row)
	var preview := HFlowContainer.new()
	preview.name = "ColourPreview"
	preview.add_theme_constant_override("h_separation", 10)
	preview.add_theme_constant_override("v_separation", 8)
	var group := ButtonGroup.new()
	for m in ColourMode.MODES:
		var b := Button.new()
		b.name = "Mode_" + m
		b.text = ColourMode.display_name(m)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = ColourMode.mode() == m
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void:
			ColourMode.set_mode(m)
			_fill_colour_preview(preview))
		row.add_child(b)
	box.add_child(preview)
	_fill_colour_preview(preview)


func _fill_colour_preview(preview: HFlowContainer) -> void:
	for c in preview.get_children():
		preview.remove_child(c)
		c.queue_free()
	var items := [["enemy", "▼ " + UiKit.t("ENEMY")], ["ally", "✕ " + UiKit.t("PING")], ["objective", "◆ " + UiKit.t("BOUNTY")],
		["safe", "● " + UiKit.t("EXIT OPEN")], ["danger", "◢ " + UiKit.t("HIT")], ["warn", "! " + UiKit.t("WARNING")]]
	for item in items:
		var chip := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.03, 0.04, 0.07, 0.95)
		st.border_color = ColourMode.get_color(item[0])
		st.set_border_width_all(2)
		st.set_corner_radius_all(8)
		st.content_margin_left = 12
		st.content_margin_right = 12
		st.content_margin_top = 6
		st.content_margin_bottom = 6
		chip.add_theme_stylebox_override("panel", st)
		chip.add_child(UiKit.label(item[1], 18, ColourMode.get_color(item[0])))
		preview.add_child(chip)
	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", 6)
	teams.add_child(UiKit.label(UiKit.t("Teams"), 18, UiKit.MUTED))
	for i in 6:
		var sw := ColorRect.new()
		sw.color = ColourMode.team(i)
		sw.custom_minimum_size = Vector2(26, 26)
		teams.add_child(sw)
	preview.add_child(teams)


## CBT-012 edge case: every aim slider back to its default (saved, sliders moved, numbers updated).
func reset_aim() -> void:
	for s in SLIDERS:
		var key: String = s[0]
		var v: float = Settings.DEFAULTS.controls[key]
		Settings.set_value("controls", key, v)
		if _sliders.has(key):
			(_sliders[key] as HSlider).value = v


## Sound: master and city ambience (UX-002 AC3), saved and applied at once.
func _add_volumes(box: VBoxContainer) -> void:
	box.add_child(_label("Sound", 26))
	for v in [["master_volume", "Master volume"], ["ambience_volume", "City ambience"]]:
		var row := HBoxContainer.new()
		var name_label := _label(v[1], 22)
		name_label.custom_minimum_size = Vector2(380, 0)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.name = "Volume_" + v[0]
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(Settings.get_value("audio", v[0]))
		slider.custom_minimum_size = Vector2(240, 56)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = v[0]
		slider.value_changed.connect(func(x: float) -> void:
			Settings.set_value("audio", key, x)
			Settings.apply_audio())
		row.add_child(slider)
		box.add_child(row)
