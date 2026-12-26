class_name KvTakedown
extends Control
## Who felled whom (chapter 67, D-1902): everybody has a lantern, and the flame of who falls passes to who felled them.
## Small, for everybody: two lanterns on one wire, the flame runs along it, what it was done with hangs below. Large, your own:
## the flame leaps out of their lantern, draws what was in your hand and settles beside the others of tonight.

const STAYS := 5.0                       ## s of a strip
const BIG_S := 1.8
const MOST := 3
const FLAMES := 10                       ## more than that is said as a number
const BRASS := Color(0.78, 0.58, 0.30)
const GONE := Color(0.24, 0.34, 0.46)    ## a face without its lamp
const SIGNS := {"fist": "fight", "cold": "storm_", "sea": "storm_", "wreck": "storm_", "pale": "storm_", "": "storm_"}
## a style: the colour of the light that goes over. A Living gun brings its own way (KvGunLook.flame, K-51).
const PLAIN := {"spark": Color(1.0, 0.72, 0.32)}
const LEAVES := 0.22                     ## s until the flame leaves the lantern
const RUNS := 0.50                       ## s it is on its way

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


static var worn := {}                    ## gun → what yours wears (KvPurse.worn): set by the night


## The gun as it looks in your own hands: a Living one has its own outline.
static func own_face(kind: String) -> Texture2D:
	var l := KvWakings.read(str(worn.get(kind, "")))
	return KvGunLook.sign(l.kind) if l else face(kind)


static func style(look: String) -> Dictionary:
	var l := KvWakings.read(look)
	if l.is_empty() or "flame" not in l.powers:
		return PLAIN
	return {"spark": Color(str(KvLiving.KINDS[l.kind].designs[l.design].light_c)), "living": l.kind, "design": l.design}


func _draw() -> void:
	if shows[0]:
		for i in rows.size():
			_strip(rows[i], i)
	if shows[1] and big:
		_large(big)


## The card it stands on: like a ferry ticket, dark, with a bite in each short side, brass round it and a thin line within.
func _card(r: Rect2, a: float, warm: bool) -> void:
	var n := r.size.y * 0.13
	var pts := PackedVector2Array()
	for c: Array in [[r.position + Vector2(n, n), PI], [Vector2(r.end.x - n, r.position.y + n), -PI / 2.0], [Vector2(r.end.x, r.get_center().y), INF], [r.end - Vector2(n, n), 0.0], [Vector2(r.position.x + n, r.end.y - n), PI / 2.0], [Vector2(r.position.x, r.get_center().y), -INF]]:
		if is_inf(c[1]):
			for i in 9:
				pts.append(c[0] + Vector2.from_angle((-PI / 2.0 - PI * i / 8.0) if c[1] > 0.0 else (PI / 2.0 - PI * i / 8.0)) * n * 0.9)
		else:
			for i in 6:
				pts.append(c[0] + Vector2.from_angle(c[1] + PI / 2.0 * i / 5.0) * n)
	var inks := PackedColorArray()
	for p: Vector2 in pts:
		var y := (p.y - r.position.y) / r.size.y
		inks.append(Color((Color(0.150, 0.082, 0.040) if warm else Color(0.085, 0.078, 0.080)).lerp(Color(0.026, 0.022, 0.024), y), 0.86 * a))
	draw_polygon(pts, inks)
	pts.append(pts[0])
	draw_polyline(pts, Color(Color(1.0, 0.70, 0.30) if warm else Color(0.62, 0.48, 0.29), a), maxf(r.size.y * 0.028, 1.2), true)
	var in_ := r.grow(-r.size.y * 0.085)
	for y: float in [in_.position.y, in_.end.y]:
		draw_line(Vector2(in_.position.x + n * 1.2, y), Vector2(in_.end.x - n * 1.2, y), Color(0.95, 0.78, 0.50, 0.28 * a), 1.0, true)


## How far the flame is: 0 still in its lantern … 1 there.
func _gone(e: Dictionary) -> float:
	if not e.out:
		return 0.0
	return smoothstep(LEAVES, LEAVES + RUNS, e.s) if not calm else smoothstep(0.1, 0.5, e.s)


## A wire that hangs between two points; `k`: how far along.
func _on_wire(a: Vector2, b: Vector2, sag: float, k: float) -> Vector2:
	return a.lerp(b, k) + Vector2(0, sag * 4.0 * k * (1.0 - k))


