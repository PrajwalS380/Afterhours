class_name KvBag
extends Control
## What you carry (chapter 68). No list and no boxes: an oilcloth roll that opens over the lower part of the picture, and
## everything lies in its own sewn pocket as it is. Out of the cloth is down on the ground, from the wet stones above it into
## the cloth is yours; a touch on a gun takes it or puts it away, a finger that stays on a bandage ties it. The night goes on.

signal asks(what: String, o: Dictionary)

const OPENS_S := 0.22
const COAT := Rect2(0.020, 0.06, 0.150, 0.88)
const GUNS := [Rect2(0.188, 0.06, 0.375, 0.275), Rect2(0.188, 0.365, 0.375, 0.275)]
const ROUNDS := [Rect2(0.575, 0.06, 0.405, 0.275), Rect2(0.575, 0.365, 0.405, 0.275)]
const POCKETS := ["wrap", "kit", "tea", "boom", "fog"]
const NARROW := 0.1500
const MOST_NEAR := 5
const INK := Color(0.96, 0.93, 0.85)
const GLOW := Color(1.0, 0.72, 0.32)
const BRASS := Color(0.78, 0.58, 0.30)

static var _pics := {}

var open := false: set = _set_open
var has := {}                            ## {slots, hand, pockets, coat, near, helps}: filled by whoever owns the night
var runs := false                        ## at a run nobody ties a bandage
var ready_one := ""                      ## the tin or jar the sign throws, when you have both
var cloth := Rect2()                     ## where it lies when it's open: set by KvScreen
var shine := 1.0
var calm := false
var _type: Font = load("res://game/ui/type/Khand-Medium.ttf")
var _k := 0.0                            ## how far it's unrolled
var _finger := -1
var _from := ""                          ## what that finger holds: "0", "1" (the strap), "coat", a KvSupplies kind, "near/2", "" nothing
var _piece := {}
var _at := Vector2.ZERO
var _was := Vector2.ZERO
var _mends := 0.0
var _heals := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _set_open(on: bool) -> void:
	if on != open:
		open = on
		_let_go()
		queue_redraw()


func _process(dt: float) -> void:
	var to := 1.0 if open else 0.0
	if _k != to:
		_k = to if calm else move_toward(_k, to, dt / OPENS_S)
		queue_redraw()                       # also the last time, when it has just gone
	if _heals != "":
		_mends += dt
		if runs or _heals not in has.get("helps", []):
			mend("")
		elif _mends >= float(KvSupplies.KINDS[_heals].takes):
			asks.emit("mend/do/" + _heals, {})
			mend("")
	if _k > 0.0 or open:
		queue_redraw()


## A finger stays on it, here or on the sign beside the roll. "" = it's gone.
func mend(kind: String) -> void:
	_heals = kind if kind in has.get("helps", []) and not runs else ""
	_mends = 0.0
	if _heals != "":
		asks.emit("mend/on", {})


func mending() -> float:
	return 0.0 if _heals == "" else clampf(_mends / float(KvSupplies.KINDS[_heals].takes), 0.0, 1.0)


func slot(i: int) -> Dictionary:
	return has.get("slots", [{}, {}])[i]


func many(kind: String) -> int:
	return int(has.get("pockets", {}).get(kind, 0))


## What the sign beside the roll offers: the medkit when it's bad, tea when only the cold is.
func best_help() -> String:
	var h: Array = has.get("helps", [])
	if _heals != "":
		return _heals
	for k: String in ["wrap", "kit", "tea"]:
		if k in h:
			return k
	return ""


func thrown() -> String:
	if many(ready_one) > 0 and KvSupplies.throws(ready_one):
		return ready_one
	return "boom" if many("boom") > 0 else "fog" if many("fog") > 0 else ""


static func sign_of(kind: String) -> String:
	return "bandage" if kind == "wrap" else kind + "_"


func _let_go() -> void:
	_finger = -1
	_from = ""
	_piece = {}
	mend("")


func _pocket_at(i: int) -> Rect2:
	return Rect2(0.188 + i * 0.1605, 0.67, NARROW, 0.27)


