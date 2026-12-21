class_name LootLook
extends RefCounted
## What an item lying on the ground looks like (realism pass, D-1215): a real object at real size, resting on the
## ground, instead of a glowing box. Built part by part with PartKit and shared per item id (one mesh, many copies).
##   • weapons: the same part-built gun as in hand (GunLook), lying on its side;
##   • ammo: a printed cardboard box with a tuck flap and loose rounds (9 mm, marksman), an olive steel ammo can
##     with lid, hinge, latch and handle (rifle), a box of shells with loose shells (shotgun); every round is a
##     turned brass case with a primer and a copper bullet;
##   • meds: two rolled bandages with a loose tail and a clip, a hard first-aid case with latches, handle and a white
##     cross on green, an auto-injector pen with safety cap, label and window;
##   • throwables: a frag (egg body, fuze, spoon lever, pin and ring), a smoke canister (vent holes, colour band), a
##     flashbang (perforated body);
##   • attachments: the same red dot, scopes, compensator, grip and magazine that fit on the guns;
##   • cash: a fanned few banknotes or a banded bundle of bricks (fictional notes, no real currency design);
##   • armour: a plate carrier lying face up (panel, shoulder straps, cummerbund, webbing rows, mag pouches, ID patch)
##     and a helmet (shell, edge trim, chin straps; rails, a night-vision shroud and a counterweight on higher levels);
##   • partner tag: two dog tags with rubber silencers on a ball chain;
##   • clues: torn papers, a dropped phone with a cracked screen, a key on a ring with a paper tag, a camera card in
##     its case, a folded note.
## Fictional names only; no brand marks or text.

const BRASS := Color(0.78, 0.6, 0.28)
const COPPER := Color(0.72, 0.4, 0.22)
const STEEL := Color(0.62, 0.63, 0.65)
const DARK := Color(0.04, 0.04, 0.045)
const PAPER := Color(0.88, 0.86, 0.8)
const CARD := Color(0.62, 0.5, 0.33)          ## cardboard
const OLIVE := Color(0.22, 0.25, 0.15)
const NOTE := Color(0.58, 0.66, 0.55)         ## banknote green-grey
const FABRIC := Color(0.92, 0.91, 0.88)
const ARMOR := GearLook.ARMOR   ## the same colours as worn (D-1373)


## A Node3D named "Mesh" whose origin sits on the ground.
static func build(item_id: String, kind: String, clue_kind := "") -> Node3D:
	var root := Node3D.new()
	root.name = "Mesh"
	if kind == "weapon":
		var gun := GunLook.build(item_id)
		gun.rotation = Vector3(0, 0, PI * 0.5)          # lying on its left side…
		root.add_child(gun)
		var low := INF
		for c in gun.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var n: Node = c
			while n != root:
				t = (n as Node3D).transform * t
				n = n.get_parent()
			var b := t * (c as MeshInstance3D).get_aabb()
			low = minf(low, b.position.y)
		gun.position.y = -low if low < INF else 0.03      # …with its lowest part touching the ground
		return root
	var fine := Greybox.use_realism() or OS.get_name() != "Android"
	var key := "loot:%s:%s" % [item_id, clue_kind]
	var k := PartKit.new(fine)
	if not PartKit.cached(key):
		match kind:
			"ammo":
				_ammo(k, item_id)
			"med":
				_med(k, item_id)
			"throwable":
				_throwable(k, item_id)
			"attachment":
				_attachment(k, item_id)
			"cash":
				_cash(k, item_id)
			"vest":
				_vest(k, int(ItemTable.item(item_id).get("level", 1)))
			"helmet":
				_helmet(k, int(ItemTable.item(item_id).get("level", 1)))
			"tag":
				_tag(k)
			"clue":
				_clue(k, clue_kind)
			_:
				k.blob("polymer", Color(0.4, 0.4, 0.4), Vector3(0, 0.05, 0), Vector3(0.1, 0.05, 0.1), Basis(), 0.3)
	k.commit(root, "Body", 60.0, key)
	return root


# ------------------------------------------------------------------------------------------------ ammo


## A rifle or pistol round: brass case (rim, extractor groove, shoulder), primer, copper bullet. Lies along `axis`.
static func _round(k: PartKit, base: Vector3, axis: Vector3, r: float, case_len: float, bullet_len: float, bottleneck: bool) -> void:
	var a := axis.normalized()
	var prof := PackedVector2Array([Vector2(r * 0.95, 0.0), Vector2(r, r * 0.25), Vector2(r * 0.84, r * 0.45),
		Vector2(r * 0.84, r * 0.6), Vector2(r, r * 0.8)])
	if bottleneck:
		prof.append_array(PackedVector2Array([Vector2(r * 0.96, case_len * 0.78), Vector2(r * 0.62, case_len * 0.88),
			Vector2(r * 0.6, case_len)]))
	else:
		prof.append_array(PackedVector2Array([Vector2(r * 0.97, case_len)]))
	# D-1527: drawn brass is satin, not a mirror: as polished metal it showed the dark night round it and read black
	k.lathe("metal", BRASS, base, a, prof, 12, 0.0, false)
	var br: float = prof[prof.size() - 1].x * 0.96
	k.lathe("metal", COPPER, base + a * case_len, a, PackedVector2Array([Vector2(br, 0.0), Vector2(br, bullet_len * 0.35),
		Vector2(br * 0.7, bullet_len * 0.75), Vector2(br * 0.25, bullet_len * 0.97), Vector2(0.0, bullet_len)]), 12)
	k.fine = true
	k.annulus("metal", BRASS.darkened(0.1), base - a * 0.0003, a, 0.0, r * 0.95, 0.0006, 12)
	k.cyl("metal", Color(0.7, 0.62, 0.45), base - a * 0.0006, base - a * 0.0003, r * 0.35, -1.0, 10)   # primer
	k.fine = false


