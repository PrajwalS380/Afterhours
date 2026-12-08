class_name HackScreen
extends Control
## The hacker's phone deck (DR-057 part 2, D-1101). Draws ONLY what `HackSession.public_view()` gives (AC2: no code,
## no frequency, no solution ever reaches here) and turns taps into moves (`move_requested`). The same screen runs a
## local practice session or a panel on a game server.
## Looks like a rugged handheld deck: a gunmetal bezel with screws, a wire loom, status LEDs and a green-phosphor
## screen with scanlines and a slow roll bar. Nothing depends on colour alone (AC4): ✓ marks, wave shapes, filled/ring
## counters, hatching on burnt-out nodes, numbers next to every meter. Works in portrait and landscape and with one
## thumb: every target is at least 56 px and the controls sit in the lower part in portrait (AC8).

signal move_requested(m: Dictionary)
signal hint_requested
signal closed

const BEZEL := Color("1b1e24")
const BEZEL_HI := Color("3a3f49")
const SCREEN := Color("03100a")
const PHOS := Color("6dffa8")            ## phosphor green
const PHOS_DIM := Color(0.43, 1.0, 0.66, 0.28)
const AMBER := Color("ffb347")
const ALERT := Color("ff4d5e")
const MIN_TAP := 56.0

var view := {}                            ## the last public view
var hint := {}                            ## the last decoder hint ({} = none)
var tilt_enabled := false                 ## frequency hunt: tilt drives the slider (optional, AC4)
var _entry := ""                          ## code crack: digits typed so far (local until submitted)
var _t := 0.0
var _rects := {}                          ## name -> Rect2 hit areas (rebuilt every draw)
var _dragging := false
var _font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = ThemeDB.fallback_font


func show_view(v: Dictionary) -> void:
	var p: Dictionary = v.get("puzzle", {})
	var old: Dictionary = view.get("puzzle", {})
	if str(p.get("kind", "")) != str(old.get("kind", "")) or int(v.get("layer", 0)) != int(view.get("layer", 0)):
		_entry = ""
		hint = {}
	view = v
	queue_redraw()


func show_hint(h: Dictionary) -> void:
	hint = h
	queue_redraw()


func _process(dt: float) -> void:
	_t += dt
	if tilt_enabled and _kind() == "frequency":
		var g := Input.get_gravity()
		if g.length() > 0.1:
			_emit({"pos": clampf(0.5 + g.x / 9.8 * 0.8, 0.0, 1.0)})
	queue_redraw()


func _kind() -> String:
	return str((view.get("puzzle", {}) as Dictionary).get("kind", ""))


func _emit(m: Dictionary) -> void:
	if view.get("paused", false) or view.get("done", false) or view.get("alarm", false):
		return
	move_requested.emit(m)


# --- layout ------------------------------------------------------------------------------------------------------

## Splits the screen: {bezel, screen, header, timer, puzzle, side}. Landscape puts the controls on the right; portrait
## puts them below, where the thumb is.
func layout_rects() -> Dictionary:
	var s := size
	var landscape := s.x > s.y
	var bezel := Rect2(Vector2.ZERO, s)
	var pad := 14.0 if s.x < 700 else 22.0
	var scr := bezel.grow(-pad)
	var header := Rect2(scr.position + Vector2(12, 10), Vector2(scr.size.x - 24, 64))
	var timer := Rect2(header.position + Vector2(0, header.size.y + 6), Vector2(header.size.x, 22))
	var body_top := timer.end.y + 12
	var body := Rect2(Vector2(scr.position.x + 12, body_top), Vector2(scr.size.x - 24, scr.end.y - body_top - 12))
	var puzzle: Rect2
	var side: Rect2
	if landscape:
		var w := body.size.x * 0.62
		puzzle = Rect2(body.position, Vector2(w - 8, body.size.y))
		side = Rect2(body.position + Vector2(w + 8, 0), Vector2(body.size.x - w - 8, body.size.y))
	else:
		var h := body.size.y * (0.52 if _kind() == "code" else 0.66)
		puzzle = Rect2(body.position, Vector2(body.size.x, h - 8))
		side = Rect2(body.position + Vector2(0, h + 8), Vector2(body.size.x, body.size.y - h - 8))
	return {"bezel": bezel, "screen": scr, "header": header, "timer": timer, "puzzle": puzzle, "side": side,
		"landscape": landscape}


