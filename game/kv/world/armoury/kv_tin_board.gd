class_name KvTinBoard
extends Node3D
## A board of tin over the range (K-50), as at a cricket ground: three plates with a painted number that turn over. It shows
## what the last ball did. After a head they come in ochre.

const WIDE := 0.36
const TURN_S := 0.16
const STAYS_S := 4.0

var _plates: Array[Label3D] = []
var _goal := ["", "", ""]
var _k := [1.0, 1.0, 1.0]
var _s := 99.0
var _colour := Color.WHITE


func _ready() -> void:
	name = "TinBoard"
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.PAINT, 0)
	b.box(KvBuild.at(Vector3(0, 0, -0.03)), Vector3(WIDE * 3 + 0.16, 0.62, 0.02), Color(0.035, 0.055, 0.05, 0.7))
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for y: float in [-0.32, 0.32]:
		b.box(KvBuild.at(Vector3(0, y, -0.02)), Vector3(WIDE * 3 + 0.24, 0.06, 0.06), Color(0.20, 0.13, 0.07, 0.7))
	for i in 4:
		b.box(KvBuild.at(Vector3((i - 1.5) * WIDE, 0, -0.012)), Vector3(0.022, 0.60, 0.03), Color(0.20, 0.13, 0.07, 0.7))
	b.uv2 = Vector2(KvBuild.RUST, 0)
	for x: float in [-0.5, 0.5]:
		b.rod([Vector3(x, 0.33, -0.02), Vector3(x, 1.4, -0.02)], 0.007, Color(0.10, 0.08, 0.07, 0.6), 4)
		b.box(KvBuild.at(Vector3(x * 0.72, 0.31, 0.012)), Vector3(0.05, 0.02, 0.02), Color(0.10, 0.08, 0.07, 0.6))
	var m := MeshInstance3D.new()
	m.mesh = b.mesh(KvThings.material())
	add_child(m)
	for i in 3:
		var l := Label3D.new()
		l.font_size = 128
		l.pixel_size = 0.0036
		l.outline_size = 0
		l.position = Vector3((i - 1) * WIDE, 0, 0.004)
		add_child(l)
		_plates.append(l)
	show_number(-1, false)
	_s = 99.0


func show_number(n: int, head: bool) -> void:
	var s := str(mini(n, 999)).lpad(3) if n >= 0 else "   "
	_colour = Color(0.95, 0.58, 0.16) if head else Color(0.80, 0.77, 0.66)
	for i in 3:
		var c := s[i].strip_edges()
		if c != _goal[i] or c != "":
			_goal[i] = c
			_k[i] = -float(i) * 0.25
	_s = 0.0


func _process(dt: float) -> void:
	_s += dt
	if _s > STAYS_S and _s < 90.0:
		show_number(-1, false)
		_s = 99.0
	for i in 3:
		if _k[i] >= 1.0:
			continue
		_k[i] = minf(_k[i] + dt / TURN_S, 1.0)
		var k := clampf(_k[i], 0.0, 1.0)
		var l := _plates[i]
		if k >= 0.5 and l.text != _goal[i]:
			l.text = _goal[i]
		l.modulate = _colour * 0.85
		l.scale.y = maxf(absf(cos(k * PI)), 0.02)
