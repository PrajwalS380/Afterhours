class_name KvCross
extends RefCounted
## The point in the middle, as the player wants it (KvPrefs, "Crosshair"), and the short sign that a shot has hit.

const LONG := 0.0110                     ## × screen height
const THICK := 0.0022


## `spread`: px from the middle, how far a shot may go.
static func draw(on: CanvasItem, c: Vector2, h: float, spread: float, a := 1.0) -> void:
	var how := str(KvPrefs.v("cross"))
	var ink := Color(KvPrefs.INKS.get(KvPrefs.v("cross_ink"), Color.WHITE), a * float(KvPrefs.v("cross_shine")))
	var long := h * LONG * float(KvPrefs.v("cross_size"))
	var w := maxf(h * THICK * float(KvPrefs.v("cross_thick")), 1.0)
	var gap := (maxf(spread, h * 0.008) if KvPrefs.v("cross_moves") else h * 0.012) * float(KvPrefs.v("cross_gap"))
	for back: bool in [true, false]:         # a dark edge under it, so that it's seen on a lit wall
		if back and not KvPrefs.v("cross_edge"):
			continue
		var k := Color(0, 0, 0, ink.a * 0.65) if back else ink
		var more := maxf(h * 0.0016, 1.0) if back else 0.0
		if how in ["cross", "tee"]:
			for i in 4:
				if how == "tee" and i == 3:
					continue
				var d := Vector2.from_angle(PI / 2.0 * i)
				on.draw_line(c + d * (gap - more), c + d * (gap + long + more), k, w + 2.0 * more)
		elif how == "ring":
			on.draw_arc(c, gap + long * 0.5, 0, TAU, 40, k, w + 2.0 * more, true)
		elif how == "bow":
			for s: float in [0.0, PI]:
				on.draw_arc(c, gap + long * 0.5, s - 0.75, s + 0.75, 16, k, w + 2.0 * more, true)
		if KvPrefs.v("cross_dot") or how == "dot":
			on.draw_circle(c, (1.6 if how == "dot" else 0.9) * w + more, k, true, -1.0, true)


## Four short strokes: hit. `a` 1 → 0. The last one of somebody, or the head: longer and brighter.
static func mark(on: CanvasItem, c: Vector2, h: float, a: float, strong := false) -> void:
	if a <= 0.0 or not KvPrefs.v("mark"):
		return
	var m := h * float(KvPrefs.v("mark_size"))
	var ink: Color = KvPrefs.INKS.get(KvPrefs.v("mark_ink"), Color.RED) if strong else KvPrefs.INKS.white
	for i in 4:
		var d := Vector2.from_angle(PI / 4.0 + PI / 2.0 * i)
		var from := c + d * m * (0.010 + 0.004 * (1.0 - a))
		on.draw_line(from, from + d * m * (0.015 if strong else 0.011), Color(0, 0, 0, 0.5 * a), maxf(m * 0.0052, 3.0), true)
		on.draw_line(from, from + d * m * (0.015 if strong else 0.011), Color(ink, a), maxf(m * 0.0028, 1.5), true)