# --- input -------------------------------------------------------------------------------------------------------

func _gui_input(e: InputEvent) -> void:
	var pos := Vector2.ZERO
	var pressed := false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		pos = e.position
		pressed = e.pressed
		if not pressed:
			_dragging = false
			return
	elif e is InputEventScreenTouch:
		pos = e.position
		pressed = e.pressed
		if not pressed:
			_dragging = false
			return
	elif (e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0) or e is InputEventScreenDrag:
		if _dragging:
			_slide_to(e.position)
		return
	else:
		return
	accept_event()
	tap(pos)


## Handles a tap at a point (tests call this directly).
func tap(pos: Vector2) -> void:
	if _rects.is_empty():
		_build_rects()
	for name in _rects:
		if not (_rects[name] as Rect2).has_point(pos):
			continue
		var parts := str(name).split(":")
		match parts[0]:
			"close":
				closed.emit()
			"hint":
				hint_requested.emit()
			"tilt":
				tilt_enabled = not tilt_enabled
			"dial":
				_emit({"dial": int(parts[1]), "dir": int(parts[2])})
			"cell":
				_emit({"cell": int(parts[1])})
			"key":
				_key(parts[1])
			"slider":
				_dragging = true
				_slide_to(pos)
		queue_redraw()
		return


func _slide_to(pos: Vector2) -> void:
	var r: Rect2 = _rects.get("slider", Rect2())
	if r.size.x > 0:
		_emit({"pos": clampf((pos.x - r.position.x - 28) / maxf(r.size.x - 56, 1.0), 0.0, 1.0)})


func _key(k: String) -> void:
	var p: Dictionary = view.get("puzzle", {})
	var length := int(p.get("length", 4))
	match k:
		"del":
			_entry = _entry.substr(0, maxi(_entry.length() - 1, 0))
		"ok":
			if _entry.length() == length:
				_emit({"guess": _entry})
				_entry = ""
		_:
			if _entry.length() < length and not _entry.contains(k):
				_entry += k


## Fills `_rects` without drawing (layout and hit areas are one function, so taps always match the picture).
func _build_rects() -> void:
	_rects.clear()
	_layout_puzzle(null)


# --- drawing -----------------------------------------------------------------------------------------------------

func _draw() -> void:
	_rects.clear()
	var L := layout_rects()
	_draw_bezel(L.bezel, L.screen)
	_draw_header(L.header)
	_draw_timer(L.timer)
	_layout_puzzle(self)
	_draw_scanlines(L.screen)
	if view.get("paused", false):
		_banner(L.screen, UiKit.t("UNDER FIRE — HOLD ON"), AMBER, "!!")
	elif view.get("alarm", false):
		_banner(L.screen, UiKit.t("ALARM TRIPPED"), ALERT, "✕")
	elif view.get("done", false):
		_banner(L.screen, UiKit.t("ACCESS GRANTED"), PHOS, "✓")


