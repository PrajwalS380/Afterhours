class_name ViewHands
extends Node3D
## First-person hands for a gun (D-1212): gloved hands wrapped round the grip and the handguard (or both on a
## pistol's grip), knuckles, finger joints, an index finger along the frame above the trigger, a thumb over the
## top, cuffs and sleeves running back out of view. Two-tone (D-1374): tan leather on the fingers' first segments and
## tips and a velcro wrist strap, a hard knuckle guard, so each finger reads apart at phone size. Built part by part (PartKit) once per gun, in the gun's own
## frame, so they move with it.

const GLOVE := Color(0.075, 0.072, 0.068)
const GLOVE_PAD := Color(0.13, 0.12, 0.11)
const SLEEVE := Color(0.11, 0.12, 0.1)
const CUFF := Color(0.05, 0.05, 0.05)
const TAN := Color(0.2, 0.15, 0.09)       ## synthetic leather reinforcements and the wrist strap (D-1374)
const GUARD := Color(0.03, 0.03, 0.032)   ## the moulded knuckle guard
const PISTOLS := {"vesper9": true, "volt_t2": true}


static func build(gun_id: String) -> ViewHands:
	var h := ViewHands.new()
	h.name = "Hands"
	var k := PartKit.new(true)
	var key := "vmhands:" + gun_id
	if not PartKit.cached(key):
		var hold: Dictionary = GunLook.HOLDS.get(gun_id, GunLook.HOLDS.kestrel_ar)
		var g: Array = hold.grip
		var f: Array = hold.fore
		var grip := GunLook.P(g[0], g[1])
		var fore := GunLook.P(f[0], f[1])
		h._right_hand(k, grip)
		if PISTOLS.has(gun_id):
			h._support_on_grip(k, grip)
		else:
			h._support_under(k, fore, 0.026 if gun_id != "breaker" else 0.03)
	k.commit(h, "Body", 0.0, key)
	return h


## A finger: three segments along `pts` (knuckle to tip), tapering, with joint creases.
func _finger(k: PartKit, pts: PackedVector3Array, r: float) -> void:
	k.tube("fabric", GLOVE, pts, r, 8, true)
	k.blob("fabric", GLOVE, pts[pts.size() - 1], Vector3(r, r, r), Basis(), 0.6, 8, 6)        # rounded tip
	# D-1374: a tan leather reinforcement over the first segment and the fingertip, so each finger reads apart
	var a := pts[0].lerp(pts[1], 0.25)
	var b := pts[0].lerp(pts[1], 0.85)
	k.cyl("leather", TAN, a, b, r * 1.07, r * 1.06, 8)
	var tip := pts[pts.size() - 1]
	var into := (pts[pts.size() - 2] - tip).normalized()
	k.cyl("leather", TAN, tip + into * r * 0.2, tip + into * r * 1.6, r * 1.05, r * 1.06, 8)
	k.blob("leather", TAN, tip, Vector3(r * 1.05, r * 1.05, r * 1.05), Basis(), 0.6, 8, 6)
	k.fine = true
	for i in range(1, pts.size() - 1):
		k.torus("fabric", GLOVE.darkened(0.3), pts[i], (pts[i + 1] - pts[i - 1]).normalized(), r * 1.02, r * 0.12, 10, 3)
	k.fine = false


## The moulded back of a tactical glove on a hand whose back faces `side` (+1 right, -1 left) of `c`: a soft pad
## over the metacarpals with a seam round it, and four separate knuckle pads in a row along the top edge.
func _back_of_hand(k: PartKit, c: Vector3, tilt: Basis, side: float) -> void:
	var out := Vector3(side, 0.0, 0.0)
	k.blob("leather", GLOVE_PAD, c + tilt * Vector3(0.0, -0.008, 0.0), Vector3(0.006, 0.024, 0.017), tilt, 0.6, 12, 8)
	for i in 4:
		var kc := c + tilt * GunLook.P(0.006, 0.024 - i * 0.0175) + out * 0.0035
		k.blob("plastic_gloss", GUARD, kc, Vector3(0.0045, 0.0072, 0.0085), tilt, 0.55, 10, 6)
	k.fine = true
	k.blob("fabric", GLOVE.darkened(0.35), c + tilt * Vector3(0.0, -0.008, 0.0) - out * 0.0012, Vector3(0.0058, 0.0255, 0.0182), tilt, 0.6, 12, 8)
	k.fine = false


