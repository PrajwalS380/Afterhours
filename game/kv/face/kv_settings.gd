class_name KvSettings
extends Control
## The settings, at home and in the middle of a night (chapter 65). They fill the screen (AD-5; a small panel until then,
## D-1880, and too small for a finger): sections on the left, rows on the right, a thumb rolls both. What it can do stands in KvPrefs; every change is seen and heard at once.

signal closed
signal leaves                            ## "Exit match"
signal arrange                           ## "Customize HUD"
signal changed                           ## something was put another way
signal view_wanted                       ## TPP or FPP: whoever has a camera answers

const INK := KvScreen.INK
const GLOW := KvScreen.GLOW
const ROW := 0.136                       ## × screen height: 48 dp on the lowest phone are 0.1334
const HEAD := 0.080
const SHOW := 0.240
const TOP := 0.150
const SIDE := 0.330
const FINGER := 0.136
const FADE := 0.085
const GROUND := Color(0.046, 0.046, 0.050)
var TYPE: Font = load("res://game/ui/type/Khand-Medium.ttf")      ## not preload: the autoloads reach this file, and on a clean import no font is ready yet
const SIGNS := {"controls": "stick_", "combat": "fire", "hud": "t_hud", "camera": "view", "sens": "t_sens", "gyro": "gyro", "cross": "aim", "pick": "bag", "gfx": "t_gfx", "sound": "ear", "access": "t_access"}

var in_night := false
var own_eyes := false
var places: KvButtons                    ## for the layout number
var tab := "controls"
var _rows: Array = []
var _scroll := 0.0
var _far := 0.0                          ## how far it still rolls, × h /s
var _from := Vector2.INF
var _last := Vector2.ZERO
var _on := -1                            ## the row under the finger
var _slides := false
var _rolls := false
var _rolls_side := false                 ## the sections roll, not the rows
var _tab_scroll := 0.0
var _in := 0.0
var _t := 0.0
var _list := Control.new()
var _side := Control.new()
var _c: CanvasItem = self                ## what is drawn on now


func _init() -> void:
	add_child(_list)                         # here, so that a page nobody ever opened takes them with it
	add_child(_side)


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = PROCESS_MODE_ALWAYS
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for q: Array in [[_list, _draw_list], [_side, _draw_side]]:
		q[0].clip_contents = true
		q[0].mouse_filter = MOUSE_FILTER_IGNORE
		q[0].draw.connect(q[1])
	show_tab(tab)


func show_tab(id: String) -> void:
	tab = id
	_rows = KvPrefs.rows(id)
	_scroll = 0.0
	_far = 0.0
	var i := KvPrefs.TABS.find(id)           # all of it in sight, and a piece of the next one
	_tab_scroll = clampf(clampf(_tab_scroll, ((i + 1.4) * ROW) * _h() - sections().size.y, (i - 0.4) * ROW * _h()), 0.0, _tabs_long())
	queue_redraw()


func _h() -> float:
	return maxf(size.y, 1.0)


## Everything between the notch and the round corners.
func box() -> Rect2:
	var q := SafeArea.current(size)
	return Rect2(q.left, q.top, size.x - q.left - q.right, size.y - q.top - q.bottom)


func close_at() -> Vector2:
	var b := box()
	return Vector2(b.end.x - 0.080 * _h(), b.position.y + TOP * 0.5 * _h())


## Where the sections roll.
func sections() -> Rect2:
	var b := box()
	return Rect2(b.position + Vector2(0, TOP) * _h(), Vector2(SIDE * _h(), b.size.y - (TOP + (FINGER + 0.024 if in_night else 0.0)) * _h()))


func tab_at(i: int) -> Rect2:
	var s := sections()
	return Rect2(s.position.x, s.position.y + ROW * _h() * i - _tab_scroll, s.size.x, ROW * _h())


func _tabs_long() -> float:
	return maxf(ROW * _h() * KvPrefs.TABS.size() - sections().size.y, 0.0)


func exit_at() -> Rect2:
	var b := box()
	return Rect2(b.position.x + 0.016 * _h(), b.end.y - (FINGER + 0.012) * _h(), (SIDE - 0.032) * _h(), FINGER * _h())


func fresh_at() -> Rect2:
	var b := box()
	return Rect2(b.end.x - 0.440 * _h(), b.position.y + 0.007 * _h(), 0.260 * _h(), FINGER * _h())


func page() -> Rect2:
	var b := box()
	return Rect2(b.position + Vector2(SIDE, TOP) * _h(), b.size - Vector2(SIDE, TOP) * _h())


