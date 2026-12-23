class_name KvGuide
extends Control
## Shows a new player what a thumb can do, without a word (D-1762): a ghost finger makes the movement, but only when
## you hesitate, and never again once you did it yourself. In the room, light breathes from the third board until you
## found what lies there, and again until you held the watch.

const WAIT_S := 3.5                       ## of doing nothing before it shows
const ROUND_S := 2.2                      ## one movement of the ghost finger
const BOARD_S := 5.0                      ## one breath of the light
const STEPS := ["walk", "look", "papers"]

var night: KvNight
var showing := ""                         ## walk, look, papers or ""
var learned := {}
var _wait := 0.0
var _t := 0.0
var _was := Vector3.INF
var _yaw := INF
var _walked := 0.0
var _turned := 0.0
var _light := OmniLight3D.new()
var _breath := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in str(Settings.get_value("profile", "kv_learned")).split(",", false):
		learned[s] = true
	night.case.say.papers_pressed.connect(func() -> void: _knows("papers"))
	_light.light_color = Color(1.0, 0.78, 0.45)
	_light.omni_range = 2.2
	_light.visible = false
	night.add_child(_light)


func _process(dt: float) -> void:
	var free: bool = night.walker.screen.enabled and not night.wake.is_on() and not night.past.on and not night.moment.on and night.case.page == null
	_watch_thumbs(free)
	var next := _next() if free else ""
	_wait = _wait + dt if next != "" else 0.0
	var show_ := next if _wait > WAIT_S else ""
	if show_ != showing:
		showing = show_
		_t = 0.0
	if showing != "":
		_t += dt
		queue_redraw()
	elif _t > 0.0:
		_t = 0.0
		queue_redraw()
	_board(dt, free)


func _next() -> String:
	if not learned.has("walk"):
		return "walk"
	if not learned.has("look"):
		return "look"
	if not learned.has("papers") and night.case.book.clues.size() >= 2 and night.chase.state == "":
		return "papers"
	return ""


## What you do yourself needs no showing.
func _watch_thumbs(free: bool) -> void:
	var at := night.walker.body.global_position
	var yaw := night.walker.eye.yaw
	if free and _was != Vector3.INF:
		var gone := Vector2(at.x - _was.x, at.z - _was.z).length()
		if gone < 0.5:                        # more is being put somewhere, not walking
			_walked += gone
		var turn := absf(angle_difference(_yaw, yaw))
		if turn < 0.4:
			_turned += turn
		if _walked > 1.0:
			_knows("walk")
		if _turned > 0.6:
			_knows("look")
	_was = at
	_yaw = yaw


func _knows(what: String) -> void:
	if learned.has(what):
		return
	learned[what] = true
	_wait = 0.0
	Settings.set_value("profile", "kv_learned", ",".join(learned.keys()))


# ---------------------------------------------------------------- the light from the board

func wants_board() -> bool:
	var c := night.case
	return c.book.state == "open" and not c.away and (not c.book.has_clue("c0") or not c.seen_past)


func _board(dt: float, free: bool) -> void:
	var on := free and wants_board() and night.lane.room != null and night.lane.room.holds(night.walker.body.global_position + Vector3.UP * 0.1)
	_breath = _breath + dt if on else 0.0
	_light.visible = on
	if on:
		_light.global_position = KvPlaces.at(KvPlaces.ROOM, "c0", night.lane) + Vector3.UP * 0.16
		_light.light_energy = 2.6 * pow(0.5 - 0.5 * cos(TAU * _breath / BOARD_S), 2.0)


# ---------------------------------------------------------------- the ghost finger

func _draw() -> void:
	if showing == "":
		return
	var h := size.y
	var k := fposmod(_t, ROUND_S) / ROUND_S
	var a := smoothstep(0.0, 0.15, k) * smoothstep(1.0, 0.8, k)
	var go := smoothstep(0.2, 0.75, k)
	var left := not night.walker.screen.mirrored
	match showing:
		"walk":
			var from := Vector2(size.x * (0.17 if left else 0.83), h * 0.70)
			draw_arc(from, h * 0.11, 0, TAU, 48, Color(KvScreen.INK, 0.25 * a), 1.5, true)
			_finger(from, from - Vector2(0, h * 0.10 * go), a)
		"look":
			var from := Vector2(size.x * (0.70 if left else 0.30), h * 0.48)
			_finger(from, from + Vector2(h * 0.30 * (go - 0.5), 0), a)
		"papers":
			var at := night.case.say.papers_at()
			draw_arc(at, h * (0.05 + 0.05 * go), 0, TAU, 48, Color(KvScreen.GLOW, 0.8 * a * (1.0 - go)), h * 0.005, true)
			_finger(at, at + Vector2(0.012, 0.02) * h, a)


func _finger(from: Vector2, at: Vector2, a: float) -> void:
	var h := size.y
	if from.distance_to(at) > h * 0.02:
		draw_line(from, at, Color(KvScreen.GLOW, 0.30 * a), h * 0.012, true)
	draw_circle(at, h * 0.034, Color(KvScreen.INK, 0.30 * a))
	draw_arc(at, h * 0.034, 0, TAU, 40, Color(KvScreen.INK, 0.85 * a), h * 0.004, true)
	draw_circle(at, h * 0.014, Color(KvScreen.INK, 0.75 * a))
