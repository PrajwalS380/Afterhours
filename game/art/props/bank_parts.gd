class_name BankParts
extends RefCounted
## The Glass Towers bank, part by part (realism pass, D-1403). Looks only: the map's boxes stay as collision (hidden
## where a look replaces them), so the Job, Police, Last Run and Contract matches, the doors and the bots are
## unchanged. Colours are linear (part_finish reads vertex colours as linear).

const MARBLE := Color(0.32, 0.3, 0.27)
const MARBLE_DARK := Color(0.035, 0.035, 0.04)
const BRASS := Color(0.45, 0.3, 0.08)
const STEEL := Color(0.35, 0.36, 0.37)
const WOOD := Color(0.12, 0.05, 0.025)
const PLASTER := Color(0.42, 0.39, 0.33)


## The banking hall's floor (origin at its centre on the slab, `w` × `d`): a polished dark marble field, pale grout
## lines on a 1.2 m grid, a pale marble border band 0.6 m in from the walls.
static func hall_floor(k: PartKit, w: float, d: float) -> void:
	k.box("plastic_gloss", MARBLE_DARK, Vector3(0, 0.005, 0), Vector3(w, 0.01, d))
	var x := -w * 0.5 + 1.2
	while x < w * 0.5 - 0.6:
		k.box("plastic_gloss", MARBLE.darkened(0.3), Vector3(x, 0.0105, 0), Vector3(0.006, 0.002, d - 1.2))
		x += 1.2
	var z := -d * 0.5 + 1.2
	while z < d * 0.5 - 0.6:
		k.box("plastic_gloss", MARBLE.darkened(0.3), Vector3(0, 0.0105, z), Vector3(w - 1.2, 0.002, 0.006))
		z += 1.2
	for s: float in [-1.0, 1.0]:
		k.box("plastic_gloss", MARBLE, Vector3(0, 0.011, s * (d * 0.5 - 0.6)), Vector3(w - 1.0, 0.002, 0.2))
		k.box("plastic_gloss", MARBLE, Vector3(s * (w * 0.5 - 0.6), 0.011, 0), Vector3(0.2, 0.002, d - 1.0))


## A wall's lining inside the hall (origin on the wall's face at the floor, +z into the room, running along +x for
## `l` m, `h` tall): a marble skirting and wainscot to 1.2 m with a brass dado rail, cream plaster above in panels
## between flat pilasters, a cornice under the ceiling.
static func lining(k: PartKit, l: float, h: float) -> void:
	k.box("plastic_gloss", Color(0.14, 0.12, 0.1), Vector3(l * 0.5, 0.075, 0.02), Vector3(l, 0.15, 0.04))
	k.box("plastic_gloss", MARBLE, Vector3(l * 0.5, 0.67, 0.012), Vector3(l, 1.04, 0.024))
	var x := 1.2
	while x < l:
		k.box("plastic_gloss", MARBLE.darkened(0.25), Vector3(x, 0.67, 0.025), Vector3(0.004, 1.04, 0.004))
		x += 1.2
	k.cyl("metal_bright", BRASS, Vector3(0, 1.22, 0.03), Vector3(l, 1.22, 0.03), 0.02, -1.0, 8)
	k.box("paint_matte", PLASTER, Vector3(l * 0.5, (1.25 + h) * 0.5, 0.006), Vector3(l, h - 1.25, 0.012))
	x = 3.0
	while x < l - 0.5:
		k.box("paint_matte", PLASTER.lightened(0.06), Vector3(x, (1.25 + h) * 0.5, 0.03), Vector3(0.5, h - 1.25, 0.05))
		k.box("paint_matte", PLASTER.lightened(0.1), Vector3(x, h - 0.5, 0.06), Vector3(0.6, 0.16, 0.08))   # its capital
		x += 6.0
	k.box("paint_matte", PLASTER.lightened(0.1), Vector3(l * 0.5, h - 0.1, 0.08), Vector3(l, 0.2, 0.16))   # cornice
	k.box("paint_matte", PLASTER.darkened(0.15), Vector3(l * 0.5, h - 0.22, 0.12), Vector3(l, 0.04, 0.08))


