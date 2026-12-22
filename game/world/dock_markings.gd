class_name DockMarkings
extends RefCounted
## Paint on the Docks yard (D-1517): what a working port's open ground shows at your feet, where the yard was one
## empty wet plain.
##   • a grid of container bays (13 × 3.2 m, a 40 ft box each) in white, with a row letter painted at each bay's
##     head and the bay's corner ticks heavier where the straddle carriers line up;
##   • a pedestrian walkway in two solid yellow lines with diagonal hatching at the crossing in front of the
##     warehouse door;
##   • a dashed white truck lane down the middle of the yard with arrows.
## Worn: every stroke is broken into pieces with gaps, some pieces missing, each a slightly different shade.
## Looks only: flat paint 2 cm up, nothing collides; one mesh (one draw call), drawn within FAR_M. Medium/High only.

const FAR_M := 120.0
const Y := 0.022
const WHITE := Color(0.78, 0.78, 0.74)
const YELLOW := Color(0.82, 0.62, 0.1)
const BAY_W := 3.2
const BAY_L := 13.0
const LINE := 0.15
const ROWS := ["A", "B", "C", "D", "E", "F", "G", "H"]


## `c`: the Docks sector centre (the yard runs south to the sea wall).
static func build(c: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	# Container bays: two blocks of bays side by side along x, long side north–south, a lane between the blocks.
	for block: Array in [[c.x - 36.0, 9], [c.x + 4.0, 11]]:
		var x0: float = block[0]
		var n: int = block[1]
		var z0 := c.z - 24.0
		for i in n + 1:
			var x := x0 + i * BAY_W
			_stroke(st, rng, Vector3(x, Y, z0), Vector3(x, Y, z0 + BAY_L), LINE, WHITE)
		_stroke(st, rng, Vector3(x0, Y, z0), Vector3(x0 + n * BAY_W, Y, z0), LINE, WHITE)
		_stroke(st, rng, Vector3(x0, Y, z0 + BAY_L), Vector3(x0 + n * BAY_W, Y, z0 + BAY_L), LINE, WHITE)
		for i in n:
			var cx := x0 + (i + 0.5) * BAY_W
			_text(st, rng, ROWS[(i + (0 if x0 < c.x else n)) % ROWS.size()], Vector3(cx, Y, z0 + 1.3), 0.11, WHITE)
			for sx: float in [-1.0, 1.0]:   # the heavier corner ticks at the bay's foot
				var tx := cx + sx * (BAY_W * 0.5 - 0.35)
				_stroke(st, rng, Vector3(tx, Y + 0.001, z0 + BAY_L - 0.9), Vector3(tx, Y + 0.001, z0 + BAY_L - 0.1), 0.24, WHITE)
	# The walkway: two yellow lines east–west across the yard, hatched where it passes the warehouse door.
	var wz := c.z - 28.0
	for dz: float in [-0.8, 0.8]:
		_stroke(st, rng, Vector3(c.x - 62.0, Y, wz + dz), Vector3(c.x + 62.0, Y, wz + dz), LINE, YELLOW)
	for i in 14:
		var hx := c.x - 52.0 + i * 1.1
		_stroke(st, rng, Vector3(hx, Y, wz - 0.7), Vector3(hx + 1.0, Y, wz + 0.7), 0.12, YELLOW)
	# The truck lane: a dashed centre line north–south through the gap between the bay blocks, with arrows.
	var lx := c.x - 3.4
	var z := c.z - 60.0
	while z < c.z + 55.0:
		_stroke(st, rng, Vector3(lx, Y, z), Vector3(lx, Y, z + 3.0), 0.12, WHITE)
		z += 6.0
	for az: float in [c.z - 40.0, c.z + 20.0]:
		_arrow(st, rng, Vector3(lx - 1.6, Y, az), 1.0)
		_arrow(st, rng, Vector3(lx + 1.6, Y, az + 4.0), -1.0)
	var mi := MeshInstance3D.new()
	mi.name = "DockMarkings"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/art/shaders/ground_paint.gdshader")
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = FAR_M
	mi.visibility_range_end_margin = 10.0
	return mi


## A painted stroke from a to b, `w` wide, broken into worn pieces (gaps, a few missing, shades vary).
static func _stroke(st: SurfaceTool, rng: RandomNumberGenerator, a: Vector3, b: Vector3, w: float, col: Color) -> void:
	var length := a.distance_to(b)
	var dir := (b - a) / maxf(length, 0.001)
	var side := Vector3(-dir.z, 0.0, dir.x) * w * 0.5
	var s := 0.0
	while s < length:
		var piece := minf(rng.randf_range(0.6, 2.4), length - s)
		if rng.randf() > 0.08:
			var p0 := a + dir * s
			var p1 := a + dir * (s + piece)
			var shade := col.darkened(rng.randf_range(0.0, 0.3))
			var nib := side * rng.randf_range(0.8, 1.0)
			_quad(st, [p0 - nib, p0 + nib, p1 + nib, p1 - nib], shade)
		s += piece + rng.randf_range(0.02, 0.18)


## Block letters flat on the ground (FixtureParts' font), each cell `px` square, centred at `at`, reading from the
## north (the bay's head).
static func _text(st: SurfaceTool, rng: RandomNumberGenerator, text: String, at: Vector3, px: float, col: Color) -> void:
	var cols := text.length() * 6 - 1
	for run: Array in FixtureParts.letter_runs(text):
		var x := at.x + (float(run[0]) - cols * 0.5) * px
		var z := at.z + (float(run[1]) - 3.5) * px * 1.4
		var wdt := float(run[2]) * px
		if rng.randf() < 0.06:
			continue
		_quad(st, [Vector3(x, at.y, z), Vector3(x + wdt, at.y, z), Vector3(x + wdt, at.y, z + px * 1.4),
			Vector3(x, at.y, z + px * 1.4)], col.darkened(rng.randf_range(0.0, 0.25)))


## A lane arrow pointing along +z (`dirz` 1) or −z (−1).
static func _arrow(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, dirz: float) -> void:
	_stroke(st, rng, at, at + Vector3(0, 0, 2.4 * dirz), 0.18, WHITE)
	var tip := at + Vector3(0, 0, 3.2 * dirz)
	var a := at + Vector3(-0.45, 0, 2.3 * dirz)
	var b := at + Vector3(0.45, 0, 2.3 * dirz)
	_tri(st, a, b, tip, WHITE.darkened(rng.randf_range(0.0, 0.2)))


static func _quad(st: SurfaceTool, p: Array, col: Color) -> void:
	_tri(st, p[0], p[1], p[2], col)
	_tri(st, p[0], p[2], p[3], col)


## One triangle facing up, whatever order its corners come in.
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).y > 0.0:
		var t := b
		b = c
		c = t
	for p: Vector3 in [a, b, c]:
		st.set_color(col)
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
