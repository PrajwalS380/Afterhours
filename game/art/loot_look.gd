class_name LootLook
extends RefCounted
## What an item lying on the ground looks like (realism pass, D-1215): a real object at real size, resting on the
## ground, instead of a glowing box. Built part by part with PartKit and shared per item id (one mesh, many copies).
##   • weapons: the same part-built gun as in hand (GunLook), lying on its side;
##   • ammo: an open printed carton with its rounds in a tray and a few loose (9 mm, marksman, shotgun), an open olive
##     steel can with its rubber seal, latch and cartridges (rifle); every round is a turned brass case with a primer;
##   • meds: gauze rolls (one unwound, one in its wrapper), a ribbed first-aid case with latches, a side pouch and a
##     white cross on green, an auto-injector pen;
##   • throwables: a grooved frag, a smoke can with rolled seams, a flashbang in a sleeve with real holes, each with
##     fuze, lever, split pin and pull ring (all of these are built by LootParts, C-11);
##   • attachments: the same red dot, scopes, compensator, grip and magazine that fit on the guns;
##   • cash: a few bent banknotes or two banded bundles (fictional notes, no real currency design);
##   • armour: a plate carrier lying face up (panel, shoulder straps, cummerbund, webbing rows, mag pouches, ID patch)
##     and a helmet (shell, edge trim, chin straps; rails, a night-vision shroud and a counterweight on higher levels);
##   • partner tag: two dog tags with rubber silencers on a ball chain;
##   • clues: torn papers, a dropped phone with a cracked screen, a key on a ring with a paper tag, a camera card in
##     its case, a folded note.
## Fictional names only; no brand marks or text.

const BRASS := LootParts.BRASS
const COPPER := LootParts.COPPER
const STEEL := Color(0.4, 0.41, 0.43)
const DARK := Color(0.04, 0.04, 0.045)
const PAPER := LootParts.PAPER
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
	k.solid_mat = GunLook.finish()          # the same surface as the guns: wear, scratches, weave, chipped paint, rain (D-3005, C-11)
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
	k.cyl("metal", Color(0.5, 0.42, 0.26), base - a * 0.0006, base - a * 0.0003, r * 0.35, -1.0, 10)   # primer
	k.fine = false


## A shotgun shell: red ribbed plastic hull, brass head with a rim, a star crimp.
static func _shell(k: PartKit, base: Vector3, axis: Vector3) -> void:
	var a := axis.normalized()
	var r := 0.0105
	k.lathe("metal", BRASS, base, a, PackedVector2Array([Vector2(r * 1.08, 0.0), Vector2(r * 1.08, 0.0015),
		Vector2(r, 0.002), Vector2(r, 0.014)]), 14, 0.0, true)
	k.lathe("plastic_gloss", Color(0.36, 0.015, 0.01), base + a * 0.014, a, PackedVector2Array([Vector2(r * 0.99, 0.0),
		Vector2(r * 0.99, 0.05), Vector2(r * 0.8, 0.054), Vector2(0.0, 0.0545)]), 14)
	k.fine = true
	k.annulus("plastic_gloss", Color(0.2, 0.01, 0.008), base + a * 0.0686, a, 0.0, r * 0.55, 0.0008, 12)     # the crimp
	k.annulus("metal_bright", BRASS.darkened(0.1), base - a * 0.0003, a, 0.0, r * 0.4, 0.0006, 10)          # primer
	k.fine = false


