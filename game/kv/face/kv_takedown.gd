class_name KvTakedown
extends Control
## Who felled whom (chapter 67, D-1896). For everybody, small: two faces and between them the outline of what was in the hand,
## pointing at who fell; the lamp on that face goes out. For your own, large: a spark draws the gun, the face behind it goes
## out, and one small flame burns for each one tonight. A Living gun from its fourth waking on brings a style of its own.

const STAYS := 5.0                       ## s of a strip
const BIG_S := 1.8
const MOST := 3
const FLAMES := 10                       ## more than that is said as a number
const WOOD := Color(0.055, 0.042, 0.032)
const BRASS := Color(0.78, 0.58, 0.30)
const GONE := Color(0.24, 0.34, 0.46)    ## a face without its lamp
const SIGNS := {"fist": "fight", "cold": "storm_", "sea": "storm_", "wreck": "storm_", "pale": "storm_", "": "storm_"}
## a style: colour of the wood, its ends, the spark; "draws": how the outline comes
const PLAIN := {"wood": WOOD, "edge": BRASS, "spark": Color(1.0, 0.78, 0.42), "draws": "spark"}

static var _pics := {}
var _type: Font = load("res://game/ui/type/Khand-Medium.ttf")

var rows := []                           ## [{who, by, with, head, mine, out, s, …}] the newest first
var big := {}                            ## the large one now
var mine := 0                            ## how many tonight
var feed := Rect2()                      ## where the strips lie, and how high one is: set by KvScreen
var row := 24.0
var at := Vector2.ZERO                   ## the middle of the large one
var tall := 60.0                         ## its height
var shine := [1.0, 1.0]
var shows := [true, true]                ## strips, large one
var names := true
var calm := false                        ## reduced motion


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## {who, by, with, head, out, mine, ours, face, face_by, name, name_by, look}. Down first and gone later is one strip.
func add(e: Dictionary) -> void:
	if e.out and e.mine:
		mine += 1
	for r: Dictionary in rows:
		if r.who == e.who and r.by == e.by and not r.out:
			r.out = e.out
			r.s = minf(r.s, 0.6)
			if big and big.who == e.who and e.out:
				big.out = true
				big.s = minf(big.s, BIG_S * 0.45)
			elif e.mine and e.out:
				big = r.duplicate()
				big.s = 0.0
			return
	e.s = 0.0
	rows.push_front(e)
	while rows.size() > MOST:                # yours stays longest, then your team's, then the newest
		var worst := rows.size() - 1
		for i in range(rows.size() - 1, 0, -1):
			if not rows[i].mine and not rows[i].get("ours", false):
				worst = i
				break
		rows.remove_at(worst)
	if e.mine:
		big = e.duplicate()
	queue_redraw()


func _process(dt: float) -> void:
	if rows.is_empty() and big.is_empty():
		return
	for r: Dictionary in rows:
		r.s += dt
	rows = rows.filter(func(r: Dictionary) -> bool: return r.s < STAYS)
	if big:
		big.s += dt
		if big.s > BIG_S:
			big = {}
	queue_redraw()


static func face(who: String) -> Texture2D:
	if not _pics.has(who):
		var f: String = "res://game/ui/takedown/" + who + ".webp"
		_pics[who] = load(f) if ResourceLoader.exists(f) else null
	return _pics[who]


static func style(look: String) -> Dictionary:
	return PLAIN if look == "" else PLAIN    # KvGunLook brings the others (K-51)


func _draw() -> void:
	if shows[0]:
		for i in rows.size():
			_strip(rows[i], i)
	if shows[1] and big:
		_large(big)


## A band that melts into the picture to its right: [share of the width, how much is left] from point to point.
func _band(r: Rect2, c: Color, stops: Array) -> void:
	for i in stops.size() - 1:
		var x0: float = r.position.x + r.size.x * float(stops[i][0])
		var x1: float = r.position.x + r.size.x * float(stops[i + 1][0])
		var a := Color(c, c.a * float(stops[i][1]))
		var b := Color(c, c.a * float(stops[i + 1][1]))
		draw_polygon(PackedVector2Array([Vector2(x0, r.position.y), Vector2(x1, r.position.y), Vector2(x1, r.end.y), Vector2(x0, r.end.y)]), PackedColorArray([a, b, b, a]))


