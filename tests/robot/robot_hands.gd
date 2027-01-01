class_name RobotHands
extends RefCounted
## The fingers of the robot player (AD-1). They only do what fingers can: touch the glass, slide over it, let go. Every
## event goes through the engine's input like one from a real screen; nothing in the game is called.
##   hands.down(0, p) · hands.slide(0, p) · hands.up(0) · hands.tap(p)

const STICK := 0                         ## the left thumb
const LOOK := 1                          ## the right thumb, when it turns the picture
const SIGN := 2                          ## and the finger for signs

var at := {}                             ## finger → where it is
var _taps := {}                          ## finger → pictures until it goes up
var view: Viewport


func _init(v: Viewport) -> void:
	view = v


func is_down(finger: int) -> bool:
	return at.has(finger)


func down(finger: int, p: Vector2) -> void:
	if at.has(finger):
		up(finger)
	at[finger] = p
	_touch(finger, p, true)


func slide(finger: int, p: Vector2) -> void:
	if not at.has(finger) or p.is_equal_approx(at[finger]):
		return
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = view.get_screen_transform() * p
	e.relative = view.get_screen_transform().basis_xform(p - at[finger])
	e.velocity = e.relative * 30.0
	at[finger] = p
	Input.parse_input_event(e)


func up(finger: int) -> void:
	if at.has(finger):
		var p: Vector2 = at[finger]
		at.erase(finger)
		_taps.erase(finger)
		_touch(finger, p, false)


## Down now and up again after some pictures. `finger`: another one than those that are busy.
func tap(p: Vector2, pictures := 3, finger := SIGN) -> void:
	down(finger, p)
	_taps[finger] = pictures


## Once each picture.
func step() -> void:
	for f: int in _taps.keys():
		_taps[f] -= 1
		if _taps[f] <= 0:
			up(f)


func let_go() -> void:
	for f: int in at.keys():
		up(f)


func _touch(finger: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = view.get_screen_transform() * p
	e.pressed = on
	Input.parse_input_event(e)
