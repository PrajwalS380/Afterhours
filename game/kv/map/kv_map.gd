class_name KvMap
extends Control
## The large map (S-22): opens so that the island's edges fit the screen's. Two fingers bring it closer, up to one house; one
## finger pulls it; a tap puts your mark there, a tap on the mark takes it away. The night goes on meanwhile.

signal closed
signal marked(m: Vector2)                ## INF: taken away

const CLOSEST := 26.0                    ## px for each metre on a screen 1080 high
const TAP := 0.02                        ## × height: a finger that moved more has pulled
const TAP_S := 0.35
const OPEN_S := 0.28
const INK := Color(0.96, 0.93, 0.85)

var chart := KvChart.new()
var facts := {}
var island := ""                         ## the land's name, large above
var _face := Control.new()
var _held := {}                          ## finger → where it is
var _moved := 0.0
var _down_s := 0.0
var _many := false                       ## there were two fingers: no tap comes out of it
var _in := 0.0
var _asked := false
var _type: Font = load("res://game/ui/type/Khand-Medium.ttf")


func _init() -> void:
	add_child(chart)
	add_child(_face)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	chart.facts = facts
	chart.small = 1.45
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_draw_face)
	chart.turn = float(KvChart.LANDS[chart.land].turn)
	whole()


## All of the island, its edges at the edges of the screen.
func whole() -> void:
	chart.size = size
	chart.px = chart.fits()
	chart.mid = (KvChart.LANDS[chart.land].whole as Rect2).get_center()


func _process(dt: float) -> void:
	_in = minf(_in + dt / OPEN_S, 1.0)
	_down_s += dt
	modulate.a = smoothstep(0.0, 1.0, _in)
	if _held.is_empty():
		_settle(1.0 - exp(-dt * 14.0))
	_face.queue_redraw()


## Never farther out than the whole island, never past its edge.
func _settle(k: float) -> void:
	var least := chart.fits()
	chart.px = lerpf(chart.px, clampf(chart.px, least, maxf(CLOSEST * size.y / 1080.0, least)), k)
	var b := KvChart.box_of(chart.land)
	var seen := size / chart.px
	if absf(sin(chart.turn)) > 0.5:
		seen = Vector2(seen.y, seen.x)
	var free := (b.size - seen).max(Vector2.ZERO) / 2.0
	chart.mid = chart.mid.lerp(chart.mid.clamp(b.get_center() - free, b.get_center() + free), k)


func shut_at() -> Vector2:
	var s := SafeArea.current(size)
	return Vector2(size.x - s.right - size.y * 0.075, s.top + size.y * 0.085)


func me_at() -> Vector2:
	return shut_at() + Vector2(0, size.y * 0.135)


func whole_at() -> Vector2:
	return shut_at() + Vector2(0, size.y * 0.27)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			finger_down(e.index, e.position)
		else:
			finger_up(e.index, e.position, e.canceled)
		get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag:
		finger_move(e.index, e.position)
		get_viewport().set_input_as_handled()


func finger_down(i: int, p: Vector2) -> void:
	if _held.is_empty():
		_moved = 0.0
		_down_s = 0.0
		_many = false
	_held[i] = p
	if _held.size() > 1:
		_many = true


func finger_move(i: int, p: Vector2) -> void:
	if not _held.has(i):
		return
	var was: Vector2 = _held[i]
	_moved += was.distance_to(p)
	if _held.size() == 1:
		if _moved > size.y * TAP:
			chart.mid -= ((p - was) / chart.px).rotated(chart.turn)
	else:                                    # what lies between the fingers stays between them
		var o: Vector2 = _held[_held.keys().filter(func(k: int) -> bool: return k != i)[0]]
		var here := chart.metre((was + o) / 2.0)
		chart.px = clampf(chart.px * p.distance_to(o) / maxf(was.distance_to(o), 1.0), chart.fits() * 0.8, CLOSEST * 1.3 * size.y / 1080.0)
		chart.mid += here - chart.metre((p + o) / 2.0)
	_held[i] = p


