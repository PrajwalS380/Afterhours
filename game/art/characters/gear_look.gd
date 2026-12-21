class_name GearLook
extends RefCounted
## Armour worn on a person (realism pass, D-1216), built part by part with PartKit and riding the body's bones
## (StandInHuman.set_gear). Shapes follow the body's own measurements (BodyLoft) so they sit on the chest and head.
##   • vest L1: a soft vest (front and back panels, side straps, a velcro panel);
##   • vest L2/L3: a plate carrier: front and back plates, padded shoulder straps, cummerbund, webbing rows, an ID
##     patch, three magazine pouches with flaps; L3 adds a neck collar and a radio pouch with an antenna;
##   • helmet L1: a light open shell; L2: a combat helmet with side rails and a night-vision shroud; L3: a high-cut
##     shell with rails, shroud and a counterweight pouch; all with edge trim and a chin strap.
## Fictional, no brand marks. Looks only: protection comes from the inventory levels (damage_rules.gd).

## Coyote, ranger green and black (D-1373). PartKit reads vertex colours as linear, so these are linear values: the
## old ones (0.5 khaki, 0.07 "black") showed as near-white and mid grey on screen.
const ARMOR := {1: Color(0.15, 0.115, 0.065), 2: Color(0.06, 0.075, 0.04), 3: Color(0.014, 0.014, 0.016)}
const DARK := Color(0.04, 0.04, 0.045)
## The torso's rings (BodyLoft.torso): height, half width, half depth, centre z.
const RINGS := [[1.08, 0.150, 0.104, 0.0], [1.17, 0.152, 0.106, -0.004], [1.28, 0.166, 0.116, -0.010],
	[1.38, 0.178, 0.118, -0.008], [1.45, 0.182, 0.104, 0.0]]
const TORSO_Y := 0.95                  ## the torso bone's height at rest (feet at 0)