func _draw_bezel(b: Rect2, scr: Rect2) -> void:
	draw_rect(b, BEZEL)
	for i in 6:   # brushed-metal streaks
		var y := b.position.y + b.size.y * (0.08 + 0.16 * i)
		draw_line(Vector2(b.position.x, y), Vector2(b.end.x, y + 6), Color(1, 1, 1, 0.025), 3)
	draw_rect(b.grow(-3), BEZEL_HI, false, 2)
	for c in [b.position + Vector2(9, 9), Vector2(b.end.x - 9, b.position.y + 9), Vector2(b.position.x + 9, b.end.y - 9), b.end - Vector2(9, 9)]:
		draw_circle(c, 4.5, Color("50555f"))   # screws
		draw_line(c - Vector2(3, 3), c + Vector2(3, 3), Color("23262c"), 1.5)
	# a wire loom along the bottom edge into a connector
	var y0 := b.end.y - 6
	for i in 3:
		var col: Color = [Color("8a2b2b"), Color("2b4f8a"), Color("c9a23a")][i]
		var pts := PackedVector2Array()
		for k in 12:
			var x := b.position.x + 40 + k * (b.size.x * 0.25 / 11.0)
			pts.append(Vector2(x, y0 - i * 3 + sin(k * 0.9 + i) * 1.5))
		draw_polyline(pts, col.darkened(0.25), 2.5)
	draw_rect(Rect2(Vector2(b.position.x + 40 + b.size.x * 0.25, y0 - 10), Vector2(22, 12)), Color("2a2d33"))
	draw_rect(scr, SCREEN)
	draw_rect(scr, Color(0.43, 1, 0.66, 0.08), false, 3)
	# status LEDs top right of the bezel: power, link, activity (labelled, blink by state)
	var leds := [["PWR", true, PHOS], ["LNK", not view.is_empty(), PHOS],
		["ACT", fmod(_t * 4.0, 1.0) < 0.5 and not view.get("done", false), AMBER]]
	for i in leds.size():
		var p := Vector2(scr.end.x - 30 - i * 46, b.position.y + 10)
		var on: bool = leds[i][1]
		var col: Color = leds[i][2]
		if on:
			draw_circle(p, 9, Color(col, 0.18))
		draw_circle(p, 4.5, col if on else col.darkened(0.8))
		draw_string(_font, p + Vector2(8, 5), leds[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("8b919c"))


func _draw_header(h: Rect2) -> void:
	var panel := str(view.get("panel", ""))
	var names := {"camera": "CAMERA BOX", "alarm": "ALARM PANEL", "keycard": "KEYCARD READER", "vault": "VAULT TIMER",
		"phone": "PHONE DUMP", "terminal": "TERMINAL"}
	_text(UiKit.t(str(names.get(panel, "PANEL"))), h.position + Vector2(0, 26), 24, PHOS)
	var layers := int(view.get("layers", 1))
	var layer := int(view.get("layer", 0))
	for i in layers:   # layer pips: broken = filled square with ✓, current = outline blinking, ahead = outline
		var r := Rect2(h.position + Vector2(i * 40, 38), Vector2(30, 22))
		if i < layer:
			draw_rect(r, PHOS)
			_text("✓", r.position + Vector2(9, 17), 16, SCREEN)
		else:
			var a := 1.0 if i > layer or fmod(_t * 2.0, 1.0) < 0.6 else 0.35
			draw_rect(r, Color(PHOS, a), false, 2)
			_text(str(i + 1), r.position + Vector2(10, 17), 15, Color(PHOS, a))
	var close := Rect2(Vector2(h.end.x - MIN_TAP, h.position.y), Vector2(MIN_TAP, MIN_TAP))
	_rects["close"] = close
	draw_rect(close, PHOS_DIM, false, 2)
	_text("✕", close.position + Vector2(19, 37), 24, PHOS)
	var hints := int(view.get("hints", 0))
	var hr := Rect2(Vector2(close.position.x - 150, h.position.y), Vector2(138, MIN_TAP))
	_rects["hint"] = hr
	draw_rect(hr, PHOS_DIM if hints > 0 else Color(PHOS, 0.08), false, 2)
	_text(UiKit.t("HINT") + " ×%d" % hints, hr.position + Vector2(14, 36), 19, PHOS if hints > 0 else Color(PHOS, 0.3))


func _draw_timer(r: Rect2) -> void:
	var left := float(view.get("time_left", 0.0))
	var full := maxf(float(view.get("time_full", left)), 0.01)
	var frac := clampf(left / full, 0.0, 1.0)
	draw_rect(r, Color(PHOS, 0.1))
	var col := PHOS if frac > 0.3 else (AMBER if frac > 0.12 else ALERT)
	var segs := 30   # segmented like an LED bar so the length reads without colour
	var w := r.size.x / segs
	for i in int(ceil(frac * segs)):
		draw_rect(Rect2(r.position + Vector2(i * w + 1, 2), Vector2(w - 3, r.size.y - 4)), col)
	_text("%.1f s" % left, Vector2(r.position.x + int(view.get("layers", 1)) * 40 + 14, r.position.y - 10), 18, col)


func _banner(scr: Rect2, text: String, col: Color, mark: String) -> void:
	var r := Rect2(Vector2(scr.position.x, scr.get_center().y - 44), Vector2(scr.size.x, 88))
	draw_rect(r, Color(0, 0, 0, 0.78))
	for x in range(int(r.position.x), int(r.end.x), 18):   # hazard stripes (pattern, not just colour)
		draw_line(Vector2(x, r.position.y), Vector2(x + 10, r.position.y + 8), col, 3)
		draw_line(Vector2(x, r.end.y - 8), Vector2(x + 10, r.end.y), col, 3)
	_text(mark + "  " + text, Vector2(r.position.x + 30, r.get_center().y + 12), 30, col)


func _draw_scanlines(scr: Rect2) -> void:
	for y in range(int(scr.position.y), int(scr.end.y), 3):
		draw_line(Vector2(scr.position.x, y), Vector2(scr.end.x, y), Color(0, 0, 0, 0.22), 1)
	var roll := scr.position.y + fmod(_t * 60.0, scr.size.y)   # a slow roll bar (off with reduced motion)
	if not Settings.reduced_motion():
		draw_rect(Rect2(Vector2(scr.position.x, roll), Vector2(scr.size.x, 26)), Color(PHOS, 0.035))
	for i in 4:   # vignette
		draw_rect(scr.grow(-i * 6), Color(0, 0, 0, 0.12), false, 6)


func _text(s: String, at: Vector2, sz: int, col: Color) -> void:
	if _font == null:
		_font = ThemeDB.fallback_font
	draw_string(_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


## Lays out (and draws when `canvas` is set) the current puzzle and its controls.
func _layout_puzzle(canvas: Control) -> void:
	var L := layout_rects()
	if canvas == null:
		var h: Rect2 = L.header
		_rects["close"] = Rect2(Vector2(h.end.x - MIN_TAP, h.position.y), Vector2(MIN_TAP, MIN_TAP))
		_rects["hint"] = Rect2(Vector2(h.end.x - MIN_TAP - 150, h.position.y), Vector2(138, MIN_TAP))
	var p: Dictionary = view.get("puzzle", {})
	match str(p.get("kind", "")):
		"signal": _signal(p, L.puzzle, L.side, canvas != null)
		"circuit": _circuit(p, L.puzzle, L.side, canvas != null)
		"code": _code(p, L.puzzle, L.side, canvas != null)
		"frequency": _frequency(p, L.puzzle, L.side, canvas != null)


# --- signal match ------------------------------------------------------------------------------------------------

static func wave(shape: String, x: float) -> float:
	var f := fposmod(x, 1.0)
	match shape:
		"square": return 1.0 if f < 0.5 else -1.0
		"saw": return f * 2.0 - 1.0
		"triangle": return 1.0 - 4.0 * absf(f - 0.5)
	return sin(f * TAU)


func _signal(p: Dictionary, area: Rect2, side: Rect2, draw: bool) -> void:
	var dials: Array = p.get("dials", [])
	var targets: Array = p.get("targets", [])
	var shapes: Array = p.get("shapes", [])
	var steps := int(p.get("steps", 8))
	var n := dials.size()
	if n == 0:
		return
	var row_h := area.size.y / n
	for i in n:
		var row := Rect2(area.position + Vector2(0, i * row_h + 4), Vector2(area.size.x, row_h - 8))
		var bh := maxf(MIN_TAP, minf(row.size.y, 80))
		var left := Rect2(Vector2(row.position.x, row.get_center().y - bh / 2), Vector2(maxf(MIN_TAP, 64), bh))
		var right := Rect2(Vector2(row.end.x - left.size.x, left.position.y), left.size)
		_rects["dial:%d:-1" % i] = left
		_rects["dial:%d:1" % i] = right
		if not draw:
			continue
		var box := Rect2(Vector2(left.end.x + 8, row.position.y), Vector2(right.position.x - left.end.x - 16, row.size.y))
		var aligned := int(dials[i]) == int(targets[i])
		draw_rect(box, Color(PHOS, 0.05))
		for gx in 9:   # oscilloscope graticule
			var x := box.position.x + box.size.x * gx / 8.0
			draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), Color(PHOS, 0.08), 1)
		draw_line(Vector2(box.position.x, box.get_center().y), Vector2(box.end.x, box.get_center().y), Color(PHOS, 0.12), 1)
		var amp := box.size.y * 0.36
		var ref := PackedVector2Array()
		var cur := PackedVector2Array()
		for k in 81:
			var u := k / 80.0
			var x := box.position.x + u * box.size.x
			ref.append(Vector2(x, box.get_center().y - wave(str(shapes[i]), u * 2.0 + float(targets[i]) / steps) * amp))
			cur.append(Vector2(x, box.get_center().y - wave(str(shapes[i]), u * 2.0 + float(dials[i]) / steps) * amp))
		for k in range(0, 80, 2):   # the reference is dashed
			draw_line(ref[k], ref[k + 1], Color(1, 1, 1, 0.45), 2)
		draw_polyline(cur, PHOS if aligned else AMBER, 3.0 if aligned else 2.5)
		draw_rect(Rect2(box.position + Vector2(4, 4), Vector2(86, 20)), Color(SCREEN, 0.85))
		_text(UiKit.t(str(shapes[i]).to_upper()), box.position + Vector2(8, 19), 13, Color(PHOS, 0.75))
		if aligned:
			_text("✓", Vector2(box.end.x - 26, box.position.y + 24), 22, PHOS)
		var hint_dir := int(hint.get("dir", 0)) if int(hint.get("dial", -1)) == i else 0
		for side_i in [[left, "◀", -1], [right, "▶", 1]]:
			var r: Rect2 = side_i[0]
			var lit: bool = hint_dir == side_i[2]
			draw_rect(r, Color(PHOS, 0.25 if lit else 0.1))
			draw_rect(r, PHOS if lit else PHOS_DIM, false, 3 if lit else 2)
			_text(side_i[1], r.get_center() + Vector2(-10, 9), 26, PHOS)
	if draw:
		var ok := 0
		for i in n:
			ok += 1 if int(dials[i]) == int(targets[i]) else 0
		_side_title(side, UiKit.t("Align every wave on its dashed trace."), "%d / %d ✓" % [ok, n])