func _tall(r: Dictionary) -> float:
	return _h() * (HEAD if r.k == "head" else SHOW if r.k == "show" else ROW)


func row_at(i: int) -> Rect2:
	var p := page()
	var y := p.position.y - _scroll
	for k in i:
		y += _tall(_rows[k])
	return Rect2(p.position.x + 0.030 * _h(), y, p.size.x - 0.060 * _h(), _tall(_rows[i]))


func _long() -> float:
	var y := 0.0
	for r: Dictionary in _rows:
		y += _tall(r)
	return maxf(y - page().size.y, 0.0)


func bar(i: int) -> Rect2:
	var r := row_at(i)
	return Rect2(r.position.x + r.size.x * 0.40, r.position.y, r.size.x * 0.44, r.size.y)


## Where the choices of a row stand.
func choices(i: int) -> Array[Rect2]:
	var r := row_at(i)
	var many: int = KvPrefs.INKS.size() if _rows[i].k == "ink" else _rows[i].of.size()
	var wide := minf(maxf(r.size.x * 0.56, many * FINGER * _h()), r.size.x * 0.78)
	var out: Array[Rect2] = []
	for k in many:
		out.append(Rect2(r.end.x - wide + wide * k / many, r.position.y + r.size.y * 0.07, wide / many, r.size.y * 0.86))
	return out


func value(id: String) -> Variant:
	match id:
		"view": return own_eyes
		"set": return places.set_ if places else int(Settings.get_value("hud", "kv_set"))
		"preset": return KvPrefs.v("sens")
	return KvPrefs.v(id)


func _put(id: String, x: Variant, keep := true) -> void:
	match id:
		"view":
			if own_eyes != x:
				own_eyes = x
				view_wanted.emit()
		"set":
			if places:
				places.use(x)
			else:
				Settings.set_value("hud", "kv_set", x)
		"preset": KvPrefs.put("sens", x)
		_: KvPrefs.put(id, x, keep)
	changed.emit()
	if id == "language":
		_rows = KvPrefs.rows(tab)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down(e.position)
		elif _from.is_finite():
			_up(e.position)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
		_rolls_side = sections().has_point(e.position)
		_roll(_h() * (0.12 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.12))
	elif e is InputEventMouseMotion and _from.is_finite():
		_move(e.position)
	accept_event()


func _down(p: Vector2) -> void:
	_from = p
	_last = p
	_far = 0.0
	_slides = false
	_rolls = false
	_rolls_side = sections().has_point(p)
	_on = -1
	if page().has_point(p):
		for i in _rows.size():
			if row_at(i).has_point(p):
				_on = i


func _move(p: Vector2) -> void:
	var d := p - _from
	if not _slides and not _rolls and d.length() > _h() * 0.020 and (page().has_point(_from) or _rolls_side):
		_slides = _on >= 0 and _rows[_on].k == "slide" and _from.x > bar(_on).position.x - _h() * 0.03 and absf(d.x) > absf(d.y)
		_rolls = not _slides
	if _slides:
		_slide_to(p, false)
	elif _rolls:
		_roll(_last.y - p.y)
		_far = lerpf(_far, (_last.y - p.y) / maxf(get_process_delta_time(), 0.004), 0.4)
	_last = p


func _up(p: Vector2) -> void:
	var from := _from
	_from = Vector2.INF
	if _slides:
		_slide_to(p, true)
		_slides = false
		return
	if _rolls:
		_rolls = false
		return
	_far = 0.0
	if from.distance_to(close_at()) < _h() * 0.075 and p.distance_to(close_at()) < _h() * 0.10:
		closed.emit()
	elif fresh_at().has_point(from) and fresh_at().has_point(p):
		KvPrefs.fresh(tab)
		Haptics.buzz(20, 0.4)
		_rows = KvPrefs.rows(tab)
	elif in_night and exit_at().has_point(from) and exit_at().has_point(p):
		leaves.emit()
	elif _on >= 0 and page().has_point(p):
		_tap(_on, p)
	elif _rolls_side:
		for i in KvPrefs.TABS.size():
			if tab_at(i).has_point(p):
				Haptics.buzz(10, 0.25)
				show_tab(KvPrefs.TABS[i])
	queue_redraw()


