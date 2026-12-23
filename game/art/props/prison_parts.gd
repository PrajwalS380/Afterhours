class_name PrisonParts
extends RefCounted
## Kalapur Central's cells as real things (D-1379), built once with PartKit and placed in each cell. The boxes the
## rules collide with are unchanged (now invisible); these are what the eye sees.

const STEEL := Color(0.42, 0.44, 0.46)      ## stainless, enamelled light so it does not mirror the dark
static var _wall_coat: ShaderMaterial
const IRON := Color(0.12, 0.125, 0.13)      ## painted bar iron


## One cell (origin at its back-left floor corner; x along the block, z toward the corridor; `w` wide, `d` deep,
## `h` high): round bars across the front with flat cross-straps, the barred door standing open into the corridor,
## a steel bunk on wall brackets with a thin striped mattress, a folded blanket and a pillow, a steel toilet-sink
## unit, and a shelf with a steel mug, a toothbrush and a paperback.
static func cell(k: PartKit, w: float, d: float, h: float) -> void:
	var bx := 0.12
	while bx < w - 1.0:   # bars (the old boxes were at the same places)
		k.cyl("paint_matte", IRON, Vector3(bx, 0, d), Vector3(bx, h, d), 0.022, -1.0, 8)
		bx += 0.16
	for y: float in [0.12, 1.1, 2.25]:
		k.box("paint_matte", IRON, Vector3((w - 1.0) * 0.5, y, d), Vector3(w - 0.9, 0.06, 0.03))
	k.box("paint_matte", IRON, Vector3(w * 0.5, 2.25, d), Vector3(w, 0.08, 0.08))
	# the open door: a barred frame hinged at the corridor end, swung out
	var hinge := Vector3(w - 0.1, 0, d)
	var swing := Vector3(-0.34, 0, 0.94)
	var dbas := Basis(Vector3.UP, atan2(-swing.z, swing.x))
	for i in 6:
		var p := hinge + swing * (0.08 + i * 0.16)
		k.cyl("paint_matte", IRON, p + Vector3(0, 0.05, 0), p + Vector3(0, 2.15, 0), 0.02, -1.0, 8)
	for y: float in [0.1, 1.1, 2.18]:
		k.box("paint_matte", IRON, hinge + swing * 0.45 + Vector3(0, y, 0), Vector3(0.9, 0.06, 0.03), dbas)
	k.box("paint_matte", IRON, hinge + swing * 0.86 + Vector3(0, 1.05, 0), Vector3(0.12, 0.2, 0.06), dbas)   # lock case
	for y: float in [0.4, 1.8]:
		k.cyl("paint_matte", IRON, hinge + Vector3(0, y - 0.1, 0), hinge + Vector3(0, y + 0.1, 0), 0.035, -1.0, 8)
	# the bunk: a steel tray on two wall brackets, the mattress, blanket and pillow
	var bc := Vector3(w * 0.5, 0.45, 0.55)
	k.box("paint", STEEL, bc, Vector3(w - 0.35, 0.05, 0.8))
	k.box("paint", STEEL, bc + Vector3(0, 0.04, 0.38), Vector3(w - 0.35, 0.08, 0.03))   # turned-up lip
	for sx: float in [-1.0, 1.0]:
		var p := bc + Vector3(sx * (w * 0.5 - 0.4), -0.02, -0.2)
		k.plate("paint", STEEL, p + Vector3(0, -0.2, -0.18), Vector3.BACK, Vector3.UP, PackedVector2Array([Vector2(-0.22, 0.2),
			Vector2(0.45, 0.2), Vector2(-0.22, -0.25)]), 0.012)
	var tick := Color(0.36, 0.38, 0.42)
	k.blob("fabric", tick, bc + Vector3(0, 0.08, -0.01), Vector3(w * 0.5 - 0.22, 0.045, 0.37), Basis(), 0.22, 16, 6)
	for i in 7:   # faded ticking stripes along the mattress
		var z := -0.3 + i * 0.1
		k.box("fabric", tick.darkened(0.35), bc + Vector3(0, 0.126, z), Vector3(w - 0.5, 0.004, 0.02))
	k.blob("fabric", Color(0.16, 0.17, 0.12), bc + Vector3(w * 0.25, 0.15, 0.0), Vector3(0.28, 0.05, 0.33), Basis(Vector3.UP, 0.05), 0.3, 12, 6)
	k.blob("fabric", Color(0.55, 0.54, 0.5), bc + Vector3(-w * 0.5 + 0.42, 0.16, -0.05), Vector3(0.2, 0.06, 0.26), Basis(Vector3.UP, -0.1), 0.45, 12, 6)
	# the toilet-sink unit: a steel cabinet with a basin top, push buttons, a bowl in front
	var tc := Vector3(0.35, 0, d - 0.7)
	k.box("paint", STEEL, tc + Vector3(0, 0.55, -0.12), Vector3(0.45, 1.1, 0.2))
	k.lathe("paint", STEEL, tc + Vector3(0, 0.0, 0.06), Vector3.UP, PackedVector2Array([Vector2(0.12, 0), Vector2(0.15, 0.2),
		Vector2(0.2, 0.38), Vector2(0.2, 0.42), Vector2(0.15, 0.42), Vector2(0.12, 0.3)]), 18, 0.0, false)
	k.box("paint", STEEL.darkened(0.1), tc + Vector3(0, 1.1, -0.06), Vector3(0.4, 0.04, 0.3))
	k.lathe("metal", STEEL.darkened(0.25), tc + Vector3(0, 1.121, -0.03), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.002), Vector2(0.07, 0.003),
		Vector2(0.1, 0.006), Vector2(0.112, 0.014), Vector2(0.12, 0.014), Vector2(0.125, 0.0)]), 22, 0.0, false)   # the basin's dish and rolled rim
	k.cyl("metal_dark", Color(0.04, 0.04, 0.04), tc + Vector3(0, 1.122, -0.03), tc + Vector3(0, 1.1255, -0.03), 0.018, -1.0, 10)   # its drain
	k.cyl("paint", STEEL.lightened(0.2), tc + Vector3(0, 1.2, -0.2), tc + Vector3(0, 1.2, -0.12), 0.012, -1.0, 8)          # spout
	for sx: float in [-0.1, 0.1]:
		k.cyl("paint", STEEL.lightened(0.15), tc + Vector3(sx, 0.95, -0.02), tc + Vector3(sx, 0.95, -0.005), 0.022, -1.0, 10)
	# the shelf and what's on it
	var sc := Vector3(w * 0.5, 2.3, 0.12)
	k.box("paint", STEEL, sc, Vector3(0.8, 0.03, 0.22))
	k.lathe("paint", STEEL.lightened(0.1), sc + Vector3(-0.25, 0.015, 0.02), Vector3.UP, PackedVector2Array([Vector2(0.035, 0),
		Vector2(0.04, 0.09), Vector2(0.036, 0.09), Vector2(0.031, 0.005)]), 14, 0.0, false)
	k.cyl("polymer", Color(0.2, 0.45, 0.6), sc + Vector3(-0.23, 0.02, 0.02), sc + Vector3(-0.21, 0.14, 0.03), 0.005, -1.0, 6)
	k.box("fabric", Color(0.5, 0.18, 0.12), sc + Vector3(0.15, 0.025, 0.0), Vector3(0.13, 0.025, 0.19), Basis(Vector3.UP, 0.15))
	k.box("fabric", Color(0.7, 0.66, 0.55), sc + Vector3(0.15, 0.024, 0.0), Vector3(0.12, 0.02, 0.186), Basis(Vector3.UP, 0.15))
	PrisonDressing.cell_life(k, w, d)

## A mess table (D-1393), origin on the floor at its middle, 3.2 m along x: a stainless top with a rolled edge on a
## central pedestal and splayed feet bolted to the floor, the two bench planks carried on arms welded to the frame
## (nobody can lift or throw it), a scratched name here and there, a tray, a cup and a spoon left on some.
static func mess_table(k: PartKit, leftovers: bool) -> void:
	var top := 0.75
	k.box("paint", STEEL, Vector3(0, top - 0.015, 0), Vector3(3.2, 0.03, 0.9))
	for s in [-1.0, 1.0]:
		k.tube("paint", STEEL.darkened(0.1), PackedVector3Array([Vector3(-1.6, top - 0.02, s * 0.45), Vector3(1.6, top - 0.02, s * 0.45)]), 0.016, 6)
	for x in [-1.1, 1.1]:
		k.box("paint", IRON.lightened(0.15), Vector3(x, top * 0.5, 0), Vector3(0.08, top - 0.03, 0.08))
		k.box("paint", IRON.lightened(0.15), Vector3(x, 0.03, 0), Vector3(0.12, 0.06, 1.9))                      # foot rail
		for z in [-0.9, 0.9]:
			k.box("paint", IRON.lightened(0.05), Vector3(x, 0.065, z), Vector3(0.18, 0.012, 0.16))                # floor plate
			for bx in [-0.05, 0.05]:
				k.cyl("paint", STEEL.darkened(0.3), Vector3(x + bx, 0.07, z), Vector3(x + bx, 0.085, z), 0.012, -1.0, 6)
		for s in [-1.0, 1.0]:
			k.box("paint", IRON.lightened(0.15), Vector3(x, 0.4, s * 0.62), Vector3(0.06, 0.06, 0.36))            # bench arm
	k.box("paint", IRON.lightened(0.15), Vector3(0, 0.36, 0), Vector3(2.3, 0.06, 0.06))
	for s in [-1.0, 1.0]:
		k.box("paint", STEEL.darkened(0.05), Vector3(0, 0.455, s * 0.75), Vector3(3.0, 0.03, 0.3))
		k.tube("paint", STEEL.darkened(0.15), PackedVector3Array([Vector3(-1.5, 0.44, s * 0.9), Vector3(1.5, 0.44, s * 0.9)]), 0.012, 5)
	for i in 3:   # scratches
		k.box("paint", STEEL.lightened(0.25), Vector3(-1.0 + i * 0.9, top + 0.001, -0.1 + i * 0.12), Vector3(0.2, 0.001, 0.006), Basis(Vector3.UP, 0.3 * i))
	if leftovers:
		var tray := Vector3(0.6, top, 0.15)
		k.box("paint", Color(0.55, 0.56, 0.55), tray + Vector3(0, 0.012, 0), Vector3(0.42, 0.02, 0.32))
		for i in 3:
			k.box("paint", Color(0.45, 0.46, 0.45), tray + Vector3(-0.12 + i * 0.12, 0.014, -0.08), Vector3(0.1, 0.012, 0.12))
		k.blob("cloth", Color(0.75, 0.6, 0.25), tray + Vector3(0.1, 0.03, 0.06), Vector3(0.08, 0.015, 0.06), Basis.IDENTITY, 0.6, 8, 4)
		k.cyl("paint", Color(0.6, 0.6, 0.58), Vector3(-0.4, top, -0.2), Vector3(-0.4, top + 0.09, -0.2), 0.035, 0.04, 10)
		k.box("paint", Color(0.6, 0.6, 0.58), Vector3(-0.2, top + 0.003, -0.25), Vector3(0.14, 0.004, 0.02), Basis(Vector3.UP, 0.4))


