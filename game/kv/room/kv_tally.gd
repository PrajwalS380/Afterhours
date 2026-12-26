class_name KvTally
extends Control
## What a room's match shows over the picture (chapter 66): the two lamp boards with the takedowns, or your rung of the
## ladder; a small lamp over everybody of your team; how long until you're back; and at the end the table.

signal goes                              ## back to the room

const INK := KvScreen.INK
const GLOW := KvScreen.GLOW
const SIDES := {"team0": Color(1.0, 0.76, 0.22), "team1": Color(0.45, 0.68, 0.95)}      ## yellow oilskin, blue night
const COMES_S := 0.6

var match_: KvMatch
var night: KvSurviveNight
var rows: Array = []
var _type: Font = load("res://game/ui/type/Khand-Medium.ttf")
var _bold := FontVariation.new()
var _t := 0.0
var _rows_s := -1.0
var _pops := {}                          ## team or who → s since it changed
var _was := {}
var _go := Rect2()
var _down := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(PRESET_FULL_RECT)
	_bold.base_font = load("res://game/ui/type/Teko.ttf")
	_bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 600}


func shows_table() -> bool:
	return _rows_s >= 0.0


func rose(who: String) -> void:
	_pops[who] = 0.0
	if who == "me":
		Haptics.buzz(60, 0.7)


func table(rows_: Array) -> void:
	rows = rows_
	_rows_s = 0.0
	mouse_filter = MOUSE_FILTER_STOP


func _process(dt: float) -> void:
	_t += dt
	if _rows_s >= 0.0:
		_rows_s += dt
	for k: String in _pops:
		_pops[k] += dt
	if match_:
		for k: String in match_.points:
			if int(_was.get(k, 0)) != int(match_.points[k]):
				_was[k] = int(match_.points[k])
				_pops[k] = 0.0
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if not shows_table() or _rows_s < COMES_S or not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		_down = _go.has_point(e.position)
	elif _down and _go.has_point(e.position):
		_down = false
		goes.emit()


# ---------------------------------------------------------------- drawing

func _say(at: Vector2, s: String, px: float, c: Color, how := HORIZONTAL_ALIGNMENT_LEFT, wide := -1.0, bold := false) -> void:
	var f: Font = _bold if bold else _type
	var z := maxi(int(px * size.y), 8)
	while wide > 0.0 and z > 8 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, z).x > wide:
		z -= 1
	draw_string_outline(f, at, s, how, wide, z, maxi(int(z * 0.2), 2), Color(0, 0, 0, 0.6 * c.a))
	draw_string(f, at, s, how, wide, z, c)


func _plate(r: Rect2, c: Color, a: float) -> void:
	var n := minf(r.size.y * 0.24, size.y * 0.016)
	var p := PackedVector2Array([r.position + Vector2(n, 0), Vector2(r.end.x - n, r.position.y), Vector2(r.end.x, r.position.y + n), Vector2(r.end.x, r.end.y - n), r.end - Vector2(n, 0), Vector2(r.position.x + n, r.end.y), Vector2(r.position.x, r.end.y - n), r.position + Vector2(0, n)])
	var inks := PackedColorArray()
	for v in p:
		inks.append(Color(Color(0.10, 0.085, 0.078).lerp(Color(0.022, 0.020, 0.024), (v.y - r.position.y) / r.size.y), 0.82 * a))
	draw_polygon(p, inks)
	p.append(p[0])
	draw_polyline(p, Color(c, a), maxf(size.y * 0.0022, 1.2), true)


