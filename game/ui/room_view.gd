class_name RoomView
extends SubViewportContainer
## A 3D room that is a menu (DR-010 hideout, DR-013 crew HQ): objects in the room are tapped to open screens.
## Each object has a label on screen (full until used, quieter after). Taps hit the label or the object itself.
## Subclasses build the room in `_build()` (add meshes to `_world`, set `_cam`, `hotspots` and `_home_eye`) and name
## their objects in `object_names()`; `visited_key()` is where "already used" is remembered (Settings → profile).

signal object_tapped(id: String)

const TAP_RADIUS_PX := 90.0

var hotspots := {}                              ## id → world position
var reduced := false
var visited: Array = []
var taps_blocked := false                       ## true while another view (e.g. the hideout's lane) is shown
var _viewport: SubViewport
var _world: Node3D
var _cam: Camera3D
var _home_eye := Transform3D()
var _labels := {}                               ## id → Label
var _overlay: Control
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	reduced = Settings.reduced_motion()
	var seen = Settings.get_value("profile", visited_key())
	visited = (seen as Array).duplicate() if seen is Array else []
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.handle_input_locally = false
	add_child(_viewport)
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	var names := object_names()
	for id in names:
		_overlay.add_child(_make_label(id, names[id]))
	_refresh_labels()
	_after_build()
	_set_camera(_home_eye)


# ---------------------------------------------------------------- for subclasses

func _build() -> void:
	pass


func _after_build() -> void:
	pass


## id → label text, in the order they are listed.
func object_names() -> Dictionary:
	return {}


func visited_key() -> String:
	return "hideout_visited"


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)


# ---------------------------------------------------------------- taps

func _gui_input(event: InputEvent) -> void:
	var pos := Vector2.INF
	if event is InputEventScreenTouch and event.pressed:
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pos = event.position
	if pos == Vector2.INF or taps_blocked:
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
		Settings.set_value("profile", visited_key(), visited)
	_refresh_labels()
	object_tapped.emit(id)


# ---------------------------------------------------------------- labels

func _process(dt: float) -> void:
	_t += dt
	_tick(dt)
	for id in _labels:
		var l: Label = _labels[id]
		var p := screen_pos(id)
		l.visible = not taps_blocked and p != Vector2.INF
		l.position = p - Vector2(l.size.x / 2.0, l.size.y + 10.0)


func _tick(_dt: float) -> void:
	pass


func _make_label(id: String, text: String) -> Label:
	var l := Label.new()
	l.name = "Label_" + id
	l.text = text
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
	_labels[id] = l
	return l


func _refresh_labels() -> void:
	for id in _labels:
		var l: Label = _labels[id]
		var fresh: bool = not id in visited
		l.modulate.a = 1.0 if fresh else 0.6
		l.add_theme_font_size_override("font_size", 24 if fresh else 19)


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


# ---------------------------------------------------------------- building helpers

func _add(m: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	return NightKit.mesh(_world, m, mat, pos, rot)


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _cyl(r: float, h: float, r2 := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r if r2 < 0.0 else r2
	c.height = h
	return c


func _omni(color: Color, energy: float, rng: float, pos: Vector3, shadows := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	l.shadow_enabled = shadows
	_world.add_child(l)
	return l