func _strip(e: Dictionary, i: int) -> void:
	var a: float = smoothstep(0.0, 0.16, e.s) * smoothstep(STAYS, STAYS - 0.6, e.s) * float(shine[0])
	var h := row
	var st := style(str(e.get("look", "")))
	var plate := Rect2(feed.position + Vector2(0.0 if calm else -h * 0.7 * (1.0 - ease(clampf(e.s / 0.2, 0.0, 1.0), 0.3)), i * h * 1.30), Vector2(feed.size.x, h * 1.22))
	var top := plate.position.y + h * 0.13
	var near := Vector2(plate.position.x + h * 0.62, top)
	var far := Vector2(plate.end.x - h * 0.62, top)
	var sag := h * 0.16
	var k := _gone(e)
	var alone: bool = str(e.face_by) == ""
	var warm: bool = e.mine or e.get("ours", false)
	_card(plate, a, warm)
	var wire := PackedVector2Array()
	for q in 17:
		wire.append(_on_wire(near - Vector2(h * 0.4, 0), far + Vector2(h * 0.4, 0), sag, q / 16.0))
	draw_polyline(wire, Color(0, 0, 0, 0.5 * a), maxf(h * 0.09, 2.0), true)
	draw_polyline(wire, Color(Color(1.0, 0.78, 0.42) if warm else Color(0.62, 0.55, 0.46), a), maxf(h * 0.035, 1.0), true)
	var swing: float = 0.0 if calm else 0.30 * sin(e.s * 9.0) * exp(-1.5 * e.s)
	if alone:
		KvSigns.draw(self, SIGNS.get(str(e.with), "storm_"), near + Vector2(0, h * 0.52), h * 0.36, Color(0.66, 0.80, 0.96, a))
	else:
		var flare := 0.0 if calm else exp(-5.0 * maxf(e.s - LEAVES - RUNS, 0.0)) * float(k >= 1.0)
		_lantern(near, h, e.face_by, 1.0 + 0.7 * flare, a, swing * 0.25, false)
	_lantern(far, h, e.face, 1.0 - k if e.out else 0.45, a, swing, e.head)
	var mid := _on_wire(near, far, sag, 0.5)
	if not alone:
		var y := mid.y + h * 0.34
		draw_line(mid, Vector2(mid.x, y - h * 0.10), Color(0.62, 0.55, 0.46, a), maxf(h * 0.03, 1.0), true)
		_thing(e, Vector2(mid.x, y), h * 0.66, 1.0, Color(0.97, 0.94, 0.86, (1.0 if e.out else 0.6) * a))
	if k > 0.0 and k < 1.0 and not calm:
		if alone:                                # nobody gets it: the wind blows it out
			_flame(far + Vector2(-h * 0.5 * k, h * 0.3 - h * 0.5 * k), h * 0.13 * (1.0 - k), a * (1.0 - k), st)
		elif st.has("living"):               # its own way over
			KvGunLook.flame(st.living, self, far + Vector2(0, h * 0.35), near + Vector2(0, h * 0.35), k, a, st.design)
		else:
			for q in 9:                          # it runs along the wire, its trail behind it
				var back := clampf(k - q * 0.022, 0.0, 1.0)
				draw_circle(_on_wire(far, near, sag, back), h * 0.10 * (1.0 - q / 9.0), Color(st.spark, 0.7 * a * (1.0 - q / 9.0)), true, -1.0, true)
			_flame(_on_wire(far, near, sag, k) - Vector2(0, h * 0.06), h * 0.15, a, st)
	var z := int(h * 0.34)
	var left := near.x + h * 0.46
	var wide := far.x - near.x - h * 0.92
	_say(Vector2(left, top + h * 0.98), str(e.name_by), HORIZONTAL_ALIGNMENT_LEFT, wide * 0.5, z, Color(0.97, 0.94, 0.86, a))
	_say(Vector2(left + (0.0 if alone else wide * 0.5), top + h * 0.98), str(e.name), HORIZONTAL_ALIGNMENT_RIGHT, wide * (1.0 if alone else 0.5), z, Color(0.97, 0.94, 0.86, a))