## The mess serving counter (D-1393), origin on the floor at its middle, 7 m along x, the queue side +z: a stainless
## counter on a plinth, a row of steel food wells with their lids and ladles, a tray slide on brackets along the
## queue side, a sneeze screen of steel-framed rails, a stack of trays at the start, a rolled-down hatch shutter in
## the kitchen wall behind (−z).
static func serving_counter(k: PartKit) -> void:
	var l := 7.0
	k.box("paint", STEEL.darkened(0.25), Vector3(0, 0.06, 0), Vector3(l, 0.12, 0.6))
	k.box("paint", STEEL, Vector3(0, 0.55, 0), Vector3(l, 0.86, 0.7))
	for i in 7:   # panel seams on the queue side
		k.box("paint", STEEL.darkened(0.3), Vector3(-l * 0.5 + 1.0 * (i + 0.5), 0.55, 0.352), Vector3(0.01, 0.84, 0.004))
	k.box("paint", STEEL.lightened(0.1), Vector3(0, 1.0, 0), Vector3(l + 0.04, 0.03, 0.8))
	for i in 5:   # food wells
		var c := Vector3(-1.6 + i * 0.9, 1.0, -0.05)
		k.box("paint", STEEL.darkened(0.35), c + Vector3(0, 0.0, 0), Vector3(0.6, 0.018, 0.4))
		var food: Color = [Color(0.75, 0.6, 0.25), Color(0.85, 0.82, 0.72), Color(0.45, 0.3, 0.12), Color(0.35, 0.45, 0.18), Color(0.75, 0.6, 0.25)][i]
		k.box("cloth", food, c + Vector3(0, 0.012, 0), Vector3(0.54, 0.01, 0.34))
		if i % 2 == 0:
			k.box("paint", STEEL.lightened(0.05), c + Vector3(0.2, 0.06, 0), Vector3(0.22, 0.012, 0.36), Basis(Vector3.BACK, 0.6))   # lid propped
		k.lathe("paint", STEEL.lightened(0.1), c + Vector3(-0.15, 0.02, 0.05), Vector3.UP, PackedVector2Array([Vector2(0.0, 0),
			Vector2(0.045, 0.0), Vector2(0.045, 0.03), Vector2(0.0, 0.03)]), 10)
		k.tube("paint", STEEL.lightened(0.1), PackedVector3Array([c + Vector3(-0.15, 0.04, 0.05), c + Vector3(-0.1, 0.25, 0.2)]), 0.006, 4)
	# tray slide on brackets
	k.box("paint", STEEL.lightened(0.05), Vector3(0, 0.92, 0.55), Vector3(l, 0.02, 0.32))
	for z in [0.4, 0.68]:
		k.tube("paint", STEEL.darkened(0.1), PackedVector3Array([Vector3(-l * 0.5 + 0.2, 0.935, z), Vector3(l * 0.5 - 0.2, 0.935, z)]), 0.008, 5)
	for i in 6:
		k.box("paint", STEEL.darkened(0.2), Vector3(-l * 0.5 + 0.4 + i * 1.24, 0.85, 0.48), Vector3(0.03, 0.12, 0.26), Basis(Vector3.RIGHT, 0.5))
	# sneeze screen
	for i in 6:
		var x := -l * 0.5 + 0.3 + i * (l - 0.6) / 5.0
		k.cyl("paint", STEEL.lightened(0.1), Vector3(x, 1.02, 0.2), Vector3(x, 1.45, 0.2), 0.012, -1.0, 6)
	for y in [1.25, 1.45]:
		k.tube("paint", STEEL.lightened(0.1), PackedVector3Array([Vector3(-l * 0.5 + 0.3, y, 0.2), Vector3(l * 0.5 - 0.3, y, 0.2)]), 0.012, 6)
	# tray stack at the start
	for i in 8:
		k.box("paint", Color(0.5, 0.52, 0.52).lightened(0.02 * (i % 2)), Vector3(-l * 0.5 + 0.45, 1.03 + i * 0.022, 0.05), Vector3(0.45, 0.018, 0.35))
	# the hatch shutter in the kitchen wall behind
	var hz := -0.8
	k.box("paint", IRON.lightened(0.1), Vector3(0, 2.45, hz), Vector3(3.2, 0.22, 0.1))                           # housing
	for i in 12:
		k.box("paint", STEEL.darkened(0.15 + 0.05 * (i % 2)), Vector3(0, 1.42 + i * 0.075, hz), Vector3(3.0, 0.07, 0.03))
	k.box("paint", IRON.lightened(0.2), Vector3(0, 1.38, hz + 0.01), Vector3(3.0, 0.05, 0.05))
	for s in [-1.0, 1.0]:
		k.box("paint", IRON.lightened(0.1), Vector3(s * 1.53, 1.9, hz), Vector3(0.06, 1.1, 0.08))


## A wooden parts crate (D-1393), origin on the floor at its middle: planked sides between corner battens, a lid of
## three boards, stencilled marks, rope handles.
static func crate(k: PartKit, size: Vector3) -> void:
	var wood := Color(0.42, 0.3, 0.17)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var planks := 3
	for i in planks:
		var y := size.y * (i + 0.5) / planks
		var ph := size.y / planks - 0.008
		var c := wood.darkened(0.06 * ((i * 3) % 4))
		k.box("wood", c, Vector3(0, y, hz - 0.01), Vector3(size.x - 0.04, ph, 0.018))
		k.box("wood", c, Vector3(0, y, -hz + 0.01), Vector3(size.x - 0.04, ph, 0.018))
		k.box("wood", c.lightened(0.04), Vector3(hx - 0.01, y, 0), Vector3(0.018, ph, size.z - 0.04))
		k.box("wood", c.lightened(0.04), Vector3(-hx + 0.01, y, 0), Vector3(0.018, ph, size.z - 0.04))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.box("wood", wood.darkened(0.2), Vector3(sx * (hx - 0.025), size.y * 0.5, sz * (hz - 0.025)), Vector3(0.05, size.y, 0.05))
	for i in 3:
		k.box("wood", wood.lightened(0.05 * i), Vector3(0, size.y + 0.009, -hz + size.z * (i + 0.5) / 3.0), Vector3(size.x, 0.018, size.z / 3.0 - 0.006))
	k.box("paint_matte", Color(0.08, 0.08, 0.08), Vector3(-0.08, size.y * 0.55, hz + 0.001), Vector3(size.x * 0.45, 0.06, 0.002))   # stencil
	for sx in [-1.0, 1.0]:
		k.torus("rope", Color(0.55, 0.48, 0.32), Vector3(sx * (hx + 0.01), size.y * 0.7, 0), Vector3.RIGHT, 0.05, 0.008, 10, 4)


## A plain wooden desk (D-1393), origin on the floor at its middle, `w` m along x, the chair side +z: a top with a
## lipped edge on four square legs with rails, a drawer with a pull, a modesty panel at the back; `books`: an open
## book face down on its spine and a small stack of returns with a date stamp.
static func desk(k: PartKit, w: float, d: float, books := false) -> void:
	var wood := Color(0.36, 0.22, 0.12)
	k.box("wood", wood, Vector3(0, 0.755, 0), Vector3(w, 0.03, d))
	k.box("wood", wood.darkened(0.15), Vector3(0, 0.73, 0), Vector3(w - 0.06, 0.05, d - 0.06))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.box("wood", wood.darkened(0.1), Vector3(sx * (w * 0.5 - 0.05), 0.36, sz * (d * 0.5 - 0.05)), Vector3(0.05, 0.72, 0.05))
	k.box("wood", wood.darkened(0.05), Vector3(0, 0.45, -d * 0.5 + 0.04), Vector3(w - 0.12, 0.5, 0.018))
	k.box("wood", wood.lightened(0.05), Vector3(w * 0.25, 0.66, d * 0.5 - 0.03), Vector3(w * 0.35, 0.1, 0.02))
	k.box("paint", Color(0.55, 0.5, 0.3), Vector3(w * 0.25, 0.66, d * 0.5 - 0.015), Vector3(0.08, 0.015, 0.015))
	if books:
		var b := Vector3(-w * 0.2, 0.77, 0.05)
		for s in [-1.0, 1.0]:
			k.box("paint", Color(0.88, 0.85, 0.76), b + Vector3(s * 0.08, 0.012, 0), Vector3(0.15, 0.012, 0.22), Basis(Vector3.BACK, -s * 0.12))
		k.box("paint", Color(0.5, 0.1, 0.08), b + Vector3(0, 0.004, 0), Vector3(0.32, 0.006, 0.23))
		for i in 3:
			var c: Color = [Color(0.12, 0.25, 0.45), Color(0.15, 0.35, 0.18), Color(0.55, 0.42, 0.15)][i]
			k.box("paint", c, Vector3(w * 0.25, 0.79 + i * 0.035, -0.1), Vector3(0.2, 0.032, 0.28), Basis(Vector3.UP, 0.15 * (i - 1)))
		k.cyl("polymer", Color(0.1, 0.1, 0.1), Vector3(w * 0.38, 0.77, 0.15), Vector3(w * 0.38, 0.83, 0.15), 0.03, 0.02, 10)
		k.cyl("polymer", Color(0.4, 0.15, 0.1), Vector3(w * 0.38, 0.83, 0.15), Vector3(w * 0.38, 0.9, 0.15), 0.012, 0.018, 8)


# ---------------------------------------------------------------- the yard (D-1394)

const GALV := Color(0.5, 0.52, 0.53)          ## galvanised steel as light paint


## A yard fence post `h` m tall (origin at its foot, the outside +z): a round galvanised post in a concrete collar,
## a domed cap, the outward-leaning arm that carries the barbed strands, a tension band for the chain-link.
static func fence_post(k: PartKit, h: float) -> void:
	k.cyl("paint_matte", Color(0.34, 0.33, 0.31), Vector3(0, 0, 0), Vector3(0, 0.08, 0), 0.14, 0.12, 12)
	k.cyl("paint", GALV, Vector3(0, 0.08, 0), Vector3(0, h, 0), 0.045, -1.0, 10)
	k.lathe("paint", GALV.lightened(0.1), Vector3(0, h, 0), Vector3.UP, PackedVector2Array([Vector2(0.052, 0), Vector2(0.05, 0.03), Vector2(0.0, 0.05)]), 10)
	var a := Vector3(0, h - 0.35, 0.04)
	var b := Vector3(0, h + 0.35, 0.5)
	k.box("paint", GALV, (a + b) * 0.5, Vector3(0.04, (b - a).length(), 0.012), Basis(Vector3.RIGHT, atan2(b.z - a.z, b.y - a.y)))
	for t in [0.0, 0.5, 1.0]:
		k.box("paint", GALV.darkened(0.2), a.lerp(b, t) + Vector3(0, 0.01, 0), Vector3(0.05, 0.02, 0.02))
	for y in [0.4, h * 0.5, h - 0.3]:
		k.torus("paint", GALV.darkened(0.1), Vector3(0, y, 0), Vector3.UP, 0.052, 0.008, 10, 4)


## A run of the fence top, `l` m along +x (origin at the first post's foot, the outside +z): the top rail, three
## barbed strands along the leaning arms with their barbs, and a concertina coil of razor wire lying in the crook.
static func fence_top(k: PartKit, h: float, l: float) -> void:
	k.tube("paint", GALV, PackedVector3Array([Vector3(0, h - 0.1, 0), Vector3(l, h - 0.1, 0)]), 0.02, 6, false)
	var a := Vector3(0, h - 0.35, 0.04)
	var b := Vector3(0, h + 0.35, 0.5)
	for t in [0.33, 0.66, 1.0]:
		var p := a.lerp(b, t)
		k.tube("paint", GALV.darkened(0.15), PackedVector3Array([p, p + Vector3(l, 0, 0)]), 0.003, 3, false)
		var x := 0.1
		while x < l:
			k.box("paint", GALV.darkened(0.15), p + Vector3(x, 0, 0), Vector3(0.006, 0.03, 0.03), Basis(Vector3.RIGHT, 0.8))
			x += 0.15
	k.spring("paint", GALV.lightened(0.1), Vector3(0, h + 0.12, 0.28), Vector3(l, h + 0.12, 0.28), 0.24, 0.004, l / 0.22, 4)
	k.spring("paint", GALV.darkened(0.1), Vector3(0.1, h + 0.3, 0.2), Vector3(l, h + 0.3, 0.2), 0.2, 0.006, l / 0.35, 4)