## The hall's suspended ceiling (origin at its centre at the ceiling's height, `w` × `d`): mineral tiles on a 0.6 m
## T-bar grid with recessed light panels every 3 m (they glow).
static func ceiling(k: PartKit, w: float, d: float) -> void:
	k.custom_mats["panel"] = _glow(Color(0.85, 0.92, 1.0), 1.6)
	k.box("paint_matte", Color(0.4, 0.4, 0.38), Vector3(0, 0.01, 0), Vector3(w, 0.02, d))
	var x := -w * 0.5 + 0.6
	while x < w * 0.5:
		k.box("metal", Color(0.5, 0.5, 0.48), Vector3(x, -0.005, 0), Vector3(0.024, 0.012, d))
		x += 0.6
	var z := -d * 0.5 + 0.6
	while z < d * 0.5:
		k.box("metal", Color(0.5, 0.5, 0.48), Vector3(0, -0.005, z), Vector3(w, 0.012, 0.024))
		z += 0.6
	x = -w * 0.5 + 3.0
	while x < w * 0.5 - 1.0:
		z = -d * 0.5 + 3.0
		while z < d * 0.5 - 1.0:
			k.box("panel", Color.WHITE, Vector3(x + 0.3, -0.008, z + 0.3), Vector3(0.56, 0.006, 0.56))
			z += 3.0
		x += 3.0


## A teller counter (origin at its foot centre, 6 × 1.1 × 1.0 m, the customers' side +z): a dark wood front in
## raised panels on a marble plinth, a polished granite top with a bull-nose, a brass foot rail, a low glass screen
## on the top with a speaking grille and a slot, a pen on a chain; behind it a monitor, a cash drawer, a stool.
static func teller_counter(k: PartKit) -> void:
	k.box("plastic_gloss", MARBLE_DARK, Vector3(0, 0.06, 0.02), Vector3(6.0, 0.12, 0.98))
	k.box("wood", WOOD, Vector3(0, 0.58, 0.45), Vector3(6.0, 0.92, 0.04))
	for i in 6:
		k.box("wood", WOOD.lightened(0.08), Vector3(-2.5 + i * 1.0, 0.58, 0.475), Vector3(0.8, 0.66, 0.02))
	k.box("plastic_gloss", MARBLE_DARK, Vector3(0, 1.08, 0.04), Vector3(6.1, 0.05, 1.08))
	k.cyl("plastic_gloss", MARBLE_DARK, Vector3(-3.05, 1.08, 0.58), Vector3(3.05, 1.08, 0.58), 0.025, -1.0, 8)
	k.cyl("metal_bright", BRASS, Vector3(-3.0, 0.15, 0.62), Vector3(3.0, 0.15, 0.62), 0.025, -1.0, 10)
	for x: float in [-2.6, -0.9, 0.9, 2.6]:
		k.cyl("metal_bright", BRASS, Vector3(x, 0.12, 0.5), Vector3(x, 0.15, 0.62), 0.012, -1.0, 6)
	for i in 3:   # three windows, each a glass screen with a grille, a slot and a pen
		var cx := -2.0 + i * 2.0
		k.box("glass", Color(0.2, 0.25, 0.25, 0.25), Vector3(cx, 1.3, 0.0), Vector3(1.6, 0.38, 0.012))
		k.box("metal_bright", STEEL, Vector3(cx, 1.49, 0.0), Vector3(1.62, 0.02, 0.03))
		k.box("metal_bright", STEEL, Vector3(cx, 1.38, 0.008), Vector3(0.14, 0.08, 0.006))
		k.box("metal_dark", Color(0.02, 0.02, 0.02), Vector3(cx, 1.115, 0.0), Vector3(0.36, 0.02, 0.04))   # slot
		k.box("plastic_gloss", Color(0.05, 0.05, 0.05), Vector3(cx + 0.6, 1.11, 0.3), Vector3(0.14, 0.012, 0.012), Basis(Vector3.UP, 0.4))
		k.tube("metal", STEEL, PackedVector3Array([Vector3(cx + 0.66, 1.11, 0.32), Vector3(cx + 0.72, 1.1, 0.3), Vector3(cx + 0.75, 1.105, 0.2)]), 0.002, 4, false)
		# Behind the counter: a monitor and keyboard, a cash drawer, a stool.
		k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(cx - 0.3, 1.35, -0.25), Vector3(0.5, 0.32, 0.03))
		k.box("plastic_gloss", Color(0.02, 0.03, 0.05), Vector3(cx - 0.3, 1.35, -0.234), Vector3(0.46, 0.27, 0.002))
		k.box("plastic_gloss", Color(0.02, 0.02, 0.02), Vector3(cx - 0.3, 1.15, -0.28), Vector3(0.06, 0.12, 0.06))
		k.box("plastic_gloss", Color(0.04, 0.04, 0.04), Vector3(cx - 0.3, 1.11, -0.1), Vector3(0.42, 0.02, 0.14))
		k.box("metal", Color(0.15, 0.15, 0.15), Vector3(cx + 0.3, 0.95, -0.4), Vector3(0.45, 0.12, 0.35))
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(cx, 0.0, -0.9), Vector3(cx, 0.6, -0.9), 0.025, -1.0, 8)
		k.cyl("leather", Color(0.03, 0.03, 0.03), Vector3(cx, 0.6, -0.9), Vector3(cx, 0.66, -0.9), 0.2, -1.0, 14)
		k.torus("metal_dark", Color(0.05, 0.05, 0.05), Vector3(cx, 0.03, -0.9), Vector3.UP, 0.25, 0.012, 14, 4)