## A shotgun shell: red ribbed plastic hull, brass head with a rim, a star crimp.
static func _shell(k: PartKit, base: Vector3, axis: Vector3) -> void:
	var a := axis.normalized()
	var r := 0.0105
	k.lathe("metal", BRASS, base, a, PackedVector2Array([Vector2(r * 1.08, 0.0), Vector2(r * 1.08, 0.0015),
		Vector2(r, 0.002), Vector2(r, 0.014)]), 14, 0.0, true)
	k.lathe("plastic_gloss", Color(0.62, 0.08, 0.06), base + a * 0.014, a, PackedVector2Array([Vector2(r * 0.99, 0.0),
		Vector2(r * 0.99, 0.05), Vector2(r * 0.8, 0.054), Vector2(0.0, 0.0545)]), 14)
	k.fine = true
	k.annulus("plastic_gloss", Color(0.4, 0.05, 0.04), base + a * 0.0686, a, 0.0, r * 0.55, 0.0008, 12)     # the crimp
	k.annulus("metal_bright", BRASS.darkened(0.1), base - a * 0.0003, a, 0.0, r * 0.4, 0.0006, 10)          # primer
	k.fine = false


## A cardboard box with a printed band, a tuck flap at one end and its flap edge.
static func _carton(k: PartKit, c: Vector3, size: Vector3, col: Color, band: Color) -> void:
	k.box("paint_matte", col, c + Vector3(0, size.y * 0.5, 0), size)
	k.box("paint_matte", band, c + Vector3(0, size.y * 0.5, 0), Vector3(size.x * 0.42, size.y * 1.01, size.z * 1.01))
	k.fine = true
	k.box("paint_matte", col.darkened(0.15), c + Vector3(size.x * 0.5 - 0.002, size.y + 0.0006, 0), Vector3(0.004, 0.0012, size.z * 0.96))
	k.box("paint_matte", PAPER, c + Vector3(-size.x * 0.25, size.y + 0.0005, 0), Vector3(size.x * 0.22, 0.001, size.z * 0.5))   # label
	for i in 3:
		k.box("paint_matte", DARK, c + Vector3(-size.x * 0.25, size.y + 0.0011, -size.z * 0.15 + i * size.z * 0.12),
			Vector3(size.x * 0.17, 0.0004, 0.003))
	k.fine = false


static func _ammo(k: PartKit, id: String) -> void:
	match id:
		"ammo_9mm":
			_carton(k, Vector3(0, 0, 0), Vector3(0.12, 0.038, 0.08), CARD, Color(0.15, 0.25, 0.45))
			for i in 3:
				var b := Vector3(0.09 + i * 0.012, 0.0045, -0.02 + i * 0.022)
				_round(k, b, Vector3(cos(0.4 + i * 0.7), 0, sin(0.4 + i * 0.7)), 0.0049, 0.019, 0.011, false)
		"ammo_marksman":
			_carton(k, Vector3(0, 0, 0), Vector3(0.11, 0.032, 0.07), Color(0.32, 0.22, 0.14), Color(0.75, 0.6, 0.2))
			# five rounds in a stripper clip, lying flat beside the box
			k.box("metal", Color(0.3, 0.3, 0.3), Vector3(0.11, 0.006, 0.0), Vector3(0.007, 0.012, 0.062))
			for i in 5:
				_round(k, Vector3(0.115, 0.0063, -0.024 + i * 0.012), Vector3.RIGHT, 0.006, 0.054, 0.024, true)
		"ammo_shell":
			_carton(k, Vector3(0, 0, 0), Vector3(0.11, 0.06, 0.075), Color(0.5, 0.08, 0.06), Color(0.08, 0.08, 0.08))
			for i in 4:
				var ang := 0.3 + i * 1.3
				_shell(k, Vector3(0.1 + (i % 2) * 0.035, 0.0105, -0.04 + i * 0.026), Vector3(cos(ang), 0, sin(ang)))
		_:          # rifle: an olive steel can
			var c := Vector3(0, 0, 0)
			# D-1506: pressed steel with rounded-off edges, the paint worn to bare metal along them (was sharp boxes)
			k.chamfer = 0.004
			k.edge_wear = 0.35
			k.box("paint_matte", OLIVE, c + Vector3(0, 0.08, 0), Vector3(0.28, 0.16, 0.1))
			k.box("paint_matte", OLIVE.darkened(0.08), c + Vector3(0, 0.168, 0), Vector3(0.288, 0.02, 0.106))     # lid
			k.box("paint_matte", OLIVE.darkened(0.1), c + Vector3(0, 0.005, 0), Vector3(0.284, 0.01, 0.104))       # base rim
			k.chamfer = 0.0
			k.edge_wear = 0.0
			k.box("rubber", Color(0.06, 0.06, 0.06), c + Vector3(0, 0.1575, 0), Vector3(0.282, 0.003, 0.102))     # lid gasket
			# Stencilled lettering in two lines, AMMO over BALL, in the signs' block letters (was one solid bar).
			k.fine = true
			var ink := Color(0.78, 0.66, 0.2)
			var px := 0.0036
			for line: Array in [["AMMO", 0.128], ["BALL", 0.092]]:
				var text: String = line[0]
				var x0 := -text.length() * 6 * px * 0.5
				for run: Array in FixtureParts.letter_runs(text):
					var x := x0 + (float(run[0]) + float(run[2]) * 0.5) * px
					var y := float(line[1]) - (float(run[1]) + 0.5) * px
					k.box("paint_matte", ink, c + Vector3(x, y, 0.0505), Vector3(float(run[2]) * px * 0.96, px * 0.86, 0.0015))
			k.fine = false
			k.cyl("metal_dark", OLIVE.darkened(0.2), c + Vector3(-0.14, 0.168, -0.055), c + Vector3(0.14, 0.168, -0.055), 0.006, -1.0, 8)   # hinge
			k.box("metal_dark", OLIVE.darkened(0.15), c + Vector3(0.148, 0.135, 0), Vector3(0.012, 0.07, 0.05))   # latch lever
			var handle := PackedVector3Array()
			for i in 9:
				var t := i / 8.0
				handle.append(c + Vector3(lerpf(-0.06, 0.06, t), 0.181 + sin(t * PI) * 0.004, 0.012))
			k.tube("metal_dark", DARK, handle, 0.005, 6)
			k.fine = true
			for s: float in [-1.0, 1.0]:
				k.box("metal_dark", OLIVE.darkened(0.25), c + Vector3(s * 0.06, 0.18, 0.012), Vector3(0.012, 0.004, 0.016))
			for i in 4:                                        # pressed ribs on the sides
				k.box("paint_matte", OLIVE.lightened(0.04), c + Vector3(-0.09 + i * 0.06, 0.08, -0.0505), Vector3(0.02, 0.12, 0.002))
			k.fine = false
			for i in 2:
				_round(k, Vector3(0.17 + i * 0.02, 0.0057, 0.03 - i * 0.04), Vector3(cos(1.0 + i), 0, sin(1.0 + i)), 0.0048, 0.045, 0.019, true)


