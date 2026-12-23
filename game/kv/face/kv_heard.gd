class_name KvHeard
extends Control
## Sounds as pictures (chapter 23, "Can't hear"): where a sound came from, what it was, how strong. A bow on a ring
## around the middle: up is before you, down is behind you. A small arrow when it was above or below you.
## Off unless the player turns it on (Settings, "sound_indicators"). It shows only what everybody can hear.

const RING := 0.28                       ## × screen height
const STAY := {"step": 0.8, "thunder": 3.0, "whistle": 2.6}
const MOST := 6
const BESIDE := 2.4                      ## m of height before the arrow shows

var on := false
var eye: Camera3D
var shown: Array = []                    ## [{what, who, at, loud, left, long}]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	on = bool(Settings.get_value("audio", "sound_indicators"))


## `loud` 0…1. Steps of the same person move their bow instead of adding one.
func hear(what: String, at: Vector3, loud := 1.0, who := "") -> void:
	if not on or loud <= 0.05:
		return
	var long: float = STAY.get(what, 1.8)
	for s: Dictionary in shown:
		if s.what == what and s.who == who and (who != "" or s.at.distance_to(at) < 1.0):
			s.at = at
			s.loud = lerpf(s.loud, loud, 0.5)
			s.left = long
			return
	if shown.size() >= MOST:                 # the weakest makes room, a stronger one is never lost
		shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.loud * a.left > b.loud * b.left)
		if shown[-1].loud > loud:
			return
		shown.pop_back()
	shown.append({"what": what, "who": who, "at": at, "loud": loud, "left": long, "long": long})


## Angle on the ring: 0 before you, clockwise.
func angle(at: Vector3) -> float:
	var to := eye.global_transform.basis.inverse() * (at - eye.global_position)
	return atan2(to.x, -to.z)


func _process(dt: float) -> void:
	if shown.is_empty():
		return
	for s: Dictionary in shown:
		s.left -= dt
	shown = shown.filter(func(s: Dictionary) -> bool: return s.left > 0.0)
	queue_redraw()


func _draw() -> void:
	if eye == null:
		return
	var h := size.y
	for s: Dictionary in shown:
		var a := angle(s.at)
		var k := minf(s.left / 0.5, 1.0)
		var ink := Color(KvScreen.GLOW if s.what in ["whistle", "thunder"] else KvScreen.INK, k * lerpf(0.45, 0.95, s.loud))
		var wide := lerpf(0.10, 0.30, s.loud)
		var mid := Vector2(size.x * 0.5, h * 0.44)      # clear of the words below
		draw_arc(mid, RING * h, a - PI / 2 - wide, a - PI / 2 + wide, 16, Color(0, 0, 0, 0.35 * k), 0.014 * h, true)
		draw_arc(mid, RING * h, a - PI / 2 - wide, a - PI / 2 + wide, 16, ink, lerpf(0.004, 0.009, s.loud) * h, true)
		var p := mid + Vector2(sin(a), -cos(a)) * (RING + 0.048) * h
		KvSigns.draw(self, s.what, p, 0.021 * h, ink)
		var up: float = s.at.y - eye.global_position.y
		if absf(up) > BESIDE:
			var d := -signf(up) * 0.012 * h
			var q := p + Vector2(0.036 * h, 0)
			draw_polyline(PackedVector2Array([q + Vector2(-0.008 * h, -d), q + Vector2(0, d), q + Vector2(0.008 * h, -d)]), ink, 0.003 * h, true)
