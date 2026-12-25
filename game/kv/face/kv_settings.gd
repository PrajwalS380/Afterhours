class_name KvSettings
extends Control
## The settings, at home and in the middle of a night (chapter 65, D-1880). A small panel: sections on the left, compact
## rows on the right, a thumb scrolls. What it can do stands in KvPrefs; every change is seen and heard at once.

signal closed
signal leaves                            ## "Exit match"
signal arrange                           ## "Customize HUD"
signal changed                           ## something was put another way
signal view_wanted                       ## TPP or FPP: whoever has a camera answers

const INK := KvScreen.INK
const GLOW := KvScreen.GLOW
const ROW := 0.056                       ## × screen height
const HEAD := 0.046
const SHOW := 0.140
const TOP := 0.070
const SIDE := 0.236
const SIZE := Vector2(1.08, 0.72)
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
var _tab_scroll := 0.0
var _in := 0.0
var _t := 0.0
var _list := Control.new()
var _c: CanvasItem = self                ## what is drawn on now


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	process_mode = PROCESS_MODE_ALWAYS
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_list.clip_contents = true
	_list.mouse_filter = MOUSE_FILTER_IGNORE
	_list.draw.connect(_draw_list)
	add_child(_list)
	show_tab(tab)


func show_tab(id: String) -> void:
	tab = id
	_rows = KvPrefs.rows(id)
	_scroll = 0.0
	_far = 0.0
	queue_redraw()


func _h() -> float:
	return maxf(size.y, 1.0)


func box() -> Rect2:
	var s := Vector2(minf(SIZE.x * _h(), size.x * 0.94), SIZE.y * _h())
	return Rect2((size - s) * 0.5, s)


func close_at() -> Vector2:
	var b := box()
	return Vector2(b.end.x - 0.042 * _h(), b.position.y + TOP * 0.5 * _h())


func tab_at(i: int) -> Rect2:
	var b := box()
	var each := (b.size.y - TOP * _h() - (0.070 if in_night else 0.012) * _h()) / KvPrefs.TABS.size()
	return Rect2(b.position + Vector2(0, TOP * _h() + each * i), Vector2(SIDE * _h(), each))


func exit_at() -> Rect2:
	var b := box()
	return Rect2(b.position.x + 0.016 * _h(), b.end.y - 0.062 * _h(), (SIDE - 0.032) * _h(), 0.048 * _h())


func fresh_at() -> Rect2:
	var b := box()
	return Rect2(b.end.x - 0.225 * _h(), b.position.y + 0.014 * _h(), 0.140 * _h(), 0.042 * _h())


func page() -> Rect2:
	var b := box()
	return Rect2(b.position + Vector2(SIDE, TOP) * _h(), b.size - Vector2(SIDE, TOP + 0.012) * _h())


func _tall(r: Dictionary) -> float:
	return _h() * (HEAD if r.k == "head" else SHOW if r.k == "show" else ROW)


func row_at(i: int) -> Rect2:
	var p := page()
	var y := p.position.y - _scroll
	for k in i:
		y += _tall(_rows[k])
	return Rect2(p.position.x + 0.022 * _h(), y, p.size.x - 0.044 * _h(), _tall(_rows[i]))


func _long() -> float:
	var y := 0.0
	for r: Dictionary in _rows:
		y += _tall(r)
	return maxf(y - page().size.y, 0.0)


func bar(i: int) -> Rect2:
	var r := row_at(i)
	return Rect2(r.position.x + r.size.x * 0.44, r.position.y, r.size.x * 0.40, r.size.y)


## Where the choices of a row stand.
func choices(i: int) -> Array[Rect2]:
	var r := row_at(i)
	var many: int = KvPrefs.INKS.size() if _rows[i].k == "ink" else _rows[i].of.size()
	var wide := r.size.x * 0.56
	var out: Array[Rect2] = []
	for k in many:
		out.append(Rect2(r.end.x - wide + wide * k / many, r.position.y + r.size.y * 0.12, wide / many, r.size.y * 0.76))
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
		_roll(_h() * (0.06 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -0.06))
	elif e is InputEventMouseMotion and _from.is_finite():
		_move(e.position)
	accept_event()


func _down(p: Vector2) -> void:
	_from = p
	_last = p
	_far = 0.0
	_slides = false
	_rolls = false
	_on = -1
	if page().has_point(p):
		for i in _rows.size():
			if row_at(i).has_point(p):
				_on = i


