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
var _sliders := {}                   ## AVA-003: face slider name → HSlider
var _row_values := {}                ## part → the value each button sets, when not its position
var _detail_buttons := {}            ## AVA-004: skin detail id → toggle Button
var _height: HSlider
var _height_text: Label
var outfits: OutfitsPanel            ## AVA-008 (not on the first-time screen)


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

	if not first_time:   # AVA-008: saved outfits first, so switching is one tap after opening the wardrobe
		outfits = OutfitsPanel.new()
		outfits.api = api
		outfits.get_recipe = func() -> AvatarRecipe: return recipe
		outfits.wear = func(r: AvatarRecipe) -> void:
			set_recipe(r)
			await save()          # applies at once: saved and shown in the lobby
		right.add_child(outfits)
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
	_row(right, "Body", "figure", [], AvatarRecipe.FIGURE_NAMES)   # SYS-W15: two figures, neither labelled by gender
	_height_row(right)
	_row(right, "Skin tone", "skin", AvatarRecipe.SKIN_ORDER.map(func(i: int) -> Color: return AvatarRecipe.SKIN[i]), [],
		AvatarRecipe.SKIN_ORDER)
	_row(right, "Undertone", "undertone", [], AvatarRecipe.UNDERTONES)   # AVA-004
	_details_row(right)
	_row(right, "Hair", "hair_style", [], AvatarRecipe.HAIR_STYLES)
	_row(right, "Hair colour", "hair_color", AvatarRecipe.HAIR_COLORS, [])
	_row(right, "Facial hair", "facial", [], AvatarRecipe.FACIAL)
	_row(right, "Top", "top", AvatarRecipe.TOP_COLORS, [])
	_row(right, "Trousers", "bottom", AvatarRecipe.BOTTOM_COLORS, [])
	# AVA-007 wardrobe slots (the starter wardrobe: all free, looks only).
	_row(right, "Trouser cut", "bottom_style", [], AvatarRecipe.BOTTOM_STYLES)
	_row(right, "Shoes", "shoe_style", [], AvatarRecipe.SHOE_STYLES)
	_row(right, "Jacket over the top", "outer", [], AvatarRecipe.OUTERS)
	_row(right, "Jacket and cap colour", "outer_color", AvatarRecipe.OUTER_COLORS, [])
	_row(right, "Headwear", "headwear", [], AvatarRecipe.HEADWEAR)
	_row(right, "Glasses", "glasses", [], AvatarRecipe.GLASSES)
	_row(right, "Accessory", "accessory", [], AvatarRecipe.ACCESSORIES)
	_row(right, "Build", "build", [], AvatarRecipe.BUILDS)
	_face_section(right)
	_row(right, "Mask (what people see until you connect)", "mask", [], AvatarRecipe.MASKS)   # AVA-013
	_message = UiKit.label("Looks only — your hitbox and abilities are the same for everyone.", 17, UiKit.MUTED)
	right.add_child(_message)
	right.add_child(UiKit.button("Save look", 24, save))
	_refresh()


var preview_masked := false          ## AVA-013: the preview shows the mask (after picking one)


func _build_preview() -> Control:
	_preview = AvatarPreview.new()
	return _preview


## A row of choices for one recipe part. `values` (optional) is the recipe value each button sets, in button
## order (the skin tones are shown light to dark).
func _row(parent: Control, title: String, part: String, colors: Array, names: Array, values: Array = []) -> void:
	parent.add_child(UiKit.label(title, 18, UiKit.TEXT))
	# Wraps onto more lines when there are many choices (15 hair styles fit a phone screen).
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	var buttons: Array[Button] = []
	var count := colors.size() if not colors.is_empty() else names.size()
	for i in count:
		var b: Button = _swatch(colors[i], "") if not colors.is_empty() else UiKit.button(str(names[i]).capitalize(), 17)
		b.toggle_mode = true
		if colors.is_empty():
			b.custom_minimum_size = Vector2(118, 52)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx: int = values[i] if i < values.size() else i
		b.pressed.connect(func() -> void: set_part(part, idx))
		row.add_child(b)
		buttons.append(b)
	_rows[part] = buttons
	if not values.is_empty():
		_row_values[part] = values
	parent.add_child(row)


