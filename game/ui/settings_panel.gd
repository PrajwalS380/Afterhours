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
]
const GYRO_MODES := [["off", "Gyro off"], ["always", "Gyro always"], ["ads", "Gyro only when aiming"]]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(760, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.94)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(28)
	add_theme_stylebox_override("panel", style)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(760, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_child(_label("Aim settings", 30))

	for s in SLIDERS:
		var row := HBoxContainer.new()
		var name_label := _label(s[1], 22)
		name_label.custom_minimum_size = Vector2(380, 0)
		row.add_child(name_label)
		var slider := HSlider.new()
		slider.min_value = s[2]
		slider.max_value = s[3]
		slider.step = 0.05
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

	var replay_intro := UiKit.button("Replay intro", 20, func() -> void:   # DR-003 AC9
		IntroScene.replay = true
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/intro/intro.tscn"))
	replay_intro.custom_minimum_size = Vector2(0, 60)
	box.add_child(replay_intro)
	var calm := CheckButton.new()
	calm.text = UiKit.t("Reduced motion and flashes")
	calm.add_theme_font_size_override("font_size", 22)
	calm.button_pressed = Settings.reduced_motion()
	calm.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "reduced_motion", on))
	box.add_child(calm)
	var blood := CheckButton.new()        # CBT-017: hits show a grey puff instead of red mist (Normal is the default)
	blood.name = "ReducedBlood"
	blood.text = UiKit.t("Reduced blood")
	blood.add_theme_font_size_override("font_size", 22)
	blood.button_pressed = ShotFx.reduced_blood()
	blood.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "reduced_blood", on))
	box.add_child(blood)
	var classic := CheckButton.new()      # DR-010 AC2: the same features as a plain list
	classic.text = UiKit.t("Classic menu (instead of the hideout room)")
	classic.add_theme_font_size_override("font_size", 22)
	classic.button_pressed = bool(Settings.get_value("accessibility", "classic_menu"))
	classic.toggled.connect(func(on: bool) -> void: Settings.set_value("accessibility", "classic_menu", on))
	box.add_child(classic)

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

	if touch:
		var customize := Button.new()
		customize.text = UiKit.t("Customize buttons (move, size, opacity, 3 layouts)")
		customize.custom_minimum_size = Vector2(0, 64)
		customize.add_theme_font_size_override("font_size", 20)
		customize.pressed.connect(open_hud_editor)
		box.add_child(customize)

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
	var saver := CheckButton.new()
	saver.text = UiKit.t("Battery saver (30 FPS, simpler effects — cooler phone, longer battery)")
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

	var close := Button.new()
	close.text = UiKit.t("Done")
	close.custom_minimum_size = Vector2(0, 72)
	close.add_theme_font_size_override("font_size", 26)
	close.pressed.connect(func() -> void: closed.emit())
	box.add_child(close)


## Hides this panel and opens the button layout editor over the live controls; comes back when it closes.
func open_hud_editor() -> HudEditor:
	var editor := HudEditor.new()
	editor.setup(touch)
	visible = false
	get_parent().add_child(editor)
	editor.closed.connect(func() -> void:
		editor.queue_free()
		visible = true)
	return editor


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	return l