# ------------------------------------------------------------------------------------------------ meds


static func _med(k: PartKit, id: String) -> void:
	match id:
		"bandage":
			for i in 2:
				var c := Vector3(-0.04 + i * 0.075, 0.03, i * 0.02)
				var ax := Vector3(cos(i * 0.5), 0, sin(i * 0.5))
				k.cyl("fabric", FABRIC, c - ax * 0.032, c + ax * 0.032, 0.03, -1.0, 18)
				k.fine = true
				for j in 4:                         # the wound layers on each end
					var rr := 0.008 + j * 0.0055
					k.torus("fabric", FABRIC.darkened(0.12), c + ax * 0.0325, ax, rr, 0.0008, 18, 3)
					k.torus("fabric", FABRIC.darkened(0.12), c - ax * 0.0325, ax, rr, 0.0008, 18, 3)
				k.fine = false
			# the first roll's loose tail across the ground, with its clip
			var tail_from := Vector3(-0.04, 0.001, 0.03)
			k.plate("fabric", FABRIC, tail_from, Vector3.RIGHT, Vector3.BACK, PackedVector2Array([Vector2(-0.03, 0.0),
				Vector2(0.03, 0.0), Vector2(0.035, 0.09), Vector2(-0.025, 0.1)]), 0.0015)
			k.box("metal_bright", STEEL, Vector3(-0.035, 0.003, 0.125), Vector3(0.02, 0.002, 0.008))
		"medkit":
			var g := Color(0.1, 0.45, 0.25)
			k.blob("plastic_gloss", Color(0.86, 0.86, 0.83), Vector3(0, 0.045, 0), Vector3(0.15, 0.045, 0.1), Basis(), 0.15)
			k.blob("plastic_gloss", g, Vector3(0, 0.045, 0), Vector3(0.151, 0.008, 0.101), Basis(), 0.15)   # seam band
			k.box("plastic_gloss", g, Vector3(0, 0.0905, 0), Vector3(0.07, 0.002, 0.07))                    # emblem field
			k.box("plastic_gloss", Color.WHITE, Vector3(0, 0.092, 0), Vector3(0.05, 0.002, 0.016))
			k.box("plastic_gloss", Color.WHITE, Vector3(0, 0.092, 0), Vector3(0.016, 0.002, 0.05))
			for s: float in [-1.0, 1.0]:              # latches
				k.box("polymer", Color(0.2, 0.2, 0.21), Vector3(s * 0.08, 0.05, 0.101), Vector3(0.03, 0.03, 0.008))
			var handle := PackedVector3Array()
			for i in 9:
				var t := i / 8.0
				handle.append(Vector3(lerpf(-0.04, 0.04, t), 0.04 - sin(t * PI) * 0.0, 0.1 + sin(t * PI) * 0.025))
			k.tube("polymer", Color(0.2, 0.2, 0.21), handle, 0.007, 8)
			k.fine = true
			for s: float in [-1.0, 1.0]:              # hinges on the back
				k.cyl("polymer", Color(0.7, 0.7, 0.68), Vector3(s * 0.08 - 0.015, 0.05, -0.101), Vector3(s * 0.08 + 0.015, 0.05, -0.101), 0.005, -1.0, 8)
			k.fine = false
		_:          # adrenaline: an auto-injector pen
			var a := Vector3(1, 0, 0.35).normalized()
			var c := Vector3(0, 0.013, 0)
			k.cyl("plastic_gloss", Color(0.95, 0.75, 0.1), c - a * 0.06, c + a * 0.05, 0.012, -1.0, 16)
			k.cyl("plastic_gloss", Color(0.15, 0.35, 0.75), c + a * 0.05, c + a * 0.075, 0.0125, 0.011, 16)   # safety cap
			k.lathe("plastic_gloss", Color(0.95, 0.45, 0.1), c - a * 0.06, -a, PackedVector2Array([Vector2(0.012, 0.0),
				Vector2(0.011, 0.012), Vector2(0.008, 0.016), Vector2(0.0, 0.017)]), 16)                    # needle end
			k.cyl("paint_matte", Color(0.95, 0.95, 0.92), c - a * 0.035, c + a * 0.03, 0.0122, -1.0, 16)    # label
			k.fine = true
			k.blob("glass", Color(0.8, 0.9, 1.0, 0.4), c + a * 0.0 + Vector3(0, 0.0115, 0), Vector3(0.004, 0.001, 0.012), Basis(Vector3.UP, -atan2(a.z, a.x) + PI * 0.5), 0.5)
			k.fine = false


