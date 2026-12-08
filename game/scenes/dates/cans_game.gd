class_name CansGame
extends Control
## The tin-can range for the duo date challenge (DATE-005): 20 toy cans pop up on a fence one after another, each
## for a moment; tap them to knock them down. Both people get the same cans in the same order (same seed); your hits
## and theirs add up to one shared score. No weapons, no prizes. `finished(hits)` at the end.

signal finished(hits: int)

const COUNT := 20
const SHOW_S := 1.1          ## how long a can stays up
const GAP_S := 1.4           ## time between cans
const SIZE := Vector2(96, 132)

var can_seed := 1
var hits := 0
var spots: Array[Vector2] = []     ## where each can appears (0..1 of the play area)
var _t := -1.5                     ## a short "Ready…" first
var _cans: Array[Button] = []
var _done := false
var _label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.025, 0.035, 0.78)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var fence := ColorRect.new()       # a plank fence along the bottom for the cans to stand on
	fence.color = Color(0.32, 0.2, 0.12)
	fence.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fence.anchor_top = 0.82
	fence.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fence)
	_label = UiKit.label("Ready…", 26, UiKit.TEXT)
	_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_label.position = Vector2(-200, 90)
	_label.custom_minimum_size = Vector2(400, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_label)
	spots = plan(can_seed)
	for i in COUNT:
		var b := Button.new()
		b.name = "Can%d" % i
		b.text = ""
		b.custom_minimum_size = SIZE
		b.size = SIZE
		var sb := StyleBoxFlat.new()
		sb.bg_color = [Color(0.75, 0.2, 0.15), Color(0.2, 0.45, 0.7), Color(0.85, 0.7, 0.2)][i % 3]
		sb.set_corner_radius_all(10)
		sb.border_color = Color(0.9, 0.9, 0.85)
		sb.set_border_width_all(3)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.visible = false
		var idx := i
		b.button_down.connect(func() -> void: hit(idx))
		add_child(b)
		_cans.append(b)


## Where the cans appear, from the shared seed (the same for both people).
static func plan(s: int) -> Array[Vector2]:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var out: Array[Vector2] = []
	for i in COUNT:
		out.append(Vector2(rng.randf_range(0.08, 0.86), rng.randf_range(0.28, 0.62)))
	return out


func _process(dt: float) -> void:
	if _done:
		return
	_t += dt
	var area := size - SIZE
	for i in COUNT:
		var up := _t >= i * GAP_S and _t < i * GAP_S + SHOW_S and not _cans[i].disabled
		_cans[i].visible = up
		if up:
			_cans[i].position = spots[i] * area
	if _t >= 0.0:
		_label.text = UiKit.t("Cans: %d") % hits
	if _t >= (COUNT - 1) * GAP_S + SHOW_S + 0.3:
		finish()


func hit(i: int) -> void:
	if _done or i < 0 or i >= COUNT or _cans[i].disabled:
		return
	_cans[i].disabled = true
	_cans[i].visible = false
	hits += 1


func finish() -> void:
	if _done:
		return
	_done = true
	finished.emit(hits)