## A hall pillar (origin at its foot, 1.2 m square, `h` tall to the ceiling): clad in marble with a dark plinth, a
## brass band at hand height, a moulded capital, the joints of the cladding slabs.
static func pillar(k: PartKit, h: float) -> void:
	k.box("plastic_gloss", MARBLE_DARK, Vector3(0, 0.2, 0), Vector3(1.36, 0.4, 1.36))
	k.box("plastic_gloss", MARBLE, Vector3(0, h * 0.5, 0), Vector3(1.24, h, 1.24))
	for y: float in [1.4, 2.8, 4.2, 5.6]:
		if y < h - 0.6:
			k.box("plastic_gloss", MARBLE.darkened(0.3), Vector3(0, y, 0), Vector3(1.245, 0.004, 1.245))
	k.box("metal_bright", BRASS, Vector3(0, 1.0, 0), Vector3(1.26, 0.06, 1.26))
	k.box("paint_matte", PLASTER.lightened(0.15), Vector3(0, h - 0.25, 0), Vector3(1.4, 0.2, 1.4))
	k.box("paint_matte", PLASTER.lightened(0.1), Vector3(0, h - 0.1, 0), Vector3(1.55, 0.12, 1.55))


## A wall of safe-deposit boxes (origin at its foot centre, `l` m long along z, 3 m tall, facing +x): brushed steel
## doors in a grid of sizes, each with two keyholes and a number plate, a plinth and a top rail.
static func deposit_wall(k: PartKit, l: float) -> void:
	k.box("paint", STEEL.darkened(0.1), Vector3(0, 1.5, 0), Vector3(1.4, 3.0, l))
	k.box("metal_dark", Color(0.03, 0.03, 0.03), Vector3(0.7, 0.1, 0), Vector3(0.02, 0.2, l))
	var rows := [0.25, 0.25, 0.25, 0.3, 0.3, 0.3, 0.4, 0.4, 0.5]
	var y := 0.22
	for r in rows.size():
		var hh: float = rows[r]
		var bw := 0.3 if hh < 0.35 else 0.6
		var n := int((l - 0.2) / bw)
		for i in n:
			var z := -l * 0.5 + 0.1 + bw * (i + 0.5)
			var c := Vector3(0.71, y + hh * 0.5, z)
			k.box("paint", STEEL.lightened(0.15 + 0.05 * float((i + r) % 3)), c, Vector3(0.012, hh - 0.012, bw - 0.012))
			for kz: float in [-0.05, 0.05]:
				k.cyl("metal_bright", BRASS, c + Vector3(0.006, -hh * 0.15, kz), c + Vector3(0.016, -hh * 0.15, kz), 0.009, -1.0, 6)
			k.box("metal_bright", BRASS.lightened(0.2), c + Vector3(0.007, hh * 0.3, 0), Vector3(0.002, 0.025, 0.05))
		y += hh
	k.box("paint", STEEL, Vector3(0.05, 2.96, 0), Vector3(1.5, 0.08, l + 0.05))