# ------------------------------------------------------------------------------------------------ throwables


## Fuze, spoon lever down the side, pin through the fuze and its pull ring (upright, top at y = top).
static func _fuze(k: PartKit, top: float, body_r: float, lever_down: float) -> void:
	k.cyl("metal", STEEL, Vector3(0, top - 0.003, 0), Vector3(0, top + 0.016, 0), 0.011, 0.0095, 12)
	var spoon := PackedVector3Array()
	var secs := []
	for i in 8:
		var t := i / 7.0
		spoon.append(Vector3(0.006 + t * (body_r - 0.002), top + 0.016 - pow(t, 0.6) * (lever_down + 0.016), 0.0))
		secs.append(Vector4(0.008, 0.0016, 0.6, 0.0))
	k.loft("metal", OLIVE.lightened(0.1), spoon, secs, Vector3.BACK, 8)
	k.cyl("metal_bright", STEEL, Vector3(-0.004, top + 0.008, -0.014), Vector3(-0.004, top + 0.008, 0.014), 0.0015, -1.0, 6)  # pin
	k.torus("metal_bright", STEEL, Vector3(-0.004, top + 0.008, -0.03), Vector3.RIGHT, 0.014, 0.0018, 18, 5)  # ring


static func _throwable(k: PartKit, id: String) -> void:
	# built upright (base at 0), centred along its length, then laid on its side (radius = height off the ground)
	var h := {"frag": 0.075, "smoke": 0.1}.get(id, 0.095) as float
	var r := {"frag": 0.032, "smoke": 0.03}.get(id, 0.026) as float
	k.push(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, r, 0.0)) * Transform3D(Basis(), Vector3(0, -h * 0.5, 0)))
	match id:
		"frag":
			k.lathe("paint_matte", OLIVE, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0),
				Vector2(0.018, 0.004), Vector2(0.029, 0.016), Vector2(0.032, 0.036), Vector2(0.028, 0.058),
				Vector2(0.018, 0.071), Vector2(0.012, 0.075)]), 18, 0.0, true)
			_fuze(k, h, 0.03, 0.03)
			k.fine = true
			k.torus("paint_matte", Color(0.85, 0.75, 0.2), Vector3(0, 0.05, 0), Vector3.UP, 0.0305, 0.0015, 24, 4)   # marking band
			k.fine = false
		"smoke":
			k.cyl("paint_matte", Color(0.18, 0.22, 0.17), Vector3.ZERO, Vector3(0, h, 0), r, -1.0, 18)
			k.cyl("paint_matte", Color(0.85, 0.85, 0.82), Vector3(0, 0.045, 0), Vector3(0, 0.065, 0), r + 0.0005, -1.0, 18)
			_fuze(k, h, r, 0.04)
			k.fine = true
			for i in 4:
				var ang := TAU * i / 4.0 + 0.4
				k.cyl("polymer", DARK, Vector3(cos(ang) * 0.02, h - 0.0005, sin(ang) * 0.02), Vector3(cos(ang) * 0.02, h + 0.0005, sin(ang) * 0.02), 0.004, -1.0, 8)
			k.fine = false
		_:          # flash
			k.cyl("paint_matte", Color(0.12, 0.12, 0.13), Vector3.ZERO, Vector3(0, h, 0), r, -1.0, 18)
			_fuze(k, h, r, 0.035)
			k.fine = true
			for row in 3:
				for i in 8:
					var ang := TAU * i / 8.0 + row * 0.39
					var n := Vector3(cos(ang), 0, sin(ang))
					k.cyl("polymer", DARK, n * (r - 0.0005) + Vector3(0, 0.022 + row * 0.024, 0), n * (r + 0.0002) + Vector3(0, 0.022 + row * 0.024, 0), 0.0045, -1.0, 8)
			k.fine = false
	k.pop()


