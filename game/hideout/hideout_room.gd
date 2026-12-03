class_name HideoutRoom
extends SubViewportContainer
## The hideout (DR-010): a rented room above a tea stall, and the room is the menu. The lobby (boot.gd) shows it
## behind its UI and maps each object to a screen that already exists:
##   phone on the bed → messages, people, crew, Memory Book, evidence board, settings · wardrobe → your look ·
##   window → what happened tonight · stash box → your things · door → go out (the lane, jobs, matches).
## Every object has a label on screen (full until you've used it, quieter after: AC2). Tapping an object is one tap;
## the screen it opens has the feature on its first row, so everything is within two taps (AC1).
## Out of the door the first time: the lane below, with the three people who offer a first life (AC4).
## Same `show_avatar` / `person` API as LobbyBackdrop, so the lobby can use either.

signal object_tapped(id: String)
signal life_picked(id: String)
signal lane_closed

const OBJECTS := ["phone", "wardrobe", "window", "stash", "door", "calendar"]
const LANE := Vector3(40.0, 0.0, 0.0)           ## the lane set sits away from the room in the same little world
const ROOM := Vector3(4.2, 2.9, 3.6)
const TAP_RADIUS_PX := 90.0

var person: StandInHuman
var hotspots := {}                              ## id → world position
var reduced := false
var in_lane := false
var visited: Array = []
var _viewport: SubViewport
var _world: Node3D
var _cam: Camera3D
var _room_eye := Transform3D()
var _lane_eye := Transform3D()
var _pivot: Node3D
var _labels := {}                               ## id → Label
var _overlay: Control
var _lane_ui: Control
var _givers: Array[StandInHuman] = []
var _env: Environment
var _fan: Node3D
var _phone_glow: StandardMaterial3D
var _t := 0.0
var _tip: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	reduced = Settings.reduced_motion()
	visited = (Settings.get_value("profile", "hideout_visited") as Array).duplicate()
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = false
	add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_room()
	_build_lane()
	_build_overlay()
	show_avatar(str(Settings.get_value("profile", "avatar")))
	_set_camera(_room_eye)


static func labels() -> Dictionary:
	return {"phone": tr_s("Phone"), "wardrobe": tr_s("Wardrobe"), "window": tr_s("Window · tonight"),
		"stash": tr_s("Stash box"), "door": tr_s("Door · go out"), "calendar": tr_s("Calendar · events")}


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)


## Shows (or changes) you, standing in the room (AvatarRecipe code; "" = default look).
func show_avatar(code: String) -> void:
	if person and is_instance_valid(person):
		person.queue_free()
	person = StandInHuman.new()
	if code != "":
		AvatarRecipe.from_code(code).apply_to(person)
	_pivot.add_child(person)


# ---------------------------------------------------------------- taps

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	if pos == Vector2.INF or in_lane:
		return
	var id := object_at(pos)
	if id != "":
		tap(id)
		accept_event()


## The object under a screen point (its label or the object itself), or "".
func object_at(pos: Vector2) -> String:
	var best := ""
	var best_d := TAP_RADIUS_PX
	for id in hotspots:
		var d := screen_pos(id).distance_to(pos)
		var l: Label = _labels.get(id)
		if l and l.visible and l.get_global_rect().grow(12.0).has_point(pos):
			d = 0.0
		if d < best_d:
			best_d = d
			best = id
	return best


func screen_pos(id: String) -> Vector2:
	if _cam == null or not hotspots.has(id) or size.y < 2.0:
		return Vector2.INF
	# Projected by hand (keep-height perspective, like Camera3D), so it also works before the first frame is drawn.
	var local: Vector3 = _cam.transform.affine_inverse() * (hotspots[id] as Vector3)
	if local.z > -0.05:
		return Vector2.INF                    # behind the camera
	var f := (size.y / 2.0) / tan(deg_to_rad(_cam.fov) / 2.0)
	return size / 2.0 + Vector2(local.x, -local.y) * f / -local.z