func _r(q: Rect2) -> Rect2:
	return Rect2(cloth.position + q.position * cloth.size, q.size * cloth.size)


func near_at(i: int) -> Rect2:
	var s := cloth.size.y * 0.30
	var n := mini(has.get("near", []).size(), MOST_NEAR)
	return Rect2(cloth.get_center().x + (i - n / 2.0) * s * 1.95, cloth.position.y - s * 1.12, s * 1.85, s)


func _under(p: Vector2) -> String:
	if _r(COAT).has_point(p):
		return "coat"
	for i in 2:
		if _r(GUNS[i]).merge(_r(ROUNDS[i])).has_point(p):
			return str(i)
	for i in POCKETS.size():
		if _r(_pocket_at(i)).has_point(p):
			return POCKETS[i]
	for i in mini(has.get("near", []).size(), MOST_NEAR):
		if near_at(i).has_point(p):
			return "near/%d" % i
	return ""


func _full(what: String) -> bool:
	if what in ["0", "1"]:
		return not slot(int(what)).is_empty()
	return str(has.get("coat", "")) != "" if what == "coat" else true if what.begins_with("near/") else many(what) > 0


## True: this finger is the roll's.
func finger_down(i: int, p: Vector2) -> bool:
	if not open:
		return false
	var what := _under(p)
	if what == "" and not cloth.has_point(p):
		return false
	if _finger >= 0:
		return true
	_finger = i
	_at = p
	_was = p
	_from = what if what != "" and _full(what) else ""
	if _from.begins_with("near/"):
		_piece = has.near[int(_from.get_slice("/", 1))]
	elif POCKETS.has(_from) and not KvSupplies.throws(_from):
		mend(_from)
	return true


func finger_move(i: int, p: Vector2) -> bool:
	if i != _finger:
		return false
	_at = p
	if _heals != "" and p.distance_to(_was) > cloth.size.y * 0.25:
		mend("")
	return true


func finger_up(i: int, p: Vector2, broken := false) -> bool:
	if i != _finger:
		return false
	var from := _from
	var o := _piece
	var tap := p.distance_to(_was) < cloth.size.y * 0.09
	_let_go()
	if broken or from == "":
		return true
	if from.begins_with("near/"):
		if tap or cloth.has_point(p):
			asks.emit("take", o)
	elif POCKETS.has(from):
		if KvSupplies.throws(from):
			ready_one = from
	elif tap:
		if from != "coat":
			asks.emit("slot/" + from, {})
	elif not cloth.has_point(p):
		asks.emit("lay/" + from, {})
	return true


