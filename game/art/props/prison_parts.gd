class_name PrisonParts
extends RefCounted
## Kalapur Central's cells as real things (D-1379), built once with PartKit and placed in each cell. The boxes the
## rules collide with are unchanged (now invisible); these are what the eye sees.

const STEEL := Color(0.42, 0.44, 0.46)      ## stainless, enamelled light so it does not mirror the dark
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
	k.cyl("paint", Color(0.05, 0.05, 0.05), tc + Vector3(0, 1.121, -0.04), tc + Vector3(0, 1.123, -0.04), 0.1, -1.0, 16)   # basin
	k.cyl("paint", STEEL.lightened(0.2), tc + Vector3(0, 1.2, -0.2), tc + Vector3(0, 1.2, -0.12), 0.012, -1.0, 8)          # spout
	for sx: float in [-0.1, 0.1]:
		k.cyl("paint", STEEL.lightened(0.15), tc + Vector3(sx, 0.95, -0.02), tc + Vector3(sx, 0.95, -0.005), 0.022, -1.0, 10)
	# the shelf and what's on it
	var sc := Vector3(w * 0.5, 1.6, 0.12)
	k.box("paint", STEEL, sc, Vector3(0.8, 0.03, 0.22))
	k.lathe("paint", STEEL.lightened(0.1), sc + Vector3(-0.25, 0.015, 0.02), Vector3.UP, PackedVector2Array([Vector2(0.035, 0),
		Vector2(0.04, 0.09), Vector2(0.036, 0.09), Vector2(0.031, 0.005)]), 14, 0.0, false)
	k.cyl("polymer", Color(0.2, 0.45, 0.6), sc + Vector3(-0.23, 0.02, 0.02), sc + Vector3(-0.21, 0.14, 0.03), 0.005, -1.0, 6)
	k.box("fabric", Color(0.5, 0.18, 0.12), sc + Vector3(0.15, 0.025, 0.0), Vector3(0.13, 0.025, 0.19), Basis(Vector3.UP, 0.15))
	k.box("fabric", Color(0.7, 0.66, 0.55), sc + Vector3(0.15, 0.024, 0.0), Vector3(0.12, 0.02, 0.186), Basis(Vector3.UP, 0.15))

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