func tap(id: String) -> void:
	if not id in visited:
		visited.append(id)
		Settings.set_value("profile", "hideout_visited", visited)
	_refresh_labels()
	object_tapped.emit(id)


# ---------------------------------------------------------------- the lane: three people, three lives (AC4)

func show_lane() -> void:
	in_lane = true
	_set_camera(_lane_eye)
	_overlay.visible = false
	_lane_ui.visible = true


func show_room() -> void:
	in_lane = false
	_set_camera(_room_eye)
	_overlay.visible = true
	_lane_ui.visible = false


func pick_life(id: String) -> void:
	if HideoutLife.set_life(id):
		life_picked.emit(id)


# ---------------------------------------------------------------- per frame

func _process(dt: float) -> void:
	_t += dt
	if _fan and not reduced:
		_fan.rotate_y(dt * 5.5)
	if _phone_glow:
		_phone_glow.emission_energy_multiplier = 1.6 + (0.0 if reduced else 0.6 * sin(_t * 2.4))
	_place_labels()


func _place_labels() -> void:
	for id in _labels:
		var l: Label = _labels[id]
		var p := screen_pos(id)
		l.visible = not in_lane and p != Vector2.INF
		l.position = p - Vector2(l.size.x / 2.0, l.size.y + 10.0)


func _refresh_labels() -> void:
	for id in _labels:
		var l: Label = _labels[id]
		var fresh: bool = not id in visited
		l.modulate.a = 1.0 if fresh else 0.6
		l.add_theme_font_size_override("font_size", 24 if fresh else 19)


## Meera texts a tip: a small message bubble over the phone.
func show_tip(text: String) -> void:
	if _tip == null or text == "":
		return
	_tip.text = tr_s("Meera") + ": " + text
	_tip.visible = true
	get_tree().create_timer(9.0).timeout.connect(func() -> void:
		if is_instance_valid(_tip):
			_tip.visible = false)


# ---------------------------------------------------------------- UI overlay

func _build_overlay() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	var names := labels()
	for id in OBJECTS:
		var l := Label.new()
		l.text = names[id]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", 7)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.05, 0.05, 0.07, 0.55)
		bg.set_corner_radius_all(10)
		bg.content_margin_left = 10
		bg.content_margin_right = 10
		bg.content_margin_top = 4
		bg.content_margin_bottom = 4
		l.add_theme_stylebox_override("normal", bg)
		_overlay.add_child(l)
		_labels[id] = l
	_refresh_labels()
	_tip = Label.new()
	_tip.visible = false
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.custom_minimum_size = Vector2(420, 0)
	_tip.anchor_left = 0.5
	_tip.anchor_right = 0.5
	_tip.anchor_top = 0.16
	_tip.offset_left = -210
	_tip.offset_right = 210
	_tip.add_theme_font_size_override("font_size", 20)
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0.1, 0.3, 0.28, 0.9)
	tb.set_corner_radius_all(14)
	tb.content_margin_left = 14
	tb.content_margin_right = 14
	tb.content_margin_top = 8
	tb.content_margin_bottom = 8
	_tip.add_theme_stylebox_override("normal", tb)
	_overlay.add_child(_tip)

	_lane_ui = VBoxContainer.new()
	_lane_ui.visible = false
	_lane_ui.anchor_left = 0.06
	_lane_ui.anchor_right = 0.94
	_lane_ui.anchor_top = 0.6
	_lane_ui.anchor_bottom = 0.97
	(_lane_ui as VBoxContainer).add_theme_constant_override("separation", 8)
	add_child(_lane_ui)
	var head := Label.new()
	head.text = tr_s("Three people in the lane want you. Who do you go with?")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 22)
	head.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	head.add_theme_constant_override("outline_size", 6)
	_lane_ui.add_child(head)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	_lane_ui.add_child(row)
	for id in HideoutLife.ORDER:
		var i := HideoutLife.info(id)
		var b := Button.new()
		b.name = "Life_" + id
		b.text = "%s\n\"%s\"\n%s" % [i.giver, i.line, i.path]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(pick_life.bind(id))
		row.add_child(b)
	var back := Button.new()
	back.text = tr_s("Back inside")
	back.custom_minimum_size = Vector2(220, 52)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(func() -> void:
		show_room()
		lane_closed.emit())
	_lane_ui.add_child(back)