static func picture(kind: String) -> Texture2D:
	if not _pics.has(kind):
		var f := "res://game/ui/home/things/%s.webp" % ("bag_" + kind if KvSupplies.KINDS.has(kind) else "arm_" + kind if KvArms.KINDS.has(kind) else kind)
		_pics[kind] = load(f) if ResourceLoader.exists(f) else null
	return _pics[kind]


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	if _k <= 0.0:
		return
	var a := shine * smoothstep(0.0, 0.3, _k)
	var h := cloth.size.y
	var end := cloth.position.y + h * ease(_k, 0.45)
	if end - cloth.position.y < h * 0.03:    # still rolled: no sheet to draw
		return
	var pts := PackedVector2Array()
	var inks := PackedColorArray()
	for i in 25:                             # cloth is never quite straight
		var x := i / 24.0
		pts.append(Vector2(cloth.position.x + x * cloth.size.x, cloth.position.y + h * 0.006 * sin(x * 19.0)))
		inks.append(Color(0.120, 0.128, 0.098, 0.94 * a))
	for i in 25:
		var x := 1.0 - i / 24.0
		pts.append(Vector2(cloth.position.x + x * cloth.size.x + h * 0.012 * sin(x * 9.0), end))
		inks.append(Color(0.058, 0.064, 0.052, 0.95 * a))
	draw_polygon(pts, inks)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.46, 0.35, 0.20, a), maxf(h * 0.014, 1.5), true)
	var pockets := [[COAT, "coat"]]
	for i in 2:
		pockets.append_array([[GUNS[i], str(i)], [ROUNDS[i], ""]])
	for i in POCKETS.size():
		pockets.append([_pocket_at(i), POCKETS[i]])
	for q: Array in pockets:
		var r := _r(q[0])
		if r.end.y < end:
			_pocket(r, a, q[1])
	# what is still rolled up, then the thin roll at its edge
	var thick := lerpf(h * 0.20, h * 0.055, _k)
	var roll := Rect2(cloth.position.x - h * 0.03, end - thick * 0.5, cloth.size.x + h * 0.06, thick)
	for i in 6:
		var y := i / 6.0
		draw_rect(Rect2(roll.position.x, roll.position.y + thick * y, roll.size.x, thick / 6.0 + 1.0), Color(Color(0.20, 0.17, 0.11) * (0.45 + 1.1 * sin(PI * (0.15 + 0.7 * y)) - 0.35 * y), a))
	for x: float in [0.16, 0.84]:
		draw_rect(Rect2(roll.position.x + roll.size.x * x - h * 0.022, roll.position.y - h * 0.01, h * 0.044, thick + h * 0.02), Color(0.40, 0.22, 0.11, a))
	if _k < 1.0:
		return
	var coat := str(has.get("coat", ""))
	if coat != "" and _from != "coat":
		_picture(coat, _r(COAT), a)
	for i in 2:
		var d := slot(i)
		if d.is_empty():
			continue
		var on := i == int(has.get("hand", -1))
		if on:
			draw_rect(_r(GUNS[i]), Color(1.0, 0.62, 0.24, 0.13 * a))
		if _from != str(i):
			_arm(d.kind, _r(GUNS[i]).grow(-h * 0.02), a)
		if KvGuns.is_gun(d.kind):
			_rounds(d, _r(ROUNDS[i]), a)
	for i in POCKETS.size():
		_supply(POCKETS[i], _r(_pocket_at(i)), a)
	var near: Array = has.get("near", [])
	for i in mini(near.size(), MOST_NEAR):
		var r := near_at(i)
		draw_circle(r.get_center() + Vector2(0, r.size.y * 0.1), r.size.y * 0.62, Color(0.02, 0.03, 0.04, 0.34 * a), true, -1.0, true)
		if _from != "near/%d" % i:
			_near(near[i], r, a)
	if _finger >= 0 and (_from in ["0", "1", "coat"] or _from.begins_with("near/")):      # it hangs on the finger
		var s := Vector2(h * 0.95, h * 0.36)
		var r := Rect2(_at - s / 2.0 - Vector2(0, h * 0.10), s)
		if _from.begins_with("near/"):
			_near(_piece, r, a)
		elif _from == "coat":
			_picture(coat, r, a)
		elif not slot(int(_from)).is_empty():
			_arm(slot(int(_from)).kind, r, a)


## A sewn pocket: its stitches, and faintly what belongs there while it's empty.
func _pocket(r: Rect2, a: float, what: String) -> void:
	var lit: bool = what != "" and what == _heals or what in ["boom", "fog"] and what == thrown()
	draw_rect(r, Color(0, 0, 0, 0.26 * a) if not lit else Color(1.0, 0.65, 0.25, 0.16 * a))
	var step := cloth.size.y * 0.032
	var ink := Color(0.80, 0.66, 0.42, (0.95 if lit else 0.50) * a)
	for side: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		var n := maxi(int(side[0].distance_to(side[1]) / step), 1)
		for i in n:
			draw_line(side[0].lerp(side[1], (i + 0.2) / n), side[0].lerp(side[1], (i + 0.75) / n), ink, maxf(cloth.size.y * 0.007, 1.0), true)
	if what != "" and not _full(what):
		var sign_ := "coat" if what == "coat" else "arm_rifle" if what in ["0", "1"] else sign_of(what)
		KvSigns.draw(self, sign_, r.get_center(), minf(r.size.y, r.size.x) * 0.32, Color(INK, 0.16 * a))


func _picture(kind: String, r: Rect2, a: float) -> void:
	var t := picture(kind)
	if t == null:
		return
	var s := t.get_size()
	var k := minf(r.size.x / s.x, r.size.y / s.y)
	draw_texture_rect(t, Rect2(r.get_center() - s * k / 2.0, s * k), false, Color(1, 1, 1, a))