## The cash cart in the vault (origin at its foot centre, 5 × 1 × 2 m): a steel cage trolley on castors with mesh
## sides, loaded with shrink-wrapped bricks of banded notes and a few canvas cash bags.
static func cash_cart(k: PartKit) -> void:
	var frame := Color(0.12, 0.12, 0.12)
	k.box("metal", frame, Vector3(0, 0.15, 0), Vector3(4.9, 0.04, 1.9))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			k.box("metal", frame, Vector3(sx * 2.43, 0.55, sz * 0.93), Vector3(0.04, 0.8, 0.04))
			k.cyl("rubber", Color(0.02, 0.02, 0.02), Vector3(sx * 2.3, 0.06, sz * 0.8 - 0.02), Vector3(sx * 2.3, 0.06, sz * 0.8 + 0.02), 0.06, -1.0, 10)
	for sz: float in [-1.0, 1.0]:
		k.box("metal", frame, Vector3(0, 0.95, sz * 0.93), Vector3(4.9, 0.03, 0.03))
		var x := -2.4
		while x < 2.45:
			k.box("metal", frame.lightened(0.1), Vector3(x, 0.55, sz * 0.93), Vector3(0.01, 0.8, 0.01))
			x += 0.1
	var note := Color(0.16, 0.2, 0.12)
	var band := Color(0.45, 0.4, 0.3)
	for i in 8:
		for j in 3:
			var c := Vector3(-2.1 + i * 0.6, 0.35, -0.55 + j * 0.55)
			k.box("plastic_gloss", note, c, Vector3(0.5, 0.36, 0.45))
			for b in 2:
				k.box("paint_matte", band, c + Vector3(-0.12 + b * 0.24, 0, 0), Vector3(0.04, 0.362, 0.452))
	for i in 3:
		k.blob("cloth", Color(0.25, 0.22, 0.15), Vector3(-1.5 + i * 1.4, 0.72, 0.1 * float(i % 2)), Vector3(0.3, 0.2, 0.25),
			Basis(Vector3.UP, i * 0.7), 0.7, 10, 6)


## The bank's front doors (origin at the middle of the opening on the floor, `w` × `h`, the street +z): a revolving door
## in a round steel and glass drum, three leaves on a centre post with push bars and brushes, a lit canopy ring over it,
## a fixed glass light and a narrow side door left and right of it (C-15; it was two flat leaves).
static func front_doors(k: PartKit, w: float, h: float) -> void:
	var steel := Color(0.34, 0.35, 0.36)
	var pane := Color(0.1, 0.16, 0.18, 0.3)
	var r := 1.32
	k.custom_mats["canopy"] = _glow(Color(1.0, 0.9, 0.72), 1.5)
	for s: float in [-1.0, 1.0]:                             # the drum's two curved glass walls
		var rows := []
		for y: float in [0.12, h - 0.35]:
			var row := []
			for i in 9:
				var a := s * (0.62 + i * (PI - 1.24) / 8.0)
				row.append(Vector3(sin(a) * r, y, cos(a) * r))
			rows.append(row)
		k.grid("glass", pane, rows, false, false, func(p: Vector3) -> Vector3: return Vector3(p.x, 0, p.z))
		for e in 2:
			var a := s * (0.62 if e == 0 else PI - 0.62)
			k.cyl("paint", steel, Vector3(sin(a) * r, 0.0, cos(a) * r), Vector3(sin(a) * r, h - 0.3, cos(a) * r), 0.045, -1.0, 10)
		for y: float in [0.06, 1.05]:
			var bar := PackedVector3Array()
			for i in 11:
				var a := s * (0.62 + i * (PI - 1.24) / 10.0)
				bar.append(Vector3(sin(a) * r, y, cos(a) * r))
			k.tube("paint", steel, bar, 0.05 if y < 0.5 else 0.022, 8)
		var x0 := r + 0.06                                      # glass and a side door out to the opening's edge
		var x1 := w * 0.5
		k.box("glass", pane, Vector3(s * (x0 + x1) * 0.5, h * 0.5, 0), Vector3(x1 - x0 - 0.1, h - 0.2, 0.03))
		for x: float in [x0, x1 - 0.04]:
			k.box("paint", steel, Vector3(s * x, h * 0.5, 0), Vector3(0.08, h, 0.12))
		for y: float in [0.06, 2.3, h - 0.05]:
			k.box("paint", steel, Vector3(s * (x0 + x1) * 0.5, y, 0), Vector3(x1 - x0, 0.1, 0.1))
		k.cyl("paint", steel.lightened(0.3), Vector3(s * (x0 + 0.2), 0.8, 0.12), Vector3(s * (x0 + 0.2), 1.6, 0.12), 0.018, -1.0, 8)
		for y: float in [0.9, 1.5]:
			k.cyl("paint", steel.lightened(0.3), Vector3(s * (x0 + 0.2), y, 0.12), Vector3(s * (x0 + 0.2), y, 0.02), 0.012, -1.0, 6)
	k.cyl("paint", steel, Vector3(0, 0.0, 0), Vector3(0, h - 0.3, 0), 0.055, -1.0, 14)
	for i in 3:                                              # the leaves, stopped where the last guest left them
		var a := 0.42 + i * TAU / 3.0
		var d := Vector3(sin(a), 0, cos(a))
		var b := Basis(Vector3.UP, a - PI * 0.5)
		k.box("glass", pane, d * 0.66 + Vector3(0, h * 0.5 - 0.12, 0), Vector3(1.12, h - 0.65, 0.018), b)
		for y: float in [0.1, h - 0.4]:
			k.box("paint", steel, d * 0.66 + Vector3(0, y, 0), Vector3(1.2, 0.12, 0.05), b)
		k.box("paint", steel, d * 1.24 + Vector3(0, h * 0.5 - 0.15, 0), Vector3(0.05, h - 0.6, 0.05), b)
		k.box("fabric", MARBLE_DARK, d * 1.28 + Vector3(0, h * 0.5 - 0.15, 0), Vector3(0.025, h - 0.6, 0.02), b)
		k.cyl("paint", BRASS, d * 0.3 + b.z * 0.07 + Vector3(0, 1.05, 0), d * 1.1 + b.z * 0.07 + Vector3(0, 1.05, 0), 0.02, -1.0, 8)
	k.cyl("paint", steel.darkened(0.2), Vector3(0, h - 0.32, 0), Vector3(0, h, 0), r + 0.08, -1.0, 44)
	k.torus("canopy", Color.WHITE, Vector3(0, h - 0.33, 0), Vector3.UP, r - 0.12, 0.02, 40, 5)
	k.cyl("rubber", Color(0.03, 0.03, 0.032), Vector3(0, 0.0, 0), Vector3(0, 0.012, 0), r - 0.02, -1.0, 40)
	k.box("paint", steel.darkened(0.2), Vector3(0, h + 0.1, 0), Vector3(w + 0.1, 0.2, 0.34))