## The yard gate (origin on the ground at the middle of its opening, `w` m wide, the outside +z): two heavy box
## posts in collars, a cross beam with a warning plate and a lamp, a sliding gate of a framed chain-link panel with
## diagonal braces and its bottom roller on a track, a lock box with a hasp.
static func yard_gate(k: PartKit, w: float, h: float) -> void:
	var iron := IRON.lightened(0.2)
	for s in [-1.0, 1.0]:
		k.box("paint", iron, Vector3(s * w * 0.5, h * 0.5, 0), Vector3(0.25, h, 0.25))
		k.box("paint_matte", Color(0.34, 0.33, 0.31), Vector3(s * w * 0.5, 0.06, 0), Vector3(0.5, 0.12, 0.5))
		k.box("paint", iron.lightened(0.1), Vector3(s * w * 0.5, h + 0.02, 0), Vector3(0.3, 0.04, 0.3))
	k.box("paint", iron, Vector3(0, h - 0.1, 0), Vector3(w + 0.25, 0.25, 0.25))
	k.box("paint", Color(0.85, 0.7, 0.05), Vector3(0, h - 0.1, 0.13), Vector3(1.2, 0.2, 0.01))
	k.box("paint", Color(0.85, 0.15, 0.1), Vector3(0, h - 0.1, 0.136), Vector3(1.0, 0.06, 0.004))
	k.box("paint", Color(0.2, 0.2, 0.2), Vector3(0.9, h + 0.1, 0.1), Vector3(0.22, 0.14, 0.2))
	k.box("glass", Color(0.9, 0.9, 0.8, 0.6), Vector3(0.9, h + 0.06, 0.2), Vector3(0.18, 0.08, 0.01))
	# the gate leaf (closed), a little inside the posts
	var gz := -0.18
	var gw := w - 0.3
	var gh := h - 0.5
	for y in [0.12, gh * 0.5, gh]:
		k.box("paint", iron, Vector3(0, y, gz), Vector3(gw, 0.06, 0.06))
	for x in [-gw * 0.5, 0.0, gw * 0.5]:
		k.box("paint", iron, Vector3(x, gh * 0.5 + 0.06, gz), Vector3(0.06, gh - 0.06, 0.06))
	for s in [-1.0, 1.0]:
		var ang := atan2(gh * 0.5 - 0.12, gw * 0.5)
		k.box("paint", iron, Vector3(s * gw * 0.25, gh * 0.25 + 0.09, gz), Vector3(sqrt(pow(gw * 0.5, 2) + pow(gh * 0.5 - 0.12, 2)), 0.04, 0.03), Basis(Vector3.BACK, s * ang))
	k.box("paint", Color(0.3, 0.3, 0.3), Vector3(0, 0.01, gz), Vector3(w + 2.0, 0.02, 0.1))                  # track
	for x in [-gw * 0.35, gw * 0.35]:
		k.cyl("paint", Color(0.2, 0.2, 0.2), Vector3(x, 0.06, gz - 0.05), Vector3(x, 0.06, gz + 0.05), 0.05, -1.0, 10)
	k.box("paint", Color(0.18, 0.2, 0.18), Vector3(gw * 0.5 - 0.15, 1.1, gz + 0.06), Vector3(0.2, 0.25, 0.08))   # lock box
	k.torus("paint", Color(0.6, 0.55, 0.3), Vector3(gw * 0.5 - 0.15, 0.95, gz + 0.11), Vector3.BACK, 0.03, 0.007, 10, 4)


## The guard booth (origin on the ground at its middle, 1.6 × 2.2 m, window side −x): rendered block walls with a
## plinth, a big sliding window with a steel frame and a counter, a flat roof slab overhanging with a drip edge, a
## door on +z with a number, a tube light under the overhang, an AC box, a cable to the roof.
static func guard_booth(k: PartKit) -> void:
	var wall := Color(0.55, 0.52, 0.45)
	var hx := 0.8
	var hz := 1.1
	var h := 2.5
	k.box("paint_matte", wall.darkened(0.35), Vector3(0, 0.15, 0), Vector3(hx * 2 + 0.06, 0.3, hz * 2 + 0.06))
	# walls with the window hole on −x (frame pieces)
	k.box("paint_matte", wall, Vector3(0, h * 0.5, 0), Vector3(hx * 2 - 0.02, h, hz * 2 - 0.02))
	k.box("glass", Color(0.12, 0.16, 0.18, 0.7), Vector3(-hx - 0.003, 1.6, 0), Vector3(0.01, 0.9, 1.4))
	for y in [1.15, 2.05]:
		k.box("paint", IRON.lightened(0.15), Vector3(-hx - 0.02, y, 0), Vector3(0.05, 0.05, 1.5))
	for z in [-0.72, 0.0, 0.72]:
		k.box("paint", IRON.lightened(0.15), Vector3(-hx - 0.02, 1.6, z), Vector3(0.05, 0.9, 0.04))
	k.box("paint", Color(0.4, 0.4, 0.4), Vector3(-hx - 0.12, 1.12, 0), Vector3(0.24, 0.04, 1.4))              # counter
	k.box("paint_matte", wall.lightened(0.15), Vector3(0, h + 0.08, 0), Vector3(hx * 2 + 0.6, 0.16, hz * 2 + 0.6))   # roof
	k.box("paint_matte", wall.darkened(0.25), Vector3(0, h + 0.0, 0), Vector3(hx * 2 + 0.62, 0.02, hz * 2 + 0.62))
	k.box("paint", Color(0.2, 0.3, 0.42), Vector3(0.2, 1.0, hz + 0.005), Vector3(0.8, 2.0, 0.02))             # door
	k.box("paint", Color(0.6, 0.55, 0.3), Vector3(-0.12, 1.0, hz + 0.025), Vector3(0.04, 0.12, 0.02))
	k.box("paint", Color(0.9, 0.9, 0.85), Vector3(0.2, 1.75, hz + 0.02), Vector3(0.2, 0.12, 0.005))
	k.box("glass", Color(0.9, 0.95, 1.0, 0.9), Vector3(-hx - 0.2, h - 0.04, 0), Vector3(0.05, 0.03, 0.9))     # tube
	k.box("paint", Color(0.75, 0.75, 0.72), Vector3(0.0, 2.0, -hz - 0.15), Vector3(0.7, 0.45, 0.28))         # AC box
	k.cyl("paint", Color(0.15, 0.15, 0.15), Vector3(0.0, 2.0, -hz - 0.3), Vector3(0.0, 2.0, -hz - 0.31), 0.17, -1.0, 16)


## Pull-up bars (origin on the ground between the posts, `w` m apart): two posts set in concrete, a knurled bar,
## a lower bar for dips; and the basketball hoop on its own pole (`hoop`): a cranked pole, a backboard with its
## painted square, the ring and a torn chain net.
static func pullup_bars(k: PartKit, w: float) -> void:
	for s in [-1.0, 1.0]:
		k.cyl("paint_matte", Color(0.34, 0.33, 0.31), Vector3(s * w * 0.5, 0, 0), Vector3(s * w * 0.5, 0.06, 0), 0.15, 0.13, 12)
		k.cyl("paint", Color(0.15, 0.3, 0.2), Vector3(s * w * 0.5, 0.06, 0), Vector3(s * w * 0.5, 2.3, 0), 0.04, -1.0, 10)
		k.lathe("paint", Color(0.15, 0.3, 0.2), Vector3(s * w * 0.5, 2.3, 0), Vector3.UP, PackedVector2Array([Vector2(0.045, 0), Vector2(0.0, 0.03)]), 10)
	k.cyl("paint", GALV.lightened(0.1), Vector3(-w * 0.5, 2.25, 0), Vector3(w * 0.5, 2.25, 0), 0.016, -1.0, 8)
	k.cyl("paint", GALV, Vector3(-w * 0.5, 1.2, 0), Vector3(w * 0.5, 1.2, 0), 0.02, -1.0, 8)


static func hoop(k: PartKit) -> void:
	var pole := Color(0.2, 0.22, 0.4)
	k.cyl("paint_matte", Color(0.34, 0.33, 0.31), Vector3(0, 0, 0), Vector3(0, 0.08, 0), 0.2, 0.18, 12)
	k.tube("paint", pole, PackedVector3Array([Vector3(0, 0.08, 0), Vector3(0, 2.6, 0), Vector3(0, 2.9, 0.25), Vector3(0, 3.0, 0.3)]), 0.07, 10)
	var bb := Vector3(0, 3.2, 0.35)
	k.box("paint", Color(0.85, 0.85, 0.82), bb, Vector3(1.2, 0.8, 0.03))
	k.box("paint", Color(0.7, 0.15, 0.1), bb + Vector3(0, -0.12, 0.017), Vector3(0.45, 0.32, 0.003))
	k.box("paint", Color(0.85, 0.85, 0.82), bb + Vector3(0, -0.12, 0.019), Vector3(0.39, 0.26, 0.003))
	var ring := bb + Vector3(0, -0.3, 0.27)
	k.torus("paint", Color(0.85, 0.35, 0.08), ring, Vector3.UP, 0.23, 0.01, 20, 5)
	k.box("paint", Color(0.85, 0.35, 0.08), bb + Vector3(0, -0.3, 0.05), Vector3(0.12, 0.02, 0.06))
	for i in 10:
		var a := TAU * i / 10.0
		var top := ring + Vector3(cos(a), 0, sin(a)) * 0.22
		var bot := ring + Vector3(cos(a + 0.3), -0.38 - 0.06 * float(i % 3), sin(a + 0.3)) * Vector3(0.14, 1, 0.14) + Vector3(0, -0.0, 0)
		k.cyl("paint", Color(0.55, 0.55, 0.52), top, Vector3(bot.x, ring.y - 0.38 - 0.05 * float(i % 3), bot.z), 0.003, -1.0, 3, false)


