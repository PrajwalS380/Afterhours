class_name HeliPad
extends RefCounted
## The helicopter extraction pad on the Rooftops tower, part by part (realism pass, D-1480), in place of the flat
## glowing square. Origin at the pad's centre on the roof deck; the pad is 10 × 10 m.
##   • a dark non-slip deck a little proud of the roof, with expansion joints and a yellow edge line;
##   • the touchdown circle and a big "H" in worn white paint;
##   • sixteen green perimeter lights (cast bases, glass domes) round the circle, four tie-down rings;
##   • two low floodlights at the corners aimed in, and a windsock on a hinged mast (striped orange and white).
## Looks only: players stand on the roof's own collision, 2 cm below the deck's top.

const DECK := Color(0.055, 0.058, 0.06)
const PAINT_W := Color(0.62, 0.62, 0.6)
const PAINT_Y := Color(0.62, 0.42, 0.03)
const STEEL := Color(0.08, 0.08, 0.085)
const SOCK_O := Color(0.75, 0.2, 0.02)
const SOCK_W := Color(0.7, 0.7, 0.68)

static var _mats := {}


static func build(k: PartKit) -> void:
	k.custom_mats["pad_green"] = _glow("pad_green", Color(0.25, 1.0, 0.45), 3.0)
	k.custom_mats["pad_flood"] = _glow("pad_flood", Color(1.0, 0.95, 0.85), 2.5)
	var h := 0.02           # deck top above the roof
	# Deck, and its joints: a 2.5 m grid of dark lines.
	k.box("paint_matte", DECK, Vector3(0, h * 0.5, 0), Vector3(10, h, 10))
	for i in range(-1, 2):
		var at := i * 2.5
		k.box("rubber", Color(0.02, 0.02, 0.02), Vector3(at, h + 0.001, 0), Vector3(0.02, 0.002, 10))
		k.box("rubber", Color(0.02, 0.02, 0.02), Vector3(0, h + 0.001, at), Vector3(10, 0.002, 0.02))
	# Edge line.
	for s: float in [-1.0, 1.0]:
		k.box("paint_matte", PAINT_Y, Vector3(0, h + 0.002, s * 4.85), Vector3(9.9, 0.003, 0.2))
		k.box("paint_matte", PAINT_Y, Vector3(s * 4.85, h + 0.002, 0), Vector3(0.2, 0.003, 9.5))
	# Touchdown circle and the H, with a few bare patches where the paint has worn under skids.
	k.annulus("paint_matte", PAINT_W, Vector3(0, h + 0.003, 0), Vector3.UP, 3.75, 4.05, 0.003, 48)
	for sx: float in [-1.0, 1.0]:
		k.box("paint_matte", PAINT_W, Vector3(sx * 0.8, h + 0.003, 0), Vector3(0.42, 0.003, 3.0))
	k.box("paint_matte", PAINT_W, Vector3(0, h + 0.003, 0), Vector3(1.2, 0.003, 0.42))
	for p: Vector3 in [Vector3(-0.8, 0, 0.9), Vector3(0.82, 0, -0.6), Vector3(0.1, 0, 0.05), Vector3(2.9, 0, 2.6)]:
		k.box("paint_matte", DECK.lightened(0.05), p + Vector3(0, h + 0.0045, 0), Vector3(0.26, 0.002, 0.18))
	# Perimeter lights round the circle.
	for i in 16:
		var a := TAU * i / 16.0
		var p := Vector3(cos(a) * 4.45, h, sin(a) * 4.45)
		k.cyl("metal_dark", STEEL, p, p + Vector3(0, 0.035, 0), 0.075, 0.068, 12)
		k.cyl("pad_green", Color.WHITE, p + Vector3(0, 0.035, 0), p + Vector3(0, 0.07, 0), 0.05, 0.03, 12)
		for b in 3:
			var ba := a + TAU * b / 3.0
			k.cyl("metal", Color(0.35, 0.35, 0.37), p + Vector3(cos(ba) * 0.06, 0.035, sin(ba) * 0.06),
				p + Vector3(cos(ba) * 0.06, 0.042, sin(ba) * 0.06), 0.008, -1.0, 6)
	# Tie-down rings, flush in the deck.
	for c: Vector2 in [Vector2(-2.6, -2.6), Vector2(2.6, -2.6), Vector2(-2.6, 2.6), Vector2(2.6, 2.6)]:
		var p := Vector3(c.x, h, c.y)
		k.cyl("metal_dark", STEEL, p, p + Vector3(0, 0.006, 0), 0.07, -1.0, 12)
		k.torus("metal", Color(0.4, 0.4, 0.42), p + Vector3(0, 0.012, 0), Vector3.UP, 0.05, 0.008, 14, 6)
	# Floodlights at two corners, low on short stands, aimed at the H.
	for c: Vector2 in [Vector2(-4.7, 4.7), Vector2(4.7, -4.7)]:
		var p := Vector3(c.x, h, c.y)
		var aim := Basis.looking_at(-Vector3(c.x, 0, c.y).normalized() + Vector3(0, -0.25, 0), Vector3.UP)
		k.box("metal_dark", STEEL, p + Vector3(0, 0.01, 0), Vector3(0.3, 0.02, 0.3))
		k.cyl("metal_dark", STEEL, p + Vector3(0, 0.02, 0), p + Vector3(0, 0.3, 0), 0.025, -1.0, 8)
		var head := p + Vector3(0, 0.38, 0)
		k.box("metal_dark", STEEL, head, Vector3(0.36, 0.22, 0.16), aim)
		k.box("pad_flood", Color.WHITE, head + aim * Vector3(0, 0, -0.082), Vector3(0.3, 0.16, 0.004), aim)
		for f in 5:   # cooling fins on the back
			k.box("metal_dark", STEEL, head + aim * Vector3(-0.14 + f * 0.07, 0, 0.1), Vector3(0.01, 0.2, 0.05), aim)
	# Windsock: a mast with a hinge at its foot and a stay, the frame ring, the sock in five bands.
	var m := Vector3(4.6, h, 4.6)
	k.box("metal_dark", STEEL, m + Vector3(0, 0.01, 0), Vector3(0.36, 0.02, 0.36))
	k.cyl("paint", SOCK_W, m + Vector3(0, 0.02, 0), m + Vector3(0, 3.2, 0), 0.04, 0.03, 10)
	k.cyl("metal_dark", STEEL, m + Vector3(0, 0.3, 0), m + Vector3(0, 0.42, 0), 0.055, -1.0, 10)   # hinge
	for b in 4:
		var y := 0.6 + b * 0.7
		k.cyl("paint", SOCK_O, m + Vector3(0, y, 0), m + Vector3(0, y + 0.35, 0), 0.034, -1.0, 10)
	var top := m + Vector3(0, 3.2, 0)
	k.cyl("metal", Color(0.4, 0.4, 0.42), top, top + Vector3(0.0, 0.0, -0.22), 0.012, -1.0, 6)
	var wind := Vector3(-0.35, -0.12, -0.93).normalized()   # the sea breeze, a little drooped
	var mouth := top + Vector3(0, 0, -0.22)
	k.torus("metal", Color(0.4, 0.4, 0.42), mouth, wind, 0.22, 0.01, 18, 6)
	for b in 5:
		var a := mouth + wind * (b * 0.36)
		var bb := mouth + wind * ((b + 1) * 0.36) + Vector3(0, -0.02 * b * b, 0) * 0.5
		var r0 := 0.21 - b * 0.03
		k.cyl("fabric", SOCK_O if b % 2 == 0 else SOCK_W, a, bb, r0, r0 - 0.03, 14, b == 4)


static func _glow(key: String, c: Color, e: float) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	_mats[key] = m
	return m