## The vault door (origin at the middle of the opening on the floor, the lobby +z): the hero of the hall (C-15). A round
## steel door a hand thick, stepped like a plug, sits in a bevelled ring; its bolts are thrown into the ring all round; a
## ship's wheel, two combination dials, a time lock with three clocks behind glass, a crane hinge as thick as a leg, the
## maker's plate. Brushed steel is painted steel here: bare metal has nothing to mirror on a phone and goes black.
static func vault_door(k: PartKit, w: float, h: float) -> void:
	var steel := Color(0.25, 0.26, 0.27)
	var bright := Color(0.42, 0.43, 0.44)
	var gold := Color(0.4, 0.27, 0.07)
	var r := minf(h * 0.5 - 0.1, w * 0.5 - 0.35)
	var u := r / 1.5                                         # everything on the door in scale with it
	k.box("paint", steel.darkened(0.35), Vector3(0, h * 0.5, 0.0), Vector3(w, h, 0.9))
	var c := Vector3(0, h * 0.5, 0.45)
	for sx: float in [-1.0, 1.0]:                            # the frame's cover plates and their bolts
		for sy: float in [-1.0, 1.0]:
			for i in 3:
				var p := c + Vector3(sx * (w * 0.5 - 0.12), sy * (h * 0.5 - 0.14 - i * 0.2), 0)
				k.cyl("paint", bright.darkened(0.2), p, p + Vector3(0, 0, 0.022), 0.034, 0.028, 6)
	# The ring in the wall: a deep bevel down to the door's edge.
	k.lathe("paint", bright.darkened(0.12), c, Vector3.BACK, PackedVector2Array([Vector2(r + 0.09 * u, 0.0), Vector2(r + 0.09 * u, 0.05), Vector2(r + 0.03 * u, 0.09),
		Vector2(r - 0.05 * u, 0.09), Vector2(r - 0.1 * u, 0.02)]), 64, 0.0, false)
	# The door: three polished steps, each with a dark joint, a dished face.
	k.lathe("paint", steel, c, Vector3.BACK, PackedVector2Array([Vector2(0.0, 0.16 * u), Vector2(0.62 * u, 0.17 * u), Vector2(0.66 * u, 0.21 * u), Vector2(0.94 * u, 0.21 * u), Vector2(0.97 * u, 0.19 * u),
		Vector2(0.99 * u, 0.13 * u), Vector2(1.16 * u, 0.13 * u), Vector2(1.19 * u, 0.11 * u), Vector2(1.2 * u, 0.05 * u), Vector2(1.36 * u, 0.05 * u), Vector2(1.4 * u, 0.0)]), 64)
	for ring: Array in [[0.95, 0.205], [1.175, 0.125], [1.375, 0.045], [0.64, 0.19]]:
		k.torus("paint", bright, c + Vector3(0, 0, ring[1] * u), Vector3.BACK, ring[0] * u, 0.016 * u, 64, 6)
	for i in 24:                                             # the bolts, thrown into the ring
		var a := (i + 0.5) * TAU / 24.0
		var d := Vector3(cos(a), sin(a), 0)
		k.cyl("paint", bright, c + d * 1.22 * u + Vector3(0, 0, 0.09 * u), c + d * 1.46 * u + Vector3(0, 0, 0.09 * u), 0.05 * u, -1.0, 12)
		k.box("paint", steel.darkened(0.25), c + d * 1.27 * u + Vector3(0, 0, 0.08 * u), Vector3(0.09, 0.15, 0.1) * u, Basis(Vector3.BACK, a))
	for i in 12:                                             # cap screws on the middle step
		var a := i * TAU / 12.0
		var p := c + Vector3(cos(a), sin(a), 0) * 1.075 * u + Vector3(0, 0, 0.13 * u)
		k.cyl("paint", bright.darkened(0.1), p, p + Vector3(0, 0, 0.022 * u), 0.032 * u, -1.0, 12)
		k.cyl("metal_dark", MARBLE_DARK, p + Vector3(0, 0, 0.022 * u), p + Vector3(0, 0, 0.0225 * u), 0.016 * u, -1.0, 6)
	# The wheel: a boss, five spokes, a rim, turned grips past it.
	var hub := c + Vector3(0, -0.12 * u, 0.17 * u)
	k.lathe("paint", bright, hub, Vector3.BACK, PackedVector2Array([Vector2(0.19 * u, 0.0), Vector2(0.18 * u, 0.05 * u), Vector2(0.11 * u, 0.09 * u), Vector2(0.1 * u, 0.19 * u), Vector2(0.06 * u, 0.22 * u), Vector2(0.0, 0.225 * u)]), 28)
	var rim := hub + Vector3(0, 0, 0.17 * u)
	k.torus("paint", bright, rim, Vector3.BACK, 0.42 * u, 0.024 * u, 48, 10)
	for i in 5:
		var a := PI * 0.5 + i * TAU / 5.0 + 0.25
		var d := Vector3(cos(a), sin(a), 0)
		k.cyl("paint", bright, rim + d * 0.06 * u, rim + d * 0.42 * u, 0.028 * u, 0.02 * u, 10)
		k.lathe("paint", gold, rim + d * 0.43 * u, d, PackedVector2Array([Vector2(0.02 * u, 0.0), Vector2(0.034 * u, 0.04 * u), Vector2(0.026 * u, 0.1 * u), Vector2(0.036 * u, 0.15 * u), Vector2(0.0, 0.18 * u)]), 12)
	for s: float in [-1.0, 1.0]:                             # two combination dials
		var dial := c + Vector3(s * 0.42 * u, 0.5 * u, 0.17 * u)
		k.cyl("paint", bright, dial, dial + Vector3(0, 0, 0.03 * u), 0.135 * u, 0.125 * u, 30)
		k.cyl("polymer", MARBLE_DARK, dial + Vector3(0, 0, 0.03 * u), dial + Vector3(0, 0, 0.05 * u), 0.112 * u, -1.0, 30)
		for i in 20:
			var a := i * TAU / 20.0
			k.box("paint_matte", Color(0.6, 0.6, 0.56), dial + Vector3(sin(a), cos(a), 0) * 0.094 * u + Vector3(0, 0, 0.051 * u), Vector3(0.005, 0.024 if i % 5 == 0 else 0.013, 0.001) * u, Basis(Vector3.BACK, -a))
		k.cyl("paint", bright, dial + Vector3(0, 0, 0.05 * u), dial + Vector3(0, 0, 0.1 * u), 0.05 * u, 0.042 * u, 16)
	var tl := c + Vector3(0, 0.55 * u, 0.17 * u)              # the time lock: three clocks behind a brass-framed glass
	k.box("paint", gold, tl + Vector3(0, 0, 0.012 * u), Vector3(0.4, 0.2, 0.03) * u)
	k.box("polymer", MARBLE_DARK, tl + Vector3(0, 0, 0.0275 * u), Vector3(0.36, 0.16, 0.002) * u)
	for i in 3:
		var q := tl + Vector3((i - 1) * 0.115, 0, 0.029) * u
		k.cyl("paint_matte", Color(0.6, 0.57, 0.48), q, q + Vector3(0, 0, 0.002 * u), 0.048 * u, -1.0, 18)
		k.box("paint_matte", MARBLE_DARK, q + Vector3(0.008, 0.012, 0.003) * u, Vector3(0.005, 0.036, 0.001) * u, Basis(Vector3.BACK, 0.5 - i * 0.7))
	k.box("paint", gold, c + Vector3(0, -0.77 * u, 0.215 * u), Vector3(0.52, 0.09, 0.012) * u)   # the maker's plate
	k.words("paint_matte", MARBLE_DARK, "KALAPUR SAFE WORKS", c + Vector3(0, -0.77, 0.2225) * u + Vector3(0, 0, 0.0002), Vector3.RIGHT, Vector3.UP, 0.04 * u)
	# The crane hinge: a post as tall as the door on two pillow blocks, two arms to the door's middle.
	var hx := -r - 0.17 * u
	k.cyl("paint", bright.darkened(0.15), Vector3(hx, h * 0.5 - 0.95 * u, 0.62), Vector3(hx, h * 0.5 + 0.95 * u, 0.62), 0.085 * u, -1.0, 20)
	for sy: float in [-1.0, 1.0]:
		var y := h * 0.5 + sy * 0.78 * u
		k.box("paint", steel, Vector3(hx, y, 0.54), Vector3(0.28 * u, 0.24 * u, 0.22))
		k.cyl("paint", bright, Vector3(hx, y - 0.14 * u, 0.62), Vector3(hx, y + 0.14 * u, 0.62), 0.125 * u, -1.0, 22)
		k.loft("paint", steel.lightened(0.04), PackedVector3Array([Vector3(hx, h * 0.5 + sy * 0.4 * u, 0.62), Vector3(hx + 0.4 * u, h * 0.5 + sy * 0.36 * u, 0.6), Vector3(-0.72 * u, h * 0.5 + sy * 0.3 * u, 0.45 + 0.2 * u)]),
			[Vector4(0.13 * u, 0.07 * u, 0.1, 0), Vector4(0.12 * u, 0.06 * u, 0.1, 0), Vector4(0.1 * u, 0.04 * u, 0.1, 0)], Vector3.UP, 12)


