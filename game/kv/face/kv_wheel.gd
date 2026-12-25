class_name KvWheel
extends RefCounted
## The leaf in the middle while the wheel is open (chapter 65): with no sign touched, how you see, hear and feel the night;
## with one touched, its size, how much it shines through, and whether it's there. Every change is seen at once behind it.

const INK := Color(0.96, 0.93, 0.85)
const GLOW := Color(0.95, 0.69, 0.29)
const ROW := 0.082                       ## × screen height
const WIDE := 0.66

## [id, sign, from, to] a slider; without the numbers a switch
const NIGHT := [["view", "view"], ["far", "far", 0.75, 1.35], ["speed", "turn", 0.3, 2.0], ["sound", "ear", 0.0, 1.0], ["buzz", "telephone"], ["calm", "hush"], ["quiet", "moon"]]
const ONE := [["size", "grow", KvButtons.SMALL, KvButtons.BIG], ["shine", "light", KvButtons.FAINT, 1.0], ["there", "search"]]

var screen: KvScreen
var _held := ""                          ## the row under the finger


func rows() -> Array:
	return NIGHT if screen.chosen == "" else ONE


func box() -> Rect2:
	var h := maxf(screen.size.y, 1.0)
	var s := Vector2(WIDE, ROW * rows().size() + 0.035) * h
	return Rect2(screen.size * Vector2(0.5, 0.56) - s * 0.5, s)


func row_at(i: int) -> Rect2:
	var h := maxf(screen.size.y, 1.0)
	var b := box()
	return Rect2(b.position + Vector2(0, (0.0175 + ROW * i) * h), Vector2(b.size.x, ROW * h))


func bar(i: int) -> Rect2:
	var r := row_at(i)
	return Rect2(r.position + Vector2(r.size.x * 0.53, 0), Vector2(r.size.x * 0.40, r.size.y))


func value(id: String) -> float:
	match id:
		"view": return 1.0 if screen.own_eyes else 0.0
		"far": return float(Settings.get_value("hud", "kv_far"))
		"speed": return float(Settings.get_value("hud", "kv_turn"))
		"sound": return float(Settings.get_value("audio", "master_volume"))
		"buzz": return 1.0 if bool(Settings.get_value("controls", "haptics")) else 0.0
		"calm": return 1.0 if Settings.reduced_motion() else 0.0
		"quiet": return 1.0 if bool(Settings.get_value("hud", "kv_quiet")) else 0.0
		"size": return screen.places.big(screen.chosen)
		"shine": return screen.places.clear(screen.chosen)
		"there": return 1.0 if screen.places.there(screen.chosen) else 0.0
	return 0.0


func _put(id: String, v: float) -> void:
	match id:
		"view": screen.view_pressed.emit()
		"far": Settings.set_value("hud", "kv_far", snappedf(v, 0.05))
		"speed": Settings.set_value("hud", "kv_turn", snappedf(v, 0.05))
		"sound":
			Settings.set_value("audio", "master_volume", snappedf(v, 0.05))
			Settings.apply_audio()
		"buzz": Settings.set_value("controls", "haptics", v > 0.5)
		"calm": Settings.set_value("accessibility", "reduced_motion", v > 0.5)
		"quiet": Settings.set_value("hud", "kv_quiet", v > 0.5)
		"size": screen.resize(screen.chosen, v)
		"shine": screen.places.shine[screen.chosen] = v
		"there": screen.places.hide(screen.chosen, v < 0.5)


func down(p: Vector2) -> bool:
	if not box().has_point(p):
		return false
	_held = ""
	for i in rows().size():
		if row_at(i).has_point(p):
			var r: Array = rows()[i]
			if screen.chosen != "":
				screen.places.note()
			if r.size() == 2:
				_put(r[0], 1.0 - value(r[0]))
				Haptics.buzz(16, 0.3)
			else:
				_held = r[0]
				move(p)
	return true


func move(p: Vector2) -> void:
	for i in rows().size():
		var r: Array = rows()[i]
		if r[0] == _held:
			var b := bar(i)
			_put(_held, lerpf(r[2], r[3], clampf((p.x - b.position.x) / b.size.x, 0.0, 1.0)))


func up() -> void:
	_held = ""


static func word(id: String) -> String:
	match id:
		"view": return KvSigns.tr_s("View")
		"far": return KvSigns.tr_s("How far you see")
		"speed": return KvSigns.tr_s("Looking round")
		"sound": return KvSigns.tr_s("Sound")
		"buzz": return KvSigns.tr_s("Vibration")
		"calm": return KvSigns.tr_s("Calm picture")
		"quiet": return KvSigns.tr_s("Quiet screen")
		"size": return KvSigns.tr_s("Size")
		"shine": return KvSigns.tr_s("Shines through")
		"there": return KvSigns.tr_s("Seen")
	return ""


func draw() -> void:
	var h := maxf(screen.size.y, 1.0)
	var b := box()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.075, 0.058, 0.044, 0.93)
	back.set_corner_radius_all(int(h * 0.024))
	back.set_border_width_all(maxi(int(h * 0.003), 1))
	back.border_color = Color(0.72, 0.53, 0.27, 0.9)
	back.shadow_color = Color(0, 0, 0, 0.5)
	back.shadow_size = int(h * 0.02)
	screen.draw_style_box(back, b)
	var font: Font = screen.type()
	for i in rows().size():
		var r: Array = rows()[i]
		var q := row_at(i)
		var y := q.get_center().y
		KvSigns.draw(screen, r[1], Vector2(q.position.x + h * 0.048, y), h * 0.019, Color(GLOW, 0.95))
		screen.draw_string(font, Vector2(q.position.x + h * 0.088, y + h * 0.012), word(r[0]), HORIZONTAL_ALIGNMENT_LEFT, q.size.x * 0.42, int(h * 0.040), INK)
		var c := bar(i)
		var v := value(r[0])
		if r.size() == 4:
			var k := clampf(inverse_lerp(r[2], r[3], v), 0.0, 1.0)
			screen.draw_line(Vector2(c.position.x, y), Vector2(c.end.x, y), Color(INK, 0.20), h * 0.007, true)
			screen.draw_line(Vector2(c.position.x, y), Vector2(c.position.x + c.size.x * k, y), Color(GLOW, 0.95), h * 0.007, true)
			screen.draw_circle(Vector2(c.position.x + c.size.x * k, y), h * (0.019 if _held == r[0] else 0.015), INK, true, -1.0, true)
		elif r[0] == "view":
			screen.draw_string(font, Vector2(c.position.x - h * 0.04, y + h * 0.012), KvSigns.tr_s("Own eyes") if v > 0.5 else KvSigns.tr_s("From behind"), HORIZONTAL_ALIGNMENT_RIGHT, c.size.x + h * 0.04, int(h * 0.040), GLOW)
		else:
			var o := Vector2(c.end.x - h * 0.030, y)
			var pill := StyleBoxFlat.new()
			pill.bg_color = Color(0.70, 0.50, 0.20) if v > 0.5 else Color(0.24, 0.22, 0.20)
			pill.set_corner_radius_all(int(h * 0.017))
			screen.draw_style_box(pill, Rect2(o - Vector2(0.032, 0.017) * h, Vector2(0.064, 0.034) * h))
			screen.draw_circle(o + Vector2((h * 0.015) if v > 0.5 else -h * 0.015, 0), h * 0.013, INK, true, -1.0, true)