static func _ring_at(y: float) -> Array:
	for i in range(1, RINGS.size()):
		if y <= float(RINGS[i][0]) or i == RINGS.size() - 1:
			var a: Array = RINGS[i - 1]
			var b: Array = RINGS[i]
			var t := clampf((y - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
			return [lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t)]
	return [0.16, 0.11, 0.0]


## D-1373: the vest seen from behind (the TPP view): a bound hem, a drag handle between the shoulder straps, and on
## the soft vest a velcro ID panel with stitched edges; on a plate carrier, webbing rows across the back plate and a
## flat admin pouch with a zip.
static func _vest_back(k: PartKit, col: Color, web: Color, w: float, thick: float, soft: bool, back: Callable) -> void:
	var r0 := _ring_at(1.1)
	k.loft("fabric", web.darkened(0.15), PackedVector3Array([Vector3(0, 1.095 - TORSO_Y, 0), Vector3(0, 1.118 - TORSO_Y, 0)]),
		[Vector4(float(r0[0]) * w + 0.016, float(r0[1]) * w + thick + 0.004, 0.62, float(r0[2])),
		Vector4(float(r0[0]) * w + 0.016, float(r0[1]) * w + thick + 0.004, 0.62, float(r0[2]))], Vector3.RIGHT, 24, false)
	var bz: float = back.call(1.425)
	k.tube("fabric", web.darkened(0.1), PackedVector3Array([Vector3(-0.035, 1.41 - TORSO_Y, bz - 0.004),
		Vector3(-0.03, 1.445 - TORSO_Y, bz + 0.016), Vector3(0.03, 1.445 - TORSO_Y, bz + 0.016),
		Vector3(0.035, 1.41 - TORSO_Y, bz - 0.004)]), 0.008, 6, false)   # drag handle
	if soft:
		var pz: float = back.call(1.34)
		k.box("fabric", web.darkened(0.2), Vector3(0, 1.34 - TORSO_Y, pz + 0.002), Vector3(0.2 * w, 0.07, 0.004))
		k.box("fabric", web.lightened(0.05), Vector3(0, 1.34 - TORSO_Y, pz + 0.0045), Vector3(0.19 * w, 0.06, 0.001))
		return
	for row in 4:
		var y := 1.2 + row * 0.04
		var bzz: float = back.call(y) + 0.018
		k.box("fabric", web, Vector3(0, y - TORSO_Y, bzz), Vector3(0.24 * w, 0.012, 0.004))
		for c in 6:
			k.box("fabric", web.darkened(0.2), Vector3((-0.1 + c * 0.04) * w, y - TORSO_Y, bzz + 0.001), Vector3(0.003, 0.012, 0.004))
	var az: float = back.call(1.24) + 0.032
	k.blob("fabric", col.darkened(0.06), Vector3(0, 1.24 - TORSO_Y, az), Vector3(0.09 * w, 0.065, 0.016), Basis(), 0.25)
	k.box("polymer", DARK, Vector3(0, 1.29 - TORSO_Y, az + 0.012), Vector3(0.15 * w, 0.004, 0.004))   # zip
	k.box("polymer", DARK, Vector3(0.07 * w, 1.285 - TORSO_Y, az + 0.016), Vector3(0.008, 0.016, 0.003))   # zip pull


## The vest in the torso bone's frame. w: the body's width factor (slim / regular / broad).
static func vest(k: PartKit, level: int, w: float) -> void:
	var col: Color = ARMOR.get(level, ARMOR[1])
	var web := col.darkened(0.25)
	var soft := level <= 1
	var thick := 0.02 if soft else 0.032
	var y0 := 1.1
	var y1 := 1.44
	var path := PackedVector3Array()
	var secs := []
	for i in 7:
		var y := lerpf(y0, y1, i / 6.0)
		var r := _ring_at(y)
		path.append(Vector3(0, y - TORSO_Y, 0))
		secs.append(Vector4(float(r[0]) * w + 0.012, float(r[1]) * w + thick, 0.62, float(r[2])))
	k.loft("fabric", col, path, secs, Vector3.RIGHT, 24)
	var front := func(y: float) -> float: return float(_ring_at(y)[2]) - float(_ring_at(y)[1]) * w - thick
	var back := func(y: float) -> float: return float(_ring_at(y)[2]) + float(_ring_at(y)[1]) * w + thick
	# padded shoulder straps over to the back (D-1535: down 1 cm with the sloped trapezius)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.1 * w
		var sp := PackedVector3Array([Vector3(x, 1.43 - TORSO_Y, front.call(1.43) + 0.012), Vector3(x * 1.05, 1.49 - TORSO_Y, -0.07),
			Vector3(x * 1.08, 1.524 - TORSO_Y, 0.0), Vector3(x * 1.05, 1.49 - TORSO_Y, 0.07), Vector3(x, 1.43 - TORSO_Y, back.call(1.43) - 0.012)])
		var ss := []
		for i in sp.size():
			ss.append(Vector4(0.032 if soft else 0.036, 0.007 if soft else 0.008, 0.6, 0.0))
		k.loft("fabric", col.darkened(0.04), sp, ss, Vector3.RIGHT, 8)
	_vest_back(k, col, web, w, thick, soft, back)
	if soft:
		k.box("fabric", web, Vector3(0, 1.36 - TORSO_Y, front.call(1.36) - 0.002), Vector3(0.12, 0.05, 0.004))   # velcro panel
		for s: float in [-1.0, 1.0]:      # side straps
			for y: float in [1.18, 1.28]:
				var r := _ring_at(y)
				k.box("fabric", DARK, Vector3(s * (float(r[0]) * w + 0.014), y - TORSO_Y, float(r[2])), Vector3(0.006, 0.03, 0.08))
		return
	# plates front and back
	# D-1514: plate bags with softer, rolled edges and binding tape round each outline (they read as boxes)
	for side: float in [-1.0, 1.0]:
		var pz: float = (front.call(1.31) + 0.004) if side < 0.0 else (back.call(1.31) - 0.004)
		k.blob("fabric", col, Vector3(0, 1.31 - TORSO_Y, pz), Vector3(0.13 * w, 0.14, 0.014), Basis(), 0.4)
		var face := pz + side * 0.0
		var hw := 0.122 * w
		var edge := PackedVector3Array([Vector3(-hw, 1.18 - TORSO_Y, face), Vector3(hw, 1.18 - TORSO_Y, face),
			Vector3(hw, 1.40 - TORSO_Y, face), Vector3(hw - 0.035, 1.44 - TORSO_Y, face), Vector3(-hw + 0.035, 1.44 - TORSO_Y, face),
			Vector3(-hw, 1.40 - TORSO_Y, face), Vector3(-hw, 1.18 - TORSO_Y, face), Vector3(hw, 1.18 - TORSO_Y, face)])
		k.tube("fabric", col.darkened(0.14), edge, 0.0105, 6, false)
	k.box("fabric", web.darkened(0.1), Vector3(0, 1.41 - TORSO_Y, front.call(1.41) - 0.014), Vector3(0.09, 0.04, 0.004))   # ID patch
	# three magazine pouches with flaps and snaps on the lower front
	for i in 3:
		var x := (-0.075 + i * 0.075) * w
		var fz: float = front.call(1.17)
		k.blob("fabric", col.darkened(0.08), Vector3(x, 1.17 - TORSO_Y, fz - 0.02), Vector3(0.032, 0.06, 0.022), Basis(), 0.25)
		k.blob("fabric", col.darkened(0.12), Vector3(x, 1.225 - TORSO_Y, fz - 0.024), Vector3(0.034, 0.022, 0.024), Basis(), 0.3)
		k.box("polymer", DARK, Vector3(x, 1.215 - TORSO_Y, fz - 0.049), Vector3(0.012, 0.01, 0.004))
	# side buckles of the cummerbund
	for s: float in [-1.0, 1.0]:
		var r := _ring_at(1.22)
		k.box("polymer", DARK, Vector3(s * (float(r[0]) * w + 0.014), 1.22 - TORSO_Y, float(r[2]) - 0.03), Vector3(0.008, 0.035, 0.03))
	k.fine = true
	for row in 3:                                  # webbing rows across the front plate
		var y := 1.25 + row * 0.04
		var fz: float = front.call(y) - 0.016
		k.box("fabric", web, Vector3(0, y - TORSO_Y, fz), Vector3(0.24 * w, 0.01, 0.003))
		for c in 6:
			k.box("fabric", web.darkened(0.2), Vector3((-0.1 + c * 0.04) * w, y - TORSO_Y, fz - 0.001), Vector3(0.002, 0.01, 0.003))
	k.fine = false
	if level >= 3:
		# neck collar
		var cp := PackedVector3Array([Vector3(0, 1.47 - TORSO_Y, 0.005), Vector3(0, 1.53 - TORSO_Y, 0.01)])
		k.loft("fabric", col, cp, [Vector4(0.1, 0.095, 0.7, 0.0), Vector4(0.09, 0.085, 0.7, 0.0)], Vector3.RIGHT, 20, false)
		# radio pouch on the left chest and its antenna
		var rz: float = front.call(1.36) - 0.02
		k.blob("fabric", col.darkened(0.08), Vector3(-0.09 * w, 1.36 - TORSO_Y, rz), Vector3(0.028, 0.05, 0.02), Basis(), 0.3)
		k.cyl("polymer", DARK, Vector3(-0.1 * w, 1.41 - TORSO_Y, rz), Vector3(-0.11 * w, 1.58 - TORSO_Y, rz + 0.02), 0.004, 0.002, 6)


## D-1343: what makes the level-1 shell a dock worker's safety hard hat rather than a plain dome: a peak at the front
## (−Z), a raised ridge over the crown from front to back and a lower one each side, following the shell's own
## `profile` (radius, height), all in the shell's glossy plastic. Called inside the shell's transform.
static func hard_hat(k: PartKit, profile: PackedVector2Array, col: Color) -> void:
	for spec: Array in [[0.0, 0.0065], [0.32, 0.0045], [-0.32, 0.0045]]:
		var side: float = spec[0]
		var path := PackedVector3Array()
		for i in range(1, profile.size()):   # front edge up over the crown ...
			var q := profile[i]
			path.append(Vector3(sin(side) * q.x, q.y + 0.003, -cos(side) * q.x))
		for i in range(profile.size() - 2, 0, -1):   # ... and down the back
			var q := profile[i]
			path.append(Vector3(sin(side) * q.x, q.y + 0.003, cos(side) * q.x))
		k.tube("plastic_gloss", col.darkened(0.04), path, spec[1], 6)
	var e := profile[0]
	var peak := PackedVector2Array()
	for i in 9:   # the peak: a curved shelf round the front third of the rim, sloping down a little
		var a := lerpf(-0.75, 0.75, i / 8.0)
		peak.append(Vector2(a, e.x))
	for i in 8:
		var a0 := peak[i].x
		var a1 := peak[i + 1].x
		var ex := 0.045 * cos(a0 * 1.9)
		k.box("plastic_gloss", col, Vector3(sin(a0) * (e.x + ex * 0.5), e.y - 0.004 - ex * 0.15, -cos(a0) * (e.x + ex * 0.5)),
			Vector3(2.0 * e.x * sin((a1 - a0) * 0.5) + 0.004, 0.005, ex + 0.004), Basis(Vector3.UP, -a0) * Basis(Vector3.RIGHT, 0.15))


## The helmet in the head bone's frame (the head's centre is 10 cm above the bone).
static func helmet(k: PartKit, level: int) -> void:
	var col: Color = ARMOR.get(level, ARMOR[1]) if level > 1 else Color(0.46, 0.45, 0.4)   # a used off-white hard hat (D-1373)
	var tilt := Basis(Vector3.RIGHT, 0.12)         # brim higher at the front, lower at the nape
	k.push(Transform3D(tilt.scaled(Vector3(0.9, 1.0, 1.0)), Vector3(0, 0.122, 0.004)))
	k.lathe("paint_matte" if level > 1 else "plastic_gloss", col, Vector3.ZERO, Vector3.UP, PackedVector2Array([
		Vector2(0.124, 0.0), Vector2(0.126, 0.018), Vector2(0.12, 0.052), Vector2(0.103, 0.086), Vector2(0.074, 0.11),
		Vector2(0.038, 0.123), Vector2(0.0, 0.127)]), 28, 0.0, false)
	k.torus("rubber", DARK, Vector3(0, 0.001, 0), Vector3.UP, 0.124, 0.005, 36, 6)                 # edge trim
	if level <= 1:
		hard_hat(k, PackedVector2Array([Vector2(0.124, 0.0), Vector2(0.126, 0.018), Vector2(0.12, 0.052), Vector2(0.103, 0.086),
			Vector2(0.074, 0.11), Vector2(0.038, 0.123), Vector2(0.0, 0.127)]), col)
	k.pop()
	# chin strap from both sides under the chin
	var strap := PackedVector3Array([Vector3(-0.1, 0.13, 0.01), Vector3(-0.088, 0.06, -0.02), Vector3(-0.05, 0.01, -0.06),
		Vector3(0.0, 0.0, -0.075), Vector3(0.05, 0.01, -0.06), Vector3(0.088, 0.06, -0.02), Vector3(0.1, 0.13, 0.01)])
	k.tube("fabric", DARK, strap, 0.0045, 5, false)
	if level >= 2:
		for s: float in [-1.0, 1.0]:      # side rails
			k.box("polymer", col.darkened(0.25), Vector3(s * 0.112, 0.15, 0.0), Vector3(0.012, 0.022, 0.12), Basis(Vector3.BACK, s * 0.22))
		k.blob("polymer", DARK, Vector3(0, 0.205, -0.115), Vector3(0.026, 0.02, 0.008), Basis(Vector3.RIGHT, 0.5), 0.2)   # NVG shroud
		k.fine = true
		for s: float in [-1.0, 1.0]:
			k.bolt(Vector3(s * 0.116, 0.15, 0.0), Vector3(s, 0.25, 0), 0.004)
		k.fine = false
	if level >= 3:
		k.blob("fabric", Color(0.1, 0.1, 0.1), Vector3(0, 0.16, 0.12), Vector3(0.045, 0.028, 0.014), Basis(Vector3.RIGHT, -0.45), 0.3)   # counterweight
		k.box("fabric", Color(0.12, 0.12, 0.12), Vector3(0, 0.248, -0.005), Vector3(0.07, 0.003, 0.1))                                  # velcro top
