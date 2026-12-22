class_name ModeStrip
extends ScrollContainer
## What to play, as pictures (UX-009, D-1614): a row of tall cards you swipe, each a picture from the game's own world with
## one name on it. Modes that exist online and against bots are one card with small switches (ONLINE · RANKED · BOTS).
## Tap a picture to choose it. What a mode is about waits behind the small "i".

signal chosen(id: String)
signal place_chosen(id: String)

## card id, name, its modes in order (the first one that works is what a tap on the picture picks).
const GROUPS := [
	["last_call", "LAST CALL", ["online", "ranked", "bots"]],
	["clue_hunt", "CLUE HUNT", ["clue_hunt", "clue_hunt_bots"]],
	["job", "HEIST", ["job", "job_bots"]],
	["last_train", "LAST TRAIN", ["last_train_bots"]],
	["territory", "TERRITORY", ["territory_bots"]],
	["night_shift", "NIGHT SHIFT", ["night_shift"]],
	["case_files", "CASE FILES", ["case_files"]],
	["contracts", "CONTRACTS", ["contracts"]],
	["practice", "WARM UP", ["practice"]],
	["training", "RANGE", ["training"]],
]
const CARD := Vector2(330, 420)
const GOLD := Color(1.0, 0.78, 0.36)

var modes := {}                          ## mode id → its button (a switch, or the whole card when there is one mode)
var cards := {}                          ## card id → the card


static func word_of(id: String) -> String:
	if id == "ranked":
		return UiKit.t("RANKED")
	return UiKit.t("BOTS") if id == "bots" or id.ends_with("_bots") else UiKit.t("ONLINE")


## Name and switch word of a mode for one-line labels: "LAST CALL · BOTS", "RANGE".
static func name_of(id: String) -> String:
	for g: Array in GROUPS:
		if id in g[2]:
			return UiKit.t(g[1]) + ((" · " + word_of(id)) if (g[2] as Array).size() > 1 else "")
	return id


static func picture(card_id: String) -> Texture2D:
	var path := "res://game/ui/pictures/%s.webp" % card_id
	return load(path) if ResourceLoader.exists(path) else null


## `list`: the modes to show (boot.MODES rows, already filtered and ordered); `current`: the chosen one.
func setup(list: Array, current: String) -> void:
	name = "ModeStrip"
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	custom_minimum_size = Vector2(0, CARD.y + 8)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.name = "Row"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var about := {}
	var done := {}
	for m: Array in list:
		about[m[0]] = m[2]
	for m: Array in list:                    # cards in the order of their first mode, so remote ordering still works
		for g: Array in GROUPS:
			if m[0] in g[2] and not done.has(g[0]):
				done[g[0]] = true
				var ids: Array = (g[2] as Array).filter(func(id: String) -> bool: return about.has(id))
				row.add_child(_card(g[0], g[1], ids, current, about))


## A card for somewhere to go instead of something to play (Night Market, crew garage, private room).
func add_place(id: String, title: String, on: bool) -> Button:
	var c := _frame_card(id, title, false)
	c.name = "Go_" + id
	c.disabled = not on
	c.modulate = Color.WHITE if on else Color(0.5, 0.5, 0.55)
	c.pressed.connect(func() -> void: place_chosen.emit(id))
	get_child(0).add_child(c)
	return c