func _tap(i: int, p: Vector2) -> void:
	var r: Dictionary = _rows[i]
	match r.k:
		"switch": _put(r.id, not bool(value(r.id)))
		"slide":
			var b := bar(i)
			if p.x < b.position.x - _h() * 0.02:
				return
			if p.x > b.end.x + _h() * 0.02:      # on the number: as it came
				_put(r.id, KvPrefs.standard(r.id))
			else:
				_slide_to(p, true)
		"pick", "ink":
			var all := choices(i)
			for k in all.size():
				if all[k].grow_individual(0, _h() * 0.01, 0, _h() * 0.01).has_point(p):
					_put(r.id, KvPrefs.INKS.keys()[k] if r.k == "ink" else r.of[k][0])
		"do":
			match r.id:
				"arrange": arrange.emit()
				"set_fresh":
					var q := places if places else KvButtons.saved()
					q.note()
					q.fresh()
					q.save()
		_: return
	Haptics.buzz(14, 0.3)


func _slide_to(p: Vector2, keep: bool) -> void:
	if _on < 0:
		return
	var r: Dictionary = _rows[_on]
	var b := bar(_on)
	_put(r.id, snappedf(lerpf(r.from, r.to, clampf((p.x - b.position.x) / b.size.x, 0.0, 1.0)), r.step), keep)


func _roll(by: float) -> void:
	if _rolls_side:
		_tab_scroll = clampf(_tab_scroll + by, 0.0, _tabs_long())
	else:
		_scroll = clampf(_scroll + by, 0.0, _long())
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	if _in < 1.0:                            # drawn at its very end too, or it stays pale until a touch
		_in = minf(_in + dt / 0.16, 1.0)
		queue_redraw()
	if not _from.is_finite() and absf(_far) > 1.0:
		_roll(_far * dt)
		_far *= exp(-5.0 * dt)
	if tab == "cross":
		queue_redraw()


# ------------------------------------------------------------------------------------------------ the picture

func _flat(c: Color, r: Rect2, round_: float, edge := Color(0, 0, 0, 0), wide := 0.0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(round_ * _h()))
	s.corner_detail = 6
	s.anti_aliasing_size = 0.8
	if wide > 0.0:
		s.border_color = edge
		s.set_border_width_all(maxi(int(wide * _h()), 1))
	_c.draw_style_box(s, r)


