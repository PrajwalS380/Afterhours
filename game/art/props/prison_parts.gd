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