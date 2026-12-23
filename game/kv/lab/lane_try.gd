extends Node3D
## The grey lane to walk in (K-04), so the Lead and the owner can judge the place before anything is beautiful.
## A plain walker only for this: the real body is the Lead's. Left half of the screen: walk. Right half: look.
## Jump: also climbs over. Climb: up or down the pipe, ladder or ledge beside you. Go to: the next place of the plan.

const WALK := 2.6
const RUN := 5.0
const GRAVITY := 12.0
const JUMP := 5.2                      ## 1.1 m high; with RUN about 4 m wide
const BODIES := [1.45, 1.7, 1.95]
const PLACES := [["The lane, foot", Vector3(2, 0, 0), 90.0], ["Your room, 3-A", Vector3(20, 12.5, -3.4), 0.0], ["Pump court", Vector3(46, 0, -5), 0.0], ["Back court", Vector3(24, 3.1, -14), 180.0],
	["Burnt house", Vector3(67, 0, 5), 180.0], ["Godown roof", Vector3(84, 15.7, 8), -90.0], ["Tram steps", Vector3(100, 0, 0), 90.0]]

var lane: KvLane
var night := false
var _body: CharacterBody3D
var _shape: CapsuleShape3D
var _cam: Camera3D
var _turn := -PI * 0.5
var _tilt := 0.0
var _move_at := -1
var _look_at := -1
var _move_from := Vector2.ZERO
var _move := Vector2.ZERO
var _climb := {}
var _size := 1
var _place := 0
var _where: Label
var _day: Node3D
var _marks: KvMarksShow
var _climb_button: Button


func _ready() -> void:
	Graphics.set_process(false)
	Engine.max_fps = 60
	lane = KvLane.new()
	add_child(lane)
	lane.people()
	_day = Node3D.new()
	add_child(_day)
	KvLane.daylight(_day)
	_body = CharacterBody3D.new()
	_body.floor_max_angle = deg_to_rad(50)
	_body.floor_snap_length = 0.45
	_shape = CapsuleShape3D.new()
	var c := CollisionShape3D.new()
	c.shape = _shape
	_body.add_child(c)
	add_child(_body)
	_cam = Camera3D.new()
	_cam.fov = 70
	_cam.near = 0.05
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	_buttons()
	_set_size(1)
	go_to(0)
	EventBus.back_requested.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/kv/lab/lab.tscn"))


func go_to(i: int) -> void:
	_place = i % PLACES.size()
	var p: Vector3 = PLACES[_place][1]
	if p.y == 0.0:
		p.y = lane.plan.street(p.x) + 0.1
	_climb = {}
	_body.velocity = Vector3.ZERO
	_body.position = p
	_body.reset_physics_interpolation()
	_turn = -deg_to_rad(PLACES[_place][2])
	_tilt = 0.0


func _set_size(i: int) -> void:
	_size = i % BODIES.size()
	var tall: float = BODIES[_size]
	_shape.radius = tall * 0.115
	_shape.height = tall
	(_body.get_child(0) as CollisionShape3D).position.y = tall * 0.5


func _physics_process(dt: float) -> void:
	var want := _move
	if want == Vector2.ZERO:
		want = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if not _climb.is_empty():
		_climbing(want, dt)
		return
	var way := Basis(Vector3.UP, _turn) * Vector3(want.x, 0, want.y)
	var fast := lerpf(WALK, RUN, clampf((want.length() - 0.7) / 0.3, 0.0, 1.0))
	_body.velocity.x = way.x * fast
	_body.velocity.z = way.z * fast
	_body.velocity.y = -0.5 if _body.is_on_floor() and _body.velocity.y <= 0.0 else _body.velocity.y - GRAVITY * dt
	if _body.is_on_floor() and way.length() > 0.1:
		_step_up(way * fast * dt)
	_body.move_and_slide()
	if _body.position.y < -3.0:
		go_to(_place)


## Up a stair step: is the way free 40 cm higher, and is there ground?
func _step_up(go: Vector3) -> void:
	var reach := go.normalized() * maxf(go.length(), 0.12)
	if not _body.test_move(_body.global_transform, reach):
		return
	var high := _body.global_transform.translated(Vector3(0, 0.42, 0))
	if _body.test_move(_body.global_transform, Vector3(0, 0.42, 0)) or _body.test_move(high, reach):
		return
	var hit := KinematicCollision3D.new()
	if _body.test_move(high.translated(reach), Vector3(0, -0.42, 0), hit):
		_body.position += Vector3(0, 0.425, 0) + reach + hit.get_travel()


func jump() -> void:
	if not _climb.is_empty():
		_climb = {}
		_body.velocity = Basis(Vector3.UP, _turn) * Vector3(0, 0, -1.5)
	elif _body.is_on_floor():
		if _over():
			return
		_body.velocity.y = JUMP