## Words that always fit: smaller before they'd be cut.
func _word(s: String, r: Rect2, px: float, c: Color, how := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var z := int(px * _h())
	while z > 8 and TYPE.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > r.size.x:
		z -= 1
	_c.draw_string(TYPE, Vector2(r.position.x, r.get_center().y + (TYPE.get_ascent(z) - TYPE.get_descent(z)) * 0.5), s, how, r.size.x, z, c)


## The rows, on a cloth of their own: what is scrolled out is cut off.
func _draw_list() -> void:
	_c = _list
	var p := page()
	_list.draw_set_transform(-p.position)
	for i in _rows.size():
		var r := row_at(i)
		if r.end.y > p.position.y and r.position.y < p.end.y:
			_row(i, r, smoothstep(0.0, 1.0, _in))
	_soft(p, _long(), _scroll, smoothstep(0.0, 1.0, _in))
	_c = self


## The sections, cut off where they roll out.
func _draw_side() -> void:
	_c = _side
	var h := _h()
	var a := smoothstep(0.0, 1.0, _in)
	_side.draw_set_transform(-sections().position)
	for i in KvPrefs.TABS.size():
		var id: String = KvPrefs.TABS[i]
		var r := tab_at(i)
		var now := id == tab
		if now:
			_flat(Color(GLOW, 0.14 * a), r.grow_individual(-h * 0.012, -h * 0.005, -h * 0.012, -h * 0.005), 0.012)
			_flat(Color(GLOW, a), Rect2(r.position + Vector2(h * 0.012, h * 0.024), Vector2(h * 0.006, r.size.y - h * 0.048)), 0.003)
		KvSigns.draw(_c, SIGNS[id], Vector2(r.position.x + h * 0.056, r.get_center().y), h * 0.0230, Color(GLOW if now else INK, (1.0 if now else 0.62) * a))
		_word(KvPrefs.title(id), Rect2(r.position.x + h * 0.096, r.position.y, r.size.x - h * 0.116, r.size.y), 0.0430, Color(GLOW if now else INK, (1.0 if now else 0.80) * a))
	_soft(sections(), _tabs_long(), _tab_scroll, a)
	_bar_of(sections(), _tabs_long(), _tab_scroll, a)
	_c = self


## Where more waits above or below, the words fade into the ground instead of being cut.
func _soft(r: Rect2, long: float, at: float, a: float) -> void:
	var tall := FADE * _h()
	for q: Array in [[r.position.y, 1.0, at], [r.end.y, -1.0, long - at]]:
		var k := clampf(q[2] / tall, 0.0, 1.0) * a
		if k > 0.0:
			var full := Color(GROUND, k)
			var none := Color(GROUND, 0.0)
			var solid: float = q[0] + q[1] * tall * 0.25
			var end: float = q[0] + q[1] * tall
			_c.draw_rect(Rect2(r.position.x, minf(q[0], solid), r.size.x, tall * 0.25), full)
			_c.draw_polygon(PackedVector2Array([Vector2(r.position.x, solid), Vector2(r.end.x, solid), Vector2(r.end.x, end), Vector2(r.position.x, end)]), PackedColorArray([full, full, none, none]))


## How much there is still.
func _bar_of(r: Rect2, long: float, at: float, a: float) -> void:
	if long > 1.0:
		var h := _h()
		var t := r.size.y / (r.size.y + long)
		_flat(Color(INK, 0.28 * a), Rect2(r.end.x - h * 0.010, r.position.y + h * 0.006 + (r.size.y * (1.0 - t) - h * 0.012) * at / long, h * 0.005, r.size.y * t), 0.0025)


func _draw() -> void:
	_c = self
	var h := _h()
	var a := smoothstep(0.0, 1.0, _in)
	var b := box()
	var p := page()
	_c.draw_rect(Rect2(Vector2.ZERO, size), Color(GROUND, 0.96 * a))
	_c.draw_rect(Rect2(0, 0, size.x, p.position.y), Color(0.086, 0.074, 0.062, a))
	_c.draw_line(Vector2(0, p.position.y), Vector2(size.x, p.position.y), Color(0.62, 0.47, 0.26, 0.40 * a), maxf(h * 0.0015, 1.0))
	_list.position = p.position
	_list.size = p.size
	_list.queue_redraw()
	_side.position = sections().position
	_side.size = sections().size
	_side.queue_redraw()
	_word(KvPrefs.tr_s("Settings"), Rect2(b.position.x + h * 0.030, b.position.y, (SIDE - 0.050) * h, TOP * h), 0.060, Color(INK, a))
	var f := fresh_at()
	_word(KvPrefs.title(tab), Rect2(p.position.x + h * 0.030, b.position.y, f.position.x - p.position.x - h * 0.060, TOP * h), 0.052, Color(GLOW, a))
	_flat(Color(1, 1, 1, 0.05 * a), f.grow(-h * 0.014), 0.012, Color(INK, 0.22 * a), 0.0016)
	_word(KvPrefs.tr_s("Reset"), f.grow(-h * 0.022), 0.042, Color(INK, 0.85 * a), HORIZONTAL_ALIGNMENT_CENTER)
	var x := close_at()
	for q: float in [-1.0, 1.0]:
		_c.draw_line(x + Vector2(-1, -q) * h * 0.021, x + Vector2(1, q) * h * 0.021, Color(INK, 0.95 * a), h * 0.0060, true)
	_c.draw_line(p.position, Vector2(p.position.x, size.y), Color(0.62, 0.47, 0.26, 0.25 * a), maxf(h * 0.0015, 1.0))
	if in_night:
		var e := exit_at()
		_flat(Color(0.60, 0.16, 0.11, 0.85 * a), e.grow_individual(0, -h * 0.010, 0, -h * 0.010), 0.012)
		_word(KvPrefs.tr_s("Exit match"), e.grow(-h * 0.012), 0.044, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER)
	_bar_of(p, _long(), _scroll, a)


## The name of a row has all the room its slider or its choices leave it.
func _label_wide(i: int, r: Rect2) -> float:
	match str(_rows[i].k):
		"slide": return bar(i).position.x - r.position.x - _h() * 0.030
		"pick", "ink": return choices(i)[0].position.x - r.position.x - _h() * 0.020
	return r.size.x - _h() * 0.310


func _row(i: int, r: Rect2, a: float) -> void:
	var h := _h()
	var q: Dictionary = _rows[i]
	if q.k == "head":
		_word(q.label, Rect2(r.position + Vector2(0, h * 0.014), Vector2(r.size.x, r.size.y - h * 0.014)), 0.038, Color(GLOW, 0.85 * a))
		return
	if q.k == "show":
		_show(r, a)
		return
	_c.draw_line(Vector2(r.position.x, r.end.y), r.end, Color(INK, 0.07 * a), 1.0)
	_word(q.label, Rect2(r.position, Vector2(_label_wide(i, r), r.size.y)), 0.0420, Color(INK, 0.92 * a))
	var y := r.get_center().y
	match q.k:
		"slide":
			var b := bar(i)
			var x := float(value(q.id))
			var k := clampf(inverse_lerp(q.from, q.to, x), 0.0, 1.0)
			var held := _slides and _on == i
			_flat(Color(INK, 0.16 * a), Rect2(b.position.x, y - h * 0.0042, b.size.x, h * 0.0084), 0.0042)
			_flat(Color(GLOW, a), Rect2(b.position.x, y - h * 0.0042, b.size.x * k, h * 0.0084), 0.0042)
			if KvPrefs.standard(q.id) != null:      # where it came from the start
				var at := b.position.x + b.size.x * clampf(inverse_lerp(q.from, q.to, float(KvPrefs.standard(q.id))), 0.0, 1.0)
				_c.draw_line(Vector2(at, y - h * 0.016), Vector2(at, y + h * 0.016), Color(INK, 0.35 * a), maxf(h * 0.0015, 1.0))
			_c.draw_circle(Vector2(b.position.x + b.size.x * k, y), h * (0.0250 if held else 0.0200), Color(INK, a), true, -1.0, true)
			_word(KvPrefs.said(q, x), Rect2(b.end.x + h * 0.030, r.position.y, r.end.x - b.end.x - h * 0.030, r.size.y), 0.0420, Color(GLOW if held else INK, a), HORIZONTAL_ALIGNMENT_RIGHT)
		"switch":
			var on := bool(value(q.id))
			var s := Rect2(r.end.x - h * 0.104, y - h * 0.028, h * 0.104, h * 0.056)
			_flat(Color(0.80, 0.55, 0.20, a) if on else Color(0.23, 0.22, 0.21, a), s, 0.028)
			_c.draw_circle(Vector2(s.end.x - h * 0.028 if on else s.position.x + h * 0.028, y), h * 0.0215, Color(INK, a), true, -1.0, true)
		"pick":
			var all := choices(i)
			_flat(Color(1, 1, 1, 0.055 * a), all[0].merge(all[-1]).grow_individual(0, -h * 0.014, 0, -h * 0.014), 0.012)
			var now: Variant = value(q.id)
			for k in all.size():
				var one: bool = typeof(now) == typeof(q.of[k][0]) and now == q.of[k][0] or now is float and q.of[k][0] is int and int(now) == q.of[k][0]
				if one:
					_flat(Color(0.80, 0.55, 0.20, a), all[k].grow_individual(-h * 0.004, -h * 0.018, -h * 0.004, -h * 0.018), 0.010)
				_word(q.of[k][1], all[k].grow_individual(-h * 0.009, 0, -h * 0.009, 0), 0.0400, Color(0.07, 0.05, 0.03, a) if one else Color(INK, 0.80 * a), HORIZONTAL_ALIGNMENT_CENTER)
		"ink":
			var all := choices(i)
			var k := 0
			for id: String in KvPrefs.INKS:
				var c := all[k].get_center()
				_c.draw_circle(c, h * 0.0270, Color(KvPrefs.INKS[id], a), true, -1.0, true)
				if str(value(q.id)) == id:
					_c.draw_arc(c, h * 0.0390, 0, TAU, 40, Color(INK, a), h * 0.0045, true)
				k += 1
		"do":
			var s := Rect2(r.end.x - h * 0.280, y - h * 0.046, h * 0.280, h * 0.092)
			_flat(Color(GLOW, 0.16 * a), s, 0.012, Color(GLOW, 0.75 * a), 0.0016)
			_word(q.word, s.grow(-h * 0.008), 0.0420, Color(GLOW, a), HORIZONTAL_ALIGNMENT_CENTER)


## The crosshair over what one really shoots at: half night, half a lit wall.
func _show(r: Rect2, a: float) -> void:
	var h := _h()
	var s := Rect2(r.position + Vector2(0, h * 0.010), r.size - Vector2(0, h * 0.016))
	_c.draw_polygon(PackedVector2Array([s.position, Vector2(s.end.x, s.position.y), s.end, Vector2(s.position.x, s.end.y)]),
		PackedColorArray([Color(0.05, 0.08, 0.11, a), Color(0.62, 0.52, 0.38, a), Color(0.48, 0.39, 0.28, a), Color(0.03, 0.05, 0.07, a)]))
	var beat := fmod(_t, 1.6)
	for k: float in [0.26, 0.74]:
		var at := s.position + s.size * Vector2(k, 0.5)
		KvCross.draw(_c, at, h, h * (0.012 + 0.010 * exp(-beat * 5.0)), a)
		KvCross.mark(_c, at, h, clampf(1.0 - beat / 0.30, 0.0, 1.0) * a, k > 0.5)