func _draw() -> void:
	if match_ == null or night == null or not night.rules.people.has("me") or size.y < 60.0:
		return
	if shows_table():
		_table()
		return
	if night._awake < 0.0 or night.walker.screen.arranging or night.set_page != null or night.big_map != null:
		return
	_friends()
	match match_.mode:
		"kv_deathmatch", "kv_snipers", "kv_duel": _boards()
		"kv_ladder": _ladder()
	var back: float = night.room.back_in("me")
	if back > 0.0 and not match_.over:
		var c := Vector2(size.x * 0.5, size.y * 0.42)
		var r := size.y * 0.060
		draw_circle(c, r, Color(0.02, 0.02, 0.03, 0.7), true, -1.0, true)
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - back / KvMatch.BACK_S), 48, GLOW, size.y * 0.007, true)
		_say(c + Vector2(-r, size.y * 0.030), str(ceili(back)), 0.080, INK, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, true)
	if match_.over:
		var won := match_.won("me")
		_say(Vector2(0, size.y * 0.36), KvSigns.tr_s("Won") if won else KvSigns.tr_s("Lost"), 0.17, Color(1.0, 0.82, 0.46) if won else Color(0.62, 0.72, 0.86), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)


func _pop(k: String) -> float:
	return exp(-5.0 * float(_pops.get(k, 9.0)))


## Two boards, yours always left, and what is needed between them.
func _boards() -> void:
	var h := size.y
	var top: float = SafeArea.current(size).top + h * 0.016
	var c := size.x * 0.5
	var mine: String = match_.teams.me
	var i := 0
	for team: String in [mine, "team1" if mine == "team0" else "team0"]:
		var ink: Color = SIDES[team]
		var s := Vector2(h * 0.150, h * 0.066)
		var r := Rect2(Vector2(c - h * 0.052 - s.x if i == 0 else c + h * 0.052, top), s)
		_plate(r, Color(ink, 0.95), 1.0)
		var n := int(match_.points.get(team, 0))
		var full := clampf(float(n) / match_.to(), 0.0, 1.0)
		var bar := Rect2(r.position + Vector2(h * 0.010, s.y - h * 0.011), Vector2((s.x - h * 0.020), h * 0.0045))
		draw_rect(bar, Color(INK, 0.14))
		draw_rect(Rect2(bar.position + Vector2(bar.size.x * (1.0 - full) if i == 0 else 0.0, 0), Vector2(bar.size.x * full, bar.size.y)), ink)
		var k := _pop(team)
		_say(r.position + Vector2(0, h * 0.049), str(n), 0.056 * (1.0 + 0.35 * k), ink.lerp(Color.WHITE, 0.25 + 0.7 * k), HORIZONTAL_ALIGNMENT_CENTER, s.x, true)
		if i == 0:                           # which one is mine
			var q := Vector2(r.position.x - h * 0.012, r.get_center().y)
			draw_colored_polygon(PackedVector2Array([q + Vector2(h * 0.006, 0), q + Vector2(-h * 0.006, -h * 0.009), q + Vector2(-h * 0.006, h * 0.009)]), ink)
		i += 1
	_say(Vector2(c - h * 0.05, top + h * 0.036), str(match_.to()), 0.034, Color(INK, 0.75), HORIZONTAL_ALIGNMENT_CENTER, h * 0.10, true)
	var left := ceili(match_.left())
	_say(Vector2(c - h * 0.05, top + h * 0.063), "%d:%02d" % [left / 60, left % 60], 0.026, Color(Color(1.0, 0.5, 0.36) if left <= 30 else INK, 0.85), HORIZONTAL_ALIGNMENT_CENTER, h * 0.10)


## Rungs of a ladder that lies on its side: yours burns, the face of who is ahead stands on theirs.
func _ladder() -> void:
	var h := size.y
	var n := KvMatch.LADDER.size()
	var top: float = SafeArea.current(size).top + h * 0.020
	var step := h * 0.040
	var from := size.x * 0.5 - step * (n - 1) * 0.5
	_plate(Rect2(from - h * 0.030, top - h * 0.006, step * (n - 1) + h * 0.060, h * 0.058), Color(0.66, 0.50, 0.28, 0.9), 1.0)
	var y: float = top + h * 0.023
	draw_line(Vector2(from, y), Vector2(from + step * (n - 1), y), Color(INK, 0.20), h * 0.004, true)
	var mine := int(match_.rungs.get("me", 0))
	draw_line(Vector2(from, y), Vector2(from + step * mine, y), GLOW, h * 0.005, true)
	var ahead := match_.leader()
	for i in n:
		var p := Vector2(from + step * i, y)
		draw_circle(p, h * 0.0095, Color(0.03, 0.03, 0.035, 0.95), true, -1.0, true)
		draw_circle(p, h * (0.0070 + 0.008 * _pop("me") * float(i == mine)), GLOW if i <= mine else Color(INK, 0.30), true, -1.0, true)
	var t := KvTakedown.face(KvMatch.LADDER[mini(mine + 1, n - 1)])
	if t:                                    # what comes next
		var s := t.get_size() * h * 0.036 / t.get_size().y
		draw_texture_rect(t, Rect2(Vector2(from + step * minf(mine + 1, n - 1) - s.x * 0.5, top + h * 0.060), s), false, Color(1, 1, 1, 0.85))
	if ahead != "" and ahead != "me" and night.others.has(ahead):
		var f := KvTakedown.face("face_" + str(night._look_of(ahead).who))
		var p := Vector2(from + step * int(match_.rungs[ahead]), y)
		if f:
			draw_circle(p, h * 0.0205, Color(0.45, 0.68, 0.95), true, -1.0, true)
			_round(f, p, h * 0.018, 1.0)