## The steel portal round the vault's opening and the wall over it (origin on the floor in the opening's middle, on the
## wall's middle plane, `w` × `h` the opening, `top` the ceiling, `t` the wall's thickness): before, the door stood in
## an open gap up to the ceiling.
static func vault_portal(k: PartKit, w: float, h: float, top: float, t: float) -> void:
	var steel := Color(0.2, 0.21, 0.22)
	k.box("paint_matte", PLASTER, Vector3(0, (h + top) * 0.5, 0), Vector3(w, top - h, t * 0.98))
	for z: float in [-1.0, 1.0]:
		for s: float in [-1.0, 1.0]:
			k.box("paint", steel, Vector3(s * (w * 0.5 + 0.2), (h + 0.4) * 0.5, z * (t * 0.5 + 0.045)), Vector3(0.44, h + 0.4, 0.09))
			for i in 7:
				var p := Vector3(s * (w * 0.5 + 0.2), 0.3 + i * h / 6.6, z * (t * 0.5 + 0.09))
				k.cyl("paint", steel.lightened(0.25), p, p + Vector3(0, 0, z * 0.02), 0.035, 0.028, 8)
		k.box("paint", steel, Vector3(0, h + 0.22, z * (t * 0.5 + 0.05)), Vector3(w + 0.84, 0.44, 0.1))
		k.box("paint", BRASS, Vector3(0, h + 0.47, z * (t * 0.5 + 0.055)), Vector3(w + 1.0, 0.05, 0.13))
	k.words("paint", Color(0.5, 0.36, 0.13), "VAULT", Vector3(0, h + 0.22, t * 0.5 + 0.102), Vector3.RIGHT, Vector3.UP, 0.26)
	var g := Vector3(0, h + 1.35, t * 0.5 + 0.06)
	k.push(Transform3D(Basis().scaled(Vector3(1.25, 1.25, 1.0)), Vector3(0, g.y - 2.5 * 1.25, t * 0.5)))
	HeistDressing.wall_piece(k, "clock_big", 0, "panel")
	k.pop()


