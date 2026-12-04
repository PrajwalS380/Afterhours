class_name SoundIndicators
extends Control
## Visual sound indicators (UX-003): short arcs around the screen centre pointing at gunshots (red) and footsteps
## (white) the player can hear, so players with hearing difficulty aren't at a disadvantage. Settings → Audio
## "Show sound directions" (off by default). Fades after FADE seconds.

const FADE := 1.2
const RADIUS := 0.30                 ## × screen height
const MAX_MARKS := 12

var camera_rig: CameraRig
var listener: Node3D
var marks: Array = []                ## [time, pos, kind, loudness]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.sound_heard.connect(add)


func add(pos: Vector3, kind: String, loudness: float) -> void:
	if not bool(Settings.get_value("audio", "sound_indicators")):
		return
	marks.append([_now(), pos, kind, loudness])
	if marks.size() > MAX_MARKS:
		marks.pop_front()


## Screen angle of a sound (0 = straight ahead = up on screen, positive = to the right), from the listener's
## position, the camera's yaw and the sound's position.
static func screen_angle(from: Vector3, yaw: float, at: Vector3) -> float:
	var d := at - from
	var world := atan2(-d.x, -d.z)           # same convention as yaw (0 = facing -z)
	return wrapf(yaw - world, -PI, PI)


func _process(_dt: float) -> void:
	var now := _now()
	marks = marks.filter(func(m: Array) -> bool: return now - m[0] < FADE)
	queue_redraw()


func _draw() -> void:
	if marks.is_empty() or listener == null or camera_rig == null or not listener.is_inside_tree():
		return
	var centre := size / 2.0
	var r := size.y * RADIUS
	var now := _now()
	for m in marks:
		var a: float = screen_angle(listener.global_position, camera_rig.yaw, m[1]) - PI / 2.0
		var alpha: float = (1.0 - (now - m[0]) / FADE) * lerpf(0.45, 1.0, m[3])
		var col := Color(ColourMode.get_color("enemy"), alpha) if m[2] == "gunshot" else Color(1, 1, 1, alpha * 0.8)
		var width := 0.35 if m[2] == "gunshot" else 0.22
		draw_arc(centre, r, a - width, a + width, 16, col, 6.0 if m[2] == "gunshot" else 4.0, true)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