func _move(p: Vector2) -> void:
	var d := p - _from
	if not _slides and not _rolls and d.length() > _h() * 0.014 and page().has_point(_from):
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
	if p.distance_to(close_at()) < _h() * 0.055 or not box().grow(_h() * 0.02).has_point(from) and not box().grow(_h() * 0.02).has_point(p):
		closed.emit()
	elif fresh_at().grow(_h() * 0.008).has_point(p):
		KvPrefs.fresh(tab)
		Haptics.buzz(20, 0.4)
		_rows = KvPrefs.rows(tab)
	elif in_night and exit_at().has_point(p):
		leaves.emit()
	elif _on >= 0 and page().has_point(p):
		_tap(_on, p)
	else:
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
	_scroll = clampf(_scroll + by, 0.0, _long())
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	_in = minf(_in + dt / 0.16, 1.0)
	if not _from.is_finite() and absf(_far) > 1.0:
		_roll(_far * dt)
		_far *= exp(-5.0 * dt)
	if _in < 1.0 or tab == "cross":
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
	_c = self


func _draw() -> void:
	_c = self
	var h := _h()
	var a := smoothstep(0.0, 1.0, _in)
	_c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.02, (0.34 if in_night else 0.55) * a))
	var b := box()
	_c.draw_set_transform(Vector2(0, (1.0 - a) * h * 0.02))
	_flat(Color(0.052, 0.050, 0.050, 0.975 * a), b, 0.018, Color(0.62, 0.47, 0.26, 0.55 * a), 0.0018)
	var p := page()
	_list.position = p.position
	_list.size = p.size
	_list.queue_redraw()
	_flat(Color(0.086, 0.074, 0.062, a), Rect2(b.position + Vector2(h * 0.002, h * 0.002), Vector2(b.size.x - h * 0.004, TOP * h - h * 0.002)), 0.016)
	_c.draw_line(Vector2(b.position.x, p.position.y), Vector2(b.end.x, p.position.y), Color(0.62, 0.47, 0.26, 0.40 * a), maxf(h * 0.0015, 1.0))
	_word(KvPrefs.tr_s("Settings"), Rect2(b.position.x + h * 0.030, b.position.y, SIDE * h, TOP * h), 0.037, Color(INK, a))
	_word(KvPrefs.title(tab), Rect2(p.position.x + h * 0.022, b.position.y, h * 0.40, TOP * h), 0.032, Color(GLOW, a))
	var f := fresh_at()
	_flat(Color(1, 1, 1, 0.05 * a), f, 0.009, Color(INK, 0.22 * a), 0.0014)
	_word(KvPrefs.tr_s("Reset"), f, 0.029, Color(INK, 0.85 * a), HORIZONTAL_ALIGNMENT_CENTER)
	var x := close_at()
	for q: float in [-1.0, 1.0]:
		_c.draw_line(x + Vector2(-1, -q) * h * 0.013, x + Vector2(1, q) * h * 0.013, Color(INK, 0.95 * a), h * 0.0040, true)
	# the sections
	_c.draw_line(Vector2(p.position.x, p.position.y), Vector2(p.position.x, b.end.y - h * 0.004), Color(0.62, 0.47, 0.26, 0.25 * a), maxf(h * 0.0015, 1.0))
	for i in KvPrefs.TABS.size():
		var id: String = KvPrefs.TABS[i]
		var r := tab_at(i)
		var now := id == tab
		if now:
			_flat(Color(GLOW, 0.14 * a), Rect2(r.position + Vector2(h * 0.010, h * 0.003), r.size - Vector2(h * 0.020, h * 0.006)), 0.008)
			_flat(Color(GLOW, a), Rect2(r.position + Vector2(h * 0.010, h * 0.012), Vector2(h * 0.004, r.size.y - h * 0.024)), 0.002)
		KvSigns.draw(_c, SIGNS[id], Vector2(r.position.x + h * 0.040, r.get_center().y), h * 0.0150, Color(GLOW if now else INK, (1.0 if now else 0.62) * a))
		_word(KvPrefs.title(id), Rect2(r.position.x + h * 0.066, r.position.y, r.size.x - h * 0.080, r.size.y), 0.0290, Color(GLOW if now else INK, (1.0 if now else 0.80) * a))
	if in_night:
		var e := exit_at()
		_flat(Color(0.60, 0.16, 0.11, 0.85 * a), e, 0.009)
		_word(KvPrefs.tr_s("Exit match"), e, 0.030, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER)
	var long := _long()
	if long > 1.0:                           # how much there is still
		var t := p.size.y / (p.size.y + long)
		_flat(Color(INK, 0.28 * a), Rect2(p.end.x - h * 0.010, p.position.y + h * 0.006 + (p.size.y * (1.0 - t) - h * 0.012) * _scroll / long, h * 0.004, p.size.y * t), 0.002)


