class_name AvatarCreator
extends Control
## Quick avatar (AVA-002) with a live 3D preview: 12 ready-made looks, Randomize, and simple choices for
## skin tone, hair, hair colour, facial hair, top, trousers and build (AVA-005 basics). Saved on the phone and,
## when signed in, to the profile (avatar id = the recipe code, AVA-010). Looks only: gameplay never changes.
## Emits `saved(code)` or `closed`.

signal saved(code: String)
signal closed

var api = SocialApi.new()
var first_time := false
var recipe := AvatarRecipe.new()
var _preview: AvatarPreview
var _person: StandInHuman            ## the person shown in the preview (tests read it)
var _message: Label
var _rows := {}                      ## part → Array[Button] (to show the current choice)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var saved_code := str(Settings.get_value("profile", "avatar"))
	if saved_code != "":
		recipe = AvatarRecipe.from_code(saved_code)
	var p := UiKit.page("Your look" if first_time else "Change your look")
	add_child(p.root)
	(p.back as Button).visible = not first_time
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var body: VBoxContainer = p.body
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	body.add_child(split)
	split.add_child(_build_preview())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	split.add_child(right)

	_outfits = VBoxContainer.new()   # AVA-008: saved outfits first, so switching is one tap from the top
	_outfits.add_theme_constant_override("separation", 6)
	right.add_child(_outfits)
	right.add_child(UiKit.section("Ready-made looks"))
	var presets := GridContainer.new()
	presets.columns = 6
	presets.add_theme_constant_override("h_separation", 6)
	presets.add_theme_constant_override("v_separation", 6)
	var list := AvatarRecipe.presets()
	for i in list.size():
		var r: AvatarRecipe = list[i]
		var b := _swatch(AvatarRecipe.SKIN[r.skin], str(i + 1))
		b.pressed.connect(func() -> void: set_recipe(r))
		presets.add_child(b)
	right.add_child(presets)
	right.add_child(UiKit.button("Randomize", 20, randomize_look))
	_row(right, "Body", "body", [], ["Auto", "Male", "Female"])                           # AvatarRecipe.BODIES order (L-517)
	_row(right, "Skin tone", "skin", AvatarRecipe.SKIN, [])
	_row(right, "Hair", "hair_style", [], AvatarRecipe.HAIR_STYLES)
	_row(right, "Hair colour", "hair_color", AvatarRecipe.HAIR_COLORS, [])
	_row(right, "Facial hair", "facial", [], AvatarRecipe.FACIAL)
	_row(right, "Top style", "cut", [], ["Jacket", "Tee", "Hoodie", "Kurta"])   # BodyLoft.CUTS order (AVA-007)
	_row(right, "Top", "top", AvatarRecipe.TOP_COLORS, [])
	_row(right, "Trousers", "bottom", AvatarRecipe.BOTTOM_COLORS, [])
	_row(right, "Shoes", "shoes", [], ["Trainers", "Boots", "Loafers"])                  # AVA-007 slots (D-1200)
	_row(right, "Headwear", "headwear", [], ["None", "Cap", "Beanie", "Headband"])
	_row(right, "Eyewear", "eyewear", [], ["None", "Glasses", "Shades"])
	_row(right, "Accessory", "accessory", [], ["None", "Watch", "Chain", "Earrings"])
	_row(right, "Build", "build", [], AvatarRecipe.BUILDS)
	_row(right, "Mask (what people see until you connect)", "mask", [], AvatarRecipe.MASKS)   # AVA-013
	_message = UiKit.label("Looks only — your hitbox and abilities are the same for everyone.", 17, UiKit.MUTED)
	right.add_child(_message)
	right.add_child(UiKit.button("Save look", 24, save))
	_refresh()
	if not first_time:
		await load_outfits()


## AVA-008 (D-1181): three free outfit slots, kept on the account. One tap wears one.
const OUTFIT_SLOTS := ["combat", "date", "crew"]
var outfit_slots := {}               ## slot → look code ("" = empty)
var _outfits: VBoxContainer


static func slot_name(slot: String) -> String:
	match slot:
		"combat":
			return UiKit.t("Combat")
		"date":
			return UiKit.t("Date")
		"crew":
			return UiKit.t("Crew")
	return slot


func load_outfits() -> void:
	if not api.has_method("outfit_slots_get") or not api.signed_in():
		return
	var r: Dictionary = await api.outfit_slots_get()
	if not is_inside_tree() or not r.ok:
		return
	outfit_slots = r.data.get("slots", {})
	_render_outfits()


