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


## The bank's front doors (origin at the middle of the opening on the floor, `w` × `h`, the street +z): two leaves of
## laminated security glass in brushed steel frames with long pull handles, a floor lock, the access panel's reader
## beside them; a steel transom above.
static func front_doors(k: PartKit, w: float, h: float) -> void:
	for s: float in [-1.0, 1.0]:
		var cx := s * w * 0.25
		k.box("glass", Color(0.12, 0.18, 0.2, 0.35), Vector3(cx, h * 0.5, 0), Vector3(w * 0.5 - 0.12, h - 0.15, 0.03))
		for e: float in [-1.0, 1.0]:
			k.box("metal_bright", STEEL, Vector3(cx + e * (w * 0.25 - 0.05), h * 0.5, 0), Vector3(0.08, h, 0.08))
		for y: float in [0.06, h - 0.04]:
			k.box("metal_bright", STEEL, Vector3(cx, y, 0), Vector3(w * 0.5, 0.12, 0.08))
		k.cyl("metal_bright", STEEL.lightened(0.2), Vector3(-s * 0.15, 0.6, 0.1), Vector3(-s * 0.15, 2.0, 0.1), 0.02, -1.0, 8)
		for y: float in [0.7, 1.9]:
			k.cyl("metal_bright", STEEL.lightened(0.2), Vector3(-s * 0.15, y, 0.1), Vector3(-s * 0.15, y, 0.02), 0.012, -1.0, 6)
	k.box("metal_bright", STEEL.darkened(0.2), Vector3(0, h + 0.1, 0), Vector3(w + 0.1, 0.2, 0.3))


## The vault door (origin at the middle of the opening on the floor, the lobby +z): a massive round steel door in a
## square frame, its stepped edge, a ring of locking-bolt covers, the three-spoke wheel, a dial lock and a hinge
## block; brushed and scuffed.
static func vault_door(k: PartKit, w: float, h: float) -> void:
	var steel := Color(0.28, 0.29, 0.3)
	k.box("metal", steel.darkened(0.3), Vector3(0, h * 0.5, 0.0), Vector3(w, h, 0.9))
	var c := Vector3(0, h * 0.5, 0.45)
	k.lathe("metal_bright", steel, c, Vector3.BACK, PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.45, 0.0), Vector2(1.45, 0.05),
		Vector2(1.38, 0.1), Vector2(1.38, 0.16), Vector2(1.1, 0.18), Vector2(1.05, 0.22), Vector2(0.0, 0.22)]), 48)
	for i in 16:
		var a := i * TAU / 16.0
		k.cyl("metal_bright", steel.lightened(0.15), c + Vector3(cos(a) * 1.24, sin(a) * 1.24, 0.17), c + Vector3(cos(a) * 1.24, sin(a) * 1.24, 0.2), 0.05, -1.0, 10)
	var hub := c + Vector3(0, 0, 0.22)
	k.cyl("metal_bright", steel.lightened(0.2), hub, hub + Vector3(0, 0, 0.12), 0.14, -1.0, 16)
	for i in 3:
		var a := PI * 0.5 + i * TAU / 3.0
		var tip := hub + Vector3(cos(a) * 0.62, sin(a) * 0.62, 0.1)
		k.cyl("metal_bright", steel.lightened(0.25), hub + Vector3(0, 0, 0.1), tip, 0.03, -1.0, 8)
		k.blob("metal_bright", steel.lightened(0.3), tip, Vector3(0.05, 0.05, 0.05), Basis(), 1.0, 8, 4)
	var dial := c + Vector3(0.75, 0.55, 0.22)
	k.cyl("metal_bright", Color(0.06, 0.06, 0.06), dial, dial + Vector3(0, 0, 0.05), 0.1, -1.0, 20)
	k.cyl("metal_bright", Color(0.5, 0.5, 0.48), dial + Vector3(0, 0, 0.05), dial + Vector3(0, 0, 0.07), 0.07, -1.0, 20)
	k.box("metal", steel.darkened(0.2), Vector3(-1.6, h * 0.5, 0.55), Vector3(0.3, 1.6, 0.3))   # hinge block


static func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m