func _round(t: Texture2D, c: Vector2, r: float, a: float) -> void:
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0)
		pts.append(c + d * r)
		uv.append(Vector2(0.5, 0.5) + d * 0.46)
	draw_colored_polygon(pts, Color(1, 1, 1, a), uv, t)


## Over the head of everybody of mine, also behind walls: a small lamp, the name when they're near.
func _friends() -> void:
	var eye := night.walker.eye
	var h := size.y
	for who: String in night.others:
		if not match_.mates("me", who) or night.rules.people[who].state not in ["up", "down"]:
			continue
		var at: Vector3 = night.where(who) + Vector3.UP * (2.05 if night.rules.people[who].state == "up" else 0.9)
		if eye.is_position_behind(at):
			continue
		var p := eye.unproject_position(at)
		if not Rect2(Vector2.ZERO, size).grow(h * 0.1).has_point(p):      # just beside the eye it is far, far away
			continue
		var far := eye.global_position.distance_to(at)
		var down: bool = night.rules.people[who].state == "down"
		var ink: Color = Color(1.0, 0.36, 0.26) if down else SIDES.get(match_.teams.me, Color(0.62, 0.90, 0.55)) if match_.two_sides() else Color(0.62, 0.90, 0.55)
		var a := clampf(1.3 - far / 90.0, 0.35, 1.0) * smoothstep(0.0, 0.10, p.distance_to(size * 0.5) / h)      # never over what you aim at
		var r := h * lerpf(0.011, 0.006, clampf(far / 40.0, 0.0, 1.0)) * (1.0 + (0.35 * sin(_t * 7.0) if down else 0.0))
		draw_colored_polygon(PackedVector2Array([p + Vector2(-r, -r * 1.5), p + Vector2(r, -r * 1.5), p]), Color(ink, a))
		draw_polyline(PackedVector2Array([p + Vector2(-r, -r * 1.5), p + Vector2(r, -r * 1.5), p, p + Vector2(-r, -r * 1.5)]), Color(0, 0, 0, 0.5 * a), 1.0, true)
		if far < 22.0:
			_say(p + Vector2(-h * 0.12, -r * 2.2), night.name_of(who), 0.022, Color(ink.lerp(Color.WHITE, 0.4), a), HORIZONTAL_ALIGNMENT_CENTER, h * 0.24)


# ---------------------------------------------------------------- the table

