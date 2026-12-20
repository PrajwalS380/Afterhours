class_name HeistParts
extends RefCounted
## The LAST CALL objects you use, part by part (realism pass, D-1243), each standing over the box the map already
## collides with, so play is unchanged. Unit frames: origin on the ground at the object's centre, its front (where you
## stand to use it) toward −z.
##   • payphone: a street phone booth: base plate and post, side panels and a back panel under a rounded hood, the
##     phone unit (body, a green LCD, twelve keys, coin slot and return, a card slot) with its handset on the hook
##     and a coiled cord, a sticker or two;
##   • vault_door: the Two-Key Vault: a steel frame with rivets, a round door with twelve locking bolts round its
##     rim, a five-spoke wheel on a hub, two hinge housings, a time-lock panel and a lit keypad, hazard stripes on the
##     floor in front, and a steel hood over it with cyan LED strips under its lips (D-1479);
##   • vault_terminal: a terminal kiosk: plinth, a rounded body, a tilted lit screen, a keypad, a card slot with its
##     light, a palm pad.

const IDS := ["payphone", "vault_door", "vault_terminal"]
const STEEL := Color(0.18, 0.19, 0.2)
const DARK := Color(0.02, 0.02, 0.022)
const BOOTH := Color(0.5, 0.32, 0.02)
const KEY := Color(0.55, 0.56, 0.57)

static var _mats := {}


static func build(k: PartKit, id: String) -> void:
	k.custom_mats["lcd"] = _glow("lcd", Color(0.35, 0.9, 0.5), 1.2)
	k.custom_mats["screen"] = _glow("screen", Color(0.2, 0.85, 1.0), 1.6)
	k.custom_mats["led"] = _glow("led", Color(0.2, 1.0, 0.3), 3.0)
	k.custom_mats["warn"] = _glow("warn", Color(1.0, 0.25, 0.05), 2.5)
	k.custom_mats["cue"] = _glow("cue", Color(0.24, 0.88, 1.0), 3.0)   # the cyan you look for across the map
	match id:
		"payphone":
			_payphone(k)
		"vault_door":
			_vault_door(k)
		"vault_terminal":
			_terminal(k)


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