# ------------------------------------------------------------------------------------------------ attachments


static func _attachment(k: PartKit, id: String) -> void:
	var g := GunLook.new()
	match id:
		"grip_vertical":
			k.push(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 0.015, 0)))
			g._build_attachment(k, id, "", [0.0, 0.0])
			k.pop()
		"mag_ext":
			_ext_mag(k)
		"muzzle_comp":
			k.push(Transform3D(Basis(), Vector3(0, 0.016, 0)))
			g._build_attachment(k, id, "", [0.0, 0.0, 0.0125])
			k.pop()
		_:
			g._build_attachment(k, id, "", [0.0, 0.0])
	g.free()


## D-1540: an extended magazine on its own, lying on its side: a long curved polymer body (40 rounds), stiffening
## ribs down its side, feed lips with the top round showing at one end, a wider base pad at the other and the yellow
## hi-cap band. On the ground it used to be the gun's add-on sleeve alone, a flat box.
static func _ext_mag(k: PartKit) -> void:
	var poly: Color = GunLook.POLY
	var path := PackedVector3Array()
	var secs := []
	var n := 9
	var rad := 0.34        # the curve of a rifle magazine
	var length := 0.24
	for i in n:
		var t := float(i) / (n - 1)
		var a := (t - 0.5) * length / rad
		path.append(Vector3(sin(a) * rad, 0.0125, rad - cos(a) * rad - 0.01))
		secs.append(Vector4(0.0125, 0.031 - 0.002 * t, 0.3, 0.0))
	k.loft("polymer", poly, path, secs, Vector3.UP, 16)
	var foot := path[n - 1]
	var head := path[0]
	var tf := (path[n - 1] - path[n - 2]).normalized()
	var th := (path[0] - path[1]).normalized()
	# base pad, a little proud all round
	k.blob("polymer", poly.lightened(0.04), foot + tf * 0.006, Vector3(0.036, 0.0145, 0.008),
		Basis.looking_at(tf, Vector3.UP), 0.25)
	# feed lips and the top round in them (brass, its tip pointing forward)
	k.blob("metal_dark", Color(0.16, 0.16, 0.17), head + th * 0.006, Vector3(0.026, 0.0105, 0.006),
		Basis.looking_at(th, Vector3.UP), 0.3)
	var fwd := th.cross(Vector3.UP).normalized()
	k.fine = true
	k.cyl("metal", Color(0.62, 0.5, 0.26), head + th * 0.013 - fwd * 0.012, head + th * 0.013 + fwd * 0.02, 0.0048, -1.0, 10)
	for i in range(1, n - 2):   # two stiffening ribs running down the side that faces up
		var tn := (path[i + 1] - path[i]).normalized()
		var across := tn.cross(Vector3.UP).normalized()
		for o: float in [-0.013, 0.011]:
			k.box("polymer", poly.lightened(0.03), (path[i] + path[i + 1]) * 0.5 + across * o + Vector3(0, 0.0125, 0),
				Vector3(0.0035, 0.0016, path[i].distance_to(path[i + 1]) + 0.001), Basis.looking_at(tn, Vector3.UP))
	k.box("plastic_gloss", Color(0.85, 0.8, 0.2), path[n - 2] + Vector3(0, 0.0127, 0), Vector3(0.012, 0.0012, 0.05),
		Basis.looking_at((path[n - 1] - path[n - 3]).normalized().cross(Vector3.UP), Vector3.UP))
	k.fine = false


# ------------------------------------------------------------------------------------------------ cash