## The large one, without a board or a frame: their lantern, the flame's way through the air, your row of small flames.
func _large(e: Dictionary) -> void:
	var a: float = smoothstep(0.0, 0.10, e.s) * smoothstep(BIG_S, BIG_S - 0.35, e.s) * float(shine[1])
	var st := style(str(e.get("look", "")))
	var h := tall
	var k := _gone(e)
	_card(Rect2(at - Vector2(h * 1.98, h * 0.86), Vector2(h * 4.05, h * 1.72)), a, true)
	var lamp := at + Vector2(h * 1.32, -h * 0.74)
	var swing: float = 0.0 if calm else 0.34 * sin(e.s * 7.0 + 0.6) * exp(-1.3 * e.s)
	draw_line(lamp - Vector2(0, h * 0.10), lamp, Color(0.62, 0.55, 0.46, a), maxf(h * 0.02, 1.0), true)
	_lantern(lamp, h * 1.12, e.face, 1.0 - smoothstep(0.0, 0.35, k) if e.out else 0.45, a, swing, e.head)
	var gun := at + Vector2(-h * 0.35, -h * 0.02)
	var wide := h * 0.80 * 3.0
	# the flame draws it from the muzzle back to your hand: it comes from there
	var there := smoothstep(0.15, 0.85, k) if e.out else 1.0
	_thing(e, gun + Vector2(0, h * 0.03), h * 1.04, there, Color(0, 0, 0, 0.45 * a), true)
	_thing(e, gun, h, there, Color(1.0, 0.95, 0.86, (1.0 if e.out else 0.45) * a), true)
	var y := at.y + h * 0.46
	var many := mini(mine, FLAMES + 1)
	var seat := at + Vector2(-h * 0.35 + (many - 1) * h * 0.10, h * 0.46)
	if k > 0.0 and k < 1.0 and not calm and st.has("living"):
		KvGunLook.flame(st.living, self, lamp + Vector2(0, h * 0.45), seat, k, a, st.design)
	elif k > 0.0 and k < 1.0 and not calm:
		for q in 12:
			var b := clampf(k - q * 0.018, 0.0, 1.0)
			draw_circle(_leap(lamp + Vector2(0, h * 0.5), gun, wide, seat, b), h * 0.085 * (1.0 - q / 12.0), Color(st.spark, 0.75 * a * (1.0 - q / 12.0)), true, -1.0, true)
		_flame(_leap(lamp + Vector2(0, h * 0.5), gun, wide, seat, k), h * 0.13, a, st)
	var z := int(h * 0.20)
	_say(Vector2(lamp.x - h * 1.2, lamp.y + h * 1.12 + z), str(e.name), HORIZONTAL_ALIGNMENT_CENTER, h * 2.4, z, Color(1.0, 0.95, 0.86, a))
	if mine > FLAMES:
		_flame(Vector2(gun.x - h * 0.16, y), h * 0.10, a, st)
		_say(Vector2(gun.x, y + z * 0.35), str(mine), HORIZONTAL_ALIGNMENT_LEFT, h, z, Color(1.0, 0.86, 0.60, a))
	else:
		for i in mine:
			var fresh: bool = i == mine - 1 and e.out
			var up := smoothstep(0.92, 1.0, k) if fresh else 1.0
			_flame(Vector2(gun.x + (i - (mine - 1) / 2.0) * h * 0.20, y), h * 0.08 * (1.0 + (0.9 * exp(-6.0 * maxf(e.s - LEAVES - RUNS, 0.0)) if fresh and not calm else 0.0)), a * up, st)


## Out of the lantern, along the gun, down to the others.
func _leap(from: Vector2, gun: Vector2, wide: float, seat: Vector2, k: float) -> Vector2:
	if k < 0.15:
		return from.lerp(gun + Vector2(wide * 0.5, 0), smoothstep(0.0, 0.15, k)) - Vector2(0, tall * 0.25 * sin(PI * k / 0.15))
	if k < 0.85:
		return gun + Vector2(wide * (0.5 - smoothstep(0.15, 0.85, k)), 0)
	return (gun - Vector2(wide * 0.5, 0)).lerp(seat, smoothstep(0.85, 1.0, k))