static func _payphone(k: PartKit) -> void:
	k.box("metal_dark", STEEL, Vector3(0, 0.01, 0), Vector3(0.7, 0.02, 0.5))                       # base plate
	for b in 4:
		k.cyl("metal", Color(0.4, 0.4, 0.4), Vector3(-0.3 + 0.6 * (b % 2), 0.02, -0.2 + 0.4 * (b / 2)),
			Vector3(-0.3 + 0.6 * (b % 2), 0.035, -0.2 + 0.4 * (b / 2)), 0.015, -1.0, 6)
	k.box("paint", BOOTH, Vector3(0, 0.45, 0.18), Vector3(0.14, 0.9, 0.14))                           # post
	# Side and back panels, the hood on top.
	for sx: float in [-1.0, 1.0]:
		k.box("paint", BOOTH, Vector3(sx * 0.38, 1.45, 0.0), Vector3(0.04, 1.1, 0.6))
	k.box("paint", BOOTH.darkened(0.2), Vector3(0, 1.45, 0.28), Vector3(0.76, 1.1, 0.04))
	k.blob("paint", BOOTH, Vector3(0, 2.0, 0.0), Vector3(0.42, 0.12, 0.33), Basis.IDENTITY, 0.35, 16, 8)
	k.box("cue", Color.WHITE, Vector3(0, 1.97, -0.352), Vector3(0.6, 0.08, 0.008))                         # lit sign strip
	k.box("metal_dark", STEEL, Vector3(0, 1.97, -0.344), Vector3(0.64, 0.11, 0.012))
	for sx: float in [-1.0, 1.0]:
		k.box("cue", Color.WHITE, Vector3(sx * 0.425, 1.96, 0.0), Vector3(0.01, 0.025, 0.5))           # light lines on the hood's sides
	# The phone unit on the back panel.
	var u := Vector3(0, 1.45, 0.2)
	k.box("metal", Color(0.55, 0.56, 0.58), u, Vector3(0.28, 0.5, 0.12))
	k.box("lcd", Color.WHITE, u + Vector3(0, 0.17, -0.062), Vector3(0.16, 0.05, 0.004))
	k.box("rubber", DARK, u + Vector3(0, 0.17, -0.06), Vector3(0.18, 0.07, 0.003))
	for r in 4:
		for c in 3:
			var key := u + Vector3(-0.05 + c * 0.05, 0.08 - r * 0.045, -0.064)
			k.box("plastic_gloss", KEY, key, Vector3(0.035, 0.03, 0.01))
	k.box("metal_dark", DARK, u + Vector3(0.09, -0.12, -0.062), Vector3(0.008, 0.04, 0.004))           # coin slot
	k.box("metal_dark", DARK, u + Vector3(0.0, -0.21, -0.055), Vector3(0.1, 0.04, 0.02))               # coin return
	k.box("metal_dark", DARK, u + Vector3(-0.09, -0.12, -0.062), Vector3(0.05, 0.004, 0.004))          # card slot
	# The handset on its hook at the left, the coiled cord from the unit to the handset.
	var hs := u + Vector3(-0.2, 0.0, -0.04)
	k.box("metal", Color(0.45, 0.45, 0.47), hs + Vector3(0.03, 0.0, 0.03), Vector3(0.04, 0.12, 0.04))   # hook
	k.loft("plastic_gloss", DARK, PackedVector3Array([hs + Vector3(0, -0.11, 0), hs + Vector3(0, -0.05, -0.01),
		hs + Vector3(0, 0.05, -0.01), hs + Vector3(0, 0.11, 0)]),
		[Vector4(0.03, 0.035, 0.6, 0.0), Vector4(0.018, 0.022, 0.6, 0.0), Vector4(0.018, 0.022, 0.6, 0.0), Vector4(0.03, 0.035, 0.6, 0.0)],
		Vector3(1, 0, 0), 10)
	k.spring("rubber", DARK, u + Vector3(-0.14, -0.2, -0.02), hs + Vector3(0, -0.13, 0), 0.012, 0.003, 14.0)
	# Stickers on the side panel.
	k.box("paint_matte", Color(0.75, 0.7, 0.1), Vector3(0.358, 1.2, -0.1), Vector3(0.002, 0.08, 0.12))
	k.box("paint_matte", Color(0.7, 0.72, 0.75), Vector3(-0.358, 1.6, 0.05), Vector3(0.002, 0.12, 0.09))