## Dark wood between two rails, clearest where the faces are.
func _wood(r: Rect2, st: Dictionary, a: float, warm: bool) -> void:
	var h := r.size.y
	var in_ := [[0.0, 0.0], [0.10, 1.0], [0.36, 0.62], [0.64, 0.62], [0.90, 1.0], [1.0, 0.0]]
	_band(r, Color(st.wood, 0.80 * a), in_)
	if warm:
		_band(r, Color(1.0, 0.58, 0.20, 0.20 * a), in_)
	for y: float in [r.position.y, r.end.y - maxf(h * 0.04, 1.0)]:
		_band(Rect2(r.position.x, y, r.size.x, maxf(h * 0.04, 1.0)), Color(Color(1.0, 0.74, 0.36) if warm else st.edge, (0.95 if warm else 0.55) * a), [[0.0, 0.0], [0.14, 1.0], [0.5, 0.25], [0.86, 1.0], [1.0, 0.0]])


func _strip(e: Dictionary, i: int) -> void:
	var a: float = smoothstep(0.0, 0.18, e.s) * smoothstep(STAYS, STAYS - 0.6, e.s) * float(shine[0])
	var h := row
	var slide := 0.0 if calm else (1.0 - ease(clampf(e.s / 0.22, 0.0, 1.0), 0.3)) * h
	var r := Rect2(feed.position + Vector2(-slide, i * h * 1.16), Vector2(feed.size.x, h))
	var st := style(str(e.get("look", "")))
	_wood(r, st, a, e.mine or e.get("ours", false))
	var lamp := 1.0 - smoothstep(0.15, 0.65, e.s)
	var f := h * 0.92
	var y := r.get_center().y
	var left := r.position.x + h * 0.16
	if str(e.face_by) != "":
		_face(Vector2(left + f / 2, y), f / 2, e.face_by, 1.0, a)
	else:
		KvSigns.draw(self, SIGNS.get(str(e.with), "storm_"), Vector2(left + f / 2, y), f * 0.40, Color(0.62, 0.76, 0.92, a))
	_face(Vector2(r.end.x - h * 0.16 - f / 2, y), f / 2, e.face, lamp if e.out else maxf(lamp, 0.45), a)
	var room := r.size.x - 2.0 * (f + h * 0.24)
	var z := int(h * 0.36)
	var mid := r.get_center().x
	if str(e.face_by) != "":
		_thing(e, Vector2(mid, y - h * 0.10), h * 0.70, 1.0, Color(0.96, 0.93, 0.85, (1.0 if e.out else 0.55) * a))
	if e.head:
		_spark(Vector2(mid + h * 0.85, y - h * 0.10), h * 0.20, Color(1.0, 0.72, 0.34, a))
	for q: Array in [[e.name_by, HORIZONTAL_ALIGNMENT_LEFT], [e.name, HORIZONTAL_ALIGNMENT_RIGHT]]:
		_say(Vector2(mid - room / 2, r.end.y - h * 0.10), str(q[0]), q[1], room * (0.5 if e.face_by != "" else 1.0) if q[1] == HORIZONTAL_ALIGNMENT_LEFT else room, z, Color(0.96, 0.93, 0.85, 0.95 * a))


func drawn_(e: Dictionary) -> float:
	return 1.0 if calm else clampf(e.s / 0.34, 0.0, 1.0)


func _large(e: Dictionary) -> void:
	var a: float = smoothstep(0.0, 0.10, e.s) * smoothstep(BIG_S, BIG_S - 0.35, e.s) * float(shine[1])
	var st := style(str(e.get("look", "")))
	var h := tall
	var come := 1.0 if calm else 1.0 + 0.16 * (1.0 - ease(clampf(e.s / 0.16, 0.0, 1.0), 0.25))
	var w := h * 4.4
	draw_set_transform(at, 0.0, Vector2(come, come))
	_band(Rect2(-w / 2, -h * 0.36, w, h * 0.72), Color(st.wood, 0.72 * a), [[0.0, 0.0], [0.24, 1.0], [0.76, 1.0], [1.0, 0.0]])
	for y: float in [-0.36, 0.34]:
		_band(Rect2(-w / 2, h * y, w, maxf(h * 0.022, 1.0)), Color(st.edge, a), [[0.0, 0.0], [0.5, 1.0], [1.0, 0.0]])
	_band(Rect2(-w / 2, -h * 0.34, w * drawn_(e), h * 0.68), Color(st.spark, 0.30 * a * (1.0 - smoothstep(0.30, 0.8, e.s))), [[0.0, 0.0], [0.7, 0.2], [1.0, 1.0]])
	var lamp := 1.0 - smoothstep(0.42, 0.95, e.s)
	_face(Vector2(w * 0.27, 0), h * 0.42, e.face, lamp if e.out else maxf(lamp, 0.4), a)
	var drawn := drawn_(e)
	var gun := Vector2(-w * 0.10, -h * 0.01)
	_thing(e, gun, h * 0.98, drawn, Color(1.0, 0.95, 0.86, (1.0 if e.out else 0.6) * a))
	if drawn < 1.0:
		_spark(gun + Vector2((drawn - 0.5) * h * 2.3, 0), h * 0.16, Color(st.spark, a))
	elif e.head:
		_spark(gun + Vector2(h * 1.2, -h * 0.08), h * 0.20 * (1.0 + 0.5 * exp(-6.0 * (e.s - 0.34))), Color(1.0, 0.72, 0.34, a))
	var z := int(h * 0.20)
	_say(Vector2(-w / 2, h * 0.34 + z * 1.25), str(e.name), HORIZONTAL_ALIGNMENT_CENTER, w, z, Color(1.0, 0.95, 0.86, a))
	var y := -h * 0.50
	if mine > FLAMES:
		_flame(Vector2(-h * 0.16, y), h * 0.09, a, st)
		_say(Vector2(-h * 0.02, y + z * 0.35), str(mine), HORIZONTAL_ALIGNMENT_LEFT, h, z, Color(1.0, 0.86, 0.60, a))
	else:
		for i in mine:
			var fresh: bool = i == mine - 1 and e.out
			_flame(Vector2((i - (mine - 1) / 2.0) * h * 0.19, y), h * 0.075 * (1.0 + (0.9 * exp(-7.0 * maxf(e.s - 0.4, 0.0)) if fresh and not calm else 0.0)), a * (smoothstep(0.35, 0.5, e.s) if fresh else 1.0), st)
	draw_set_transform(Vector2.ZERO)