## The watchtower (origin on the ground at its middle): four steel legs on footings with cross-bracing, a ladder up
## the inside, a checker-plate platform at 5 m with a railing and kick plates, corner posts carrying a pitched tin
## roof, a searchlight on a yoke at the front corner (+x, +z) and a cable down a leg.
static func watchtower(k: PartKit) -> void:
	var s := IRON.lightened(0.18)
	var d := 0.9
	var top := 5.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.box("paint_matte", Color(0.34, 0.33, 0.31), Vector3(sx * d, 0.1, sz * d), Vector3(0.45, 0.2, 0.45))
			k.box("paint", s, Vector3(sx * d, top * 0.5, sz * d), Vector3(0.15, top, 0.15))
	for y0 in [0.4, 1.9, 3.4]:   # cross bracing in two bays per face
		for f in 4:
			var b := Basis(Vector3.UP, f * PI * 0.5)
			for sgn in [-1.0, 1.0]:
				var a := b * Vector3(-d, y0 + (0.0 if sgn > 0 else 1.4), d)
				var c := b * Vector3(d, y0 + (1.4 if sgn > 0 else 0.0), d)
				k.tube("paint", s.lightened(0.05), PackedVector3Array([a, c]), 0.025, 5, false)
			k.box("paint", s, b * Vector3(0, y0, d), Vector3(d * 2.0, 0.06, 0.06), b)
	for sx in [-0.22, 0.22]:   # ladder
		k.box("paint", GALV, Vector3(sx, top * 0.5, -d + 0.25), Vector3(0.04, top, 0.04))
	for i in 16:
		k.cyl("paint", GALV, Vector3(-0.22, 0.3 + i * 0.3, -d + 0.25), Vector3(0.22, 0.3 + i * 0.3, -d + 0.25), 0.014, -1.0, 6)
	k.box("paint", s, Vector3(0, top + 0.1, 0), Vector3(2.4, 0.2, 2.4))
	k.box("paint", GALV.darkened(0.2), Vector3(0, top + 0.205, 0), Vector3(2.36, 0.01, 2.36))
	for f in 4:
		var b := Basis(Vector3.UP, f * PI * 0.5)
		k.box("paint", s, b * Vector3(0, top + 0.3, 1.18), Vector3(2.4, 0.2, 0.02), b)                         # kick plate
		k.tube("paint", GALV, PackedVector3Array([b * Vector3(-1.18, top + 1.1, 1.18), b * Vector3(1.18, top + 1.1, 1.18)]), 0.025, 6)
		k.tube("paint", GALV, PackedVector3Array([b * Vector3(-1.18, top + 0.65, 1.18), b * Vector3(1.18, top + 0.65, 1.18)]), 0.018, 6)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			k.cyl("paint", s, Vector3(sx * 1.15, top + 0.2, sz * 1.15), Vector3(sx * 1.15, top + 1.35, sz * 1.15), 0.04, -1.0, 8)
	for side in [-1.0, 1.0]:   # pitched roof
		k.box("paint", Color(0.3, 0.32, 0.3), Vector3(0, top + 1.55, side * 0.68), Vector3(2.7, 0.03, 1.45), Basis(Vector3.RIGHT, side * 0.28))
	k.box("paint", Color(0.25, 0.27, 0.25), Vector3(0, top + 1.75, 0), Vector3(2.75, 0.06, 0.08))
	var sl := Vector3(0.9, top + 1.25, 0.9)
	k.box("paint", Color(0.2, 0.2, 0.2), sl + Vector3(0, -0.1, 0), Vector3(0.06, 0.2, 0.3))
	k.cyl("paint", Color(0.25, 0.25, 0.24), sl + Vector3(0, 0.05, -0.15), sl + Vector3(0, 0.05, 0.2), 0.14, 0.16, 16)
	k.cyl("glass", Color(0.95, 0.95, 0.85, 0.8), sl + Vector3(0, 0.05, 0.2), sl + Vector3(0, 0.05, 0.205), 0.15, -1.0, 16)
	k.tube("rubber", Color(0.05, 0.05, 0.05), PackedVector3Array([sl + Vector3(0, -0.2, 0), Vector3(d, top + 0.3, d), Vector3(d + 0.09, 0.5, d)]), 0.012, 5)


# ---------------------------------------------------------------- library, infirmary, laundry, solitary (D-1405)

## A library bookcase 1.6 × 2.0 × 0.34 (origin at its foot centre, the open front +z): plywood carcass with a kick
## plinth and a top cornice, five shelves sagging a touch, and real books on four of them, each its own height,
## thickness and cloth colour, some leaning, a few lying flat in piles, a gap here and there, catalogue labels
## on the spines.
static func bookcase(k: PartKit, seed: int) -> void:
	var wood := Color(0.3, 0.19, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	k.box("wood", wood.darkened(0.2), Vector3(0, 1.0, -0.15), Vector3(1.6, 2.0, 0.02))
	for sx: float in [-1.0, 1.0]:
		k.box("wood", wood, Vector3(sx * 0.785, 1.0, 0), Vector3(0.03, 2.0, 0.32))
	k.box("wood", wood.darkened(0.1), Vector3(0, 0.05, 0.13), Vector3(1.54, 0.1, 0.02))   # kick plinth
	k.box("wood", wood.lightened(0.05), Vector3(0, 2.02, 0.01), Vector3(1.66, 0.04, 0.36))   # cornice
	var spines := [Color(0.35, 0.06, 0.05), Color(0.06, 0.14, 0.3), Color(0.08, 0.22, 0.1), Color(0.45, 0.35, 0.12),
		Color(0.55, 0.52, 0.45), Color(0.12, 0.1, 0.09), Color(0.3, 0.16, 0.25), Color(0.6, 0.3, 0.08)]
	for s in 5:
		var y := 0.1 + s * 0.46
		k.box("wood", wood.lightened(0.04), Vector3(0, y, 0), Vector3(1.54, 0.025, 0.3))
		k.box("wood", wood.darkened(0.05), Vector3(0, y - 0.025, 0.145), Vector3(1.54, 0.03, 0.02))   # lipping
		if s == 4:
			continue
		var x := -0.75
		while x < 0.72:
			var roll := rng.randf()
			if roll < 0.06:   # a gap
				x += rng.randf_range(0.06, 0.15)
				continue
			if roll < 0.12 and x < 0.45:   # a flat pile
				var px := x + 0.14
				var py := y + 0.0125
				for b in rng.randi_range(2, 4):
					var bt := rng.randf_range(0.025, 0.045)
					k.box("cloth", spines[rng.randi() % spines.size()], Vector3(px, py + bt * 0.5, 0.0),
						Vector3(rng.randf_range(0.2, 0.26), bt, rng.randf_range(0.16, 0.22)), Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)))
					py += bt
				x += 0.3
				continue
			var t := rng.randf_range(0.022, 0.055)
			var h := rng.randf_range(0.2, 0.32)
			var d := rng.randf_range(0.15, 0.22)
			var lean := 0.0 if rng.randf() < 0.85 else rng.randf_range(0.15, 0.3)
			var col: Color = spines[rng.randi() % spines.size()]
			col = col.lightened(rng.randf_range(0.0, 0.12)).darkened(rng.randf_range(0.0, 0.15))
			var c := Vector3(x + t * 0.5 + lean * h * 0.5, y + 0.0125 + h * 0.5 * cos(lean), 0.1 - d * 0.5)
			k.box("cloth", col, c, Vector3(t, h, d), Basis(Vector3.BACK, -lean))
			k.box("paint", Color(0.82, 0.8, 0.72), c + Vector3(0, h * 0.5 - 0.04, d * 0.5 + 0.001), Vector3(t * 0.8, 0.012, 0.002), Basis(Vector3.BACK, -lean))   # page edges show as a pale top band
			if rng.randf() < 0.3:   # a catalogue sticker
				k.box("paint", Color(0.85, 0.83, 0.75), c + Vector3(0, -h * 0.3, d * 0.5 + 0.002), Vector3(t * 0.7, 0.03, 0.002), Basis(Vector3.BACK, -lean))
			x += t + 0.002 + (sin(lean) * h if lean > 0.0 else 0.0)


## A hospital bed 1.9 × 0.85 (origin at its foot centre, long along x, the side you get in +z): a tubular steel
## frame on castors, head and foot boards of bent tube with infill panels, a crank handle at the foot, a thin
## mattress in green plastic, a sheet folded down, a pillow and a grey blanket, a chart clipboard on the foot rail.
static func hospital_bed(k: PartKit) -> void:
	var tube := Color(0.62, 0.64, 0.66)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := Vector3(sx * 0.9, 0, sz * 0.38)
			k.cyl("paint", tube, p + Vector3(0, 0.12, 0), p + Vector3(0, 0.5, 0), 0.016, -1.0, 8)
			k.box("rubber", Color(0.03, 0.03, 0.03), p + Vector3(0, 0.05, 0), Vector3(0.03, 0.1, 0.1))   # castor
			k.cyl("metal_dark", Color(0.1, 0.1, 0.1), p + Vector3(0, 0.1, 0), p + Vector3(0, 0.13, 0), 0.025, -1.0, 8)
		var end := Vector3(sx * 0.92, 0, 0)
		var top := 0.95 if sx < 0.0 else 0.75
		k.tube("paint", tube, PackedVector3Array([end + Vector3(0, 0.12, -0.38), end + Vector3(0, top, -0.38), end + Vector3(0, top + 0.03, -0.3),
			end + Vector3(0, top + 0.03, 0.3), end + Vector3(0, top, 0.38), end + Vector3(0, 0.12, 0.38)]), 0.016, 8, false)
		k.box("paint", Color(0.55, 0.6, 0.62), end + Vector3(0, (top + 0.45) * 0.5, 0), Vector3(0.015, top - 0.5, 0.7))
	for sz: float in [-1.0, 1.0]:   # side rails of the spring frame
		k.cyl("paint", tube, Vector3(-0.92, 0.45, sz * 0.38), Vector3(0.92, 0.45, sz * 0.38), 0.018, -1.0, 8)
	for i in 8:
		k.box("metal", tube.darkened(0.3), Vector3(-0.8 + i * 0.23, 0.45, 0), Vector3(0.02, 0.01, 0.74))
	k.cyl("metal", tube, Vector3(0.95, 0.3, 0.1), Vector3(1.05, 0.3, 0.1), 0.01, -1.0, 6)   # crank
	k.cyl("polymer", Color(0.05, 0.05, 0.05), Vector3(1.05, 0.3, 0.1), Vector3(1.05, 0.22, 0.1), 0.014, -1.0, 6)
	k.blob("plastic_gloss", Color(0.12, 0.25, 0.2), Vector3(0, 0.52, 0), Vector3(0.9, 0.06, 0.38), Basis(), 0.25, 12, 6)
	k.blob("fabric", Color(0.78, 0.78, 0.74), Vector3(0.15, 0.575, 0), Vector3(0.72, 0.025, 0.4), Basis(), 0.25, 12, 6)   # sheet
	k.blob("fabric", Color(0.28, 0.29, 0.3), Vector3(0.35, 0.6, 0.02), Vector3(0.5, 0.035, 0.41), Basis(), 0.3, 12, 6)   # blanket
	k.blob("fabric", Color(0.85, 0.84, 0.8), Vector3(0.08, 0.64, 0.02), Vector3(0.05, 0.04, 0.42), Basis(), 0.35, 6, 6)   # fold
	k.blob("fabric", Color(0.86, 0.86, 0.83), Vector3(-0.72, 0.62, 0), Vector3(0.16, 0.06, 0.3), Basis(Vector3.UP, 0.05), 0.5, 10, 6)
	k.box("polymer", Color(0.35, 0.25, 0.12), Vector3(0.94, 0.62, 0.15), Vector3(0.01, 0.3, 0.22))   # chart board
	k.box("paint", Color(0.88, 0.88, 0.85), Vector3(0.946, 0.61, 0.15), Vector3(0.002, 0.26, 0.2))
	k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(0.948, 0.75, 0.15), Vector3(0.006, 0.03, 0.08))