## Points round a vertical grip of half width `hw` / half depth `hd` at height `y`, from the right side across the
## front to the left: an arc in the f/x plane (gun frame).
static func _wrap(c: Vector3, hw: float, hd: float, a0: float, a1: float, n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var a := lerpf(a0, a1, float(i) / (n - 1))
		out.append(c + GunLook.P(sin(a) * hd, 0.0, cos(a) * hw))
	return out


func _right_hand(k: PartKit, grip: Vector3) -> void:
	# palm and back of the hand on the right side and back of the grip, the heel low
	# D-1510: a hand, not a slab: the back of the hand a soft ellipsoid, a heel pad bulging at the wrist, a raised
	# knuckle ridge where the fingers meet it, and a segmented moulded guard (one pad per knuckle and a plate over
	# the back) instead of one flat glossy plate.
	var tilt := Basis(Vector3.RIGHT, -0.3)
	k.blob("fabric", GLOVE, grip + GunLook.P(-0.016, -0.006, 0.019), Vector3(0.017, 0.041, 0.028), tilt, 0.72, 16, 10)
	k.blob("fabric", GLOVE, grip + GunLook.P(-0.03, -0.036, 0.008), Vector3(0.018, 0.018, 0.022), tilt, 0.85, 12, 8)
	_back_of_hand(k, grip + GunLook.P(-0.009, -0.004, 0.032), tilt, 1.0)
	# middle, ring and little fingers wrap the front of the grip to the left side
	for i in 3:
		var y := -0.012 - i * 0.019
		var c := grip + GunLook.P(0.004 * i, y)
		_finger(k, _wrap(c, 0.02 - i * 0.001, 0.024, 0.25, PI - 0.5, 5), 0.0085 - i * 0.0006)
	# index finger along the frame above the trigger, straight (finger off the trigger until firing)
	_finger(k, PackedVector3Array([grip + GunLook.P(0.0, 0.022, -0.012), grip + GunLook.P(0.03, 0.026, -0.016),
		grip + GunLook.P(0.055, 0.027, -0.016), grip + GunLook.P(0.072, 0.026, -0.015)]), 0.0082)
	# thumb over the top on the left
	_finger(k, PackedVector3Array([grip + GunLook.P(-0.03, 0.02, 0.01), grip + GunLook.P(-0.012, 0.036, -0.012),
		grip + GunLook.P(0.012, 0.04, -0.02), grip + GunLook.P(0.03, 0.04, -0.021)]), 0.009)
	_sleeve(k, grip + GunLook.P(-0.045, -0.03, 0.025), grip + GunLook.P(-0.34, -0.2, 0.14))


## The support hand cupping a handguard from below: palm under it, fingers up the right side, thumb over the
## left top.
func _support_under(k: PartKit, fore: Vector3, r: float) -> void:
	var c := fore + GunLook.P(0.0, 0.03)          # handguard centre (the fore point is under it)
	k.blob("fabric", GLOVE, c + GunLook.P(0.0, -r - 0.012, -0.004), Vector3(0.027, 0.014, 0.037), Basis(), 0.72, 16, 10)
	k.blob("fabric", GLOVE, c + GunLook.P(-0.03, -r - 0.012, -0.016), Vector3(0.02, 0.016, 0.02), Basis(), 0.85, 12, 8)
	for i in 4:
		var fc := c + GunLook.P(0.03 - i * 0.019, 0.0)
		var pts := PackedVector3Array()
		for j in 5:
			var a := lerpf(-1.3, 0.55, j / 4.0)        # from under, round the right side, over the top edge
			pts.append(fc + GunLook.P(0.0, sin(a) * (r + 0.008), cos(a) * (r + 0.008)))
		_finger(k, pts, 0.0085 - absf(i - 1.5) * 0.0005)
	_finger(k, PackedVector3Array([c + GunLook.P(-0.02, -r - 0.006, -0.02), c + GunLook.P(0.0, -0.004, -r - 0.008),
		c + GunLook.P(0.03, 0.012, -r - 0.004), c + GunLook.P(0.05, 0.02, -r + 0.002)]), 0.009)
	_sleeve(k, c + GunLook.P(-0.03, -r - 0.03, -0.01), c + GunLook.P(-0.3, -0.26, -0.2))


## A pistol's support hand: the palm on the grip's left side, the fingers wrapped over the firing hand's.
func _support_on_grip(k: PartKit, grip: Vector3) -> void:
	var tilt := Basis(Vector3.RIGHT, -0.3)
	k.blob("fabric", GLOVE, grip + GunLook.P(-0.006, -0.018, -0.027), Vector3(0.017, 0.039, 0.025), tilt, 0.72, 16, 10)
	k.blob("fabric", GLOVE, grip + GunLook.P(-0.022, -0.046, -0.018), Vector3(0.017, 0.017, 0.02), tilt, 0.85, 12, 8)
	_back_of_hand(k, grip + GunLook.P(0.0, -0.018, -0.039), tilt, -1.0)
	for i in 4:
		var c := grip + GunLook.P(0.012, -0.01 - i * 0.017)
		var pts := PackedVector3Array()
		for j in 5:
			var a := lerpf(PI + 0.4, 0.4, j / 4.0)       # from the left side over the front to the right
			pts.append(c + GunLook.P(sin(a) * 0.034, 0.0, cos(a) * 0.03 * -1.0))
		_finger(k, pts, 0.0085)
	_finger(k, PackedVector3Array([grip + GunLook.P(-0.02, 0.0, -0.034), grip + GunLook.P(0.005, 0.012, -0.03),
		grip + GunLook.P(0.03, 0.016, -0.024)]), 0.009)
	_sleeve(k, grip + GunLook.P(-0.04, -0.04, -0.035), grip + GunLook.P(-0.3, -0.24, -0.2))


## Wrist, a ribbed glove cuff and a sleeve with a couple of folds, from the wrist back past the edge of view.
func _sleeve(k: PartKit, wrist: Vector3, elbow: Vector3) -> void:
	var d := (elbow - wrist).normalized()
	k.cyl("fabric", GLOVE, wrist, wrist + d * 0.035, 0.024, 0.026, 12)
	k.cyl("rubber", CUFF, wrist + d * 0.03, wrist + d * 0.05, 0.028, 0.029, 12)
	k.cyl("leather", TAN, wrist + d * 0.008, wrist + d * 0.026, 0.0265, 0.0275, 12)            # velcro wrist strap
	var tab_side := Vector3.UP.cross(d).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
	k.box("leather", TAN.darkened(0.2), wrist + d * 0.017 + tab_side * 0.027, Vector3(0.012, 0.016, 0.02))   # its tab
	# D-1471: the jacket sleeve. Round in section (a rounded box read as a plank at the screen's edge), bunched
	# into a few deep folds behind the cuff where the arm bends the cloth, then smooth waves that shift round the
	# arm; a turned-back hem with a tab and snap; a stitched seam along the underside.
	var side := Vector3.UP.cross(d).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
	var down := (Vector3.DOWN - d * d.dot(Vector3.DOWN)).normalized()
	var start := wrist + d * 0.05
	var path := PackedVector3Array()
	var secs := []
	var radii := PackedFloat32Array()
	for i in 15:
		var t := i / 14.0
		path.append(start.lerp(elbow, t))
		var bunch := 0.07 * maxf(0.0, sin(t * 26.0)) * clampf(1.0 - t * 2.6, 0.0, 1.0)
		var wave_w := 0.035 * sin(t * 13.0 + 0.6) * clampf(t * 3.0, 0.0, 1.0)
		var wave_h := 0.035 * sin(t * 11.0 + 2.1) * clampf(t * 3.0, 0.0, 1.0)
		var r := 0.032 * (1.0 + 0.4 * t)
		secs.append(Vector4(r * (1.0 + bunch + wave_w), r * 1.06 * (1.0 + bunch + wave_h), 0.9, 0.0))
		radii.append(r * (1.0 + bunch))
	k.loft("fabric", SLEEVE, path, secs, side, 16)
	k.cyl("fabric", SLEEVE.darkened(0.15), start - d * 0.004, start + d * 0.014, 0.0345, 0.035, 16)   # hem
	k.box("fabric", SLEEVE.darkened(0.1), start + d * 0.012 + side * 0.033, Vector3(0.006, 0.014, 0.03))
	k.cyl("metal_dark", Color(0.16, 0.16, 0.15), start + d * 0.006 + side * 0.035, start + d * 0.006 + side * 0.038, 0.004, -1.0, 8)   # snap
	k.fine = true
	var seam := PackedVector3Array()
	for i in radii.size():
		seam.append(path[i] + down * radii[i] * 1.02)
	k.tube("fabric", SLEEVE.darkened(0.3), seam, 0.0011, 4, false)
	k.fine = false