static func _ammo(k: PartKit, id: String) -> void:
	match id:
		"ammo_9mm":
			LootParts.open_carton(k, Vector3(0.125, 0.034, 0.068), Color(0.03, 0.08, 0.24), "9 mm", "50 CARTRIDGES")
			LootParts.tray(k, Vector3(0.12, 0, 0.063), 0.026, 10, 5, 0.0049, false, [[8, 3], [9, 3], [9, 4]])
			for i in 3:
				_round(k, Vector3(0.088 + i * 0.012, 0.0049, 0.0 + i * 0.022), Vector3(cos(0.4 + i * 0.7), 0, sin(0.4 + i * 0.7)), 0.0049, 0.019, 0.011, false)
		"ammo_marksman":
			LootParts.open_carton(k, Vector3(0.09, 0.07, 0.075), Color(0.12, 0.055, 0.02), "7.9 mm", "20 MATCH")
			LootParts.tray(k, Vector3(0.085, 0, 0.07), 0.054, 5, 4, 0.0056, true, [[4, 3], [3, 3]])
			# five rounds in a stripper clip, lying flat beside the box
			k.box("metal", LootParts.STEEL, Vector3(0.075, 0.006, 0.0), Vector3(0.007, 0.012, 0.062))
			for i in 5:
				_round(k, Vector3(0.08, 0.0063, -0.024 + i * 0.012), Vector3.RIGHT, 0.006, 0.054, 0.024, true)
		"ammo_shell":
			LootParts.open_carton(k, Vector3(0.118, 0.066, 0.075), Color(0.3, 0.02, 0.012), "12 GAUGE", "15 SHELLS")
			LootParts.tray(k, Vector3(0.113, 0, 0.07), 0.05, 5, 3, 0.0105, false, [[4, 2]])
			for i in 3:
				var ang := 0.3 + i * 1.3
				_shell(k, Vector3(0.098 + (i % 2) * 0.03, 0.0112, -0.02 + i * 0.03), Vector3(cos(ang), 0, sin(ang)))
		_:          # rifle: an olive steel can, open
			LootParts.ammo_can(k, func(kit: PartKit, base: Vector3, axis: Vector3) -> void: _round(kit, base, axis, 0.0048, 0.045, 0.019, true))
			for i in 2:
				_round(k, Vector3(0.17 + i * 0.02, 0.0048, 0.03 - i * 0.04), Vector3(cos(1.0 + i), 0, sin(1.0 + i)), 0.0048, 0.045, 0.019, true)


# ------------------------------------------------------------------------------------------------ meds


static func _med(k: PartKit, id: String) -> void:
	match id:
		"bandage":
			LootParts.bandage(k)
		"medkit":
			LootParts.medkit(k)
		_:
			LootParts.pen(k)


# ------------------------------------------------------------------------------------------------ throwables


static func _throwable(k: PartKit, id: String) -> void:
	# built upright (base at 0), centred along its length, then laid on its side with the lever up and to the front
	var h := {"frag": 0.075, "smoke": 0.112}.get(id, 0.105) as float
	var r := {"frag": 0.0318, "smoke": 0.0314}.get(id, 0.0238) as float
	var roll := {"frag": 0.5, "smoke": 0.35}.get(id, 0.0) as float
	k.push(Transform3D(Basis(Vector3.RIGHT, roll) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.0, r, 0.0)) * Transform3D(Basis(), Vector3(0, -h * 0.5, 0)))
	match id:
		"frag":
			LootParts.frag(k)
		"smoke":
			LootParts.smoke(k)
		_:
			LootParts.flash(k)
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
## ribs down its side, feed lips at one end, a wider base pad at the other and the yellow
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
	# the feed lips (in the body's own polymer: a steel or brass part would add a draw to every magazine on the ground)
	k.blob("polymer", poly.darkened(0.3), head + th * 0.006, Vector3(0.026, 0.0105, 0.006),
		Basis.looking_at(th, Vector3.UP), 0.3)
	k.fine = true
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


static func _cash(k: PartKit, id: String) -> void:
	if id == "cash_bundle":
		for i in 2:
			LootParts.bundle(k, Vector3(i * 0.02, i * 0.0245, i * 0.012), i * 0.22)
	else:
		for i in 3:
			LootParts.note(k, Vector3(i * 0.014, 0.0006 + i * 0.0016, i * 0.008), -0.35 + i * 0.32, 0.007 + i * 0.003, 0.9 + i * 0.06, i < 2)


# ------------------------------------------------------------------------------------------------ armour