## AVA-004: skin detail toggles (none are on unless the player picks them).
func _details_row(parent: Control) -> void:
	parent.add_child(UiKit.label("Skin details", 18, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for id in AvatarRecipe.SKIN_DETAILS:
		var b := UiKit.button(_detail_label(id), 17)
		b.name = "Detail_" + id
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(func(on: bool) -> void: set_detail(id, on))
		row.add_child(b)
		_detail_buttons[id] = b
	parent.add_child(row)


func _detail_label(id: String) -> String:
	match id:
		"freckles": return tr("Freckles")
		"moles": return tr("Moles")
		"scar": return tr("Scar")
		"age": return tr("Age lines")
	return id.capitalize()


func set_detail(id: String, on: bool) -> void:
	recipe.set_detail(id, on)
	preview_masked = false
	_refresh()
	_preview.focus_face(true)


## AVA-006: height, looks only (the hitbox and camera are the same for everyone).
func _height_row(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UiKit.label("Height", 18, UiKit.TEXT))
	_height = HSlider.new()
	_height.name = "Height"
	_height.min_value = 0
	_height.max_value = AvatarRecipe.HEIGHT_STEPS - 1
	_height.step = 1
	_height.custom_minimum_size = Vector2(240, 48)
	_height.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_height.value_changed.connect(func(v: float) -> void: set_height(int(v)))
	row.add_child(_height)
	_height_text = UiKit.label("", 17, UiKit.MUTED)
	row.add_child(_height_text)
	parent.add_child(row)


func set_height(level: int) -> void:
	recipe.set_height(level)
	preview_masked = false
	_refresh()
	_preview.focus_face(false)


## AVA-003: the face — eye colour swatches and one slider per face control. Touching any of them zooms the
## preview to the face.
func _face_section(parent: Control) -> void:
	parent.add_child(UiKit.section("Face"))
	_row(parent, "Eye colour", "eye_color", AvatarRecipe.EYE_COLORS, [])
	for b in _rows["eye_color"]:
		(b as Button).pressed.connect(func() -> void: _preview.focus_face(true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	parent.add_child(grid)
	for i in AvatarRecipe.FACE_SLIDERS.size():
		var slider_id: String = AvatarRecipe.FACE_SLIDERS[i]
		grid.add_child(UiKit.label(_face_label(slider_id), 17, UiKit.TEXT))
		var sl := HSlider.new()
		sl.name = "Face_" + slider_id
		sl.min_value = 0
		sl.max_value = AvatarRecipe.FACE_STEPS - 1
		sl.step = 1
		sl.custom_minimum_size = Vector2(220, 48)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.value_changed.connect(func(v: float) -> void: set_face(slider_id, int(v)))
		grid.add_child(sl)
		_sliders[slider_id] = sl


## Slider names on screen (written out here so they are found for translation).
func _face_label(slider_id: String) -> String:
	match slider_id:
		"face_width": return tr("Face width")
		"jaw": return tr("Jaw")
		"cheeks": return tr("Cheekbones")
		"chin": return tr("Chin")
		"nose_length": return tr("Nose length")
		"nose_width": return tr("Nose width")
		"eye_size": return tr("Eye size")
		"eye_tilt": return tr("Eye tilt")
		"brows": return tr("Brows")
		"lips": return tr("Lips")
		"ears": return tr("Ears")
		"asymmetry": return tr("Asymmetry")
	return slider_id.capitalize()


func set_face(slider_id: String, level: int) -> void:
	recipe.set_face(slider_id, level)
	preview_masked = false
	_refresh()
	_preview.focus_face(true)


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
	if _preview and part != "eye_color":
		_preview.focus_face(false)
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
		var vals: Array = _row_values.get(part, [])
		for i in buttons.size():
			(buttons[i] as Button).set_pressed_no_signal((vals[i] if i < vals.size() else i) == current)
	for id in _detail_buttons:
		(_detail_buttons[id] as Button).set_pressed_no_signal(recipe.has_detail(id))
	for slider_id in _sliders:
		(_sliders[slider_id] as HSlider).set_value_no_signal(recipe.face[AvatarRecipe.FACE_SLIDERS.find(slider_id)])
	if _height:
		_height.set_value_no_signal(recipe.height)
		_height_text.text = "%.2f m" % (1.78 * recipe.height_scale())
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