static func _vault_door(k: PartKit) -> void:
	# The frame: a steel block the size of the collision box, a bevelled rim on the front, rivets round it.
	k.box("metal_dark", STEEL, Vector3(0, 1.5, 0.05), Vector3(4.0, 3.0, 0.9))
	k.box("metal", STEEL.lightened(0.1), Vector3(0, 1.5, -0.42), Vector3(3.9, 2.9, 0.06))
	for i in 18:
		var p := Vector3(-1.85 + i * (3.7 / 17.0), 0.0, -0.455)
		for y: float in [0.1, 2.9]:
			k.cyl("metal", Color(0.4, 0.4, 0.42), p + Vector3(0, y, 0), p + Vector3(0, y, -0.015), 0.02, -1.0, 6)
	var c := Vector3(0, 1.5, -0.46)
	# The round door: a thick disc proud of the frame, its rim, twelve bolts showing round the edge.
	k.cyl("metal", Color(0.36, 0.37, 0.39), c, c + Vector3(0, 0, -0.18), 1.25, -1.0, 40)
	k.torus("metal_bright", Color(0.55, 0.56, 0.58), c + Vector3(0, 0, -0.18), Vector3(0, 0, 1), 1.18, 0.04, 40, 8)
	k.torus("metal_dark", DARK, c + Vector3(0, 0, -0.02), Vector3(0, 0, 1), 1.28, 0.03, 40, 6)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector3(cos(a), sin(a), 0)
		k.cyl("metal_bright", Color(0.62, 0.62, 0.62), c + d * 1.18 + Vector3(0, 0, -0.08), c + d * 1.38 + Vector3(0, 0, -0.08), 0.06, -1.0, 10)
	# The wheel: a hub and five spokes to a rim, handles on the spokes' ends.
	var w := c + Vector3(0, 0, -0.2)
	k.cyl("metal_bright", Color(0.6, 0.6, 0.6), w, w + Vector3(0, 0, -0.15), 0.14, 0.12, 20)
	k.torus("metal_bright", Color(0.6, 0.6, 0.6), w + Vector3(0, 0, -0.1), Vector3(0, 0, 1), 0.6, 0.035, 32, 8)
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var d := Vector3(cos(a), sin(a), 0)
		k.cyl("metal_bright", Color(0.6, 0.6, 0.6), w + Vector3(0, 0, -0.08), w + d * 0.6 + Vector3(0, 0, -0.1), 0.03, -1.0, 8)
		k.cyl("rubber", DARK, w + d * 0.6 + Vector3(0, 0, -0.1), w + d * 0.74 + Vector3(0, 0, -0.1), 0.035, -1.0, 8)
	# Hinge housings on the right, a time-lock panel and a lit keypad on the left.
	for hy: float in [0.8, 2.2]:
		k.cyl("metal", Color(0.3, 0.31, 0.33), Vector3(1.45, hy - 0.3, -0.55), Vector3(1.45, hy + 0.3, -0.55), 0.13, -1.0, 16)
	k.box("metal", Color(0.3, 0.31, 0.33), Vector3(1.32, 1.5, -0.52), Vector3(0.3, 1.8, 0.1))
	var kp := Vector3(-1.65, 1.5, -0.48)
	k.box("metal_dark", DARK, kp, Vector3(0.3, 0.45, 0.05))
	k.box("screen", Color.WHITE, kp + Vector3(0, 0.13, -0.027), Vector3(0.22, 0.08, 0.004))
	for r in 4:
		for col in 3:
			k.box("plastic_gloss", KEY, kp + Vector3(-0.07 + col * 0.07, 0.03 - r * 0.055, -0.03), Vector3(0.05, 0.04, 0.01))
	k.box("warn", Color.WHITE, kp + Vector3(0.1, 0.2, -0.027), Vector3(0.025, 0.025, 0.004))
	k.box("metal_dark", Color(0.1, 0.1, 0.11), Vector3(-1.65, 2.3, -0.48), Vector3(0.34, 0.3, 0.06))      # time lock
	for i in 3:
		k.cyl("metal_bright", Color(0.7, 0.7, 0.68), Vector3(-1.75 + i * 0.1, 2.3, -0.51), Vector3(-1.75 + i * 0.1, 2.3, -0.52), 0.035, -1.0, 12)
	# The hood over the frame (D-1479): a steel plate falling to the back, a fascia with a cyan LED strip under its lip
	# front and back (what you look for across the map), angle brackets with bolts, a drip edge, a cable into the frame.
	k.box("metal_dark", STEEL, Vector3(0, 3.13, -0.1), Vector3(4.5, 0.05, 1.5), Basis(Vector3.RIGHT, -0.04))
	for sz: float in [-1.0, 1.0]:
		var fz := -0.1 + sz * 0.76
		k.box("metal_dark", STEEL.darkened(0.2), Vector3(0, 3.06, fz), Vector3(4.5, 0.2, 0.04))
		k.box("metal_dark", DARK, Vector3(0, 2.98, fz - sz * 0.05), Vector3(4.3, 0.04, 0.06))          # LED channel
		k.box("cue", Color.WHITE, Vector3(0, 2.955, fz - sz * 0.05), Vector3(4.24, 0.012, 0.036))
		k.box("cue", Color.WHITE, Vector3(0, 3.0, fz - sz * 0.022), Vector3(4.24, 0.05, 0.006))          # its lit face
		k.box("metal", STEEL.lightened(0.1), Vector3(0, 3.165, fz), Vector3(4.52, 0.012, 0.05))       # drip edge
	for sx: float in [-1.0, 1.0]:
		var bx := sx * 2.05
		k.box("metal_dark", STEEL, Vector3(bx, 3.04, -0.1), Vector3(0.05, 0.12, 1.4))
		for bz: float in [-0.5, 0.3]:
			k.cyl("metal", Color(0.4, 0.4, 0.42), Vector3(bx + sx * 0.026, 3.02, bz), Vector3(bx + sx * 0.04, 3.02, bz), 0.012, -1.0, 6)
	k.tube("rubber", DARK, PackedVector3Array([Vector3(1.9, 2.96, 0.55), Vector3(1.95, 2.9, 0.58), Vector3(1.97, 2.6, 0.52)]), 0.008, 6)
	# Hazard stripes on the floor in front of the door.
	for i in 10:
		k.box("paint_matte", Color(0.6, 0.45, 0.01) if i % 2 == 0 else DARK, Vector3(-1.8 + i * 0.4, 0.004, -1.0),
			Vector3(0.4, 0.008, 0.3))