## From its side, steel in warm light.
func _arm(kind: String, r: Rect2, a: float) -> void:
	var t := KvTakedown.own_face(kind)
	if t:
		var s := t.get_size() * minf(r.size.x / t.get_size().x, r.size.y / t.get_size().y)
		draw_texture_rect(t, Rect2(r.get_center() - s / 2.0 + Vector2(1.5, 2.5), s), false, Color(0, 0, 0, 0.5 * a))
		draw_texture_rect(t, Rect2(r.get_center() - s / 2.0, s), false, Color(0.93, 0.86, 0.76, a))


func _near(o: Dictionary, r: Rect2, a: float) -> void:
	if o.has("kind"):
		_picture(str(o.kind), r, a)
	elif o.has("piece"):
		if KvArms.KINDS.has(o.piece.kind):
			_arm(o.piece.kind, r, a)
		else:
			_picture(str(o.piece.kind), r, a)


## As many as there are, one behind the other.
func _supply(kind: String, r: Rect2, a: float) -> void:
	var n := many(kind)
	var s := r.size.y * 0.78
	for i in range(n - 1, -1, -1):
		var off := (i - (n - 1) / 2.0) * minf(r.size.x * 0.16, (r.size.x - s) / maxf(n - 1.0, 1.0))
		_picture(kind, Rect2(r.get_center() + Vector2(off - s / 2.0, -s / 2.0), Vector2(s, s)), a * (1.0 if i == 0 else 0.72))
	if n > 1:
		var z := int(r.size.y * 0.30)
		draw_string_outline(_type, Vector2(r.end.x - z, r.end.y - z * 0.25), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, z, int(z * 0.3), Color(0, 0, 0, 0.7 * a))
		draw_string(_type, Vector2(r.end.x - z, r.end.y - z * 0.25), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(INK, a))
	if kind == _heals:
		draw_arc(r.get_center(), r.size.y * 0.46, -PI / 2.0, -PI / 2.0 + TAU * mending(), 40, Color(GLOW, a), maxf(r.size.y * 0.06, 1.5), true)


## Every round one can count, in rows; what is in the gun shines, the rest lies loose.
func _rounds(d: Dictionary, r: Rect2, a: float) -> void:
	var all := int(d.rounds) + int(d.spare)
	var h := r.size.y
	var words := "%d / %d" % [d.rounds, d.spare]
	var z := int(h * 0.27)
	draw_string(_type, r.position + Vector2(h * 0.10, h * 0.93), words, HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(INK, a))
	var shells: bool = KvGuns.KINDS[d.kind].has("pellets")
	var most := 60
	var across := 6 if shells else 15
	var rows := ceili(minf(all, most) / float(across))
	var w := (r.size.x - h * 0.2) / across
	var tall := minf(h * 0.60 / maxi(rows, 2), w * (2.0 if shells else 3.4))
	for i in mini(all, most):
		var p := r.position + Vector2(h * 0.10 + (i % across + 0.5) * w, h * 0.09 + (i / across + 0.5) * h * 0.60 / maxi(rows, 2))
		var lit := i < int(d.rounds)
		var c := (Color(0.72, 0.16, 0.10) if shells else Color(0.90, 0.68, 0.32)) * (1.0 if lit else 0.62)
		draw_rect(Rect2(p - Vector2(w * 0.22, tall * 0.30), Vector2(w * 0.44, tall * 0.74)), Color(c, a))
		if shells:
			draw_rect(Rect2(p + Vector2(-w * 0.33, tall * 0.28), Vector2(w * 0.66, tall * 0.18)), Color(0.86, 0.66, 0.34, a))
		else:
			draw_colored_polygon(PackedVector2Array([p + Vector2(-w * 0.20, -tall * 0.30), p + Vector2(0, -tall * 0.48), p + Vector2(w * 0.20, -tall * 0.30)]), Color(Color(0.74, 0.42, 0.25) * (1.0 if lit else 0.62), a))
