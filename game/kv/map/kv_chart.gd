class_name KvChart
extends Control
## A piece of the living map (S-22, chapter 65): the real island from above, with what you know drawn on it. Two of them exist:
## the small torn one on the screen and the large one. Both read the same `facts`; whoever owns them fills those in.
## World: +x is up the hill, −z is north. North is above unless `turn` says otherwise.

const DIR := "res://game/kv/map/"
## file, the metres it shows (x0, z0, wide, deep), the island itself in it, and how it lies: the sea below, so that it fills the screen. Written by tests/tools/kv_map_render.gd
const LANDS := {
	"lane": {"file": "lane.webp", "box": Rect2(-26, -68, 210, 136), "whole": Rect2(-9, -30, 160, 60), "turn": 0.0},
	"quarter": {"file": "quarter.webp", "box": Rect2(-60, -68, 244, 324), "whole": Rect2(-26, -26, 150, 270), "turn": PI / 2},
	"island": {"file": "island.webp", "box": Rect2(-36, -320, 640, 640), "whole": Rect2(-24, -320, 624, 624), "turn": 0.0}}      # by tools/kv/island/map.py
const LAMPS := 36
const HEARD_S := 6.0                     ## a sound stays on it for so long
const YOU := Color(1.0, 0.95, 0.80)
const MATES := [Color(0.42, 0.78, 1.0), Color(0.62, 0.92, 0.48), Color(1.0, 0.62, 0.78)]
const GLOW := Color(0.95, 0.69, 0.29)

static var _pictures := {}

## {at: Vector3, yaw: float, lamps: [[Vector2 m, 0 out … 1 burns, flickers: bool]], mates: [[Vector3, yaw]], heard: [[Vector2, m, left s]], pin: Vector2, storm: 0…1}
var facts := {}
var land := "lane"
var torn := false
var mid := Vector2.ZERO                  ## the metre in its middle
var px := 8.0                            ## for each metre
var turn := 0.0
var hears := true
var small := 1.0                         ## how big signs on it are drawn

var _paper := ColorRect.new()
var _over := Control.new()
var _look := ShaderMaterial.new()
var _t := 0.0


static func land_of(quarter: bool) -> String:
	return "island" if quarter and KvGroundPlan.wanted else "quarter" if quarter else "lane"


static func where_of(land_: String) -> String:
	return KvSigns.tr_s("The Island") if land_ == "island" else KvSigns.tr_s("Port Quarter") if land_ == "quarter" else KvSigns.tr_s("The Lane")


static func box_of(land_: String) -> Rect2:
	return LANDS[land_].box


static func picture(land_: String) -> Texture2D:
	if not _pictures.has(land_):
		_pictures = {land_: load(DIR + str(LANDS[land_].file))}      # one island at a time stays in the memory
	return _pictures[land_]


func _init() -> void:
	for c: Control in [_paper, _over]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_look.shader = load("res://game/kv/map/kv_chart.gdshader")
	_paper.material = _look
	for c: Control in [_paper, _over]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	use(land)


func use(land_: String) -> void:
	land = land_
	var b := box_of(land)
	_look.set_shader_parameter("land", picture(land))
	_look.set_shader_parameter("box", Vector4(b.position.x, b.position.y, b.size.x, b.size.y))


## Where a metre of the world lies on this piece, and back.
func on_it(m: Vector2) -> Vector2:
	return size / 2.0 + ((m - mid) * px).rotated(-turn)


func metre(p: Vector2) -> Vector2:
	return mid + ((p - size / 2.0) / px).rotated(turn)


## How big the whole island may be so that its edges fit the edges of this piece.
func fits() -> float:
	var b: Vector2 = LANDS[land].whole.size
	if absf(sin(LANDS[land].turn)) > 0.5:
		b = Vector2(b.y, b.x)
	return minf(size.x / b.x, size.y / b.y)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_t += dt
	_look.set_shader_parameter("mid", mid)
	_look.set_shader_parameter("metres", size / px)
	_look.set_shader_parameter("turn", turn)
	_look.set_shader_parameter("torn", 1.0 if torn else 0.0)
	_look.set_shader_parameter("t", fmod(_t, 4000.0))
	_look.set_shader_parameter("storm", float(facts.get("storm", 0.0)))
	var l := PackedVector4Array()
	for q: Array in facts.get("lamps", []):
		if l.size() < LAMPS and lit(q) > 0.0:
			l.append(Vector4(q[0].x, q[0].y, lit(q), 5.5))
	_look.set_shader_parameter("lamps_n", l.size())
	l.resize(LAMPS)
	_look.set_shader_parameter("lamps", l)
	_over.queue_redraw()


## How bright a shelter's lamp is just now. One that will soon come down flickers.
func lit(q: Array) -> float:
	if float(q[1]) <= 0.0 or not q[2]:
		return float(q[1])
	return 0.35 + 0.65 * absf(sin(_t * 5.3 + q[0].x) * sin(_t * 8.9))