func _card(card_id: String, title: String, ids: Array, current: String, about: Dictionary) -> Button:
	var c := _frame_card(card_id, title, current in ids)
	cards[card_id] = c
	var pick := func() -> void:
		var id: String = current if current in ids else ""
		if id == "" or (modes[id] as Button).disabled:
			id = ""
			for k: String in ids:
				if not (modes[k] as Button).disabled:
					id = k
					break
		if id != "":
			chosen.emit(id)
	c.pressed.connect(pick)
	if ids.size() == 1:
		modes[ids[0]] = c
	else:
		var sw := HBoxContainer.new()
		sw.add_theme_constant_override("separation", 6)
		c.get_node("Bottom").add_child(sw)
		for id: String in ids:
			var b := UiKit.button(word_of(id), 15, func() -> void: chosen.emit(id))
			b.name = "Mode_" + id
			b.custom_minimum_size = Vector2(0, 50)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_stylebox_override("normal", _chip(id == current))
			b.add_theme_stylebox_override("disabled", _chip(false, 0.35))
			b.add_theme_color_override("font_color", Color(0.08, 0.05, 0.02) if id == current else Color.WHITE)
			sw.add_child(b)
			modes[id] = b
	# the small "i": what it is about, for the few who want it
	var info := UiKit.label("", 17, Color.WHITE)
	info.text = UiKit.t(about[ids[0]])
	info.name = "About"
	info.visible = false
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	info.offset_left = 18
	info.offset_right = -18
	info.offset_top = 66
	info.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	info.add_theme_constant_override("outline_size", 6)
	c.add_child(info)
	var i := Button.new()
	i.name = "Info"
	i.text = "i"
	i.accessibility_name = UiKit.t("About")
	i.focus_mode = Control.FOCUS_NONE
	i.add_theme_font_size_override("font_size", 18)
	i.add_theme_stylebox_override("normal", _chip(false, 0.8))
	i.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	i.offset_left = -58
	i.offset_right = -10
	i.offset_top = 10
	i.offset_bottom = 58
	i.pressed.connect(func() -> void: info.visible = not info.visible)
	c.add_child(i)
	return c


## How many are playing now: a green dot and a number on the switch, nothing to read.
func show_live(id: String, playing: int) -> void:
	if modes.has(id) and playing > 0:
		var b: Button = modes[id]
		var dot := b.get_node_or_null("Live") as Label
		if dot == null:
			dot = UiKit.label("", 14, Color(0.55, 1.0, 0.6))
			dot.name = "Live"
			dot.autowrap_mode = TextServer.AUTOWRAP_OFF
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.position = Vector2(4, -22)
			b.add_child(dot)
		dot.text = "● %d" % playing


func show_closed(id: String) -> void:
	if modes.has(id):
		(modes[id] as Button).disabled = true


func _frame_card(card_id: String, title: String, on: bool) -> Button:
	var c := Button.new()
	c.name = "Card_" + card_id
	c.custom_minimum_size = CARD
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.clip_contents = true
	c.accessibility_name = UiKit.t(title)
	c.focus_mode = Control.FOCUS_NONE
	c.mouse_filter = Control.MOUSE_FILTER_PASS                 # a swipe that starts on a card still scrolls the row
	for s: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0.06, 0.06, 0.09)
		c.add_theme_stylebox_override(s, back)
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.texture = picture(card_id)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(pic)
	var shade := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.0), Color(0.02, 0.0, 0.04, 0.95)])
	g.fill_to = Vector2(0, 1)
	g.width = 4
	g.height = 128
	shade.texture = g
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(shade)
	var col := VBoxContainer.new()
	col.name = "Bottom"
	col.alignment = BoxContainer.ALIGNMENT_END
	col.add_theme_constant_override("separation", 10)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 14
	col.offset_right = -14
	col.offset_bottom = -14
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(col)
	var n := UiKit.glow_label(title, 32, GOLD)
	n.name = "Name"
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(n)
	var edge := Panel.new()                   # the chosen one has a gold frame
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.set_border_width_all(4 if on else 1)
	line.border_color = GOLD if on else Color(1, 1, 1, 0.16)
	edge.add_theme_stylebox_override("panel", line)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(edge)
	return c


static func _chip(on: bool, alpha := 0.72) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = GOLD if on else Color(0.05, 0.05, 0.08, alpha)
	b.set_corner_radius_all(6)
	b.set_border_width_all(1)
	b.border_color = GOLD if on else Color(1, 1, 1, 0.25)
	return b