## The strongroom's walls (same origin as `lining`): riveted steel plates, a kick band, conduit.
static func steel_lining(k: PartKit, l: float, h: float) -> void:
	var steel := Color(0.17, 0.185, 0.2)
	var n := maxi(1, roundi(l / 2.4))
	k.box("paint_matte", MARBLE_DARK, Vector3(l * 0.5, h * 0.5, 0.004), Vector3(l, h, 0.008))
	for i in n:
		var x := (i + 0.5) * l / n
		for q in 3:
			var y0 := q * h / 3.0
			k.box("paint", steel.lightened(0.03 * ((i * 2 + q) % 3)), Vector3(x, y0 + h / 6.0, 0.014), Vector3(l / n - 0.03, h / 3.0 - 0.03, 0.028))
			for sx: float in [-1.0, 1.0]:
				for r in 4:
					k.cyl("paint", steel.lightened(0.25), Vector3(x + sx * (l / n * 0.5 - 0.09), y0 + 0.2 + r * (h / 3.0 - 0.4) / 3.0, 0.028),
						Vector3(x + sx * (l / n * 0.5 - 0.09), y0 + 0.2 + r * (h / 3.0 - 0.4) / 3.0, 0.036), 0.02, 0.014, 6)
	k.box("paint", Color(0.36, 0.24, 0.02), Vector3(l * 0.5, 0.95, 0.031), Vector3(l, 0.07, 0.006))
	k.cyl("metal", STEEL, Vector3(0, h - 0.4, 0.07), Vector3(l, h - 0.4, 0.07), 0.025, -1.0, 8)