func _side_title(side: Rect2, line: String, big: String) -> void:
	_text(big, side.position + Vector2(4, 34), 30, PHOS)
	_text(line, side.position + Vector2(4, 64), 16, Color(PHOS, 0.7))


# --- circuit route -----------------------------------------------------------------------------------------------

func _circuit(p: Dictionary, area: Rect2, side: Rect2, draw: bool) -> void:
	var n := int(p.get("size", 5))
	var tiles: Array = p.get("tiles", [])
	if tiles.size() != n * n:
		return
	var powered := {}
	for c in p.get("powered", []):
		powered[int(c)] = true
	var cell := minf((area.size.x - 60) / n, area.size.y / n)
	var grid := Rect2(area.get_center() - Vector2(cell * n, cell * n) / 2, Vector2(cell * n, cell * n))
	for c in n * n:
		var r := Rect2(grid.position + Vector2(c % n, c / n) * cell, Vector2(cell, cell)).grow(-2)
		_rects["cell:%d" % c] = r
		if not draw:
			continue
		var t := int(tiles[c])
		draw_rect(r, Color(PHOS, 0.05))
		draw_rect(r, Color(PHOS, 0.14), false, 1)
		if t < 0:   # burnt-out node: hatched with an X
			for k in range(0, int(r.size.x), 8):
				draw_line(r.position + Vector2(k, 0), r.position + Vector2(0, k), Color(ALERT, 0.35), 1)
			draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), ALERT, 3)
			draw_line(Vector2(r.end.x - 6, r.position.y + 6), Vector2(r.position.x + 6, r.end.y - 6), ALERT, 3)
			continue
		var on := powered.has(c)
		var col := PHOS if on else Color(PHOS, 0.35)
		var w := 7.0 if on else 4.0
		var ctr := r.get_center()
		for d in [[1, Vector2(0, -1)], [2, Vector2(1, 0)], [4, Vector2(0, 1)], [8, Vector2(-1, 0)]]:
			if t & int(d[0]):
				draw_line(ctr, ctr + (d[1] as Vector2) * (r.size.x / 2 + 2), col, w)
		draw_circle(ctr, w * 0.9, col)
		if on:   # a travelling spark shows current (motion, not colour)
			draw_circle(ctr, w * 0.4 + 2.0 * absf(sin(_t * 6.0 + c)), Color(1, 1, 1, 0.8))
		if int(hint.get("cell", -1)) == c:
			draw_arc(ctr, r.size.x * 0.48, 0, TAU, 32, AMBER, 3)
			_text("↻×%d" % int(hint.get("turns", 1)), r.position + Vector2(4, 16), 14, AMBER)
	if not draw:
		return
	var src := grid.position + Vector2(0, (int(p.get("source_row", 0)) + 0.5) * cell)
	var dst := grid.position + Vector2(grid.size.x, (int(p.get("target_row", 0)) + 0.5) * cell)
	draw_line(src - Vector2(28, 0), src, PHOS, 7)
	_text("⏻", src - Vector2(30, 12), 20, PHOS)
	var lit := powered.has(int(p.get("target_row", 0)) * n + n - 1) and int(tiles[int(p.get("target_row", 0)) * n + n - 1]) & 2 != 0
	draw_line(dst, dst + Vector2(28, 0), PHOS if lit else PHOS_DIM, 7)
	_text("⚑", dst + Vector2(10, -12), 20, PHOS if lit else PHOS_DIM)
	_side_title(side, UiKit.t("Tap a tile to turn it. Route power ⏻ to ⚑."), "%d / %d" % [powered.size(), n * n])