func finger_up(i: int, p: Vector2, broken := false) -> void:
	if not _held.has(i):
		return
	_held.erase(i)
	if broken or _many or _moved > size.y * TAP or not _held.is_empty():
		return
	var near := size.y * 0.07
	if p.distance_to(shut_at()) < near:
		shut()
	elif p.distance_to(me_at()) < near:
		if facts.has("at"):
			chart.px = maxf(chart.px, 14.0 * size.y / 1080.0)
			chart.mid = Vector2(facts.at.x, facts.at.z)
	elif p.distance_to(whole_at()) < near:
		whole()
	elif _down_s < TAP_S:
		mark(p)


func mark(p: Vector2) -> void:
	var m := chart.metre(p)
	if facts.get("pin") is Vector2 and p.distance_to(chart.on_it(facts.pin)) < size.y * 0.05:
		facts.erase("pin")
		marked.emit(Vector2.INF)
	elif KvChart.box_of(chart.land).has_point(m):
		facts.pin = m
		marked.emit(m)


func shut() -> void:
	if not _asked:
		_asked = true
		closed.emit()


func _draw_face() -> void:
	var s := SafeArea.current(size)
	var u := size.y
	var at := Vector2(s.left + u * 0.045, s.top + u * 0.105)
	var big := int(u * 0.082)
	var wide := maxf(_type.get_string_size(island, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x, u * 0.22)
	var shade := PackedColorArray([Color(0, 0.02, 0.03, 0.72), Color(0, 0.02, 0.03, 0.0), Color(0, 0.02, 0.03, 0.0), Color(0, 0.02, 0.03, 0.72)])
	_face.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(at.x + wide * 1.9, 0), Vector2(at.x + wide * 1.3, u * 0.21), Vector2(0, u * 0.21)]), shade)
	_face.draw_string_outline(_type, at, island, HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(u * 0.008), Color(0, 0, 0, 0.55))
	_face.draw_string(_type, at, island, HORIZONTAL_ALIGNMENT_LEFT, -1, big, INK)
	_face.draw_line(at + Vector2(u * 0.004, u * 0.016), at + Vector2(wide, u * 0.016), Color(0.86, 0.62, 0.28, 0.9), maxf(u * 0.0035, 1.5), true)
	_face.draw_string_outline(_type, at + Vector2(0, u * 0.062), KvChart.where_of(chart.land), HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.040), int(u * 0.006), Color(0, 0, 0, 0.55))
	_face.draw_string(_type, at + Vector2(0, u * 0.062), KvChart.where_of(chart.land), HORIZONTAL_ALIGNMENT_LEFT, -1, int(u * 0.040), Color(0.93, 0.76, 0.46))
	_button(shut_at(), "")
	_button(me_at(), "aim")
	_button(whole_at(), "grow")
	_north(Vector2(size.x - s.right - u * 0.075, u - s.bottom - u * 0.10), u * 0.045)


func _button(p: Vector2, picture: String) -> void:
	var r := size.y * 0.050
	_face.draw_circle(p, r, Color(0.060, 0.048, 0.038, 0.78), true, -1.0, true)
	_face.draw_arc(p, r, 0, TAU, 48, Color(0.86, 0.62, 0.28, 0.9), maxf(r * 0.07, 1.5), true)
	if picture != "":
		KvSigns.draw(_face, picture, p, r * 0.52, INK)
		return
	for k: float in [-1.0, 1.0]:
		_face.draw_line(p + Vector2(-0.36, -0.36 * k) * r, p + Vector2(0.36, 0.36 * k) * r, INK, maxf(r * 0.12, 2.0), true)


## A needle: which way is north.
func _north(p: Vector2, r: float) -> void:
	var up := Vector2(0, -1).rotated(-chart.turn)
	var side := up.orthogonal()
	_face.draw_circle(p, r, Color(0.060, 0.048, 0.038, 0.66), true, -1.0, true)
	_face.draw_arc(p, r, 0, TAU, 40, Color(0.86, 0.62, 0.28, 0.8), maxf(r * 0.06, 1.2), true)
	_face.draw_colored_polygon(PackedVector2Array([p + up * r * 0.82, p + side * r * 0.24, p - side * r * 0.24]), Color(0.93, 0.36, 0.24))
	_face.draw_colored_polygon(PackedVector2Array([p - up * r * 0.82, p - side * r * 0.24, p + side * r * 0.24]), Color(INK, 0.8))