## A running stitch along a closed line lying flat at `c`: short raised threads, `step` apart.
static func _stitch(k: PartKit, col: Color, c: Vector3, line: PackedVector2Array, step: float) -> void:
	for i in line.size():
		var p := line[i]
		var q := line[(i + 1) % line.size()]
		var n := maxi(1, int(p.distance_to(q) / step))
		var d := (q - p).normalized()
		for j in n:
			var m := p.lerp(q, (j + 0.5) / n)
			k.box("cordura", col, c + Vector3(m.x, 0, m.y), Vector3(step * 0.6, 0.0011, 0.0011), Basis(Vector3.UP, -d.angle()))


static func _vest(k: PartKit, level: int) -> void:
	var col: Color = ARMOR.get(level, ARMOR[1])
	var web := col.darkened(0.25)
	# D-1513: the carrier cut as a real one is, not a cushion: a flat panel with chamfered corners and a scoop for the
	# neck, its edges rolled in binding tape; the cummerbund flaps cut the same way, thinner.
	var panel := PackedVector2Array([Vector2(-0.16, 0.19), Vector2(-0.145, 0.205), Vector2(0.145, 0.205), Vector2(0.16, 0.19),
		Vector2(0.16, -0.13), Vector2(0.125, -0.2), Vector2(0.075, -0.205), Vector2(0.05, -0.175), Vector2(0.0, -0.162),
		Vector2(-0.05, -0.175), Vector2(-0.075, -0.205), Vector2(-0.125, -0.2), Vector2(-0.16, -0.13)])
	_bound_panel(k, col, col.darkened(0.12), Vector3(0, 0.03, 0), panel, 0.036, Basis())
	k.blob("cordura", col.lightened(0.02), Vector3(0, 0.046, 0.01), Vector3(0.14, 0.005, 0.17), Basis(), 0.6)   # padding under the face
	for s: float in [-1.0, 1.0]:
		# shoulder straps, padded, running off the top edge
		k.blob("cordura", col, Vector3(s * 0.1, 0.022, -0.27), Vector3(0.04, 0.016, 0.09), Basis(Vector3.UP, s * 0.08), 0.3)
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
			k.box("cordura", web, Vector3(s * 0.25, 0.0175, 0.08) + Basis(Vector3.UP, s * 0.25) * Vector3(0, 0, fz),
				Vector3(0.17, 0.003, 0.012), Basis(Vector3.UP, s * 0.25))
		k.fine = false
		k.box("polymer", DARK, Vector3(s * 0.165, 0.035, 0.12), Vector3(0.02, 0.012, 0.035))          # side buckle
	# three mag pouches with flaps along the bottom
	for i in 3:
		var x := -0.1 + i * 0.1
		k.blob("cordura", col.darkened(0.08), Vector3(x, 0.075, 0.11), Vector3(0.042, 0.022, 0.07), Basis(), 0.25)
		k.blob("cordura", col.darkened(0.12), Vector3(x, 0.098, 0.06), Vector3(0.044, 0.006, 0.03), Basis(), 0.3)
		k.box("polymer", DARK, Vector3(x, 0.104, 0.045), Vector3(0.014, 0.004, 0.012))               # flap snap
	k.box("cordura", web.darkened(0.1), Vector3(0, 0.062, -0.12), Vector3(0.1, 0.004, 0.06))           # ID patch (velcro)
	k.fine = true
	for r in 4:                                                    # webbing rows
		k.box("cordura", web, Vector3(0, 0.061, -0.06 + r * 0.025), Vector3(0.3, 0.003, 0.009))
		for c in 7:
			k.box("cordura", web.darkened(0.2), Vector3(-0.135 + c * 0.045, 0.0625, -0.06 + r * 0.025), Vector3(0.002, 0.003, 0.009))
	var thread := col.lightened(0.18)
	var inner := PackedVector2Array()                               # a double row of stitches just inside the binding
	for p in panel:
		inner.append(p * 0.925)
	_stitch(k, thread, Vector3(0, 0.0488, 0), inner, 0.011)
	for i in 3:                                                    # pouches: stitched flap edges, side seams, a pull tab
		var x := -0.1 + i * 0.1
		_stitch(k, thread, Vector3(x, 0.1042, 0.062), PackedVector2Array([Vector2(-0.034, -0.02), Vector2(0.034, -0.02), Vector2(0.034, 0.022), Vector2(-0.034, 0.022)]), 0.007)
		k.box("cordura", web, Vector3(x, 0.1, 0.098), Vector3(0.018, 0.0018, 0.02), Basis(Vector3.RIGHT, 0.5))
		k.box("cordura", web, Vector3(x, 0.0975, 0.13), Vector3(0.012, 0.003, 0.09))                                 # elastic over the pouch
	for s: float in [-1.0, 1.0]:
		_stitch(k, thread, Vector3(s * 0.1, 0.0388, -0.27), PackedVector2Array([Vector2(-0.028, -0.06), Vector2(0.028, -0.06), Vector2(0.028, 0.06), Vector2(-0.028, 0.06)]), 0.009)
		k.box("polymer", DARK, Vector3(s * 0.1, 0.0395, -0.212), Vector3(0.05, 0.005, 0.018))                           # shoulder slide
	k.words("cordura", thread, ["", "SOFT", "PLATE", "PLATE +"][clampi(level, 1, 3)], Vector3(0, 0.0642, -0.12), Vector3.RIGHT, Vector3.FORWARD, 0.02)
	k.fine = false
	if level >= 3:     # a radio pouch and a drag handle on the top
		k.blob("cordura", col.darkened(0.08), Vector3(0.12, 0.075, -0.1), Vector3(0.03, 0.025, 0.05), Basis(), 0.3)
		k.cyl("polymer", DARK, Vector3(0.12, 0.1, -0.1), Vector3(0.12, 0.14, -0.1), 0.003, -1.0, 6)    # antenna stub
		var h := PackedVector3Array([Vector3(-0.04, 0.05, -0.2), Vector3(-0.03, 0.075, -0.215), Vector3(0.03, 0.075, -0.215), Vector3(0.04, 0.05, -0.2)])
		k.tube("cordura", web, h, 0.008, 6)