# ---------------------------------------------------------------- camera

func _set_camera(t: Transform3D) -> void:
	if _cam == null:
		return
	if reduced or not is_inside_tree() or _cam.transform == Transform3D():
		_cam.transform = t
		return
	var tw := create_tween()
	tw.tween_property(_cam, "transform", t, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


static func eye(from: Vector3, to: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(to - from), from)


# ---------------------------------------------------------------- the room (P3: dense, real Indian details)

func _add(m: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return NightKit.mesh(_world, m, mat, pos, rot)


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _cyl(r: float, h: float, r2 := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r if r2 < 0.0 else r2
	c.height = h
	return c


func _build_room() -> void:
	var prof: Dictionary = Graphics.profile()
	_env = NightKit.environment("steady rain", prof)
	_env.ambient_light_energy = 1.0
	_env.fog_enabled = false                    # indoors: the haze is outside the window
	var we := WorldEnvironment.new()
	we.environment = _env
	_world.add_child(we)
	var hx := ROOM.x / 2.0
	var hz := ROOM.z / 2.0
	# Shell: limewashed walls with damp patches, a grey mosaic floor, a cracked ceiling.
	var wall := NightKit.plaster(Color(0.55, 0.66, 0.62), 0.0, 0.28)
	var floor_mat := NightKit.concrete(Color(0.36, 0.35, 0.34))
	_add(_box(Vector3(ROOM.x, 0.05, ROOM.z)), floor_mat, Vector3(0, -0.025, 0))
	_add(_box(Vector3(ROOM.x, 0.05, ROOM.z)), NightKit.plaster(Color(0.7, 0.7, 0.66), 2.5, 0.2), Vector3(0, ROOM.y, 0))
	_add(_box(Vector3(0.05, ROOM.y, ROOM.z)), wall, Vector3(-hx, ROOM.y / 2.0, 0))
	_add(_box(Vector3(0.05, ROOM.y, ROOM.z)), wall, Vector3(hx, ROOM.y / 2.0, 0))
	# Back wall with the window opening (0.6 m wide either side of x = 0.6).
	var win_c := Vector3(0.6, 1.45, -hz)
	var win := Vector2(1.2, 1.1)
	_add(_box(Vector3(win_c.x - win.x / 2.0 + hx, ROOM.y, 0.05)), wall, Vector3((-hx + win_c.x - win.x / 2.0) / 2.0, ROOM.y / 2.0, -hz))
	_add(_box(Vector3(hx - win_c.x - win.x / 2.0, ROOM.y, 0.05)), wall, Vector3((hx + win_c.x + win.x / 2.0) / 2.0, ROOM.y / 2.0, -hz))
	_add(_box(Vector3(win.x, win_c.y - win.y / 2.0, 0.05)), wall, Vector3(win_c.x, (win_c.y - win.y / 2.0) / 2.0, -hz))
	var top_h := ROOM.y - (win_c.y + win.y / 2.0)
	_add(_box(Vector3(win.x, top_h, 0.05)), wall, Vector3(win_c.x, ROOM.y - top_h / 2.0, -hz))
	# Window: green-painted wooden frame, iron grille, rain on the glass.
	var frame := NightKit.paint(Color(0.16, 0.32, 0.24), 0.6)
	for s in [-1.0, 1.0]:
		_add(_box(Vector3(0.06, win.y, 0.1)), frame, win_c + Vector3(s * win.x / 2.0, 0, 0))
		_add(_box(Vector3(win.x, 0.06, 0.1)), frame, win_c + Vector3(0, s * win.y / 2.0, 0))
	var iron := NightKit.paint(Color(0.1, 0.1, 0.1), 0.5, 0.6)
	for k in 5:
		_add(_cyl(0.008, win.y), iron, win_c + Vector3(-0.48 + k * 0.24, 0, 0.03))
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = win
	glass.mesh = q
	glass.material_override = NightKit.rain_glass()
	glass.position = win_c + Vector3(0, 0, 0.01)
	_world.add_child(glass)
	hotspots["window"] = win_c
	_build_view_outside(win_c)

	# Steel almirah (the wardrobe), a wall calendar and the door on the left wall.
	var steel := NightKit.paint(Color(0.42, 0.5, 0.46), 0.35, 0.65)
	_add(_box(Vector3(0.55, 1.85, 0.9)), steel, Vector3(-hx + 0.3, 0.925, -1.05))
	_add(_box(Vector3(0.01, 1.7, 0.01)), NightKit.paint(Color(0.2, 0.22, 0.2), 0.4, 0.7), Vector3(-hx + 0.58, 0.95, -1.05))
	_add(_box(Vector3(0.03, 0.12, 0.03)), NightKit.paint(Color(0.75, 0.7, 0.5), 0.3, 0.9), Vector3(-hx + 0.59, 1.0, -0.98))
	hotspots["wardrobe"] = Vector3(-hx + 0.4, 1.3, -1.05)
	var cal := _add(_box(Vector3(0.01, 0.5, 0.36)), NightKit.paint(Color(0.92, 0.88, 0.8), 0.8), Vector3(-hx + 0.03, 1.75, -0.2))
	_add(_box(Vector3(0.012, 0.2, 0.3)), NightKit.paint(Color(0.75, 0.2, 0.15), 0.7), Vector3(-hx + 0.035, 1.88, -0.2))
	hotspots["calendar"] = cal.position
	var door_mat := NightKit.paint(Color(0.28, 0.2, 0.32), 0.55)
	_add(_box(Vector3(0.06, 2.05, 0.9)), door_mat, Vector3(-hx + 0.02, 1.025, 0.75))
	_add(_box(Vector3(0.04, 0.04, 0.12)), NightKit.paint(Color(0.7, 0.65, 0.45), 0.3, 0.9), Vector3(-hx + 0.07, 1.0, 0.4))
	var gap := OmniLight3D.new()            # light from the stairwell under the door
	gap.light_color = NightKit.SODIUM
	gap.light_energy = 0.4
	gap.omni_range = 1.4
	gap.position = Vector3(-hx + 0.15, 0.05, 0.75)
	_world.add_child(gap)
	hotspots["door"] = Vector3(-hx + 0.05, 1.1, 0.75)

	# The bed (a cot with a printed sheet), the phone on it with its charger, a pillow.
	var cot := NightKit.paint(Color(0.32, 0.22, 0.14), 0.8)
	_add(_box(Vector3(0.95, 0.35, 1.95)), cot, Vector3(hx - 0.55, 0.175, -0.3))
	_add(_box(Vector3(0.93, 0.1, 1.9)), NightKit.paint(Color(0.55, 0.15, 0.2), 0.95), Vector3(hx - 0.55, 0.4, -0.3))
	_add(_box(Vector3(0.6, 0.1, 0.35)), NightKit.paint(Color(0.85, 0.82, 0.75), 0.95), Vector3(hx - 0.55, 0.49, -1.05))
	_phone_glow = NightKit.glow_mat(Color(0.55, 0.85, 1.0), 1.8)
	_add(_box(Vector3(0.075, 0.012, 0.155)), NightKit.paint(Color(0.05, 0.05, 0.06), 0.2, 0.3), Vector3(hx - 0.7, 0.456, 0.0))
	_add(_box(Vector3(0.068, 0.002, 0.145)), _phone_glow, Vector3(hx - 0.7, 0.463, 0.0))
	_add(_cyl(0.004, 0.45), NightKit.paint(Color(0.9, 0.9, 0.9), 0.5), Vector3(hx - 0.45, 0.455, 0.05), Vector3(0, 20, 90))
	var screen_light := OmniLight3D.new()
	screen_light.light_color = Color(0.55, 0.85, 1.0)
	screen_light.light_energy = 0.35
	screen_light.omni_range = 0.9
	screen_light.position = Vector3(hx - 0.7, 0.6, 0.0)
	_world.add_child(screen_light)
	hotspots["phone"] = Vector3(hx - 0.7, 0.47, 0.0)

	# Under the window: a small table with a steel tiffin, a glass and a table lamp; the blue tin trunk (stash).
	var wood := NightKit.paint(Color(0.38, 0.27, 0.18), 0.75)
	_add(_box(Vector3(0.9, 0.04, 0.5)), wood, Vector3(0.75, 0.72, -hz + 0.3))
	for p in [Vector3(0.35, 0.35, -hz + 0.1), Vector3(1.15, 0.35, -hz + 0.1), Vector3(0.35, 0.35, -hz + 0.5), Vector3(1.15, 0.35, -hz + 0.5)]:
		_add(_box(Vector3(0.04, 0.7, 0.04)), wood, p)
	var ss := NightKit.paint(Color(0.78, 0.8, 0.82), 0.18, 1.0)
	for k in 3:
		_add(_cyl(0.075, 0.08), ss, Vector3(1.0, 0.78 + k * 0.085, -hz + 0.3))
	_add(_box(Vector3(0.012, 0.06, 0.1)), ss, Vector3(1.0, 1.04, -hz + 0.3))
	_add(_cyl(0.035, 0.1, 0.03), ss, Vector3(0.82, 0.79, -hz + 0.4))
	_add(_cyl(0.06, 0.02), NightKit.paint(Color(0.15, 0.15, 0.15), 0.4, 0.5), Vector3(0.5, 0.75, -hz + 0.3))
	_add(_cyl(0.008, 0.32), NightKit.paint(Color(0.15, 0.15, 0.15), 0.4, 0.5), Vector3(0.5, 0.9, -hz + 0.3))
	_add(_cyl(0.06, 0.12, 0.11), NightKit.glow_mat(Color(1.0, 0.75, 0.45), 1.2), Vector3(0.5, 1.1, -hz + 0.3))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.5
	lamp.shadow_enabled = bool(prof.get("shadows", false))
	lamp.position = Vector3(0.5, 1.05, -hz + 0.36)
	_world.add_child(lamp)
	var trunk := NightKit.paint(Color(0.12, 0.3, 0.55), 0.4, 0.55)
	_add(_box(Vector3(0.8, 0.42, 0.45)), trunk, Vector3(-0.75, 0.21, -hz + 0.3))
	_add(_box(Vector3(0.82, 0.03, 0.47)), NightKit.paint(Color(0.6, 0.55, 0.4), 0.3, 0.9), Vector3(-0.75, 0.42, -hz + 0.3))
	_add(_box(Vector3(0.06, 0.08, 0.02)), NightKit.paint(Color(0.75, 0.68, 0.4), 0.3, 0.9), Vector3(-0.75, 0.34, -hz + 0.535))
	hotspots["stash"] = Vector3(-0.75, 0.45, -hz + 0.3)

	# Ceiling fan, a tube light over the window, a stopped wall clock (3:17) and a cable along the wall.
	_fan = Node3D.new()
	_fan.position = Vector3(0, ROOM.y - 0.35, 0)
	_world.add_child(_fan)
	var fan_mat := NightKit.paint(Color(0.62, 0.58, 0.5), 0.5, 0.4)
	NightKit.mesh(_fan, _cyl(0.09, 0.12), fan_mat, Vector3.ZERO)
	for k in 3:
		NightKit.mesh(_fan, _box(Vector3(0.6, 0.012, 0.11)), fan_mat, Vector3(0.38, -0.03, 0).rotated(Vector3.UP, k * TAU / 3.0),
			Vector3(0, rad_to_deg(k * TAU / 3.0), 0))
	_add(_cyl(0.012, 0.3), fan_mat, Vector3(0, ROOM.y - 0.15, 0))
	_add(_box(Vector3(1.0, 0.035, 0.035)), NightKit.glow_mat(Color(0.85, 0.95, 0.92), 3.0), Vector3(0.6, ROOM.y - 0.3, -hz + 0.05))
	var tube := OmniLight3D.new()
	tube.light_color = Color(0.85, 0.95, 0.92)
	tube.light_energy = 0.55
	tube.omni_range = 5.0
	tube.position = Vector3(0.6, ROOM.y - 0.4, -hz + 0.3)
	_world.add_child(tube)
	var clock := _add(_cyl(0.16, 0.03), NightKit.paint(Color(0.92, 0.9, 0.85), 0.7), Vector3(hx - 0.03, 2.05, -0.9), Vector3(0, 0, 90))
	var hand := NightKit.paint(Color(0.05, 0.05, 0.05), 0.5)
	for h in [[0.09, 98.5], [0.13, 102.0]]:
		var piv := Node3D.new()
		piv.position = clock.position + Vector3(-0.02, 0, 0)
		piv.rotation_degrees = Vector3(float(h[1]), 0, 0)
		_world.add_child(piv)
		NightKit.mesh(piv, _box(Vector3(0.005, float(h[0]), 0.012)), hand, Vector3(0, float(h[0]) / 2.0, 0))
	_add(_box(Vector3(0.012, 0.012, ROOM.z)), NightKit.paint(Color(0.9, 0.9, 0.88), 0.6), Vector3(hx - 0.02, 2.45, 0))
	# Clothes on a hook, slippers by the door: small things that make it lived-in.
	_add(_box(Vector3(0.05, 0.7, 0.4)), NightKit.paint(Color(0.3, 0.33, 0.2), 0.9), Vector3(-hx + 0.05, 1.45, 1.45))
	for s in [-0.07, 0.07]:
		_add(_box(Vector3(0.1, 0.02, 0.26)), NightKit.paint(Color(0.12, 0.2, 0.45), 0.8), Vector3(-hx + 0.4 + s, 0.01, 1.35))

	# You, standing between the bed and the table.
	_pivot = Node3D.new()
	_pivot.position = Vector3(-0.15, 0.0, -0.1)
	_pivot.rotation.y = 0.45
	_world.add_child(_pivot)
	_cam = Camera3D.new()
	_cam.fov = 70.0
	_world.add_child(_cam)
	_room_eye = eye(Vector3(1.25, 1.6, 1.62), Vector3(-0.4, 0.7, -0.9))
	var fill := OmniLight3D.new()           # soft light from the doorway side so you aren't a silhouette
	fill.light_color = Color(1.0, 0.8, 0.6)
	fill.light_energy = 0.5
	fill.omni_range = 3.5
	fill.position = Vector3(0.6, 1.7, 1.0)
	_world.add_child(fill)
	var weather := Weather.new()
	weather.camera = _cam
	weather.environment = _env
	weather.indoors = true                  # the rain is outside the glass
	_world.add_child(weather)


## Through the window: the lane's sodium lamp, wet roofs, a chawl across the way and the city glow.
func _build_view_outside(win_c: Vector3) -> void:
	var out := win_c + Vector3(0, 0, -0.2)
	var lamp := NightKit.street_lamp(_world, Vector3(1.6, -3.2, out.z - 4.0), NightKit.SODIUM, 6.0, -1.0, 0.8)
	(lamp.light as OmniLight3D).light_energy = 3.0
	for k in 4:
		var h := 7.0 + float(k % 3) * 3.0
		var b := MeshInstance3D.new()
		b.mesh = _box(Vector3(5.0, h, 4.0))
		b.material_override = NightKit.brick(Color(0.3, 0.24, 0.2), 0.45)
		b.position = Vector3(-6.0 + k * 5.2, -3.2 + h / 2.0, out.z - 11.0 - float(k % 2) * 4.0)
		_world.add_child(b)
	var sign := Label3D.new()
	sign.text = "CHAI"
	sign.font_size = 96
	sign.pixel_size = 0.008
	sign.modulate = Color(1.0, 0.35, 0.5)
	sign.position = Vector3(-0.8, -1.6, out.z - 3.0)
	_world.add_child(sign)


func _build_lane() -> void:
	var road := NightKit.wet_road(0.65)
	NightKit.mesh(_world, _box(Vector3(10, 0.1, 14)), road, LANE + Vector3(0, -0.05, 0))
	var plaster := NightKit.plaster(Color(0.5, 0.56, 0.52), 0.0, 0.6)
	NightKit.mesh(_world, _box(Vector3(0.3, 7, 14)), plaster, LANE + Vector3(-4.0, 3.5, 0))
	NightKit.mesh(_world, _box(Vector3(0.3, 7, 14)), NightKit.brick(Color(0.36, 0.22, 0.16), 0.4), LANE + Vector3(4.0, 3.5, 0))
	# The tea stall: a lit counter, kettles, the hissing stove's glow.
	var counter := NightKit.paint(Color(0.45, 0.32, 0.2), 0.7)
	NightKit.mesh(_world, _box(Vector3(2.2, 1.0, 0.7)), counter, LANE + Vector3(-2.6, 0.5, -2.5))
	NightKit.mesh(_world, _box(Vector3(2.4, 0.06, 1.2)), NightKit.paint(Color(0.15, 0.35, 0.5), 0.5), LANE + Vector3(-2.6, 2.3, -2.4))
	NightKit.mesh(_world, _cyl(0.12, 0.2), NightKit.paint(Color(0.75, 0.75, 0.75), 0.2, 1.0), LANE + Vector3(-2.2, 1.1, -2.5))
	var stove := OmniLight3D.new()
	stove.light_color = Color(1.0, 0.55, 0.25)
	stove.light_energy = 1.8
	stove.omni_range = 4.0
	stove.position = LANE + Vector3(-2.6, 1.4, -2.2)
	_world.add_child(stove)
	var sl := NightKit.street_lamp(_world, LANE + Vector3(3.6, 0, -1.0), NightKit.SODIUM, 5.5, -1.0, 0.7)
	NightKit.set_road_lights(road, [sl, {"pos": stove.position, "color": stove.light_color, "energy": 0.8}])
	# The three job-givers (stand-in people; accent colour hints the life).
	var accents := {"crew_shooter": Color(0.85, 0.25, 0.2), "police": Color(0.25, 0.4, 0.85), "reporter": Color(0.95, 0.75, 0.3)}
	var spots := [Vector3(-1.6, 0, -1.2), Vector3(0.1, 0, -1.8), Vector3(1.8, 0, -1.1)]
	for i in HideoutLife.ORDER.size():
		var id: String = HideoutLife.ORDER[i]
		var p := StandInHuman.new()
		p.position = LANE + spots[i]
		p.rotation.y = PI * (0.0 + 0.08 * (i - 1))
		_world.add_child(p)
		p.set_accent(accents[id])
		_givers.append(p)
	var lane_fill := OmniLight3D.new()      # the stall's glow on their faces
	lane_fill.light_color = Color(1.0, 0.7, 0.45)
	lane_fill.light_energy = 1.4
	lane_fill.omni_range = 6.0
	lane_fill.position = LANE + Vector3(0.0, 2.2, 1.2)
	_world.add_child(lane_fill)
	_lane_eye = eye(LANE + Vector3(0.2, 1.45, 2.5), LANE + Vector3(0.1, 1.45, -1.4))
