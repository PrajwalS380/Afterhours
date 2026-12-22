class_name UiKit
extends RefCounted
## Shared look for menu screens (Stage 2): night colours, big thumb-sized controls, plain words.
## Everything is built in code so screens stay editable from a phone.

const BG := Color("0b0d14")
const PANEL := Color(0.08, 0.09, 0.14, 0.96)
const NEON := Color("ff3d7f")
const CYAN := Color("3dd6ff")
const TEXT := Color("e2e6f2")
const MUTED := Color("8a92ab")
## Status colours follow the colour-blind mode (UX-004): ColourMode.apply() sets them.
static var OK := Color("5dff9a")
static var WARN := Color("ffb03d")
static var BAD := Color("ff5d5d")
const ROW_H := 64.0


## A full-screen page: dark background, a top bar with Back and a title, and a scrolling column.
## Returns {"root": Control, "body": VBoxContainer, "back": Button}.
static func page(title_text: String) -> Dictionary:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()   # under the backdrop, in case a screen hides it
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var city := PageBackdrop.new()   # D-1318: a night city instead of flat black, dimmed under the text
	city.dim = 0.5
	bg.add_child(city)
	root.add_child(bg)
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_page_margins(outer)
	outer.resized.connect(func() -> void: apply_page_margins(outer))
	root.add_child(outer)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	outer.add_child(col)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	col.add_child(bar)
	var back := button("‹ Back", 22)
	back.custom_minimum_size = Vector2(150, 60)
	bar.add_child(back)
	var accent := ColorRect.new()   # D-1318: a neon tick before the title
	accent.color = NEON
	accent.custom_minimum_size = Vector2(4, 34)
	accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(accent)
	var title := label(title_text, 32, TEXT)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("outline_size", 4)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF   # one line; wrapping inside a row squeezes it to letters
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	return {"root": root, "body": body, "back": back, "column": col, "scroll": scroll}


## Page margins plus the notch / rounded corners (UX-005 AC3). The background still fills the whole screen.
static func apply_page_margins(outer: MarginContainer) -> void:
	var canvas := outer.get_viewport_rect().size if outer.is_inside_tree() else Vector2(1280, 720)
	var safe := SafeArea.current(canvas)
	for side in ["left", "right", "top", "bottom"]:
		outer.add_theme_constant_override("margin_" + side, int((24.0 if side != "top" else 16.0) + float(safe[side])))


## Translates on-screen text into the chosen language (UX-007); untranslated text stays English.
static func t(text: String) -> String:
	return String(TranslationServer.translate(text))


static func label(text: String, size := 20, color := TEXT) -> Label:
	var l := Label.new()
	l.text = t(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.custom_minimum_size = Vector2(120, 0)   # never squeezed to one letter per line
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func section(text: String) -> Label:
	var l := label(t(text).to_upper(), 17, MUTED)
	l.add_theme_constant_override("line_spacing", 2)
	return l


static func button(text: String, size := 22, on_press := Callable()) -> Button:
	var b := Button.new()
	b.text = t(text)
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.add_theme_font_size_override("font_size", size)
	# Chosen options (toggle buttons) get a clear pink outline and pink text.
	var picked := StyleBoxFlat.new()
	picked.bg_color = Color(NEON, 0.14)
	picked.border_color = NEON
	picked.set_border_width_all(2)
	picked.set_corner_radius_all(6)
	b.add_theme_stylebox_override("pressed", picked)
	b.add_theme_stylebox_override("hover_pressed", picked)
	b.add_theme_color_override("font_pressed_color", NEON)
	b.add_theme_color_override("font_hover_pressed_color", NEON)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## D-1318: the one main action on a screen (PLAY, Continue): filled neon, white text, a soft glow under it.
static func primary_button(text: String, size := 26, on_press := Callable()) -> Button:
	var b := button(text, size, on_press)
	b.custom_minimum_size = Vector2(0, 72)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = NEON.lightened(0.1) if st == "hover" else (NEON.darkened(0.2) if st == "pressed" else NEON)
		box.set_corner_radius_all(4)
		box.shadow_color = Color(NEON, 0.35)
		box.shadow_size = 10
		box.content_margin_left = 24
		box.content_margin_right = 24
		if st == "focus":
			box.draw_center = false
			box.border_color = Color.WHITE
			box.set_border_width_all(2)
		b.add_theme_stylebox_override(st, box)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	return b


## Big title text with a soft neon glow round the letters (logos, match results).
static func glow_label(text: String, size := 72, glow := NEON) -> Label:
	var l := label(text, size, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.add_theme_color_override("font_shadow_color", Color(glow, 0.55))
	l.add_theme_constant_override("shadow_outline_size", maxi(6, size / 6))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	return l


## A name you can tap (opens a player card): looks like text, acts like a button.
static func name_button(text: String, size := 24, on_press := Callable()) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", NEON)
	b.add_theme_color_override("font_pressed_color", NEON)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## Rounded card around some content.
static func card() -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(16)
	style.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", style)
	return p


## One choice out of several (privacy settings). `on_change(value)` runs when the player picks another.
static func choice(options: Array, labels: Array, current: String, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := button(str(labels[i]), 19)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = options[i] == current
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value: String = options[i]
		b.pressed.connect(func() -> void: on_change.call(value))
		row.add_child(b)
	return row


## A short message line that screens reuse for errors and confirmations.
static func set_message(l: Label, text: String, color := MUTED) -> void:
	l.text = t(text)
	l.add_theme_color_override("font_color", color)