## A flat fabric panel cut to `outline` (x, z), `thick` high, centred at `c` and turned by `turn`, with a rolled
## binding tape round its edge (D-1513).
static func _bound_panel(k: PartKit, col: Color, tape: Color, c: Vector3, outline: PackedVector2Array, thick: float,
		turn: Basis) -> void:
	k.plate("cordura", col, c, turn * Vector3.RIGHT, turn * Vector3.BACK, outline, thick)
	var edge := PackedVector3Array()
	for p in outline:
		edge.append(c + turn * Vector3(p.x, 0.0, p.y))
	edge.append(edge[0])
	edge.append(edge[1])
	k.tube("cordura", tape, edge, thick * 0.55, 6, false)


static func _helmet(k: PartKit, level: int) -> void:
	if level >= 2:
		LootParts.helmet(k, level, ARMOR[level])
		return
	# D-1343: the dock worker's hard hat: peak, ridges, a strap (matches GearLook, D-1373)
	var col := Color(0.46, 0.45, 0.4)
	var prof := PackedVector2Array([Vector2(0.128, 0.0), Vector2(0.13, 0.01), Vector2(0.127, 0.035), Vector2(0.118, 0.07),
		Vector2(0.1, 0.105), Vector2(0.07, 0.132), Vector2(0.035, 0.147), Vector2(0.0, 0.151)])
	k.push(Transform3D(Basis.from_scale(Vector3(0.88, 1.0, 1.0)), Vector3(0, 0.02, 0)))   # it stands on its peak
	k.lathe("plastic_gloss", col, Vector3.ZERO, Vector3.UP, prof, 40, 0.0, false)
	k.torus("rubber", DARK, Vector3(0, 0.001, 0), Vector3.UP, 0.129, 0.0045, 40, 6)
	GearLook.hard_hat(k, prof, col)
	k.pop()
	for s: float in [-1.0, 1.0]:
		LootParts.strip(k, "cordura", DARK, PartKit.smooth(PackedVector3Array([Vector3(s * 0.112, 0.03, 0.02), Vector3(s * 0.122, 0.006, 0.05), Vector3(s * 0.08, 0.0012, 0.135),
			Vector3(s * 0.016, 0.0014, 0.158)]), 3), Vector3.RIGHT, 0.0075)
	k.box("polymer", DARK, Vector3(0, 0.004, 0.16), Vector3(0.036, 0.006, 0.016))
	for s: float in [-1.0, 1.0]:                            # its gang's number, above each ear
		k.words("plastic_gloss", Color(0.03, 0.1, 0.3), "DOCK 7", Vector3(s * 0.1095, 0.077, 0.012), Vector3(0, 0, -s), Vector3(-s * 0.2, 0.98, 0), 0.02)