## A medicine cabinet 0.6 × 1.8 × 0.5 (foot centre, doors +z): white enamelled steel, a glazed top half with shelves
## of bottles, boxes and a kidney dish, two solid doors below, a first-aid sign (white cross on green), a padlock hasp.
static func med_cabinet(k: PartKit) -> void:
	var enamel := Color(0.72, 0.73, 0.71)
	k.box("paint", enamel, Vector3(0, 0.92, -0.02), Vector3(0.6, 1.76, 0.46))
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", Color(0.1, 0.1, 0.1), Vector3(sx * 0.27, 0.02, 0.17), Vector3(0.04, 0.04, 0.04))   # feet
	k.box("paint", enamel.darkened(0.08), Vector3(0, 1.26, 0.212), Vector3(0.56, 0.86, 0.01))
	k.box("glass", Color(0.4, 0.45, 0.45, 0.3), Vector3(0, 1.26, 0.22), Vector3(0.48, 0.78, 0.006))
	for s in 3:
		var y := 0.92 + s * 0.25
		k.box("glass", Color(0.5, 0.55, 0.55), Vector3(0, y, 0.0), Vector3(0.5, 0.01, 0.36))
		for b in 5:
			var bc: Color = [Color(0.4, 0.2, 0.05), Color(0.85, 0.85, 0.82), Color(0.1, 0.25, 0.4), Color(0.6, 0.15, 0.1)][(s + b) % 4]
			if (s + b) % 3 == 0:
				k.box("paint", bc, Vector3(-0.19 + b * 0.095, y + 0.06, 0.02), Vector3(0.07, 0.11, 0.05))
			else:
				k.cyl("plastic_gloss", bc, Vector3(-0.19 + b * 0.095, y + 0.005, 0.03), Vector3(-0.19 + b * 0.095, y + 0.13, 0.03), 0.025, -1.0, 8)
				k.cyl("plastic_gloss", Color(0.9, 0.9, 0.88), Vector3(-0.19 + b * 0.095, y + 0.13, 0.03), Vector3(-0.19 + b * 0.095, y + 0.15, 0.03), 0.015, -1.0, 8)
	for sx: float in [-1.0, 1.0]:
		k.box("paint", enamel.darkened(0.04), Vector3(sx * 0.142, 0.43, 0.212), Vector3(0.27, 0.74, 0.012))
		k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(sx * 0.03, 0.6, 0.225), Vector3(0.012, 0.1, 0.012))
	k.box("paint_matte", Color(0.0, 0.45, 0.22), Vector3(0, 1.62, 0.223), Vector3(0.16, 0.16, 0.002))   # first-aid sign (D-1450)
	k.box("paint_matte", Color(0.95, 0.95, 0.93), Vector3(0, 1.62, 0.2245), Vector3(0.11, 0.035, 0.002))
	k.box("paint_matte", Color(0.95, 0.95, 0.93), Vector3(0, 1.62, 0.2245), Vector3(0.035, 0.11, 0.002))
	k.box("metal", Color(0.25, 0.22, 0.12), Vector3(0, 0.82, 0.23), Vector3(0.04, 0.05, 0.02))   # hasp and lock


## A coin-free industrial washer 0.9 × 1.0 × 1.2 (foot centre, the door +z): a grey cabinet on a plinth, a round
## porthole door with a chrome ring and a dark glass bowl, a control strip with dials and a lamp, a detergent
## drawer, hoses behind, a heap of grey prison sheets on top.
static func washer(k: PartKit, seed: int) -> void:
	var body := Color(0.38, 0.4, 0.42)
	k.box("paint", body, Vector3(0, 0.53, -0.02), Vector3(0.9, 0.94, 1.12))
	k.box("metal_dark", Color(0.06, 0.06, 0.06), Vector3(0, 0.03, 0), Vector3(0.86, 0.06, 1.1))
	k.box("paint", body.darkened(0.15), Vector3(0, 0.92, 0.545), Vector3(0.9, 0.14, 0.03))   # control strip
	for i in 3:
		k.cyl("polymer", Color(0.05, 0.05, 0.05), Vector3(-0.25 + i * 0.16, 0.92, 0.56), Vector3(-0.25 + i * 0.16, 0.92, 0.585), 0.03, -1.0, 12)
	k.box("paint", Color(0.85, 0.5, 0.05) if seed % 2 == 0 else Color(0.1, 0.5, 0.1), Vector3(0.3, 0.92, 0.562), Vector3(0.025, 0.025, 0.01))
	k.box("paint", body.lightened(0.1), Vector3(0.32, 0.8, 0.54), Vector3(0.18, 0.06, 0.02))   # drawer
	k.torus("chrome", Color(0.7, 0.7, 0.7), Vector3(0, 0.46, 0.56), Vector3.BACK, 0.24, 0.035, 24, 8)
	k.cyl("glass", Color(0.05, 0.06, 0.07), Vector3(0, 0.46, 0.53), Vector3(0, 0.46, 0.58), 0.21, -1.0, 24)
	k.blob("fabric", Color(0.4, 0.41, 0.4), Vector3(0, 0.4, 0.45), Vector3(0.18, 0.1, 0.05), Basis(), 0.6, 10, 6)   # wash in the drum
	k.box("metal_bright", Color(0.6, 0.6, 0.6), Vector3(0.27, 0.46, 0.57), Vector3(0.04, 0.12, 0.03))   # latch
	k.tube("rubber", Color(0.04, 0.04, 0.04), PackedVector3Array([Vector3(0.25, 0.8, -0.58), Vector3(0.25, 0.9, -0.66), Vector3(0.3, 1.4, -0.66)]), 0.02, 8, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for i in 3:
		k.blob("fabric", Color(0.3, 0.31, 0.3).darkened(rng.randf() * 0.15), Vector3(rng.randf_range(-0.2, 0.2), 1.04 + i * 0.05,
			rng.randf_range(-0.3, 0.3)), Vector3(0.32, 0.04, 0.4), Basis(Vector3.UP, rng.randf() * PI), 0.35, 10, 6)


## Solitary's fittings (origin at the cell's floor centre, the cell 3 × 3 m, the door wall +z): a poured concrete
## sleeping plinth with a thin mattress against the back wall, a stainless toilet in a corner, a steel door with a
## food hatch on the inside of the front wall, a caged bulb on the ceiling, scratched tally marks on the wall.
static func solitary(k: PartKit) -> void:
	var conc := Color(0.2, 0.195, 0.18)
	k.box("paint_matte", conc, Vector3(0, 0.15, -1.0), Vector3(1.9, 0.3, 0.7))
	k.blob("plastic_gloss", Color(0.1, 0.14, 0.18), Vector3(0, 0.33, -1.0), Vector3(0.9, 0.035, 0.33), Basis(), 0.25, 12, 6)
	k.blob("fabric", Color(0.25, 0.24, 0.22), Vector3(0.4, 0.38, -0.98), Vector3(0.3, 0.04, 0.3), Basis(Vector3.UP, 0.2), 0.5, 10, 6)
	var t := Vector3(1.0, 0, 0.9)   # toilet
	k.lathe("paint", STEEL.lightened(0.2), t, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.12, 0.25), Vector2(0.2, 0.4),
		Vector2(0.18, 0.42), Vector2(0.0, 0.35)]), 16, 0.0, false)
	k.box("paint", STEEL.lightened(0.1), t + Vector3(0.18, 0.55, 0), Vector3(0.12, 0.3, 0.4))
	var door := Vector3(0, 0, 1.29)
	k.box("paint", Color(0.18, 0.2, 0.2), door + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.02))
	k.box("paint", Color(0.14, 0.15, 0.15), door + Vector3(0, 1.0, 0.0), Vector3(1.0, 2.1, 0.012))
	k.box("metal_dark", Color(0.06, 0.06, 0.06), door + Vector3(0, 1.05, -0.012), Vector3(0.36, 0.16, 0.01))   # hatch
	k.box("glass", Color(0.08, 0.1, 0.1), door + Vector3(0, 1.6, -0.012), Vector3(0.1, 0.22, 0.008))   # spy slot
	for y: float in [0.3, 1.7]:
		k.cyl("metal", IRON, door + Vector3(-0.47, y - 0.1, -0.01), door + Vector3(-0.47, y + 0.1, -0.01), 0.02, -1.0, 8)
	k.box("metal", IRON, Vector3(0, 2.62, 0), Vector3(0.26, 0.05, 0.26))
	for i in 4:
		var a := i * PI * 0.5
		k.box("metal", IRON, Vector3(cos(a) * 0.1, 2.55, sin(a) * 0.1), Vector3(0.01, 0.12, 0.01))
	for g in 3:   # tally marks: groups of four and a cross stroke
		var base := Vector3(-1.29, 1.3, -0.6 + g * 0.18)
		for m in 4:
			k.box("paint_matte", conc.lightened(0.35), base + Vector3(0, 0, m * 0.03), Vector3(0.002, 0.12, 0.006))
		k.box("paint_matte", conc.lightened(0.35), base + Vector3(0, 0, 0.045), Vector3(0.002, 0.006, 0.14), Basis(Vector3.RIGHT, 0.7))