## Over a sill or a low wall in front, up to 1.2 m.
func _over() -> bool:
	var ahead := Basis(Vector3.UP, _turn) * Vector3(0, 0, -1)
	if not _body.test_move(_body.global_transform, ahead * 0.35):
		return false
	var tall: float = BODIES[_size]
	_shape.height = tall * 0.55                       # bent low, to fit through a window
	(_body.get_child(0) as CollisionShape3D).position.y = tall * 0.275
	var done := false
	for up: float in [0.5, 0.75, 1.0, 1.25]:
		var high := _body.global_transform.translated(Vector3(0, up, 0))
		if not _body.test_move(_body.global_transform, Vector3(0, up, 0)) and not _body.test_move(high, ahead * 0.85):
			_body.position += Vector3(0, up, 0) + ahead * 0.85
			_body.reset_physics_interpolation()
			done = true
			break
	_set_size(_size)
	return done


func _hold_near() -> Dictionary:
	var p := _body.global_position
	for h in lane.plan.holds:
		if Vector2(h.a.x - p.x, h.a.z - p.z).length() < 1.1 and p.y > h.a.y - 1.0 and p.y < h.b.y + 0.6:
			return h
	return {}


func climb() -> void:
	if not _climb.is_empty():
		_climb = {}
		return
	_climb = _hold_near()
	if _climb.is_empty():
		return
	var side: Vector3 = _off(_climb)
	_body.position = Vector3(_climb.a.x, clampf(_body.position.y, _climb.a.y, _climb.b.y - 0.3), _climb.a.z) + side
	_turn = atan2(side.x, side.z)


## From the hold to the climber: the side away from the wall.
func _off(h: Dictionary) -> Vector3:
	return Vector3(0, 0, -0.35) if h.a.z < 0 else Vector3(-0.35, 0, 0)


func _climbing(want: Vector2, dt: float) -> void:
	_body.position.y += -want.y * 1.4 * dt
	var roof: float = _climb.b.y - (0.9 if _climb.wide > 0.2 else 0.0)
	if _body.position.y > roof and want.y < 0:         # over the edge
		_body.position = Vector3(_climb.a.x, roof + 0.05, _climb.a.z) - _off(_climb) * 2.2
		_climb = {}
	elif _body.position.y < _climb.a.y and want.y > 0:
		_body.position.y = _climb.a.y + 0.05
		_climb = {}


func _process(_dt: float) -> void:
	_cam.position = _body.get_global_transform_interpolated().origin + Vector3(0, BODIES[_size] * 0.93, 0)
	_cam.basis = Basis(Vector3.UP, _turn) * Basis(Vector3.RIGHT, _tilt)
	_climb_button.disabled = _climb.is_empty() and _hold_near().is_empty()
	if Engine.get_process_frames() % 10 == 0:
		var p := _body.position
		_where.text = "%d m  ·  %.1f m high  ·  body %.2f m" % [p.x, p.y, BODIES[_size]]


func _unhandled_input(e: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x * 0.45
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < half and _move_at < 0:
			_move_at = e.index
			_move_from = e.position
		elif e.pressed and _look_at < 0:
			_look_at = e.index
		elif not e.pressed and e.index == _move_at:
			_move_at = -1
			_move = Vector2.ZERO
		elif not e.pressed and e.index == _look_at:
			_look_at = -1
	elif e is InputEventScreenDrag:
		if e.index == _move_at:
			_move = ((e.position - _move_from) / 90.0).limit_length(1.0)
		elif e.index == _look_at:
			_turn -= e.relative.x * 0.005
			_tilt = clampf(_tilt - e.relative.y * 0.005, -1.4, 1.4)


func _buttons() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_where = Label.new()
	_where.position = Vector2(28, 20)
	_where.add_theme_font_size_override("font_size", 24)
	_where.add_theme_color_override("font_outline_color", Color.BLACK)
	_where.add_theme_constant_override("outline_size", 8)
	layer.add_child(_where)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	layer.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_button(top, "Go to", func() -> void: go_to(_place + 1))
	_button(top, "Body", func() -> void: _set_size(_size + 1))
	_button(top, "Marks", _toggle_marks)
	_button(top, "Night", _toggle_night)
	var low := HBoxContainer.new()
	low.add_theme_constant_override("separation", 12)
	layer.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 28)
	low.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_climb_button = _button(low, "Climb", climb, Vector2(170, 96))
	_button(low, "Jump", jump, Vector2(170, 96))


func _button(to: Control, words: String, what: Callable, size_ := Vector2(120, 64)) -> Button:
	var b := Button.new()
	b.text = words
	b.custom_minimum_size = size_
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(what)
	to.add_child(b)
	return b


func _toggle_marks() -> void:
	if _marks:
		_marks.queue_free()
		_marks = null
	else:
		_marks = KvMarksShow.make(lane.marks, [], false)
		add_child(_marks)


func _toggle_night() -> void:
	night = not night
	for n in _day.get_children():
		if n is DirectionalLight3D:
			n.light_energy = 0.12 if night else 1.1
			n.light_color = Color(0.6, 0.72, 1.0) if night else Color(1.0, 0.96, 0.88)
		elif n is WorldEnvironment:
			n.environment.background_color = Color(0.03, 0.045, 0.07) if night else Color(0.55, 0.62, 0.68)
			n.environment.ambient_light_energy = 0.12 if night else 0.55
