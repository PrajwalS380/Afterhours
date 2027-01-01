class_name KvWhoSpoke
extends RefCounted
## Voices as pictures (S-27, D-1761: nobody has to read): how far your voice goes, the faces of who speaks, and the list one
## opens on purpose, by holding the speaker, to make somebody silent. Only that list has names.

const QUIET := Color(1.0, 0.42, 0.32)


## At the sign's lower edge: two heads side by side for your team, one with waves for everybody near.
static func reach(on: CanvasItem, how: int, c: Vector2, r: float, a: float) -> void:
	var ink := Color(KvScreen.GLOW if how == KvVoice.TEAM else KvScreen.INK, a)
	on.draw_circle(c, r * 1.25, Color(0.06, 0.05, 0.045, 0.85 * a), true, -1.0, true)
	for x: float in ([-0.42, 0.42] if how == KvVoice.TEAM else [-0.35]):
		var p := c + Vector2(x, -0.22) * r
		on.draw_circle(p, r * 0.27, ink, true, -1.0, true)
		on.draw_arc(p + Vector2(0, r * 0.78), r * 0.30, PI, TAU, 12, ink, r * 0.22, true)
	if how == KvVoice.NEAR:
		for k in 2:
			on.draw_arc(c + Vector2(-0.10, 0.0) * r, r * (0.38 + 0.34 * k), -0.8, 0.8, 10, ink, r * 0.15, true)


## `who`: the body whose face it is. Waves beside it while they speak.
static func one(on: CanvasItem, row: Rect2, who: String, words: String, hushed: bool, type: Font) -> void:
	var tall := row.size.y
	var c := Vector2(row.position.x + tall * 0.55, row.get_center().y)
	var t := KvTakedown.face("face_" + who)
	on.draw_circle(c, tall * 0.46, Color(0.10, 0.075, 0.055, 0.9), true, -1.0, true)
	if t:
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in 28:
			var d := Vector2.from_angle(TAU * i / 28.0)
			pts.append(c + d * tall * 0.43)
			uv.append(Vector2(0.5, 0.5) + d * 0.46)
		on.draw_polygon(pts, PackedColorArray([Color(0.45, 0.45, 0.5) if hushed else Color(1.1, 1.05, 0.98)]), uv, t)
	on.draw_arc(c, tall * 0.45, 0, TAU, 32, QUIET if hushed else KvScreen.GLOW, maxf(tall * 0.05, 1.2), true)
	KvSigns.draw(on, "ear_off" if hushed else "ear", Vector2(row.position.x + tall * 1.38, c.y), tall * 0.25, QUIET if hushed else KvScreen.GLOW)
	if words != "" and tall > 10.0:
		on.draw_string(type, Vector2(row.position.x + tall * 1.85, c.y + tall * 0.18), words, HORIZONTAL_ALIGNMENT_LEFT, row.size.x - tall * 3.3, int(tall * 0.50), Color(KvScreen.INK, 0.5 if hushed else 1.0))


## The right end of an open row, as wide as a finger.
static func flag_of(row: Rect2) -> Rect2:
	var w := row.size.y * 1.35
	return Rect2(row.end.x - w, row.position.y, w, row.size.y)


## A small flag: touch it, and what you heard of them is listened to. Full once that is done.
static func flag(on: CanvasItem, q: Rect2, done: bool) -> void:
	var u := q.size.y * 0.30
	var c := q.get_center()
	var ink := QUIET if done else Color(KvScreen.INK, 0.80)
	on.draw_line(Vector2(q.position.x, q.position.y + q.size.y * 0.2), Vector2(q.position.x, q.end.y - q.size.y * 0.2), Color(KvScreen.INK, 0.25), maxf(u * 0.08, 1.0))
	on.draw_line(c + Vector2(-0.6, -1.0) * u, c + Vector2(-0.6, 1.0) * u, ink, maxf(u * 0.18, 1.2), true)
	var cloth := PackedVector2Array([c + Vector2(-0.6, -0.95) * u, c + Vector2(0.85, -0.55) * u, c + Vector2(-0.6, 0.05) * u])
	if done:
		on.draw_colored_polygon(cloth, ink)
	cloth.append(cloth[0])
	on.draw_polyline(cloth, ink, maxf(u * 0.16, 1.2), true)


## At the speaker while the line is gone: a wave with a gap, and a stroke through the gap.
static func cut(on: CanvasItem, c: Vector2, r: float, a: float) -> void:
	on.draw_circle(c, r * 1.25, Color(0.06, 0.05, 0.045, 0.85 * a), true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		var wave := PackedVector2Array()
		for i in 8:
			var x := lerpf(0.25, 0.95, i / 7.0)
			wave.append(c + Vector2(x * side, sin(x * 7.0) * 0.38) * r)
		on.draw_polyline(wave, Color(KvScreen.INK, a), r * 0.17, true)
	on.draw_line(c + Vector2(0.18, -0.62) * r, c + Vector2(-0.18, 0.62) * r, Color(QUIET, a), r * 0.17, true)