## A glass and steel canopy over the front door (origin on the wall's face at the ground, `w` wide, `d` deep, `y` high):
## tapering arms on tie rods, panes between them, downlights.
static func canopy(k: PartKit, w: float, d: float, y: float) -> void:
	var steel := Color(0.24, 0.25, 0.26)
	k.custom_mats["canopy"] = _glow(Color(1.0, 0.9, 0.72), 1.5)
	var n := 5
	for i in n:
		var x := -w * 0.5 + 0.1 + i * (w - 0.2) / (n - 1)
		k.plate("paint", steel, Vector3(x, y, 0), Vector3.BACK, Vector3.UP, PackedVector2Array([Vector2(0, -0.16), Vector2(d, -0.03), Vector2(d, 0.04), Vector2(0, 0.12)]), 0.05)
		k.cyl("paint", steel.lightened(0.2), Vector3(x, y + 1.15, 0.02), Vector3(x, y + 0.03, d * 0.78), 0.014, -1.0, 7, false)
		k.cyl("paint", steel, Vector3(x, y + 1.15, 0.0), Vector3(x, y + 1.15, 0.05), 0.06, -1.0, 12)
		if i < n - 1:
			var cx := x + (w - 0.2) / (n - 1) * 0.5
			k.box("glass", Color(0.16, 0.22, 0.24, 0.35), Vector3(cx, y + 0.07, d * 0.5), Vector3((w - 0.2) / (n - 1) - 0.06, 0.02, d - 0.08), Basis(Vector3.RIGHT, 0.03))
			k.cyl("canopy", Color.WHITE, Vector3(cx, y - 0.04, d * 0.55), Vector3(cx, y - 0.05, d * 0.55), 0.09, -1.0, 16)
			k.cyl("paint", steel, Vector3(cx, y - 0.038, d * 0.55), Vector3(cx, y + 0.05, d * 0.55), 0.11, -1.0, 16)
	k.box("paint", steel, Vector3(0, y, d), Vector3(w, 0.13, 0.05))
	k.box("canopy", Color.WHITE, Vector3(0, y - 0.075, d), Vector3(w - 0.1, 0.014, 0.03))


## A lift lobby on a wall (`lining`'s frame, centred on x = 0): three lifts in a stone surround, floor numbers, a board.
static func lifts(k: PartKit) -> void:
	k.box("plastic_gloss", MARBLE_DARK, Vector3(0, 1.75, 0.03), Vector3(9.4, 3.5, 0.06))
	k.box("metal_bright", BRASS, Vector3(0, 3.5, 0.05), Vector3(9.5, 0.06, 0.1))
	for i in 3:
		k.push(Transform3D(Basis().scaled(Vector3(1.15, 1.15, 1.0)), Vector3(-3.0 + i * 3.0, 0, 0.06)))
		HeistRoomParts.lift_doors(k)
		k.pop()
	k.words("plastic_gloss", Color(0.5, 0.36, 0.13), "LIFTS", Vector3(0, 3.12, 0.064), Vector3.RIGHT, Vector3.UP, 0.26)


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