# --- code crack --------------------------------------------------------------------------------------------------

func _code(p: Dictionary, area: Rect2, side: Rect2, draw: bool) -> void:
	var length := int(p.get("length", 4))
	var history: Array = p.get("history", [])
	var tries := int(p.get("tries", 8))
	# keypad: 3 x 4 in the side area
	var cols := 3
	var kw := minf(side.size.x / cols - 8, 150)
	var kh := maxf(MIN_TAP, minf(side.size.y / 4 - 8, 84))
	var origin := Vector2(side.get_center().x - (kw + 8) * cols / 2.0, side.end.y - (kh + 8) * 4)
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "del", "0", "ok"]
	for i in keys.size():
		var r := Rect2(origin + Vector2((i % cols) * (kw + 8), (i / cols) * (kh + 8)), Vector2(kw, kh))
		_rects["key:" + keys[i]] = r
		if not draw:
			continue
		var used: bool = keys[i].length() == 1 and _entry.contains(keys[i])
		var ready: bool = keys[i] == "ok" and _entry.length() == length
		draw_rect(r, Color(PHOS, 0.22 if ready else 0.08))
		draw_rect(r, PHOS if ready else PHOS_DIM, false, 2)
		var label: String = {"del": "⌫", "ok": "⏎"}.get(keys[i], keys[i])
		_text(label, r.get_center() + Vector2(-9, 10), 28, Color(PHOS, 0.3 if used else 1.0))
		if used:
			draw_line(r.position + Vector2(10, r.size.y - 10), r.end - Vector2(10, r.size.y - 10), Color(PHOS, 0.5), 2)
	if not draw:
		return
	# the entry line
	var box := minf(64.0, (area.size.x - 220) / length)
	var y := area.position.y + 6
	for i in length:
		var r := Rect2(Vector2(area.position.x + i * (box + 8), y), Vector2(box, box))
		draw_rect(r, Color(PHOS, 0.08))
		draw_rect(r, PHOS, false, 2)
		if i < _entry.length():
			_text(_entry[i], r.position + Vector2(box * 0.3, box * 0.72), int(box * 0.6), PHOS)
		elif int(hint.get("place", -1)) == i:
			_text(str(hint.get("digit", "")), r.position + Vector2(box * 0.3, box * 0.72), int(box * 0.6), Color(AMBER, 0.6))
	_text(UiKit.t("TRIES") + " %d" % maxi(0, tries - history.size()), Vector2(area.position.x + length * (box + 8) + 10, y + box * 0.65), 22, AMBER if tries - history.size() <= 2 else PHOS)
	# the history: digits, then ● per exact and ○ per near, with numbers too
	var rh := clampf((area.end.y - (y + box + 16)) / maxf(tries, 1), 22.0, 40.0)
	for i in history.size():
		var h: Dictionary = history[i]
		var ry := y + box + 16 + i * rh
		_text(" ".join(str(h.guess).split("")), Vector2(area.position.x + 4, ry + rh * 0.72), int(rh * 0.7), PHOS)
		var x := area.position.x + length * rh * 0.75 + 30
		for k in int(h.exact):
			draw_circle(Vector2(x, ry + rh / 2), rh * 0.26, PHOS)
			x += rh * 0.62
		for k in int(h.near):
			draw_arc(Vector2(x, ry + rh / 2), rh * 0.24, 0, TAU, 20, AMBER, 2.5)
			x += rh * 0.62
		_text("%d● %d○" % [int(h.exact), int(h.near)], Vector2(maxf(x + 10, area.position.x + area.size.x * 0.6), ry + rh * 0.7), int(rh * 0.5), Color(PHOS, 0.7))


