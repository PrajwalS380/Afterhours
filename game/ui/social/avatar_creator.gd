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
var _viewport: SubViewport
var _person: StandInHuman
var _pivot: Node3D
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
	_row(right, "Skin tone", "skin", AvatarRecipe.SKIN, [])
	_row(right, "Hair", "hair_style", [], AvatarRecipe.HAIR_STYLES)
	_row(right, "Hair colour", "hair_color", AvatarRecipe.HAIR_COLORS, [])
	_row(right, "Facial hair", "facial", [], AvatarRecipe.FACIAL)
	_row(right, "Top", "top", AvatarRecipe.TOP_COLORS, [])
	_row(right, "Trousers", "bottom", AvatarRecipe.BOTTOM_COLORS, [])
	_row(right, "Build", "build", [], AvatarRecipe.BUILDS)
	_message = UiKit.label("Looks only — your hitbox and abilities are the same for everyone.", 17, UiKit.MUTED)
	right.add_child(_message)
	right.add_child(UiKit.button("Save look", 24, save))
	_refresh()


func _build_preview() -> Control:
	var box := SubViewportContainer.new()
	box.stretch = false
	box.custom_minimum_size = Vector2(380, 560)
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(380, 560)
	_viewport.own_world_3d = true
	_viewport.transparent_bg = false
	box.add_child(_viewport)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("141826")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("8a94b8")
	env.environment.ambient_light_energy = 0.7
	_viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 35, 0)
	key.light_energy = 1.2
	_viewport.add_child(key)
	var rim := OmniLight3D.new()
	rim.position = Vector3(-1.2, 1.8, 1.0)
	rim.light_color = Color("ff3d7f")
	rim.light_energy = 1.5
	rim.omni_range = 4.0
	_viewport.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	var eye := Vector3(0, 1.0, 3.3)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.9, 0) - eye), eye)   # works before it's in the tree
	_viewport.add_child(cam)
	_pivot = Node3D.new()
	_pivot.rotation.y = PI   # people face -Z; turn them towards the camera to start
	_viewport.add_child(_pivot)
	return box


func _process(delta: float) -> void:
	if _pivot:
		_pivot.rotation.y += delta * 0.6   # slowly turns so you see all sides


func _row(parent: Control, title: String, part: String, colors: Array, names: Array) -> void:
	parent.add_child(UiKit.label(title, 18, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var buttons: Array[Button] = []
	var count := colors.size() if not colors.is_empty() else names.size()
	for i in count:
		var b: Button = _swatch(colors[i], "") if not colors.is_empty() else UiKit.button(str(names[i]).capitalize(), 17)
		b.toggle_mode = true
		if colors.is_empty():
			b.custom_minimum_size = Vector2(0, 52)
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
	if _person:
		_person.queue_free()
	_person = StandInHuman.new()
	recipe.apply_to(_person)
	_pivot.add_child(_person)


func save() -> void:
	var code := recipe.to_code()
	Settings.set_value("profile", "avatar", code)
	if api.signed_in():
		var r: Dictionary = await api.profile_update({"avatar_id": code})
		if not r.ok:
			UiKit.set_message(_message, r.error, UiKit.BAD)
			return
	saved.emit(code)
