class_name LocalInput
extends Node
## Turns this phone's touches (or keyboard/mouse on desktop) into one InputCommand per physics tick
## and applies it to the local PlayerBody (T-19). Looking is applied every frame to the camera for
## smoothness; the body takes the latest yaw/pitch on each tick.

const DEG_PER_SCREEN := 180.0     ## look: dragging across the full screen height turns this many degrees
const MOUSE_DEG_PER_PIXEL := 0.15

var body: PlayerBody
var rig: CameraRig
var touch: TouchControls
var yaw := 0.0
var pitch := 0.0
var tick := 0


func _ready() -> void:
	_ensure_keyboard_actions()


func _process(_delta: float) -> void:
	var sens := float(Settings.get_value("controls", "look_sensitivity"))
	if touch:
		var d := touch.consume_look()
		var rad_per_px := deg_to_rad(DEG_PER_SCREEN) / maxf(get_viewport().get_visible_rect().size.y, 1.0)
		yaw -= d.x * rad_per_px * sens
		pitch -= d.y * rad_per_px * sens
	pitch = clampf(pitch, -PlayerBody.Tuning.MAX_PITCH, PlayerBody.Tuning.MAX_PITCH)
	if rig:
		rig.yaw = yaw
		rig.pitch = pitch


func _unhandled_input(event: InputEvent) -> void:
	# Desktop helper: hold the right mouse button to look around.
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var sens := float(Settings.get_value("controls", "look_sensitivity"))
		yaw -= deg_to_rad(event.relative.x * MOUSE_DEG_PER_PIXEL) * sens
		pitch -= deg_to_rad(event.relative.y * MOUSE_DEG_PER_PIXEL) * sens
	elif event.is_action_pressed("ah_view") and rig:
		rig.toggle_view()


func _physics_process(delta: float) -> void:
	if body == null:
		return
	body.apply_command(build_command(), delta)


func build_command() -> InputCommand:
	var cmd := InputCommand.new()
	tick += 1
	cmd.tick = tick
	var keys := Input.get_vector("ah_left", "ah_right", "ah_back", "ah_forward")
	cmd.move = keys if keys != Vector2.ZERO else (touch.move if touch else Vector2.ZERO)
	cmd.yaw = yaw
	cmd.pitch = pitch
	if Input.is_action_pressed("ah_jump") or (touch and touch.is_held("jump")):
		cmd.buttons |= InputCommand.Flag.JUMP
	if Input.is_action_pressed("ah_crouch") or (touch and touch.is_held("crouch")):
		cmd.buttons |= InputCommand.Flag.CROUCH
	if Input.is_action_pressed("ah_sprint") or (touch and touch.sprint_locked):
		cmd.buttons |= InputCommand.Flag.SPRINT
	cmd.quantize()
	return cmd


## Keyboard actions are created in code (easier to read and edit on a phone than project.godot).
static func _ensure_keyboard_actions() -> void:
	var keys := {
		"ah_forward": [KEY_W, KEY_UP], "ah_back": [KEY_S, KEY_DOWN],
		"ah_left": [KEY_A, KEY_LEFT], "ah_right": [KEY_D, KEY_RIGHT],
		"ah_jump": [KEY_SPACE], "ah_crouch": [KEY_C], "ah_sprint": [KEY_SHIFT], "ah_view": [KEY_V],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