# --- frequency hunt ----------------------------------------------------------------------------------------------

func _frequency(p: Dictionary, area: Rect2, side: Rect2, draw: bool) -> void:
	var slider := Rect2(Vector2(area.position.x, area.end.y - 84), Vector2(area.size.x, 80))
	_rects["slider"] = slider
	var tilt := Rect2(side.position + Vector2(4, side.size.y - MIN_TAP - 4), Vector2(170, MIN_TAP))
	_rects["tilt"] = tilt
	if not draw:
		return
	var strength := float(p.get("strength", 0.0))
	var tuner := float(p.get("tuner", 0.5))
	var held := float(p.get("held", 0.0))
	var hold_s := float(p.get("hold_s", 2.0))
	# a spectrum trace: noise everywhere, a peak at the tuner as tall as the strength
	var spec := Rect2(area.position, Vector2(area.size.x, area.size.y - 100))
	draw_rect(spec, Color(PHOS, 0.04))
	var pts := PackedVector2Array()
	for k in 121:
		var u := k / 120.0
		var noise := 0.08 + 0.06 * sin(u * 91.0 + _t * 13.0) * sin(u * 37.0 - _t * 7.0)
		var peak := strength * exp(-pow((u - tuner) / 0.03, 2.0))
		pts.append(Vector2(spec.position.x + u * spec.size.x, spec.end.y - (noise + peak * 0.85) * spec.size.y))
	draw_polyline(pts, PHOS, 2)
	# the strength meter: ten bars, as many lit as the strength (count reads without colour)
	var bars := int(round(strength * 10))
	for i in 10:
		var r := Rect2(side.position + Vector2(4 + i * 18, 70 - i * 5), Vector2(12, 20 + i * 5))
		draw_rect(r, PHOS if i < bars else Color(PHOS, 0.12))
	_text(UiKit.t("SIGNAL") + " %d%%" % int(strength * 100), side.position + Vector2(4, 24), 20, PHOS)
	# the hold ring
	var c := side.position + Vector2(side.size.x - 60, 60)
	draw_arc(c, 34, 0, TAU, 40, Color(PHOS, 0.15), 6)
	if held > 0.0:
		draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * clampf(held / hold_s, 0.0, 1.0), 40, PHOS, 6)
	_text("%.1f" % held, c + Vector2(-16, 7), 18, PHOS)
	_text(UiKit.t("Slide until the peak locks, then hold."), side.position + Vector2(4, 118), 16, Color(PHOS, 0.7))
	if hint.has("dir"):
		_text("→" if int(hint.dir) > 0 else "←", side.position + Vector2(4, 160), 34, AMBER)
	# the slider: a chunky knob on a ribbed track
	draw_rect(slider, Color(PHOS, 0.06))
	for k in 41:
		var x := slider.position.x + 28 + (slider.size.x - 56) * k / 40.0
		draw_line(Vector2(x, slider.get_center().y - (10 if k % 5 == 0 else 5)), Vector2(x, slider.get_center().y + (10 if k % 5 == 0 else 5)), Color(PHOS, 0.3), 1)
	var kx := slider.position.x + 28 + (slider.size.x - 56) * tuner
	draw_rect(Rect2(Vector2(kx - 22, slider.position.y + 6), Vector2(44, slider.size.y - 12)), BEZEL_HI)
	draw_rect(Rect2(Vector2(kx - 22, slider.position.y + 6), Vector2(44, slider.size.y - 12)), PHOS, false, 2)
	for k in 3:
		draw_line(Vector2(kx - 8 + k * 8, slider.position.y + 20), Vector2(kx - 8 + k * 8, slider.end.y - 20), Color(PHOS, 0.6), 2)
	draw_rect(tilt, Color(PHOS, 0.2 if tilt_enabled else 0.06))
	draw_rect(tilt, PHOS_DIM, false, 2)
	_text((UiKit.t("TILT") + (" ✓" if tilt_enabled else " —")), tilt.position + Vector2(16, 37), 20, PHOS)
