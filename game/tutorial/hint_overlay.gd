class_name HintOverlay
extends Control
## Control hints drawn on the control itself (DR-007 AC3): a glowing ring on the button (or the joystick for
## sprint), at most once per control, and only when the player didn't use it within a few seconds of needing it.
## Reads the live touch layout, so moved buttons and left-handed layouts are pointed at correctly.

const SHOW_S := 4.0
const JOYSTICK := "sprint"
const ON_CONTROL := {"cover": "crouch", "slide": "crouch"}   ## lessons that live on another control's button

var touch: TouchControls
var wait_s := 5.0
var max_hints := 4
var reduced := false
var shown := {}                        ## id → true once shown (never again)
var pending := {}                      ## id → seconds left before it shows
var active := {}                       ## id → seconds left on screen
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The player now needs `id`; if they don't use it in time, the hint shows.
func need(id: String) -> void:
	if shown.has(id) or pending.has(id) or shown.size() >= max_hints:
		return
	pending[id] = wait_s


## The player used `id`: no hint needed (and a showing one fades).
func used(id: String) -> void:
	pending.erase(id)
	active.erase(id)


func tick(dt: float) -> void:
	_t += dt
	for id in active.keys():          # first age the rings already showing, so a new one gets its full time
		active[id] = float(active[id]) - dt
		if float(active[id]) <= 0.0:
			active.erase(id)
	for id in pending.keys():
		pending[id] = float(pending[id]) - dt
		if float(pending[id]) <= 0.0:
			pending.erase(id)
			if shown.size() < max_hints:
				shown[id] = true
				active[id] = SHOW_S
	queue_redraw()


func _process(dt: float) -> void:
	tick(dt)


## Where the hint ring goes for `id` in screen pixels: [centre, radius].
func ring_for(id: String) -> Array:
	var screen := get_viewport_rect().size
	id = ON_CONTROL.get(id, id)
	if id == JOYSTICK or touch == null or not touch.layout.has(id):
		return [Vector2(0.17, 0.7) * screen, screen.y * TouchControls.JOYSTICK_RADIUS * 1.3]
	var centre: Vector2 = touch.layout[id][0] * screen
	return [centre, touch.button_radius(id) * 1.25]


func _draw() -> void:
	for id in active:
		var r := ring_for(id)
		var pulse := 1.0 if reduced else 0.6 + 0.4 * sin(_t * 6.0)
		draw_arc(r[0], r[1], 0.0, TAU, 48, Color(0.24, 0.84, 1.0, 0.9 * pulse), 5.0, true)
		draw_arc(r[0], r[1] + 7.0, 0.0, TAU, 48, Color(0.24, 0.84, 1.0, 0.3 * pulse), 9.0, true)