func _draw_over() -> void:
	var u := small * maxf(get_viewport_rect().size.y, 1.0) * 0.012
	for q: Array in facts.get("lamps", []):
		var p := on_it(q[0])
		if _in(p):
			_lamp(p, u * (0.62 if torn else 0.85), lit(q))
	for q: Array in facts.get("heard", []) if hears else []:  # wider when one knows less, and gone after a while
		var p := on_it(q[0])
		if _in(p):
			var k := clampf(float(q[2]) / HEARD_S, 0.0, 1.0)
			var r := float(q[1]) * px * (1.0 + 0.10 * sin(_t * 4.0))
			_over.draw_circle(p, r, Color(1.0, 0.36, 0.24, 0.10 * k), true, -1.0, true)
			_over.draw_arc(p, r, 0, TAU, 48, Color(1.0, 0.42, 0.28, 0.75 * k), maxf(u * 0.16, 1.5), true)
	if facts.get("pin") is Vector2:
		var p := _held(on_it(facts.pin), u)
		_over.draw_line(p, p - Vector2(0, u * 2.1), Color(0.10, 0.08, 0.05, 0.9), maxf(u * 0.34, 2.0), true)
		_over.draw_colored_polygon(PackedVector2Array([p - Vector2(0, u * 2.2), p + Vector2(u * 1.35, -u * 1.75), p - Vector2(0, u * 1.2)]), GLOW)
	var i := 0
	for q: Array in facts.get("mates", []):
		_body(_held(on_it(Vector2(q[0].x, q[0].z)), u), float(q[1]), u * 0.9, MATES[i % MATES.size()])
		i += 1
	if facts.has("at"):
		var p := on_it(Vector2(facts.at.x, facts.at.z))
		if _in(p):
			_body(p, float(facts.yaw), u * (1.15 if torn else 1.5), YOU, true)


func _in(p: Vector2) -> bool:
	if torn:
		return p.distance_to(size / 2.0) < size.x * 0.41
	return Rect2(Vector2.ZERO, size).has_point(p)


## Friends and your mark stay at the edge of the small one when they are farther away.
func _held(p: Vector2, u: float) -> Vector2:
	if torn:
		return size / 2.0 + (p - size / 2.0).limit_length(size.x * 0.40)
	return p.clamp(Vector2(u, u) * 2.0, size - Vector2(u, u) * 2.0)


## A small lantern with its flame. An empty one is only its frame.
func _lamp(p: Vector2, u: float, k: float) -> void:
	var a := 0.95 if k > 0.0 else 0.55
	_over.draw_circle(p, u * 0.98, Color(0.03, 0.05, 0.06, 0.62 * a), true, -1.0, true)
	if k > 0.0:
		_over.draw_circle(p, u * 0.98, Color(1.0, 0.58, 0.20, 0.30 * k), true, -1.0, true)
	var c := Color(1.0, 0.86, 0.58, a) if k > 0.0 else Color(0.60, 0.66, 0.68, a)
	var w := maxf(u * 0.13, 1.2)
	_over.draw_polyline(PackedVector2Array([p + Vector2(-0.34, -0.34) * u, p + Vector2(-0.42, 0.50) * u, p + Vector2(0.42, 0.50) * u, p + Vector2(0.34, -0.34) * u, p + Vector2(-0.34, -0.34) * u]), c, w, true)
	_over.draw_arc(p + Vector2(0, -0.36) * u, u * 0.26, PI, TAU, 10, c, w, true)
	if k > 0.0:
		_over.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -0.22) * u, p + Vector2(0.17, 0.18) * u, p + Vector2(0, 0.36) * u, p + Vector2(-0.17, 0.18) * u]), Color(1.0, 0.72, 0.28, 0.4 + 0.6 * k))
	else:
		_over.draw_line(p + Vector2(-0.55, 0.62) * u, p + Vector2(0.55, -0.62) * u, c, w, true)


## Somebody from above, shoulders and head, and how they look. `yaw` 0 looks to +z.
func _body(p: Vector2, yaw: float, u: float, c: Color, you := false) -> void:
	var f := Vector2(sin(yaw), cos(yaw)).rotated(-turn)
	var s := f.orthogonal()
	if you:                                  # what your eyes reach
		var fan := PackedVector2Array([p])
		for i in 9:
			fan.append(p + f.rotated((i - 4) * 0.13) * u * 4.6)
		var cols := PackedColorArray([Color(1.0, 0.93, 0.72, 0.55)])
		cols.resize(10)
		for i in range(1, 10):
			cols[i] = Color(c, 0.0)
		_over.draw_polygon(fan, cols)
	var body := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		body.append(p + s * cos(a) * u * 0.95 + f * sin(a) * u * 0.50)
	if you:                                  # a ring that breathes, so that the eye finds you at once
		_over.draw_arc(p, u * (1.55 + 0.18 * sin(_t * 3.2)), 0, TAU, 40, GLOW, maxf(u * 0.17, 1.5), true)
	_over.draw_circle(p, u * 1.12, Color(0.02, 0.04, 0.05, 0.62), true, -1.0, true)
	_over.draw_colored_polygon(body, c.darkened(0.30))
	_over.draw_circle(p + f * u * 0.10, u * 0.46, c, true, -1.0, true)
	_over.draw_colored_polygon(PackedVector2Array([p + f * u * (2.35 if you else 1.65), p + f * u * (1.45 if you else 0.85) + s * u * 0.52, p + f * u * (1.45 if you else 0.85) - s * u * 0.52]), GLOW if you else c)