## The old storm drain under the block (D-1406; origin at the floor centre of the near end, running `l` m along
## +z, `w` wide inside, 2.2 m to the soffit): brick walls laid in courses with recessed mortar and patches of
## newer brick, a green slime line and white lime bloom near the floor, concrete walkways with a worn kerb
## either side of a channel of black water with floating scum, a rusty main and a cable conduit on brackets,
## brick arch ribs, iron rungs up the shaft at the near end, rubbish washed against the kerb.
static func drain(k: PartKit, w: float, l: float) -> void:
	var brick := Color(0.2, 0.08, 0.05)
	var mortar := Color(0.12, 0.11, 0.1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	var hw := w * 0.5
	var mid := l * 0.5
	for s: float in [-1.0, 1.0]:
		var x := s * hw
		k.box("paint_matte", mortar, Vector3(x - s * 0.005, 1.1, mid), Vector3(0.01, 2.2, l))
		var rows := 28
		for r in rows:
			var y := 0.04 + r * 0.077
			var c := brick.lerp(Color(0.16, 0.1, 0.07), rng.randf() * 0.5).darkened(rng.randf() * 0.2)
			k.box("raw", c, Vector3(x - s * 0.012, y + 0.035, mid), Vector3(0.012, 0.065, l))
		for p in 6:   # newer brick patches and a blocked-off pipe mouth
			var pz := rng.randf_range(2.0, l - 2.0)
			var py := rng.randf_range(0.6, 1.8)
			k.box("raw", Color(0.3, 0.12, 0.06), Vector3(x - s * 0.02, py, pz), Vector3(0.01, rng.randf_range(0.3, 0.6), rng.randf_range(0.4, 1.2)))
		k.box("paint_matte", Color(0.03, 0.06, 0.03), Vector3(x - s * 0.022, 0.3, mid), Vector3(0.004, 0.25, l))   # slime line
		for b in 10:
			k.box("paint_matte", Color(0.5, 0.5, 0.46), Vector3(x - s * 0.024, rng.randf_range(0.5, 1.6), rng.randf_range(1.0, l - 1.0)),
				Vector3(0.003, rng.randf_range(0.2, 0.7), rng.randf_range(0.05, 0.3)))   # lime bloom
		# Walkway with kerb, the channel side chipped.
		var wx := s * (hw - 0.45)
		k.box("paint_matte", Color(0.16, 0.155, 0.145), Vector3(wx, 0.05, mid), Vector3(0.9, 0.1, l))
		k.box("paint_matte", Color(0.22, 0.21, 0.2), Vector3(s * 0.43, 0.06, mid), Vector3(0.06, 0.12, l))
		# Pipes on brackets.
		var px := s * (hw - 0.14)
		k.cyl("metal", Color(0.14, 0.06, 0.03) if s < 0.0 else Color(0.08, 0.08, 0.08), Vector3(px, 1.85, 0.1), Vector3(px, 1.85, l - 0.1),
			0.07 if s < 0.0 else 0.035, -1.0, 10, false)
		for i in int(l / 2.5):
			var bz := 1.0 + i * 2.5
			k.box("metal_dark", Color(0.1, 0.05, 0.03), Vector3(s * (hw - 0.07), 1.85 - 0.08, bz), Vector3(0.14, 0.02, 0.05))
	# The channel: black water, scum, rubbish against the kerb.
	k.box("paint_matte", Color(0.05, 0.05, 0.045), Vector3(0, -0.06, mid), Vector3(0.8, 0.02, l))
	k.box("glass", Color(0.01, 0.012, 0.012), Vector3(0, 0.01, mid), Vector3(0.8, 0.005, l))
	for i in 14:
		var c := Vector3(rng.randf_range(-0.3, 0.3), 0.016, rng.randf_range(0.5, l - 0.5))
		k.box("paint_matte", Color(0.12, 0.12, 0.09), c, Vector3(rng.randf_range(0.05, 0.25), 0.003, rng.randf_range(0.1, 0.5)), Basis(Vector3.UP, rng.randf() * PI))
	for i in 6:
		var c := Vector3(rng.randf_range(-0.38, 0.38), 0.03, rng.randf_range(1.0, l - 1.0))
		if i % 2 == 0:
			k.cyl("plastic_gloss", Color(0.2, 0.3, 0.35), c, c + Vector3(0.18, 0, 0.05), 0.035, -1.0, 8)   # a bottle
		else:
			k.blob("plastic_gloss", Color(0.05, 0.05, 0.05), c, Vector3(0.12, 0.04, 0.1), Basis(Vector3.UP, rng.randf() * PI), 0.6, 8, 5)
	# Soffit and arch ribs.
	k.box("raw", brick.darkened(0.3), Vector3(0, 2.195, mid), Vector3(w, 0.01, l))
	var z := 3.0
	while z < l - 1.0:
		for s: float in [-1.0, 1.0]:
			k.box("raw", brick.darkened(0.1), Vector3(s * (hw - 0.06), 1.1, z), Vector3(0.12, 2.2, 0.25))
		k.box("raw", brick.darkened(0.1), Vector3(0, 2.13, z), Vector3(w, 0.14, 0.25))
		z += 6.0
	# Rungs up the shaft at the near end.
	for i in 7:
		var y := 0.35 + i * 0.3
		k.tube("metal", Color(0.12, 0.07, 0.04), PackedVector3Array([Vector3(-0.2, y, 0.4), Vector3(-0.2, y, 0.52), Vector3(0.2, y, 0.52),
			Vector3(0.2, y, 0.4)]), 0.014, 6, false)


## The compound's perimeter wall (D-1407; origin at its foot centre, `l` m along x, `h` high, 0.5 thick, both faces
## dressed): cast concrete panels between pilasters every 3 m with recessed joints, a plinth, a sloped coping, rain
## stains running down from the top and green damp rising from the foot, Y-posts on top carrying coiled razor
## wire, a floodlight on every fourth pilaster.
static func perimeter_wall(k: PartKit, l: float, h: float) -> void:
	var conc := Color(0.17, 0.168, 0.158)
	# One old limewashed coat (C-14): damp rising, runs under the coping, flakes and cracks come from the plaster shader.
	# Before, its stains were flat dark bars.
	if DisplayServer.get_name() != "headless":
		if _wall_coat == null:
			_wall_coat = NightKit.plaster(Color("857f70"), 0.0, 0.42, 1.0)
			_wall_coat.set_shader_parameter("room_h", 99.0)
			_wall_coat.set_shader_parameter("storey", 7.6)
			_wall_coat.set_shader_parameter("under", Color("6f6b62"))
		k.custom_mats["wall_coat"] = _wall_coat
	k.box("wall_coat", conc, Vector3(0, h * 0.5, 0), Vector3(l, h, 0.46))
	for s: float in [-1.0, 1.0]:
		var z := s * 0.23
		k.box("raw", conc.darkened(0.3), Vector3(0, 0.15, z + s * 0.02), Vector3(l, 0.3, 0.04))   # plinth
		var n := int(l / 3.0)
		for i in n + 1:
			var x := -l * 0.5 + i * l / float(n)
			k.box("wall_coat", conc, Vector3(x, h * 0.5, z + s * 0.05), Vector3(0.4, h, 0.1))
			k.box("wall_coat", conc, Vector3(x, h * 0.42, z + s * 0.12), Vector3(0.5, h * 0.84, 0.16) if i % 3 == 0 else Vector3(0.4, 0.1, 0.12))
	k.box("paint_matte", conc.lightened(0.08), Vector3(0, h + 0.06, 0), Vector3(l, 0.12, 0.6))   # coping
	# Y-posts with razor wire coiled between.
	var posts := int(l / 3.0)
	for i in posts + 1:
		var x := -l * 0.5 + i * l / float(posts)
		k.box("metal", Color(0.2, 0.2, 0.2), Vector3(x, h + 0.35, 0), Vector3(0.05, 0.5, 0.05))
		for s: float in [-1.0, 1.0]:
			k.box("metal", Color(0.2, 0.2, 0.2), Vector3(x, h + 0.68, s * 0.14), Vector3(0.04, 0.4, 0.04), Basis(Vector3.RIGHT, -s * 0.6))
		if i % 4 == 2:   # a floodlight
			k.box("metal_dark", Color(0.05, 0.05, 0.05), Vector3(x, h + 0.75, 0.15), Vector3(0.3, 0.2, 0.15))
			k.box("glass", Color(0.9, 0.9, 0.8), Vector3(x, h + 0.75, 0.23), Vector3(0.26, 0.16, 0.01))
	var pts := PackedVector3Array()
	var steps := int(l / 0.05)
	for i in steps + 1:
		var x := -l * 0.5 + i * 0.05
		var a := i * 0.05 / 0.4 * TAU
		pts.append(Vector3(x + sin(a) * 0.04, h + 0.55 + cos(a) * 0.25, sin(a) * 0.25))
	k.tube("metal_bright", Color(0.55, 0.56, 0.57), pts, 0.006, 3, false)


## The drain's outflow headwall at the river (D-1407; origin at its foot centre, the mouth facing +z): a concrete
## headwall with wing walls, the round pipe mouth with a hinged grille hanging open, green weed and a tide line,
## a trickle of black water out over a stained apron.
static func outflow(k: PartKit) -> void:
	var conc := Color(0.2, 0.2, 0.19)
	k.box("paint_matte", conc, Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 0.3))
	k.box("paint_matte", conc.lightened(0.06), Vector3(0, 1.24, 0), Vector3(2.5, 0.08, 0.36))
	for s: float in [-1.0, 1.0]:
		k.box("paint_matte", conc.darkened(0.05), Vector3(s * 1.3, 0.45, 0.35), Vector3(0.2, 0.9, 0.8), Basis(Vector3.UP, s * 0.3))
	k.cyl("paint_matte", Color(0.01, 0.01, 0.01), Vector3(0, 0.55, 0.0), Vector3(0, 0.55, 0.152), 0.42, -1.0, 20)
	k.torus("paint_matte", conc.lightened(0.04), Vector3(0, 0.55, 0.16), Vector3.BACK, 0.45, 0.05, 24, 6)
	k.box("paint_matte", Color(0.04, 0.08, 0.03), Vector3(0, 0.18, 0.152), Vector3(2.4, 0.3, 0.004))
	k.push(Transform3D(Basis(Vector3.UP, -1.1), Vector3(-0.45, 0.55, 0.2)))   # grille, hinged on the left, swung open
	for i in 7:
		k.box("metal", Color(0.14, 0.06, 0.03), Vector3(0.1 + i * 0.12, 0, 0), Vector3(0.025, 0.8, 0.025))
	for y: float in [-0.3, 0.0, 0.3]:
		k.box("metal", Color(0.14, 0.06, 0.03), Vector3(0.46, y, 0), Vector3(0.84, 0.03, 0.02))
	k.pop()
	k.box("paint_matte", conc.darkened(0.3), Vector3(0, 0.01, 0.9), Vector3(2.2, 0.02, 1.5))
	k.box("glass", Color(0.01, 0.012, 0.012), Vector3(0, 0.025, 0.9), Vector3(0.6, 0.01, 1.5))


## A steel door frame wrapping a wall opening (D-1422; origin at the opening's foot centre, opening `w` wide along x
## and `h` high in a wall `t` thick along z): pressed-steel jambs and head with face flanges both sides, a stop
## strip, three hinge knuckles, a strike plate, a steel threshold, the paint chipped bright at knee height.
static func door_frame(k: PartKit, w: float, h: float, t: float) -> void:
	var paint := Color(0.16, 0.2, 0.24)
	var fl := 0.06
	for s: float in [-1.0, 1.0]:
		var x := s * (w * 0.5 - 0.02)
		k.box("paint", paint, Vector3(x, h * 0.5, 0), Vector3(0.04, h, t + 0.02))   # the jamb in the reveal
		for f: float in [-1.0, 1.0]:
			k.box("paint", paint, Vector3(s * (w * 0.5 + fl * 0.5 - 0.02), h * 0.5, f * (t * 0.5 + 0.006)), Vector3(fl, h, 0.012))
		k.box("paint", paint.lightened(0.05), Vector3(s * (w * 0.5 - 0.05), h * 0.5, -0.02), Vector3(0.025, h, 0.05))   # stop
		k.box("paint", Color(0.35, 0.35, 0.34), Vector3(s * (w * 0.5 - 0.045), 0.5, t * 0.5 + 0.013), Vector3(0.012, 0.18, 0.003))   # chip
	k.box("paint", paint, Vector3(0, h - 0.02, 0), Vector3(w, 0.04, t + 0.02))
	for f: float in [-1.0, 1.0]:
		k.box("paint", paint, Vector3(0, h + fl * 0.5 - 0.02, f * (t * 0.5 + 0.006)), Vector3(w + fl * 2.0, fl, 0.012))
	for y: float in [0.25, h * 0.5, h - 0.3]:
		k.cyl("paint", paint.darkened(0.3), Vector3(-w * 0.5 + 0.03, y - 0.06, -0.05), Vector3(-w * 0.5 + 0.03, y + 0.06, -0.05), 0.012, -1.0, 6)
	k.box("paint", Color(0.5, 0.5, 0.48), Vector3(w * 0.5 - 0.042, 1.05, -0.02), Vector3(0.006, 0.16, 0.03))   # strike
	k.box("paint", Color(0.24, 0.24, 0.23), Vector3(0, 0.006, 0), Vector3(w - 0.04, 0.012, t + 0.06))   # threshold
	for i in 6:
		k.box("paint", Color(0.18, 0.18, 0.17), Vector3(-w * 0.5 + 0.1 + i * (w - 0.2) / 5.0, 0.013, 0), Vector3(0.008, 0.002, t))


## An enamelled door sign (D-1422; origin at its back centre on the wall, facing +z): a blue plate with a white
## rim, the room's number and its name in white, two dome screws, a rust bloom where the enamel chipped.
static func door_sign(k: PartKit, w: float, number := 1, word := "CELLS") -> void:
	var blue := Color(0.03, 0.08, 0.2)
	var white := Color(0.75, 0.76, 0.74)
	k.box("paint", white, Vector3(0, 0, 0.006), Vector3(w, 0.28, 0.012))
	k.box("paint", blue, Vector3(0, 0, 0.013), Vector3(w - 0.03, 0.25, 0.004))
	k.box("paint", white, Vector3(-w * 0.5 + 0.13, 0, 0.016), Vector3(0.14, 0.16, 0.003))   # the number tile
	k.words("paint", blue, str(number), Vector3(-w * 0.5 + 0.13, 0, 0.0185), Vector3.RIGHT, Vector3.UP, 0.12)
	k.words("paint", white, word, Vector3(0.11, 0, 0.0165), Vector3.RIGHT, Vector3.UP, 0.1)   # was a row of plain blocks (C-14)
	for s: float in [-1.0, 1.0]:
		k.blob("paint", Color(0.5, 0.5, 0.48), Vector3(s * (w * 0.5 - 0.035), 0, 0.016), Vector3(0.008, 0.008, 0.005), Basis(), 0.9, 6, 4)
	k.box("paint", Color(0.2, 0.09, 0.03), Vector3(w * 0.5 - 0.1, -0.1, 0.016), Vector3(0.05, 0.03, 0.002))