static func _note(k: PartKit, c: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	k.box("paint_matte", NOTE, c, Vector3(0.15, 0.0012, 0.066), b)
	k.fine = true
	k.box("paint_matte", NOTE.darkened(0.25), c + b * Vector3(-0.03, 0.0007, 0), Vector3(0.06, 0.0003, 0.045), b)       # printed panel
	k.cyl("paint_matte", NOTE.lightened(0.2), c + b * Vector3(0.045, 0.0006, 0), c + b * Vector3(0.045, 0.0009, 0), 0.016, -1.0, 14)   # watermark window
	k.fine = false


static func _cash(k: PartKit, id: String) -> void:
	if id == "cash_bundle":
		for i in 2:
			var c := Vector3(i * 0.02, 0.0125 + i * 0.025, i * 0.01)
			var b := Basis(Vector3.UP, i * 0.15)
			k.box("paint_matte", NOTE.lightened(0.08), c, Vector3(0.15, 0.025, 0.066), b)
			_note(k, c + Vector3(0, 0.0127, 0), i * 0.15)
			k.box("paint_matte", Color(0.82, 0.74, 0.55), c, Vector3(0.03, 0.0265, 0.0675), b)       # paper band
			k.fine = true
			for j in 10:                                            # the notes' edges
				k.box("paint_matte", NOTE.darkened(0.2), c + b * Vector3(0.0751, -0.011 + j * 0.0024, 0), Vector3(0.0004, 0.0005, 0.064), b)
			k.fine = false
	else:
		for i in 3:
			_note(k, Vector3(i * 0.012, 0.0008 + i * 0.0013, i * 0.006), -0.35 + i * 0.32)


# ------------------------------------------------------------------------------------------------ armour


static func _vest(k: PartKit, level: int) -> void:
	var col: Color = ARMOR.get(level, ARMOR[1])
	var web := col.darkened(0.25)
	# D-1513: the carrier cut as a real one is, not a cushion: a flat panel with chamfered corners and a scoop for the
	# neck, its edges rolled in binding tape; the cummerbund flaps cut the same way, thinner.
	var panel := PackedVector2Array([Vector2(-0.16, 0.19), Vector2(-0.145, 0.205), Vector2(0.145, 0.205), Vector2(0.16, 0.19),
		Vector2(0.16, -0.13), Vector2(0.125, -0.2), Vector2(0.075, -0.205), Vector2(0.05, -0.175), Vector2(0.0, -0.162),
		Vector2(-0.05, -0.175), Vector2(-0.075, -0.205), Vector2(-0.125, -0.2), Vector2(-0.16, -0.13)])
	_bound_panel(k, col, col.darkened(0.12), Vector3(0, 0.03, 0), panel, 0.036, Basis())
	k.blob("fabric", col.lightened(0.02), Vector3(0, 0.046, 0.01), Vector3(0.14, 0.005, 0.17), Basis(), 0.6)   # padding under the face
	for s: float in [-1.0, 1.0]:
		# shoulder straps, padded, running off the top edge
		k.blob("fabric", col, Vector3(s * 0.1, 0.022, -0.27), Vector3(0.04, 0.016, 0.09), Basis(Vector3.UP, s * 0.08), 0.3)
		# cummerbund flaps spread to the sides
		var flap := PackedVector2Array([Vector2(-0.095, -0.065), Vector2(0.085, -0.075), Vector2(0.1, -0.06), Vector2(0.1, 0.06),
			Vector2(0.085, 0.075), Vector2(-0.095, 0.065)])
		if s < 0.0:
			for i in flap.size():
				flap[i].x = -flap[i].x
		_bound_panel(k, col.darkened(0.05), col.darkened(0.16), Vector3(s * 0.25, 0.01, 0.08), flap, 0.012,
			Basis(Vector3.UP, s * 0.25))
		k.fine = true
		for r in 3:   # webbing across each flap
			var fz := -0.04 + r * 0.035
			k.box("fabric", web, Vector3(s * 0.25, 0.0175, 0.08) + Basis(Vector3.UP, s * 0.25) * Vector3(0, 0, fz),
				Vector3(0.17, 0.003, 0.012), Basis(Vector3.UP, s * 0.25))
		k.fine = false
		k.box("polymer", DARK, Vector3(s * 0.165, 0.035, 0.12), Vector3(0.02, 0.012, 0.035))          # side buckle
	# three mag pouches with flaps along the bottom
	for i in 3:
		var x := -0.1 + i * 0.1
		k.blob("fabric", col.darkened(0.08), Vector3(x, 0.075, 0.11), Vector3(0.042, 0.022, 0.07), Basis(), 0.25)
		k.blob("fabric", col.darkened(0.12), Vector3(x, 0.098, 0.06), Vector3(0.044, 0.006, 0.03), Basis(), 0.3)
		k.box("polymer", DARK, Vector3(x, 0.104, 0.045), Vector3(0.014, 0.004, 0.012))               # flap snap
	k.box("fabric", web.darkened(0.1), Vector3(0, 0.062, -0.12), Vector3(0.1, 0.004, 0.06))           # ID patch (velcro)
	k.fine = true
	for r in 4:                                                    # webbing rows
		k.box("fabric", web, Vector3(0, 0.061, -0.06 + r * 0.025), Vector3(0.3, 0.003, 0.009))
		for c in 7:
			k.box("fabric", web.darkened(0.2), Vector3(-0.135 + c * 0.045, 0.0625, -0.06 + r * 0.025), Vector3(0.002, 0.003, 0.009))
	for s: float in [-1.0, 1.0]:                                   # stitching round the panel
		k.box("fabric", web, Vector3(s * 0.165, 0.045, 0), Vector3(0.002, 0.002, 0.38))
	k.fine = false
	if level >= 3:     # a radio pouch and a drag handle on the top
		k.blob("fabric", col.darkened(0.08), Vector3(0.12, 0.075, -0.1), Vector3(0.03, 0.025, 0.05), Basis(), 0.3)
		k.cyl("polymer", DARK, Vector3(0.12, 0.1, -0.1), Vector3(0.12, 0.14, -0.1), 0.003, -1.0, 6)    # antenna stub
		var h := PackedVector3Array([Vector3(-0.04, 0.05, -0.2), Vector3(-0.03, 0.075, -0.215), Vector3(0.03, 0.075, -0.215), Vector3(0.04, 0.05, -0.2)])
		k.tube("fabric", web, h, 0.008, 6)


## A flat fabric panel cut to `outline` (x, z), `thick` high, centred at `c` and turned by `turn`, with a rolled
## binding tape round its edge (D-1513).
static func _bound_panel(k: PartKit, col: Color, tape: Color, c: Vector3, outline: PackedVector2Array, thick: float,
		turn: Basis) -> void:
	k.plate("fabric", col, c, turn * Vector3.RIGHT, turn * Vector3.BACK, outline, thick)
	var edge := PackedVector3Array()
	for p in outline:
		edge.append(c + turn * Vector3(p.x, 0.0, p.y))
	edge.append(edge[0])
	edge.append(edge[1])
	k.tube("fabric", tape, edge, thick * 0.55, 6, false)


static func _helmet(k: PartKit, level: int) -> void:
	var col: Color = ARMOR.get(level, ARMOR[1]) if level > 1 else Color(0.46, 0.45, 0.4)   # matches GearLook (D-1373)
	k.push(Transform3D(Basis.from_scale(Vector3(0.88, 1.0, 1.0)), Vector3.ZERO))
	var cut := 0.03 if level >= 3 else 0.0      # the high-cut shell sits higher over the ears
	k.lathe("paint_matte" if level > 1 else "plastic_gloss", col, Vector3(0, 0.005, 0), Vector3.UP, PackedVector2Array([
		Vector2(0.128, 0.0), Vector2(0.13, 0.01), Vector2(0.127, 0.035), Vector2(0.118, 0.07), Vector2(0.1, 0.105),
		Vector2(0.07, 0.132), Vector2(0.035, 0.147), Vector2(0.0, 0.151)]), 28, 0.0, false)
	k.torus("rubber", DARK, Vector3(0, 0.006, 0), Vector3.UP, 0.129, 0.0055, 36, 6)                  # edge trim
	if level <= 1:   # D-1343: the dock worker's hard hat: peak and ridges
		k.push(Transform3D(Basis.IDENTITY, Vector3(0, 0.005, 0)))
		GearLook.hard_hat(k, PackedVector2Array([Vector2(0.128, 0.0), Vector2(0.13, 0.01), Vector2(0.127, 0.035), Vector2(0.118, 0.07),
			Vector2(0.1, 0.105), Vector2(0.07, 0.132), Vector2(0.035, 0.147), Vector2(0.0, 0.151)]), col)
		k.pop()
	k.pop()
	# chin straps: from each side down to the ground and a buckle
	for s: float in [-1.0, 1.0]:
		var p := PackedVector3Array([Vector3(s * 0.112, 0.04, 0.02), Vector3(s * 0.118, 0.008, 0.05), Vector3(s * 0.06, 0.002, 0.118),
			Vector3(s * 0.016, 0.002, 0.13)])
		k.loft("fabric", DARK, p, [Vector4(0.009, 0.0015, 0.5, 0), Vector4(0.009, 0.0015, 0.5, 0), Vector4(0.009, 0.0015, 0.5, 0),
			Vector4(0.009, 0.0015, 0.5, 0)], Vector3.UP, 6)
	k.box("polymer", DARK, Vector3(0, 0.004, 0.132), Vector3(0.03, 0.006, 0.014))
	if level >= 2:
		# side rails and a night-vision shroud at the front
		for s: float in [-1.0, 1.0]:
			k.box("polymer", col.darkened(0.25), Vector3(s * 0.108, 0.06 + cut, 0.0), Vector3(0.012, 0.022, 0.12), Basis(Vector3.BACK, s * 0.25))
		k.blob("polymer", DARK, Vector3(0, 0.11, -0.108), Vector3(0.025, 0.02, 0.008), Basis(Vector3.RIGHT, 0.5), 0.2)
		k.fine = true
		for s: float in [-1.0, 1.0]:
			k.bolt(Vector3(s * 0.112, 0.06 + cut, 0.0), Vector3(s, 0.3, 0), 0.004)
		k.fine = false
	if level >= 3:
		k.blob("fabric", Color(0.1, 0.1, 0.1), Vector3(0, 0.08, 0.118), Vector3(0.05, 0.03, 0.015), Basis(Vector3.RIGHT, -0.4), 0.3)   # counterweight
		k.box("fabric", Color(0.12, 0.12, 0.12), Vector3(0, 0.15, 0.0), Vector3(0.07, 0.003, 0.1))                                    # velcro top


# ------------------------------------------------------------------------------------------------ tag, clues


static func _tag(k: PartKit) -> void:
	var pink := Color(1.0, 0.24, 0.5)
	for i in 2:
		var c := Vector3(i * 0.02, 0.0015 + i * 0.0025, i * 0.012)
		var b := Basis(Vector3.UP, i * 0.35)
		k.blob("metal_bright", STEEL, c, Vector3(0.014, 0.0012, 0.025), b, 0.25)
		var ring := PartKit.ring(c, b * Vector3.RIGHT, b * Vector3.BACK, 0.0148, 0.026, 20, 0.0, 0.25)
		ring.append(ring[0])
		k.tube("rubber", pink, PackedVector3Array(ring), 0.0018, 5, false)
		k.fine = true
		for j in 4:      # stamped lines
			k.box("metal", STEEL.darkened(0.3), c + b * Vector3(0, 0.0013, -0.01 + j * 0.006), Vector3(0.016, 0.0003, 0.0015), b)
		k.fine = false
	k.fine = true
	for j in 36:          # ball chain lying in a loose loop
		var a := TAU * j / 36.0
		var p := Vector3(0.005 + cos(a) * 0.045, 0.0018, -0.07 + sin(a) * 0.03 + cos(a * 2.0) * 0.006)
		k.blob("metal_bright", STEEL, p, Vector3(0.0018, 0.0018, 0.0018), Basis(), 1.0, 6, 4)
	k.fine = false


static func _clue(k: PartKit, kind: String) -> void:
	match kind:
		"phone":
			k.blob("plastic_gloss", Color(0.05, 0.05, 0.06), Vector3(0, 0.004, 0), Vector3(0.037, 0.004, 0.077), Basis(Vector3.UP, 0.3), 0.12)
			k.blob("plastic_gloss", Color(0.01, 0.012, 0.02), Vector3(0, 0.0082, 0), Vector3(0.034, 0.0004, 0.073), Basis(Vector3.UP, 0.3), 0.1)
			k.fine = true
			var b := Basis(Vector3.UP, 0.3)
			for seg: Array in [[Vector3(-0.01, 0, -0.02), Vector3(0.02, 0, 0.01)], [Vector3(-0.01, 0, -0.02), Vector3(-0.025, 0, 0.03)],
					[Vector3(-0.01, 0, -0.02), Vector3(0.015, 0, -0.06)]]:      # the cracked screen
				k.tube("glass", Color(0.8, 0.85, 0.9, 0.5), PackedVector3Array([b * (seg[0] as Vector3) + Vector3(0, 0.0088, 0),
					b * (seg[1] as Vector3) + Vector3(0, 0.0088, 0)]), 0.0004, 3, false)
			k.box("metal", Color(0.2, 0.2, 0.22), b * Vector3(0.0375, 0.004, -0.02), Vector3(0.0015, 0.003, 0.02), b)   # side keys
			k.fine = false
		"key":
			k.annulus("metal_bright", BRASS, Vector3(0, 0.002, 0), Vector3.UP, 0.006, 0.014, 0.003, 18)
			k.plate("metal_bright", BRASS, Vector3(0, 0.002, 0.012), Vector3.RIGHT, Vector3.BACK, PackedVector2Array([
				Vector2(-0.004, 0.0), Vector2(0.004, 0.0), Vector2(0.004, 0.048), Vector2(0.0, 0.052), Vector2(-0.004, 0.046),
				Vector2(-0.007, 0.042), Vector2(-0.004, 0.038), Vector2(-0.007, 0.032), Vector2(-0.004, 0.027), Vector2(-0.007, 0.021),
				Vector2(-0.004, 0.017)]), 0.002)
			k.torus("metal_bright", STEEL, Vector3(0, 0.0015, -0.022), Vector3.UP, 0.014, 0.0012, 24, 5)
			k.plate("paint_matte", PAPER, Vector3(-0.03, 0.0008, -0.05), Vector3.RIGHT, Vector3.BACK, PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.05), Vector2(0.0, 0.05)]), 0.0008)
			k.tube("fabric", Color(0.8, 0.75, 0.6), PackedVector3Array([Vector3(-0.015, 0.0012, -0.05), Vector3(-0.012, 0.0012, -0.035)]), 0.0007, 3)
		"footage":
			k.box("glass", Color(0.75, 0.8, 0.85, 0.35), Vector3(0, 0.006, 0), Vector3(0.05, 0.012, 0.042))      # its case
			k.plate("polymer", DARK, Vector3(-0.012, 0.004, -0.016), Vector3.RIGHT, Vector3.BACK, PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(0.02, 0.0), Vector2(0.024, 0.004), Vector2(0.024, 0.032), Vector2(0.0, 0.032)]), 0.002)
			k.fine = true
			for i in 8:
				k.box("metal_bright", Color(0.85, 0.7, 0.3), Vector3(-0.0105 + i * 0.0026, 0.0052, -0.014), Vector3(0.0016, 0.0003, 0.004))
			k.box("paint_matte", Color(0.8, 0.2, 0.15), Vector3(0.0, 0.0052, 0.004), Vector3(0.02, 0.0003, 0.012))   # label
			k.fine = false
		"witness":
			for s: float in [-1.0, 1.0]:      # a note folded once, standing as a low tent
				k.box("paint_matte", PAPER, Vector3(s * 0.024, 0.008, 0), Vector3(0.05, 0.0006, 0.07), Basis(Vector3.BACK, -s * 0.32))
			k.fine = true
			for i in 4:
				k.box("paint_matte", Color(0.15, 0.2, 0.45), Vector3(0.025, 0.017 - i * 0.0, -0.02 + i * 0.012), Vector3(0.03, 0.0004, 0.0012), Basis(Vector3.BACK, -0.32))
			k.fine = false
		_:          # document: torn sheets
			for i in 3:
				var b := Basis(Vector3.UP, -0.4 + i * 0.35)
				var o := Vector3(i * 0.02, 0.0006 + i * 0.0009, i * 0.012)
				var outline := PackedVector2Array([Vector2(-0.07, -0.1), Vector2(0.07, -0.1), Vector2(0.07, 0.04)])
				for j in 7:                        # the torn edge
					outline.append(Vector2(0.07 - j * 0.14 / 6.0, 0.05 + (0.012 if j % 2 == 0 else -0.004) + i * 0.003))
				k.plate("paint_matte", PAPER.darkened(i * 0.04), o, b * Vector3.RIGHT, b * Vector3.BACK, outline, 0.0006)
				k.fine = true
				for j in 6:
					k.box("paint_matte", Color(0.2, 0.2, 0.22), o + b * Vector3(-0.005, 0.0005, -0.08 + j * 0.018), Vector3(0.11, 0.0003, 0.002), b)
				k.fine = false