# ------------------------------------------------------------------------------------------------ tag, clues


static func _tag(k: PartKit) -> void:
	var pink := Color(1.0, 0.24, 0.5)
	for i in 2:
		var c := Vector3(i * 0.02, 0.0015 + i * 0.0025, i * 0.012)
		var b := Basis(Vector3.UP, i * 0.35)
		k.blob("metal", STEEL, c, Vector3(0.014, 0.0012, 0.025), b, 0.25)
		var ring := PartKit.ring(c, b * Vector3.RIGHT, b * Vector3.BACK, 0.0148, 0.026, 20, 0.0, 0.25)
		ring.append(ring[0])
		k.tube("rubber", pink, PackedVector3Array(ring), 0.0018, 5, false)
		k.fine = true
		for j in 4:      # stamped lines
			k.box("metal", STEEL.darkened(0.3), c + b * Vector3(0, 0.0013, -0.01 + j * 0.006), Vector3(0.016, 0.0003, 0.0015), b)
		k.fine = false
	var wire := PackedVector3Array()
	for j in 37:
		var a := TAU * j / 36.0
		wire.append(Vector3(0.005 + cos(a) * 0.045, 0.0018, -0.07 + sin(a) * 0.03 + cos(a * 2.0) * 0.006))
	k.tube("metal", STEEL, wire, 0.0006, 4, false)
	k.fine = true
	for j in 36:          # ball chain lying in a loose loop
		var a := TAU * j / 36.0
		var p := Vector3(0.005 + cos(a) * 0.045, 0.0018, -0.07 + sin(a) * 0.03 + cos(a * 2.0) * 0.006)
		k.blob("metal", STEEL, p, Vector3(0.0018, 0.0018, 0.0018), Basis(), 1.0, 6, 4)
	k.fine = false


static func _clue(k: PartKit, kind: String) -> void:
	match kind:
		"phone":
			LootParts.phone(k)
		"key":
			k.annulus("metal", BRASS, Vector3(0, 0.002, 0), Vector3.UP, 0.006, 0.014, 0.003, 18)
			k.plate("metal", BRASS, Vector3(0, 0.002, 0.012), Vector3.RIGHT, Vector3.BACK, PackedVector2Array([
				Vector2(-0.004, 0.0), Vector2(0.004, 0.0), Vector2(0.004, 0.048), Vector2(0.0, 0.052), Vector2(-0.004, 0.046),
				Vector2(-0.007, 0.042), Vector2(-0.004, 0.038), Vector2(-0.007, 0.032), Vector2(-0.004, 0.027), Vector2(-0.007, 0.021),
				Vector2(-0.004, 0.017)]), 0.002)
			k.torus("metal", STEEL, Vector3(0, 0.0015, -0.022), Vector3.UP, 0.014, 0.0012, 24, 5)
			k.plate("paint_matte", PAPER, Vector3(-0.03, 0.0008, -0.05), Vector3.RIGHT, Vector3.BACK, PackedVector2Array([
				Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.05), Vector2(0.0, 0.05)]), 0.0008)
			k.words("card", LootParts.PEN, "SHED 9", Vector3(-0.015, 0.0014, -0.024), Vector3.RIGHT, Vector3.FORWARD, 0.006)
			k.tube("fabric", Color(0.8, 0.75, 0.6), PackedVector3Array([Vector3(-0.015, 0.0012, -0.05), Vector3(-0.012, 0.0012, -0.035)]), 0.0007, 3)
		"footage":
			LootParts.footage(k)
		"witness":
			LootParts.witness(k)
		_:
			LootParts.document(k)
