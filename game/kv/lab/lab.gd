extends Control
## First screen of a test build for the phone (K-01, K-04). Our own lane at night and one glowing door: touch it and the
## first night begins. Four small signs open the other tests. One word each, nothing to read (D-1761).

## sign, word, scene, with the waking, height of the water
const TESTS := [["door", "Play", "res://game/kv/survive/kv_survive_night.tscn", true, 0.0],
	["talk", "Lane", "res://game/kv/play/kv_night.tscn", false, 0.0],
	["ferry", "Flood", "res://game/kv/play/kv_night.tscn", false, 3.2],
	["watch", "Speed", "res://game/kv/lab/speed.tscn", false, 0.0],
	["moon", "Long", "res://game/kv/lab/long_run.tscn", false, 0.0]]
const PICTURE := preload("res://game/ui/door.webp")
const NAME := "KAALVANSH"

var _down := -1
var _t := 0.0
var _gone := -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	EventBus.back_requested.connect(func() -> void: KvShaders.leave(get_tree()))


func _process(dt: float) -> void:
	_t += dt
	if _gone >= 0.0:
		_gone += dt
		if _gone > 0.45:
			set_process(false)
			start(_down)
	queue_redraw()


func spot(i: int) -> Vector2:
	var k := SafeArea.current(size)
	var h := size.y
	if i == 0:
		return Vector2(size.x - k.right - h * 0.36, h * 0.52)
	return Vector2(k.left + h * (0.13 + 0.21 * (i - 1)), h * 0.86)


func ring(i: int) -> float:
	return size.y * (0.155 if i == 0 else 0.062)


func hit(p: Vector2) -> int:
	for i in TESTS.size():
		if p.distance_to(spot(i)) < ring(i) * 1.45:
			return i
	return -1


func _gui_input(e: InputEvent) -> void:
	if _gone >= 0.0 or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if e.pressed:
		_down = hit(e.position)
		if _down >= 0:
			Input.vibrate_handheld(18)
	elif _down >= 0 and hit(e.position) == _down:
		_gone = 0.0                              # it goes dark first, like a lamp turned down
	else:
		_down = -1


func start(i: int) -> void:
	KvSurviveNight.opening_wanted = i == 0
	KvSurviveNight.level = 0
	KvWake.wanted = TESTS[i][3] and i > 0
	KvNight.water = TESTS[i][4]
	get_tree().change_scene_to_file.call_deferred(TESTS[i][2])


func _draw() -> void:
	var h := size.y
	var pic := PICTURE.get_size()
	var k := maxf(size.x / pic.x, h / pic.y) * (1.03 + 0.02 * sin(_t * 0.25))     # it breathes, slowly
	draw_texture_rect(PICTURE, Rect2((size - pic * k) * 0.5, pic * k), false, Color(.92, .92, .95))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.02, 0.03, 0.22))
	draw_polygon(PackedVector2Array([Vector2(0, h * .62), Vector2(size.x, h * .62), size, Vector2(0, h)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, .75), Color(0, 0, 0, .75)]))
	var font := get_theme_default_font()
	var left: float = SafeArea.current(size).left + h * 0.07
	draw_string(font, Vector2(left, h * 0.155), NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.075), Color(KvScreen.INK, 0.92))
	for i in TESTS.size():
		var c := spot(i)
		var r := ring(i) * (0.93 if _down == i else 1.0)
		var big := i == 0
		draw_circle(c, r, Color(0.02, 0.05, 0.06, 0.55))
		if big:
			var w := fposmod(_t / 2.0, 1.0)
			draw_arc(c, r * (1.0 + 0.35 * w), 0, TAU, 72, Color(KvScreen.GLOW, 0.6 * (1.0 - w)), h * 0.006, true)
		draw_arc(c, r, 0, TAU, 72, Color(KvScreen.GLOW if big else KvScreen.INK, 0.95 if big else 0.6), h * (0.006 if big else 0.003), true)
		KvSigns.draw(self, TESTS[i][0], c, r * 0.5, Color(KvScreen.GLOW if big else KvScreen.INK, 0.95))
		var s := int(h * (0.042 if big else 0.030))
		draw_string(font, c + Vector2(-r * 2.0, r + s * 1.35), TESTS[i][1], HORIZONTAL_ALIGNMENT_CENTER, r * 4.0, s, Color(KvScreen.INK, 0.9))
	if _gone >= 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(_gone / 0.4, 0.0, 1.0)))