func _render_outfits() -> void:
	for c in _outfits.get_children():
		c.queue_free()
	_outfits.add_child(UiKit.section("Saved outfits"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_outfits.add_child(row)
	for slot: String in OUTFIT_SLOTS:
		var code := str(outfit_slots.get(slot, ""))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.05)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(8)
		if code != "":
			sb.border_color = AvatarRecipe.TOP_COLORS[AvatarRecipe.from_code(code).top % AvatarRecipe.TOP_COLORS.size()].lightened(0.3)
			sb.border_width_left = 4
		card.add_theme_stylebox_override("panel", sb)
		row.add_child(card)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)
		col.add_child(UiKit.label(slot_name(slot), 18, UiKit.TEXT if code != "" else UiKit.MUTED))
		if code != "":
			var wear := UiKit.button("Wear", 18, func() -> void: await wear_outfit(slot))
			wear.name = "Wear_" + slot
			col.add_child(wear)
		else:
			col.add_child(UiKit.label("Empty", 16, UiKit.MUTED))
		var keep := UiKit.button("Save here", 15, func() -> void: await save_outfit(slot))
		keep.name = "Keep_" + slot
		col.add_child(keep)


## Keeps the look on screen in a slot.
func save_outfit(slot: String) -> void:
	var r: Dictionary = await api.outfit_slot_save(slot, recipe.to_code())
	if not is_inside_tree():
		return
	if r.ok:
		outfit_slots = r.data.get("slots", outfit_slots)
		UiKit.set_message(_message, UiKit.t("Saved as your %s outfit.") % slot_name(slot), UiKit.OK)
		_render_outfits()
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


## AC3: one tap puts the saved outfit on and saves it as the current look.
func wear_outfit(slot: String) -> void:
	var code := str(outfit_slots.get(slot, ""))
	if code == "":
		return
	set_recipe(AvatarRecipe.from_code(code))
	await save()


var preview_masked := false          ## AVA-013: the preview shows the mask (after picking one)


func _build_preview() -> Control:
	_preview = AvatarPreview.new()
	return _preview


func _row(parent: Control, title: String, part: String, colors: Array, names: Array) -> void:
	parent.add_child(UiKit.label(title, 18, UiKit.TEXT))
	var count := colors.size() if not colors.is_empty() else names.size()
	# Long lists (11 hair styles) wrap onto more lines instead of squeezing the buttons.
	var row: Container = HFlowContainer.new() if colors.is_empty() and count > 6 else HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons: Array[Button] = []
	for i in count:
		var b: Button = _swatch(colors[i], "") if not colors.is_empty() else UiKit.button(str(names[i]).capitalize(), 17)
		b.toggle_mode = true
		if colors.is_empty():
			b.custom_minimum_size = Vector2(110 if row is HFlowContainer else 0, 52)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func() -> void: set_part(part, idx))
		row.add_child(b)
		buttons.append(b)
	_rows[part] = buttons
	parent.add_child(row)


func _swatch(c: Color, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(52, 52)
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var st := StyleBoxFlat.new()
		st.bg_color = c
		st.set_corner_radius_all(26)
		if state.contains("pressed"):
			st.border_color = UiKit.NEON
			st.set_border_width_all(4)
		b.add_theme_stylebox_override(state, st)
	b.add_theme_color_override("font_color", Color.WHITE if c.get_luminance() < 0.5 else Color.BLACK)
	return b


# ---------------------------------------------------------------- changes (also used by tests)

func set_part(part: String, index: int) -> void:
	recipe.set(part, index)
	preview_masked = part == "mask"   # picking a mask shows it on; anything else shows the face
	_refresh()


func set_recipe(r: AvatarRecipe) -> void:
	recipe = AvatarRecipe.from_code(r.to_code())
	_refresh()


func randomize_look() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	set_recipe(AvatarRecipe.random(rng))


func _refresh() -> void:
	for part in _rows:
		var current: int = recipe.get(part)
		var buttons: Array = _rows[part]
		for i in buttons.size():
			(buttons[i] as Button).set_pressed_no_signal(i == current)
	_preview.show_recipe(recipe, preview_masked)
	_person = _preview.person


func save() -> void:
	var code := recipe.to_code()
	Settings.set_value("profile", "avatar", code)
	if api.signed_in():
		var r: Dictionary = await api.profile_update({"avatar_id": code})
		if not r.ok:
			UiKit.set_message(_message, r.error, UiKit.BAD)
			return
	saved.emit(code)