## A drain's end bulkhead (D-1423; origin at its foot centre, `w` wide, 2.2 high, facing +z): courses of brick with
## a silt line, a lime bloom and, at the river end, a rusted bar grille over a dark culvert mouth.
static func drain_end(k: PartKit, w: float, grille: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 913 if grille else 912
	k.box("paint_matte", Color(0.12, 0.11, 0.1), Vector3(0, 1.1, -0.005), Vector3(w, 2.2, 0.01))
	for r in 28:
		var y := 0.04 + r * 0.077
		var x := -w * 0.5 + (0.0 if r % 2 == 0 else -0.11)
		while x < w * 0.5:
			var x0 := maxf(x, -w * 0.5)
			var x1 := minf(x + 0.22, w * 0.5)
			x += 0.23
			if x1 - x0 < 0.04:
				continue
			if grille and absf((x0 + x1) * 0.5) < 0.55 and y > 0.2 and y < 1.5:
				continue
			k.box("raw", Color(0.2, 0.08, 0.05).lerp(Color(0.16, 0.1, 0.07), rng.randf() * 0.5).darkened(rng.randf() * 0.2),
				Vector3((x0 + x1) * 0.5, y + 0.035, 0.006), Vector3(x1 - x0 - 0.01, 0.065, 0.012))
	k.box("paint_matte", Color(0.03, 0.06, 0.03), Vector3(0, 0.3, 0.014), Vector3(w, 0.25, 0.004))   # silt line
	k.box("paint_matte", Color(0.5, 0.5, 0.46), Vector3(rng.randf_range(-0.8, 0.8), 1.7, 0.015), Vector3(0.3, 0.4, 0.003))   # lime bloom
	if grille:
		k.box("paint_matte", Color(0.005, 0.006, 0.006), Vector3(0, 0.85, -0.2), Vector3(1.1, 1.3, 0.02))   # the dark beyond
		var rust := Color(0.16, 0.07, 0.03)
		for y: float in [0.22, 0.85, 1.48]:
			k.box("metal", rust, Vector3(0, y, 0.03), Vector3(1.12, 0.05, 0.02))
		for i in 9:
			k.cyl("metal", rust.lerp(Color(0.1, 0.1, 0.1), float(i % 3 == 0) * 0.5), Vector3(-0.52 + i * 0.13, 0.2, 0.04), Vector3(-0.52 + i * 0.13, 1.5, 0.04), 0.014, -1.0, 6)


## A surface drain grate (D-1423; origin at its middle, 0.9 × 0.6, set in the floor): a cast frame, cross bars with
## a raised grid on them, a lifting slot, grime in the joints.
static func surface_grate(k: PartKit) -> void:
	var cast := Color(0.07, 0.07, 0.068)
	k.box("paint_matte", Color(0.01, 0.01, 0.01), Vector3(0, -0.006, 0), Vector3(0.84, 0.004, 0.54))   # the dark below
	for s: float in [-1.0, 1.0]:
		k.box("metal", cast, Vector3(s * 0.43, 0.006, 0), Vector3(0.04, 0.02, 0.6))
		k.box("metal", cast, Vector3(0, 0.006, s * 0.28), Vector3(0.9, 0.02, 0.04))
	for i in 11:
		k.box("metal", cast.lightened(0.04), Vector3(-0.375 + i * 0.075, 0.004, 0), Vector3(0.028, 0.025, 0.52))
	for j in 3:
		k.box("metal", cast, Vector3(0, 0.003, -0.15 + j * 0.15), Vector3(0.82, 0.022, 0.02))
	k.box("paint_matte", Color(0.0, 0.0, 0.0), Vector3(0.33, 0.012, 0.22), Vector3(0.08, 0.003, 0.02))   # lifting slot


## The infirmary's steel door (D-1424; origin at the leaf's middle, `w` wide along x, `h` high, facing ±z): a
## pressed leaf with a raised panel, a wired-glass vision slot, a kick plate, a lever handle and a deadlock both
## sides, three butt hinges, a first-aid sign (white cross on green).
static func steel_door(k: PartKit, w: float, h: float) -> void:
	var paint := Color(0.17, 0.2, 0.22)
	k.box("paint", paint, Vector3.ZERO, Vector3(w, h, 0.06))
	for s: float in [-1.0, 1.0]:
		var f := s * 0.03
		k.box("paint", paint.lightened(0.04), Vector3(0, -0.25, f + s * 0.004), Vector3(w - 0.3, h * 0.45, 0.008))   # raised panel
		k.box("paint_matte", Color(0.02, 0.025, 0.03), Vector3(0, h * 0.25, f + s * 0.002), Vector3(0.24, 0.5, 0.006))   # vision slot
		k.box("glass", Color(0.2, 0.24, 0.25), Vector3(0, h * 0.25, f + s * 0.006), Vector3(0.22, 0.48, 0.003))
		for i in 6:
			k.box("paint", Color(0.35, 0.35, 0.33), Vector3(0, h * 0.25 - 0.22 + i * 0.088, f + s * 0.008), Vector3(0.22, 0.003, 0.002))
		k.box("paint", Color(0.42, 0.42, 0.4), Vector3(0, -h * 0.5 + 0.15, f + s * 0.004), Vector3(w - 0.06, 0.25, 0.004))   # kick plate
		var hx := w * 0.5 - 0.1
		k.box("paint", Color(0.45, 0.45, 0.43), Vector3(hx, -0.2, f + s * 0.006), Vector3(0.05, 0.22, 0.008))
		k.cyl("paint", Color(0.45, 0.45, 0.43), Vector3(hx, -0.15, f + s * 0.01), Vector3(hx, -0.15, f + s * 0.05), 0.012, -1.0, 6)
		k.cyl("paint", Color(0.45, 0.45, 0.43), Vector3(hx, -0.15, f + s * 0.05), Vector3(hx - 0.13, -0.15, f + s * 0.05), 0.011, -1.0, 6)
		k.cyl("paint", Color(0.5, 0.48, 0.4), Vector3(hx, -0.3, f + s * 0.008), Vector3(hx, -0.3, f + s * 0.014), 0.02, -1.0, 10)   # deadlock
		k.box("paint", Color(0.0, 0.45, 0.22), Vector3(-0.45, h * 0.25, f + s * 0.003), Vector3(0.26, 0.26, 0.002))   # first-aid sign (D-1450)
		k.box("paint", Color(0.95, 0.95, 0.93), Vector3(-0.45, h * 0.25, f + s * 0.0045), Vector3(0.06, 0.18, 0.002))
		k.box("paint", Color(0.95, 0.95, 0.93), Vector3(-0.45, h * 0.25, f + s * 0.0045), Vector3(0.18, 0.06, 0.002))
	for y: float in [-h * 0.4, 0.0, h * 0.4]:
		k.cyl("paint", paint.darkened(0.3), Vector3(-w * 0.5 - 0.005, y - 0.07, 0), Vector3(-w * 0.5 - 0.005, y + 0.07, 0), 0.014, -1.0, 6)


## Window bars set in a reveal (D-1424; origin at the bars' middle, `w` wide along x, `h` high, bars at z 0): a
## flat-iron frame let into the wall, round bars through two pierced flats, rust weeping from each joint.
static func window_bars(k: PartKit, w: float, h: float, n: int) -> void:
	var iron := Color(0.1, 0.1, 0.1)
	var rust := Color(0.2, 0.08, 0.03)
	for s: float in [-1.0, 1.0]:
		k.box("metal", iron, Vector3(s * (w * 0.5 - 0.02), 0, 0), Vector3(0.04, h, 0.05))
		k.box("metal", iron, Vector3(0, s * (h * 0.5 - 0.02), 0), Vector3(w, 0.04, 0.05))
	for y: float in [-h * 0.18, h * 0.18]:
		k.box("metal", iron, Vector3(0, y, 0), Vector3(w - 0.04, 0.04, 0.012))
	for i in n:
		var x := -w * 0.5 + (i + 0.5) * w / float(n)
		k.cyl("metal", iron.lerp(rust, 0.3 * float(i % 2)), Vector3(x, -h * 0.5, 0), Vector3(x, h * 0.5, 0), 0.016, -1.0, 8)
		k.box("paint_matte", rust, Vector3(x + 0.01, -h * 0.18 - 0.06, 0.008), Vector3(0.012, 0.1, 0.002))


## The roof hatch from below (D-1424; origin at its underside middle, `s` square): a chequer-plate lid in an angle
## frame, two strap hinges, a hasp with a padlock hanging, a warning stripe round the frame.
static func roof_hatch(k: PartKit, s: float) -> void:
	var steel := Color(0.2, 0.2, 0.19)
	k.box("metal", steel, Vector3(0, 0.02, 0), Vector3(s - 0.04, 0.02, s - 0.04))
	for i in 7:
		for j in 7:
			k.box("metal", steel.lightened(0.05), Vector3(-s * 0.4 + i * s * 0.133, 0.008, -s * 0.4 + j * s * 0.133), Vector3(0.05, 0.004, 0.015),
				Basis(Vector3.UP, PI * 0.25 * (1.0 if (i + j) % 2 == 0 else -1.0)))
	for a in 4:
		var b := Basis(Vector3.UP, a * PI * 0.5)
		k.box("metal", steel.darkened(0.2), b * Vector3(0, 0.0, s * 0.5 - 0.02), Vector3(s, 0.04, 0.04), b)
		for t in 6:
			k.box("paint", Color(0.55, 0.42, 0.0) if t % 2 == 0 else Color(0.02, 0.02, 0.02), b * Vector3(-s * 0.5 + (t + 0.5) * s / 6.0, -0.022, s * 0.5 - 0.02),
				Vector3(s / 6.0, 0.004, 0.04), b)
	for x: float in [-s * 0.3, s * 0.3]:
		k.box("metal", steel.darkened(0.3), Vector3(x, -0.004, -s * 0.25), Vector3(0.05, 0.006, s * 0.5))
	k.box("metal", steel.darkened(0.3), Vector3(0, -0.01, s * 0.42), Vector3(0.06, 0.012, 0.12))   # hasp
	k.torus("paint", Color(0.5, 0.48, 0.4), Vector3(0, -0.04, s * 0.46), Vector3.RIGHT, 0.022, 0.005, 10, 4)
	k.box("paint", Color(0.5, 0.42, 0.15), Vector3(0, -0.09, s * 0.46), Vector3(0.05, 0.05, 0.02))   # padlock


## The ambulance's livery over the Dabba van (D-1449; van space with the nose to −x, sides at z ±0.86, roof 1.9):
## a roof light bar (base, red and blue lens domes, a siren speaker between), a band in `stripe` along each side with a
## red pinstripe, a blue Star of Life with its white staff on each side (not a red cross: that emblem is protected),
## and red reflective strips on the back.
static func ambulance_livery(k: PartKit, stripe: Color) -> void:
	k.custom_mats["red"] = NightKit.glow_mat(Color(1.0, 0.12, 0.1), 2.0)
	k.custom_mats["blue"] = NightKit.glow_mat(stripe, 2.0)
	var roof := 1.9
	k.box("metal", Color(0.08, 0.08, 0.08), Vector3(-1.0, roof + 0.03, 0), Vector3(0.28, 0.06, 1.3))
	for sz: float in [-1.0, 1.0]:
		k.blob("red" if sz < 0 else "blue", Color.WHITE, Vector3(-1.0, roof + 0.1, sz * 0.36), Vector3(0.11, 0.07, 0.24), Basis.IDENTITY, 0.4)
		k.box("metal", Color(0.08, 0.08, 0.08), Vector3(-1.0, roof + 0.03, sz * 0.55), Vector3(0.05, 0.08, 0.05))   # feet
	k.box("plastic_gloss", Color(0.85, 0.85, 0.85), Vector3(-1.0, roof + 0.1, 0), Vector3(0.16, 0.1, 0.18))
	var blue := Color(0.04, 0.18, 0.6)
	for sz: float in [-1.0, 1.0]:
		var z := sz * 0.866
		k.box("paint", stripe, Vector3(0.1, 0.92, z), Vector3(3.9, 0.14, 0.006))
		k.box("paint", Color(0.7, 0.06, 0.05), Vector3(0.1, 1.02, z), Vector3(3.9, 0.025, 0.006))
		var c := Vector3(1.0, 0.62, sz * 0.869)
		for i in 3:   # the six arms: three bars through the middle
			k.box("paint", blue, c, Vector3(0.1, 0.36, 0.004), Basis(Vector3.BACK, i * PI / 3.0))
		k.box("paint", Color(0.92, 0.92, 0.9), c + Vector3(0, 0, sz * 0.003), Vector3(0.022, 0.26, 0.003))   # the staff
		k.torus("paint", Color(0.92, 0.92, 0.9), c + Vector3(0, 0.04, sz * 0.004), Vector3.BACK, 0.03, 0.006, 10, 4)
		k.torus("paint", Color(0.92, 0.92, 0.9), c + Vector3(0, -0.04, sz * 0.004), Vector3.BACK, 0.03, 0.006, 10, 4)
	for sz: float in [-1.0, 1.0]:
		k.box("paint", Color(0.75, 0.05, 0.04), Vector3(2.175, 0.55, sz * 0.6), Vector3(0.006, 0.4, 0.12))


## A yard floodlight (D-1463; origin at the lamp's middle, the beam along −z, the wall roughly behind it, +z): a
## die-cast housing with cooling fins on its back, a toughened glass front in a bezel that glows white, a U yoke on
## pivot bolts and a square arm back to the wall plate, with its cable in a loop.
static func floodlight(k: PartKit) -> void:
	k.custom_mats["lens"] = NightKit.glow_mat(Color("ffffff"), 4.0)
	var cast := Color(0.16, 0.17, 0.18)
	k.box("cast", cast, Vector3(0, 0, 0.02), Vector3(0.44, 0.32, 0.1))
	k.box("cast", cast.lightened(0.05), Vector3(0, 0, -0.04), Vector3(0.46, 0.34, 0.03))
	k.box("lens", Color.WHITE, Vector3(0, 0, -0.056), Vector3(0.38, 0.26, 0.004))
	for i in 9:
		k.box("cast", cast.darkened(0.2), Vector3(-0.18 + i * 0.045, 0, 0.1), Vector3(0.012, 0.28, 0.07))
	for s: float in [-1.0, 1.0]:
		k.box("metal_dark", cast.darkened(0.3), Vector3(s * 0.25, 0, 0.0), Vector3(0.02, 0.06, 0.24))
		k.cyl("metal", Color(0.5, 0.5, 0.5), Vector3(s * 0.23, 0, 0.0), Vector3(s * 0.265, 0, 0.0), 0.02, -1.0, 10)
	k.box("metal_dark", cast.darkened(0.3), Vector3(0, 0, 0.12), Vector3(0.52, 0.06, 0.02))
	k.box("metal_dark", cast.darkened(0.3), Vector3(0, 0, 0.21), Vector3(0.06, 0.06, 0.18))
	k.box("metal_dark", cast.darkened(0.3), Vector3(0, 0, 0.3), Vector3(0.2, 0.26, 0.02))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			k.bolt(Vector3(sx * 0.07, sy * 0.1, 0.29), Vector3.FORWARD, 0.008)
	k.tube("rubber", Color(0.04, 0.04, 0.04), PackedVector3Array([Vector3(0.05, -0.1, 0.07), Vector3(0.1, -0.22, 0.15),
		Vector3(0.06, -0.15, 0.25), Vector3(0.05, -0.05, 0.29)]), 0.01, 6)


## A cell window from outside (D-1582; wall face on z = 0, facing +z, centred at the origin): a deep concrete reveal, a
## sloping sill with a rust streak, five bars and a flat across, and a tired tube behind if someone is awake.
static func cell_window(k: PartKit, lit: bool) -> void:
	var con := Color(0.2, 0.2, 0.19)
	var pane := StandardMaterial3D.new()
	pane.albedo_color = Color(0.02, 0.025, 0.03)
	pane.roughness = 0.2
	if lit:
		pane.emission_enabled = true
		pane.emission = Color(0.85, 0.78, 0.55)
		pane.emission_energy_multiplier = 0.75
	k.custom_mats["cell_pane"] = pane
	k.box("cell_pane", Color.WHITE, Vector3(0, 0, 0.01), Vector3(1.1, 0.8, 0.01))
	for s: float in [-1.0, 1.0]:
		k.box("concrete", con, Vector3(s * 0.6, 0, 0.06), Vector3(0.1, 1.0, 0.14))
	k.box("concrete", con, Vector3(0, 0.45, 0.07), Vector3(1.3, 0.1, 0.18))
	k.box("concrete", con, Vector3(0, -0.46, 0.09), Vector3(1.36, 0.09, 0.22), Basis(Vector3.RIGHT, 0.2))
	for i in 5:
		k.cyl("metal", Color(0.09, 0.075, 0.065), Vector3(-0.42 + i * 0.21, -0.42, 0.07), Vector3(-0.42 + i * 0.21, 0.42, 0.07), 0.013, -1.0, 6, false)
	k.box("metal", Color(0.09, 0.075, 0.065), Vector3(0, 0.05, 0.07), Vector3(1.1, 0.035, 0.012))


## A cast concrete bench, 2.2 m on x: two legs, a slab with worn front edge, old scratches.
static func yard_bench(k: PartKit) -> void:
	var con := Color(0.27, 0.265, 0.25)
	for s: float in [-1.0, 1.0]:
		k.box("concrete", con.darkened(0.15), Vector3(s * 0.75, 0.19, 0), Vector3(0.16, 0.38, 0.34))
	k.box("concrete", con, Vector3(0, 0.42, 0), Vector3(2.2, 0.08, 0.4))
	k.cyl("concrete", con.lightened(0.08), Vector3(-1.1, 0.44, 0.2), Vector3(1.1, 0.44, 0.2), 0.02, -1.0, 8)
	for i in 9:
		k.box("concrete", con.darkened(0.45), Vector3(-0.9 + i * 0.21, 0.4605, 0.05 * ((i * 3) % 4 - 1.5)), Vector3(0.07 + 0.02 * (i % 3), 0.001, 0.006), Basis(Vector3.UP, i * 0.9))


## A welded bench press: frame, cracked pad, a bar with cast plates in the rack, spare plates leaning on the leg.
static func weight_bench(k: PartKit) -> void:
	var st := Color(0.1, 0.11, 0.12)
	for x: float in [-0.5, 0.5]:
		k.box("metal", st, Vector3(x, 0.52, -0.5), Vector3(0.06, 1.04, 0.06))
		k.box("metal", st, Vector3(x, 0.03, -0.45), Vector3(0.06, 0.06, 0.6))
		k.box("metal", st, Vector3(x, 1.05, -0.45), Vector3(0.05, 0.03, 0.16))
		k.box("metal", st, Vector3(x, 1.09, -0.38), Vector3(0.05, 0.08, 0.025))
	k.box("metal", st, Vector3(0, 0.25, -0.5), Vector3(1.0, 0.05, 0.05))
	k.box("metal", st, Vector3(0, 0.36, 0.05), Vector3(0.06, 0.06, 1.15))
	k.box("metal", st, Vector3(0, 0.18, 0.6), Vector3(0.05, 0.36, 0.05))
	k.box("metal", st, Vector3(0, 0.02, 0.6), Vector3(0.5, 0.04, 0.05))
	k.box("leather", Color(0.05, 0.045, 0.04), Vector3(0, 0.42, 0.05), Vector3(0.28, 0.07, 1.15))
	k.box("fabric", Color(0.35, 0.3, 0.2), Vector3(0.05, 0.4565, 0.2), Vector3(0.1, 0.002, 0.03), Basis(Vector3.UP, 0.5))
	var bar := Vector3(0, 1.09, -0.45)
	k.cyl("metal", Color(0.42, 0.42, 0.41), bar - Vector3(0.95, 0, 0), bar + Vector3(0.95, 0, 0), 0.014, -1.0, 10)
	for s: float in [-1.0, 1.0]:
		for i in 2:
			_plate(k, bar + Vector3(s * (0.68 + i * 0.05), 0, 0), Vector3.RIGHT * s, 0.21 - i * 0.05)
		k.cyl("metal", Color(0.4, 0.4, 0.4), bar + Vector3(s * 0.78, 0, 0), bar + Vector3(s * 0.81, 0, 0), 0.028, -1.0, 8)
	_plate(k, Vector3(-0.62, 0.2, -0.2), Vector3(-0.97, 0.22, 0), 0.2)
	_plate(k, Vector3(-0.68, 0.16, -0.05), Vector3(-0.95, 0.3, 0), 0.16)


## A cast-iron plate: rim, dished face, hub.
static func _plate(k: PartKit, at: Vector3, axis: Vector3, r: float) -> void:
	k.lathe("metal", Color(0.06, 0.06, 0.062), at - axis.normalized() * 0.018, axis, PackedVector2Array([Vector2(0.016, 0.0), Vector2(r, 0.0), Vector2(r, 0.036),
		Vector2(r - 0.022, 0.036), Vector2(r - 0.034, 0.02), Vector2(0.05, 0.02), Vector2(0.045, 0.036), Vector2(0.016, 0.036)]), 24)


## A concrete pedestal table with a carrom board on it and four stub stools; a game left half played.
static func carrom_table(k: PartKit) -> void:
	var con := Color(0.27, 0.265, 0.25)
	k.lathe("concrete", con, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.24, 0.06), Vector2(0.13, 0.12), Vector2(0.12, 0.62), Vector2(0.22, 0.68), Vector2(0.0, 0.68)]), 16)
	k.box("concrete", con, Vector3(0, 0.71, 0), Vector3(0.95, 0.06, 0.95))
	for i in 4:
		var d := Basis(Vector3.UP, i * PI * 0.5) * Vector3(0.68, 0, 0)
		k.lathe("concrete", con.darkened(0.1), d, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.13, 0.4), Vector2(0.16, 0.42), Vector2(0.155, 0.46), Vector2(0.0, 0.465)]), 14)
	k.box("wood", Color(0.5, 0.34, 0.17), Vector3(0, 0.755, 0), Vector3(0.7, 0.012, 0.7))
	for i in 4:
		var b := Basis(Vector3.UP, i * PI * 0.5)
		k.box("wood", Color(0.1, 0.05, 0.025), b * Vector3(0, 0.77, 0.37), Vector3(0.78, 0.045, 0.045), b)
		k.cyl("polymer", Color(0.01, 0.01, 0.01), b * Vector3(0.31, 0.7612, 0.31), b * Vector3(0.31, 0.762, 0.31), 0.027, -1.0, 12)
		k.box("wood", Color(0.12, 0.04, 0.02), b * Vector3(0, 0.7615, 0.24), Vector3(0.42, 0.001, 0.004), b)
	k.torus("wood", Color(0.12, 0.04, 0.02), Vector3(0, 0.7615, 0), Vector3.UP, 0.08, 0.002, 24, 3)
	for i in 13:
		var a := i * 2.4
		var r := 0.03 + 0.021 * i
		var at := Vector3(cos(a) * r, 0.761, sin(a) * r)
		k.cyl("wood", Color(0.62, 0.5, 0.3) if i % 2 else Color(0.03, 0.025, 0.02), at, at + Vector3(0, 0.008, 0), 0.016, -1.0, 12)
	k.cyl("polymer", Color(0.75, 0.72, 0.6), Vector3(0.12, 0.761, 0.24), Vector3(0.12, 0.771, 0.24), 0.021, -1.0, 14)