static func _terminal(k: PartKit) -> void:
	k.box("metal_dark", DARK, Vector3(0, 0.04, 0), Vector3(0.66, 0.08, 0.46))                            # plinth
	k.blob("paint", Color(0.12, 0.13, 0.15), Vector3(0, 0.62, 0), Vector3(0.3, 0.55, 0.2), Basis.IDENTITY, 0.2, 16, 10)
	var top := Vector3(0, 1.08, -0.05)
	var tilt := Basis(Vector3.RIGHT, -0.5)
	k.box("metal_dark", DARK, top, Vector3(0.5, 0.32, 0.05), tilt)
	k.box("screen", Color.WHITE, top + tilt * Vector3(0, 0, -0.028), Vector3(0.42, 0.25, 0.004), tilt)
	var kp := Vector3(0, 0.78, -0.205)
	for r in 3:
		for c in 4:
			k.box("plastic_gloss", KEY, kp + Vector3(-0.09 + c * 0.06, 0.05 - r * 0.05, 0), Vector3(0.045, 0.035, 0.012))
	k.box("metal_dark", DARK, Vector3(0.18, 0.62, -0.205), Vector3(0.09, 0.012, 0.012))                    # card slot
	k.box("led", Color.WHITE, Vector3(0.18, 0.65, -0.207), Vector3(0.02, 0.008, 0.004))
	k.box("screen", Color.WHITE, Vector3(-0.15, 0.6, -0.207), Vector3(0.12, 0.14, 0.004))                  # palm pad
	k.box("rubber", DARK, Vector3(-0.15, 0.6, -0.204), Vector3(0.14, 0.16, 0.004))
	# A light pipe round the body's shoulder and a beacon cap on top: the cyan you look for (D-1479).
	k.torus("cue", Color.WHITE, Vector3(0, 1.2, 0.02), Vector3.UP, 0.22, 0.012, 24, 6)
	k.cyl("metal_dark", DARK, Vector3(0, 1.17, 0.06), Vector3(0, 1.25, 0.06), 0.06, 0.055, 14)
	k.cyl("cue", Color.WHITE, Vector3(0, 1.25, 0.06), Vector3(0, 1.31, 0.06), 0.045, 0.04, 14)
	k.cyl("metal_dark", DARK, Vector3(0, 1.31, 0.06), Vector3(0, 1.325, 0.06), 0.05, -1.0, 14)