## A round face; `lamp`: 1 in warm light … 0 blue and dark.
func _face(p: Vector2, r: float, who: String, lamp: float, a: float) -> void:
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 28:
		var d := Vector2.from_angle(TAU * i / 28.0)
		pts.append(p + d * r)
		uv.append(Vector2(0.5, 0.5) + d * 0.5)
	draw_circle(p, r, Color(Color(0.16, 0.11, 0.07).lerp(Color(0.05, 0.07, 0.10), 1.0 - lamp), 0.9 * a), true, -1.0, true)
	var t := face("face_" + who)
	if t:
		draw_polygon(pts, PackedColorArray([Color(GONE.lerp(Color(1.12, 1.02, 0.90), lamp), a)]), uv, t)
	draw_arc(p, r, 0, TAU, 40, Color(BRASS.lerp(Color(0.30, 0.38, 0.46), 1.0 - lamp), 0.9 * a), maxf(r * 0.07, 1.0), true)


## What was in the hand, seen from the side, its muzzle to the right. `drawn`: how much of it is there already.
func _thing(e: Dictionary, p: Vector2, size_: float, drawn: float, c: Color) -> void:
	var with := str(e.with)
	if with == "fist":
		KvSigns.draw(self, "fight", p, size_ * 0.40, Color(c, c.a * drawn))
		return
	var t := face(with)
	if t == null:
		return
	var s := Vector2(3.0, 1.0) * size_ * 0.80
	var r := Rect2(p - s / 2, s)
	draw_texture_rect_region(t, Rect2(r.position, Vector2(s.x * drawn, s.y)), Rect2(Vector2.ZERO, Vector2(t.get_size().x * drawn, t.get_size().y)), c)


func _spark(p: Vector2, r: float, c: Color) -> void:
	for i in 4:
		var d := Vector2.from_angle(PI / 4.0 * i + 0.2)
		var long := r * (1.0 if i % 2 == 0 else 0.55)
		draw_line(p - d * long, p + d * long, Color(c, 0.75 * c.a), maxf(r * 0.10, 1.0), true)
	draw_circle(p, r * 0.24, Color(1, 1, 0.92, c.a), true, -1.0, true)


func _flame(p: Vector2, r: float, a: float, st: Dictionary) -> void:
	var out := PackedVector2Array()
	for i in 18:
		var u := i / 18.0 * TAU
		var y := -cos(u)
		out.append(p + Vector2(sin(u) * r * 0.62 * (1.0 if y > 0.0 else 1.0 + y * 0.92), y * r * (1.0 if y > 0.0 else 1.55)))
	draw_colored_polygon(out, Color(st.spark, 0.95 * a))
	draw_circle(p + Vector2(0, r * 0.25), r * 0.34, Color(1.0, 0.97, 0.84, a), true, -1.0, true)


func _say(p: Vector2, words: String, how: HorizontalAlignment, wide: float, z: int, c: Color) -> void:
	if not names or z < 5 or words == "":
		return
	draw_string_outline(_type, p, words, how, wide, z, maxi(int(z * 0.28), 2), Color(0, 0, 0, 0.75 * c.a))
	draw_string(_type, p, words, how, wide, z, c)
