class_name IntroScreen
extends Control
## First launch only (ACC-007 step 1): what AFTERHOURS is, before sign-in and the age check. Emits `done`.

signal done


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = UiKit.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var city := PageBackdrop.new()   # D-1318: the night city behind the first screen
	city.shade_left = 1.0
	bg.add_child(city)
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_page_margins(outer)
	outer.resized.connect(func() -> void: UiKit.apply_page_margins(outer))
	add_child(outer)
	var scroll := ScrollContainer.new()   # small phones in large text still reach Continue
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	var kicker := UiKit.label("18+   ·   A NIGHT CITY FOR ADULTS", 17, UiKit.NEON)
	body.add_child(kicker)
	body.add_child(UiKit.glow_label("AFTERHOURS", 76))
	body.add_child(UiKit.label("The city wakes up at night.", 24, UiKit.TEXT))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	body.add_child(gap)
	for row: Array in [["LAST CALL", "Team up, grab Cash, survive the blackouts and get out before 4:00 AM.", UiKit.NEON],
			["REAL PEOPLE", "Meet people you actually played with. You choose who can find you, and you can block or report anyone.", UiKit.CYAN],
			["FAIR", "Nothing that gives an advantage is ever sold.", UiKit.OK]]:
		body.add_child(_feature(row[0], row[1], row[2]))
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 10)
	body.add_child(gap2)
	var go := UiKit.primary_button("Continue", 26, finish)
	go.name = "Continue"
	go.custom_minimum_size = Vector2(360, 72)
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(go)
	# ACC-002: a player on a new phone signs back in to their account (only when Google sign-in is switched on).
	if GoogleSignIn.available():
		var g := UiKit.button("I already play: sign in with Google", 20, func() -> void: await google())
		g.name = "Google"
		g.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		body.add_child(g)
		_message = UiKit.label("", 18, UiKit.MUTED)
		body.add_child(_message)


## One selling point: a coloured bar, a short heading, a line of text.
func _feature(head: String, text: String, col: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, 52)
	var bar := ColorRect.new()
	bar.color = col
	bar.custom_minimum_size = Vector2(4, 0)
	row.add_child(bar)
	var col_box := VBoxContainer.new()
	col_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_box.add_theme_constant_override("separation", 0)
	row.add_child(col_box)
	col_box.add_child(UiKit.label(head, 17, col))
	var l := UiKit.label(text, 20, UiKit.TEXT)
	l.custom_minimum_size = Vector2(320, 0)
	col_box.add_child(l)
	return row


var _message: Label


func google() -> void:
	var r: Dictionary = await GoogleSignIn.sign_in()
	if not is_inside_tree():
		return
	if r.ok:
		finish()
	else:
		UiKit.set_message(_message, str(r.error), UiKit.BAD)


func finish() -> void:
	Settings.set_value("profile", "intro_seen", true)
	done.emit()