## A lantern that hangs at `p`, `h` high, a face in its glass. `lamp`: 1 burns … 0 dark; more than 1: it flares.
func _lantern(p: Vector2, h: float, who: String, lamp: float, a: float, swing: float, cracked: bool) -> void:
	var lit := clampf(lamp, 0.0, 1.0)
	var metal := Color(BRASS.lerp(Color(0.24, 0.29, 0.34), 1.0 - lit), a)
	var r := Vector2(h * 0.35, h * 0.38)
	var c := Vector2(0, h * 0.55)
	draw_set_transform(p, swing)
	for q in 4:                              # its light on the wet air
		draw_circle(c, h * (0.44 + 0.11 * q) * (0.8 + 0.2 * lamp), Color(1.0, 0.62, 0.24, 0.10 * a * lamp), true, -1.0, true)
	draw_arc(Vector2(0, h * 0.08), h * 0.08, 0, TAU, 14, metal, maxf(h * 0.035, 1.0), true)
	draw_colored_polygon(PackedVector2Array([Vector2(-h * 0.10, h * 0.12), Vector2(h * 0.10, h * 0.12), Vector2(h * 0.27, h * 0.22), Vector2(-h * 0.27, h * 0.22)]), metal)
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in 32:                             # glass with a belly: between a circle and a box
		var d := Vector2.from_angle(TAU * i / 32.0)
		var g := Vector2(signf(d.x) * pow(absf(d.x), 0.72), signf(d.y) * pow(absf(d.y), 0.72))
		pts.append(c + g * r)
		uv.append(Vector2(0.5, 0.5) + g * 0.46)
	draw_colored_polygon(pts, Color(Color(0.20, 0.12, 0.05).lerp(Color(0.03, 0.05, 0.08), 1.0 - lit), 0.94 * a))
	var t := face("face_" + who)
	if t:
		draw_polygon(pts, PackedColorArray([Color(GONE.lerp(Color(1.15, 1.02, 0.86) * (0.85 + 0.15 * lamp), lit), a)]), uv, t)
	pts.append(pts[0])
	draw_polyline(pts, metal, maxf(h * 0.04, 1.0), true)
	if cracked:
		for q: Array in [[Vector2(-0.05, -0.1), Vector2(0.9, -0.55)], [Vector2(-0.05, -0.1), Vector2(-0.85, -0.45)], [Vector2(-0.05, -0.1), Vector2(-0.35, 0.9)], [Vector2(-0.05, -0.1), Vector2(0.75, 0.6)]]:
			var bend: Vector2 = (q[0] + q[1]) * 0.5 + Vector2(q[1].y, -q[1].x) * 0.16
			draw_polyline(PackedVector2Array([c + q[0] * r, c + bend * r, c + q[1] * r]), Color(0.92, 0.97, 1.0, 0.55 * a), maxf(h * 0.010, 0.7), true)
	draw_rect(Rect2(-h * 0.25, h * 0.91, h * 0.50, h * 0.075), metal)
	draw_set_transform(Vector2.ZERO)


## What was in the hand, seen from the side, its muzzle to the right. `drawn`: how much of it is there already.
func _thing(e: Dictionary, p: Vector2, size_: float, drawn: float, c: Color, back := false) -> void:
	var with := str(e.with)
	if with == "fist":
		KvSigns.draw(self, "fight", p, size_ * 0.40, Color(c, c.a * drawn))
		return
	var l := KvWakings.read(str(e.get("look", "")))
	var t := KvGunLook.sign(l.kind) if l else face(with)
	if t == null:
		KvSigns.draw(self, with + "_", p, size_ * 0.40, Color(c, c.a * drawn))
		return
	var s := Vector2(3.0, 1.0 if l.is_empty() else 0.94) * size_ * 0.80
	var r := Rect2(p - s / 2, s)
	var skip := 1.0 - drawn if back else 0.0     # from its muzzle backwards
	var all := t.get_size()
	draw_texture_rect_region(t, Rect2(r.position + Vector2(s.x * skip, 0), Vector2(s.x * drawn, s.y)), Rect2(Vector2(all.x * skip, 0), Vector2(all.x * drawn, all.y)), c)


func _flame(p: Vector2, r: float, a: float, st: Dictionary) -> void:
	if r < 3.0:                              # a dot has no shape
		draw_circle(p, maxf(r, 0.0), Color(st.spark, a), true, -1.0, true)
		return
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