func _row(i: int, r: Rect2, a: float) -> void:
	var h := _h()
	var q: Dictionary = _rows[i]
	if q.k == "head":
		_word(q.label, Rect2(r.position + Vector2(0, h * 0.008), Vector2(r.size.x, r.size.y - h * 0.008)), 0.027, Color(GLOW, 0.85 * a))
		return
	if q.k == "show":
		_show(r, a)
		return
	_c.draw_line(Vector2(r.position.x, r.end.y), r.end, Color(INK, 0.07 * a), 1.0)
	_word(q.label, Rect2(r.position, Vector2(r.size.x * 0.42, r.size.y)), 0.0285, Color(INK, 0.92 * a))
	var y := r.get_center().y
	match q.k:
		"slide":
			var b := bar(i)
			var x := float(value(q.id))
			var k := clampf(inverse_lerp(q.from, q.to, x), 0.0, 1.0)
			var held := _slides and _on == i
			_flat(Color(INK, 0.16 * a), Rect2(b.position.x, y - h * 0.0028, b.size.x, h * 0.0056), 0.0028)
			_flat(Color(GLOW, a), Rect2(b.position.x, y - h * 0.0028, b.size.x * k, h * 0.0056), 0.0028)
			if KvPrefs.standard(q.id) != null:      # where it came from the start
				var at := b.position.x + b.size.x * clampf(inverse_lerp(q.from, q.to, float(KvPrefs.standard(q.id))), 0.0, 1.0)
				_c.draw_line(Vector2(at, y - h * 0.009), Vector2(at, y + h * 0.009), Color(INK, 0.35 * a), maxf(h * 0.0015, 1.0))
			_c.draw_circle(Vector2(b.position.x + b.size.x * k, y), h * (0.0135 if held else 0.0105), Color(INK, a), true, -1.0, true)
			_word(KvPrefs.said(q, x), Rect2(b.end.x + h * 0.018, r.position.y, r.end.x - b.end.x - h * 0.018, r.size.y), 0.0285, Color(GLOW if held else INK, a), HORIZONTAL_ALIGNMENT_RIGHT)
		"switch":
			var on := bool(value(q.id))
			var s := Rect2(r.end.x - h * 0.054, y - h * 0.0145, h * 0.054, h * 0.029)
			_flat(Color(0.80, 0.55, 0.20, a) if on else Color(0.23, 0.22, 0.21, a), s, 0.0145)
			_c.draw_circle(Vector2(s.end.x - h * 0.0145 if on else s.position.x + h * 0.0145, y), h * 0.0108, Color(INK, a), true, -1.0, true)
		"pick":
			var all := choices(i)
			_flat(Color(1, 1, 1, 0.055 * a), all[0].merge(all[-1]), 0.008)
			var now: Variant = value(q.id)
			for k in all.size():
				var one: bool = typeof(now) == typeof(q.of[k][0]) and now == q.of[k][0] or now is float and q.of[k][0] is int and int(now) == q.of[k][0]
				if one:
					_flat(Color(0.80, 0.55, 0.20, a), all[k].grow(-h * 0.0025), 0.007)
				_word(q.of[k][1], all[k].grow_individual(-h * 0.005, 0, -h * 0.005, 0), 0.0275, Color(0.07, 0.05, 0.03, a) if one else Color(INK, 0.80 * a), HORIZONTAL_ALIGNMENT_CENTER)
		"ink":
			var all := choices(i)
			var k := 0
			for id: String in KvPrefs.INKS:
				var c := all[k].get_center()
				_c.draw_circle(c, h * 0.0125, Color(KvPrefs.INKS[id], a), true, -1.0, true)
				if str(value(q.id)) == id:
					_c.draw_arc(c, h * 0.0190, 0, TAU, 32, Color(INK, a), h * 0.0026, true)
				k += 1
		"do":
			var s := Rect2(r.end.x - h * 0.150, y - h * 0.021, h * 0.150, h * 0.042)
			_flat(Color(GLOW, 0.16 * a), s, 0.008, Color(GLOW, 0.75 * a), 0.0016)
			_word(q.word, s, 0.0285, Color(GLOW, a), HORIZONTAL_ALIGNMENT_CENTER)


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