func _table() -> void:
	var h := size.y
	var a := smoothstep(0.0, COMES_S, _rows_s)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.010, 0.012, 0.018, 0.80 * a))
	var safe := SafeArea.current(size)
	var x: float = safe.left + h * 0.06
	var end: float = size.x - safe.right - h * 0.06
	var me: Array = rows.filter(func(r: Dictionary) -> bool: return r.who == "me")
	var won: bool = not me.is_empty() and me[0].won
	_say(Vector2(x, h * 0.115), KvSigns.tr_s("Won") if won else KvSigns.tr_s("Lost") if match_.fights() else KvSigns.tr_s("Place %d of %d") % [me[0].place if not me.is_empty() else 0, rows.size()], 0.115, Color(Color(1.0, 0.82, 0.46) if won else Color(0.72, 0.80, 0.92), a), HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var two: Array = []
	if match_.two_sides():
		var mine: String = match_.teams.me
		for t: String in [mine, "team1" if mine == "team0" else "team0"]:
			two.append(rows.filter(func(r: Dictionary) -> bool: return r.team == t))
		_say(Vector2(x, h * 0.115), "%d : %d" % [int(match_.points.get(mine, 0)), int(match_.points.get("team1" if mine == "team0" else "team0", 0))], 0.115, Color(INK, a), HORIZONTAL_ALIGNMENT_RIGHT, end - x, true)
	else:
		var most := mini(rows.size(), 20)
		two = [rows.slice(0, ceili(most / 2.0)), rows.slice(ceili(most / 2.0), most)]
		if not me.is_empty() and me[0] not in two[0] and me[0] not in two[1]:
			two[1][-1] = me[0]
	var wide: float = (end - x - h * 0.03) / 2.0
	var tall := minf(h * 0.068, h * 0.66 / maxi(maxi(two[0].size(), two[1].size()), 1))
	for k in 2:
		var left: float = x + k * (wide + h * 0.03)
		var i := 0
		for q: Array in [["people", 0.0], ["fight", 0.62], ["cold", 0.78], ["fire", 0.94]]:
			if i > 0 and not two[k].is_empty():
				KvSigns.draw(self, "watch" if match_.mode == "kv_ladder" and i == 3 else q[0], Vector2(left + wide * q[1], h * 0.165), h * 0.014, Color(GLOW, 0.8 * a))
			i += 1
		for j in two[k].size():
			_row(two[k][j], Rect2(left, h * 0.185 + j * tall, wide, tall - h * 0.008), smoothstep(0.15 + j * 0.05, 0.5 + j * 0.05, _rows_s))
	var s := Vector2(h * 0.40, h * 0.105)
	_go = Rect2(Vector2(end - s.x, h * 0.875 - h * 0.02), s)
	_plate(_go, Color(1.0, 0.72, 0.32), a)
	if _down:
		draw_rect(_go.grow(-h * 0.006), Color(1.0, 0.62, 0.20, 0.35))
	_say(Vector2(_go.position.x, _go.get_center().y + h * 0.022), KvSigns.tr_s("Room"), 0.068, Color(1.0, 0.86, 0.58, a), HORIZONTAL_ALIGNMENT_CENTER, s.x, true)


func _row(r: Dictionary, q: Rect2, a: float) -> void:
	var h := size.y
	var ink: Color = SIDES.get(r.team, Color(0.66, 0.50, 0.28)) if match_.two_sides() else Color(1.0, 0.78, 0.36) if r.won else Color(0.50, 0.44, 0.38)
	_plate(q, Color(ink, 0.95 if r.who == "me" else 0.35), a)
	if r.who == "me":
		draw_rect(q.grow(-h * 0.003), Color(ink, 0.16 * a))
	var y := q.get_center().y + q.size.y * 0.19
	var px := q.size.y / h * 0.58
	_say(Vector2(q.position.x, y), str(r.place), px, Color(INK, 0.7 * a), HORIZONTAL_ALIGNMENT_CENTER, q.size.x * 0.09, true)
	var t := KvTakedown.face("face_" + str(r.get("face", "")))
	if t:
		_round(t, Vector2(q.position.x + q.size.x * 0.125, q.get_center().y), q.size.y * 0.40, a)
	_say(Vector2(q.position.x + q.size.x * 0.18, y), str(r.name), px, Color(Color.WHITE if r.who == "me" else INK, a), HORIZONTAL_ALIGNMENT_LEFT, q.size.x * 0.36)
	for c: Array in [[0.62, str(r.downs)], [0.78, str(r.falls)], [0.94, str(r.rung) if match_.mode == "kv_ladder" else str(r.hurt)]]:
		_say(Vector2(q.position.x + q.size.x * (c[0] - 0.08), y), c[1], px, Color(INK, a), HORIZONTAL_ALIGNMENT_CENTER, q.size.x * 0.16, true)
