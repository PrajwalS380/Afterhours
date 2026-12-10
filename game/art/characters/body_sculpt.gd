class_name BodySculpt
extends RefCounted
## The realistic person's body (SYS-W15 v1, D-1142), sculpted in code: one smooth skin of rings (torso, limbs,
## hands, shoes, neck), a shaped head (jaw, chin, nose, cheekbones, ears) and hair as shells over the scalp. Ring
## weights blend between neighbouring bones, so shoulders, elbows, hips and knees bend smoothly instead of showing
## separate capsules. Two figures ("one" straighter, "two" with a waist and hips), three builds, always clothed.
## Everything is on the SAME skeleton (StandInHuman.BONES) and surface, so animation, hitboxes and draw calls
## (body + strap) don't change. UV.x carries the material (skin, cloth, hair, shoe, hard) for avatar_body.gdshader;
## UV2 carries rest-pose coordinates in metres for its fine detail (weave, pores, strands).

const MAT_SKIN := 0.0
const MAT_CLOTH := 1.0
const MAT_HAIR := 2.0
const MAT_SHOE := 3.0
const MAT_HARD := 4.0
const MAT_DENIM := 5.0

const SIDES := 14                 ## around each ring (limbs); the torso and head use more
const HEAD_C := StandInFace.HEAD_C
const HEAD_R := StandInFace.HEAD_R

## Torso rings per figure: [height (m), half width, front depth, back depth]. Figure "two" has a waist, hips and
## a modest clothed bust; "one" is straighter with broader shoulders.
const TORSO := {
	"one": [[0.80, 0.150, 0.095, 0.105], [0.88, 0.164, 0.100, 0.116], [0.95, 0.160, 0.096, 0.106],
		[1.03, 0.146, 0.092, 0.092], [1.13, 0.150, 0.100, 0.095], [1.24, 0.158, 0.112, 0.100],
		[1.34, 0.166, 0.110, 0.100], [1.41, 0.178, 0.100, 0.098], [1.45, 0.196, 0.086, 0.088],
		[1.475, 0.192, 0.072, 0.076], [1.51, 0.13, 0.064, 0.068], [1.55, 0.074, 0.060, 0.062]],
	"two": [[0.80, 0.155, 0.095, 0.110], [0.88, 0.172, 0.100, 0.126], [0.95, 0.164, 0.095, 0.110],
		[1.04, 0.130, 0.085, 0.086], [1.13, 0.138, 0.093, 0.088], [1.22, 0.145, 0.120, 0.092],
		[1.30, 0.150, 0.114, 0.092], [1.38, 0.158, 0.094, 0.088], [1.44, 0.182, 0.080, 0.080],
		[1.47, 0.178, 0.068, 0.070], [1.505, 0.115, 0.058, 0.062], [1.545, 0.064, 0.054, 0.056]],
}
const WAIST_Y := 0.965           ## where the top meets the trousers
const FIGURES := ["one", "two"]

var out: Out                      ## where triangles go (one per surface)
var bone: Dictionary             ## bone name → index
var rest: Dictionary             ## bone name → rest position (model space)
var figure := "one"
var width := 1.0                 ## build: slim 0.9, regular 1, broad 1.12
var skin := Color("a8785a")
var top := Color("1d2230")
var bottom := Color("23252b")
var hair := Color("16110e")
var shoe := Color("121214")
var sole := Color("d8d4cc")
var hair_style := "short"
var facial_hair := "none"
var hood := false                ## masked looks keep the hair shell flat under the mask
var style := "jacket"            ## AVA-007 top: AvatarRecipe.TOP_STYLES (jacket, tee, hoodie, kurta)
var bottom_style := "jeans"      ## AVA-007: AvatarRecipe.BOTTOM_STYLES (jeans, trousers, cargo, shorts)
var shoe_style := "sneaker"      ## AVA-007: AvatarRecipe.SHOE_STYLES (sneaker, boot, loafer)
var outer := "none"              ## AVA-007 jacket worn over the top: AvatarRecipe.OUTERS (none, open, bomber)
var outer_color := Color("2b2f3a")
var headwear := ""               ## AVA-007: "", "cap", "beanie" (sets `hood`: the hair lies flat under it)
var hat_color := Color("1f2a44")
var glasses := ""                ## AVA-007: "", "round", "square", "shades"
var accessory := ""              ## AVA-007: "", "watch", "chain", "earrings"
var face := {}                   ## AVA-003: slider → −1 … 1 (asymmetry 0 … 1); {} = the default face
var lod := 0                     ## AVA-011: 1 = the far version (about half the triangles, small details left out)


## AVA-011: a segment count for this level of detail (the far version uses about half).
func _q(n: int) -> int:
	return n if lod == 0 else maxi(6, (n + 1) / 2)


func _f(name: String) -> float:
	return float(face.get(name, 0.0))


## Where the head is built: the head bone's rest, a little lower (StandInHuman.HEAD_DROP).
func head_at() -> Vector3:
	return (rest.head as Vector3) - Vector3(0, StandInHuman.HEAD_DROP, 0)


func build_all() -> void:
	_torso()
	for s in ["l", "r"]:
		_leg(s)
		_arm(s)
	_neck()
	_head()
	_hair()
	_headwear()
	_glasses()
	_accessory()


# ---------------------------------------------------------------- body

func _torso() -> void:
	var rings := []
	var table: Array = TORSO.get(figure, TORSO.one)
	var bulk := _bulk()
	for i in table.size():
		var r: Array = table[i]
		var y: float = r[0]
		var cloth := top if y > WAIST_Y else bottom
		var mat := MAT_CLOTH if y > WAIST_Y else _bottom_mat()
		var g := bulk if y > WAIST_Y else 1.0
		if style == "kurta" and y > 0.85:
			cloth = top
			mat = MAT_CLOTH
			g = maxf(g, lerpf(1.16, 1.04, inverse_lerp(0.88, 1.03, y)))   # loose over the hips (thighs stay inside)
		if style == "tee" and y > 1.53:
			cloth = skin   # crew neck: the base of the neck shows
			mat = MAT_SKIN
		var w := _blend("hips", "torso", inverse_lerp(0.92, 1.1, y))
		if y > 1.5:
			w = _blend("torso", "neck", inverse_lerp(1.5, 1.6, y) * 0.5)
		var worn_over := outer != "none" and y > WAIST_Y and y < 1.53
		if worn_over:
			cloth = outer_color   # the jacket over the top; open ones show the top down the front
			mat = MAT_CLOTH
		var ring := _ring(Vector3(0, y, 0), r[1] * width * g, r[2] * width * g, r[3] * width * g, cloth, mat, w)
		if worn_over:
			if outer == "open":
				ring.col_f = top
				ring.col_f_cut = 0.86
			elif y < WAIST_Y + 0.04:
				ring.col = outer_color.darkened(0.25)   # the bomber's ribbed waistband
		elif style == "jacket" and y > WAIST_Y and y < 1.5:
			ring.col_f = top.darkened(0.45)    # the zip down the front
		elif style == "hoodie" and y > 1.0 and y < 1.14:
			ring.col_f = top.darkened(0.18)    # the front pocket
		rings.append(ring)
	if style == "kurta":
		# A long tunic: flares from the hips to mid-thigh over the trousers, with a band at the hem.
		var hip: Dictionary = rings[1]
		for k in [[0.78, 1.04], [0.70, 1.08], [0.64, 1.11], [0.625, 1.11]]:
			var flare: Dictionary = hip.duplicate()
			flare.c = Vector3(0, k[0], 0)
			flare.rx = hip.rx * k[1]
			flare.rf = hip.rf * k[1] * 1.1
			flare.rb = hip.rb * k[1]
			flare.col = top.darkened(0.25) if k[0] < 0.65 else top
			flare.mat = MAT_CLOTH
			flare.w = _blend("hips", "hips", 0.0)
			rings.append(flare)
		rings = rings.filter(func(r: Dictionary) -> bool: return r.c.y > 0.85 or r.c.y < 0.8)
	else:
		# The hem: the top hangs 1 cm over the trousers.
		var hem_lo: Dictionary = _lerp_ring(rings, WAIST_Y - 0.012, bottom, _bottom_mat())
		var hem_col := top.darkened(0.08)
		if outer == "bomber":
			hem_col = outer_color.darkened(0.25)
		var hem_hi: Dictionary = _lerp_ring(rings, WAIST_Y + 0.002, hem_col, MAT_CLOTH, 1.06)
		rings.append(hem_lo)
		rings.append(hem_hi)
		if outer == "open":
			# An open jacket hangs to the hips, open at the front over the trousers.
			var hip: Dictionary = _lerp_ring(rings, 0.9, outer_color, MAT_CLOTH, 1.07)
			hip.col_f = bottom
			hip.col_f_cut = 0.8
			var hem: Dictionary = _lerp_ring(rings, 0.885, outer_color.darkened(0.15), MAT_CLOTH, 1.08)
			hem.col_f = bottom
			hem.col_f_cut = 0.8
			rings = rings.filter(func(r: Dictionary) -> bool: return r.c.y > WAIST_Y - 0.013 or r.c.y < 0.88)
			rings.append(hip)
			rings.append(hem)
	rings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.c.y < b.c.y)
	var top_ring: Dictionary = rings[rings.size() - 1]
	if style != "tee" or outer != "none":
		# Collar: a raised band round the neck (a mandarin band on the kurta; the jacket's own over a tee).
		var collar: Dictionary = top_ring.duplicate()
		collar.c = top_ring.c + Vector3(0, 0.025 if style != "kurta" else 0.018, 0.004)
		collar.rx = top_ring.rx * 1.2
		collar.rf = top_ring.rf * 1.25
		collar.rb = top_ring.rb * 1.15
		collar.col = top.darkened(0.12) if outer == "none" else outer_color.darkened(0.12)
		if outer != "none":
			collar.rx *= 1.06
			collar.rf *= 1.08
		collar.erase("col_f")
		rings.append(collar)
	_loft(rings, Vector3(0, 0, -1), 20, true, true)
	if style == "hoodie":
		_hood()


## The hoodie's hood lying bunched behind the neck and over the shoulders.
func _hood() -> void:
	var rings := []
	var w := _blend("torso", "neck", 0.3)
	for k in 9:
		var a := lerpf(-1.9, 1.9, k / 8.0)   # round the back of the neck, 0 = straight back
		var r := 0.03 * sin(PI * (k / 8.0)) + 0.012
		var c := Vector3(sin(a) * 0.085 * width, 1.535 + 0.02 * cos(a), cos(a) * 0.075 * width + 0.01)
		rings.append(_ring(c, r, r * 0.8, r, top.darkened(0.06), MAT_CLOTH, w))
	_loft(rings, Vector3(0, 1, 0), 10, true, true, Vector3(1, 0, 0))


## How much bigger than the body the top is (AVA-007 cuts).
func _bulk() -> float:
	var b: float = {"hoodie": 1.07, "jacket": 1.03, "kurta": 1.04}.get(style, 1.0)
	if outer != "none":
		b = maxf(b, 1.0) * {"open": 1.05, "bomber": 1.07}.get(outer, 1.0)   # a jacket goes over the top
	return b


## Denim for jeans, plain cloth for the rest (AVA-007 bottoms).
func _bottom_mat() -> float:
	return MAT_DENIM if bottom_style == "jeans" else MAT_CLOTH


## The front depth of the torso at height y and side offset x (for things laid on the chest).
func torso_front(y: float, x: float) -> float:
	var table: Array = TORSO.get(figure, TORSO.one)
	for i in table.size() - 1:
		var a: Array = table[i]
		var b: Array = table[i + 1]
		if a[0] <= y and b[0] >= y:
			var t := inverse_lerp(a[0], b[0], y)
			var rx := lerpf(a[1], b[1], t) * width * _bulk()
			var rf := lerpf(a[2], b[2], t) * width * _bulk()
			return rf * sqrt(maxf(0.0, 1.0 - pow(x / rx, 2.0)))
	return 0.1


## The team-colour sash across the chest (surface 1), from the left shoulder to the right hip, on the cloth.
func sash() -> void:
	var rows := []
	for i in 9:
		var t := float(i) / 8.0
		var y := lerpf(1.43, 1.0, t)
		var x := lerpf(-0.1, 0.11, t) * width
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		for dx in [-0.018, 0.018]:
			var px: float = x + dx
			pts.append(Vector3(px, y + dx * 0.6, -torso_front(y, px) - 0.005))
			cols.append(Color.WHITE)
		rows.append({"pts": pts, "cols": cols, "c": Vector3(0, y, 0), "mat": MAT_CLOTH,
			"w": _blend("hips", "torso", inverse_lerp(0.92, 1.1, y))})
	_grid(rows, false, false, false, Vector3.ZERO, Vector3.ZERO)


func _leg(s: String) -> void:
	var hip: Vector3 = rest["hip_" + s]
	var x := hip.x * width
	var fig2 := figure == "two"
	var t := 1.06 if fig2 else 1.0
	# [height, radius side, front, back]
	var table := [[0.93, 0.090, 0.092, 0.100], [0.84, 0.085, 0.085, 0.095], [0.70, 0.072, 0.074, 0.078],
		[0.57, 0.060, 0.062, 0.060], [0.48, 0.053, 0.058, 0.052], [0.40, 0.054, 0.052, 0.064],
		[0.30, 0.050, 0.046, 0.058], [0.20, 0.042, 0.040, 0.044], [0.12, 0.040, 0.040, 0.042]]
	var rings := []
	for r in table:
		var y: float = r[0]
		var w: Array
		if y > 0.86:
			w = _blend("hips", "hip_" + s, inverse_lerp(0.95, 0.86, y))
		elif y > 0.53:
			w = _blend("hip_" + s, "hip_" + s, 0.0)
		elif y > 0.42:
			w = _blend("hip_" + s, "knee_" + s, inverse_lerp(0.53, 0.42, y))
		else:
			w = _blend("knee_" + s, "knee_" + s, 0.0)
		var sx := signf(x) * (0.006 if y < 0.5 else 0.0)   # knees and shins sit slightly inside the hips
		var g: float = {"trousers": 0.98, "cargo": 1.07}.get(bottom_style, 1.0)
		var col := bottom
		var mat := _bottom_mat()
		if bottom_style == "shorts" and y < 0.55:
			col = skin   # bare knees and shins
			mat = MAT_SKIN
			g = 0.9
		var ring := _ring(Vector3(x - sx, y, 0.0), r[1] * width * t * g, r[2] * width * t * g, r[3] * width * t * g,
			col, mat, w)
		if bottom_style == "cargo" and y > 0.6 and y < 0.75:
			ring.rx *= 1.1   # side pockets on the thighs
			ring.col_b = bottom.darkened(0.06)
		rings.append(ring)
		if bottom_style == "shorts" and y > 0.55 and y < 0.6:
			# The shorts' hem just above the knee, then the leg.
			var hy := 0.56
			rings.append(_ring(Vector3(x, hy, 0.0), 0.063 * width * t, 0.065 * width * t, 0.064 * width * t,
				bottom.darkened(0.1), mat, w))
			rings.append(_ring(Vector3(x, hy - 0.006, 0.0), 0.054 * width * t, 0.056 * width * t, 0.054 * width * t,
				skin, MAT_SKIN, w))
	var last: Dictionary = rings[rings.size() - 1]
	if shoe_style == "boot":
		pass   # the trousers go into the boot shaft
	elif bottom_style == "shorts":
		var sock: Dictionary = last.duplicate()   # a short sock above the shoe
		sock.c = last.c + Vector3(0, -0.035, 0)
		sock.col = Color(0.9, 0.9, 0.88)
		sock.mat = MAT_CLOTH
		rings.append(sock)
	else:
		# Trouser hem over the shoe.
		var hem: Dictionary = last.duplicate()
		hem.c = last.c + Vector3(0, -0.035, 0)
		hem.rx *= 1.12
		hem.rf *= 1.12
		hem.rb *= 1.12
		rings.append(hem)
	_loft(rings, Vector3(0, 0, -1), SIDES, false, true)
	# Shoe: a loft from heel to toe, sole below.
	var knee := _blend("knee_" + s, "knee_" + s, 0.0)
	var shoe_rings := []
	var foot := [[0.075, 0.034, 0.034, 0.040], [0.040, 0.044, 0.050, 0.040], [0.0, 0.046, 0.048, 0.038],
		[-0.06, 0.048, 0.040, 0.036], [-0.12, 0.047, 0.032, 0.034], [-0.17, 0.040, 0.026, 0.030],
		[-0.20, 0.028, 0.018, 0.024]]
	var upper: Color = {"boot": Color("3b2618"), "loafer": Color("2a1a12")}.get(shoe_style, shoe)
	var bottom_col: Color = {"boot": Color("17110c"), "loafer": Color("1e130d")}.get(shoe_style, sole)
	var lo := 0.86 if shoe_style == "loafer" else 1.0
	for f in foot:
		var z: float = f[0]
		var c := Vector3(x - signf(x) * 0.006, f[3] * lo + 0.002, z)
		var ring := _ring(c, f[1] * (0.96 if shoe_style == "loafer" else 1.0), f[2] * lo, f[3] * lo, upper, MAT_SHOE, knee)
		ring.col_b = bottom_col
		shoe_rings.append(ring)
	_loft(shoe_rings, Vector3(0, 1, 0), SIDES, true, true, Vector3(0, 0, -1))
	if shoe_style == "boot":
		# The boot's shaft round the ankle, over the trouser legs, with a darker top band.
		var cx := x - signf(x) * 0.006
		var shaft := []
		for b in [[0.03, 0.047, upper], [0.11, 0.048, upper], [0.165, 0.050, upper], [0.18, 0.051, upper.darkened(0.3)],
				[0.19, 0.046, upper.darkened(0.3)]]:
			shaft.append(_ring(Vector3(cx, b[0], 0.004), b[1] * width, b[1] * width * 1.05, b[1] * width, b[2], MAT_SHOE, knee))
		_loft(shaft, Vector3(0, 0, -1), SIDES, true, true)


func _arm(s: String) -> void:
	var sh: Vector3 = rest["shoulder_" + s]
	var x := sh.x * (1.0 + (width - 1.0) * 0.8)
	var fig2 := figure == "two"
	var k := 0.9 if fig2 else 1.0
	# [height, side radius, front, back, colour 0 sleeve / 1 skin]
	var table := [[1.468, 0.012, 0.014, 0.016, 0], [1.462, 0.032, 0.034, 0.036, 0], [1.45, 0.046, 0.048, 0.050, 0],
		[1.425, 0.052, 0.053, 0.053, 0], [1.39, 0.050, 0.048, 0.050, 0],
		[1.32, 0.045, 0.047, 0.044, 0], [1.22, 0.040, 0.042, 0.040, 0], [1.16, 0.038, 0.040, 0.038, 0],
		[1.07, 0.040, 0.042, 0.038, 0], [0.98, 0.033, 0.036, 0.033, 0], [0.955, 0.035, 0.038, 0.035, 0],
		[0.94, 0.026, 0.030, 0.026, 1], [0.915, 0.022, 0.033, 0.030, 1], [0.88, 0.020, 0.044, 0.040, 1],
		[0.835, 0.019, 0.046, 0.042, 1], [0.80, 0.016, 0.042, 0.036, 1], [0.765, 0.013, 0.034, 0.028, 1],
		[0.74, 0.009, 0.022, 0.018, 1]]
	var rings := []
	for r in table:
		var y: float = r[0]
		var w: Array
		if y > 1.42:
			w = _blend("torso", "shoulder_" + s, inverse_lerp(1.47, 1.40, y) * 0.6 + 0.4)
		elif y > 1.23:
			w = _blend("shoulder_" + s, "shoulder_" + s, 0.0)
		elif y > 1.12:
			w = _blend("shoulder_" + s, "elbow_" + s, inverse_lerp(1.23, 1.12, y))
		else:
			w = _blend("elbow_" + s, "elbow_" + s, 0.0)
		var is_skin: bool = r[4] == 1
		var rs := k if is_skin else k * width
		var sleeve := top
		if outer != "none" and not is_skin:
			sleeve = outer_color.darkened(0.25) if outer == "bomber" and y < 0.99 else outer_color   # ribbed cuffs
			rs *= {"hoodie": 1.07, "kurta": 1.04}.get(style, 1.0) * 1.07
		elif style == "tee" and not is_skin and y < 1.24:
			is_skin = true   # short sleeves: bare forearms
			rs = k * (0.92 + (width - 1.0) * 0.5)
		elif not is_skin:
			rs *= {"hoodie": 1.07, "kurta": 1.04 + 0.08 * inverse_lerp(1.2, 0.96, y)}.get(style, 1.0)
		# The hand: palm faces the thigh (thin across x), and the fingers curl slightly forward.
		var cz := -0.012 * inverse_lerp(0.88, 0.74, y) if y < 0.88 else 0.0
		rings.append(_ring(Vector3(x, y, cz), r[1] * rs, r[2] * rs, r[3] * rs,
			skin if is_skin else sleeve, MAT_SKIN if is_skin else MAT_CLOTH, w))
		if style == "tee" and outer == "none" and y > 1.24 and y < 1.33:
			# The sleeve hem, just above the elbow.
			rings.append(_ring(Vector3(x, 1.25, 0), 0.047 * k * width, 0.049 * k * width, 0.047 * k * width,
				top.darkened(0.08), MAT_CLOTH, _blend("shoulder_" + s, "shoulder_" + s, 0.0)))
			rings.append(_ring(Vector3(x, 1.243, 0), 0.041 * k, 0.043 * k, 0.041 * k, skin, MAT_SKIN,
				_blend("shoulder_" + s, "shoulder_" + s, 0.0)))
	_loft(rings, Vector3(0, 0, -1), SIDES, true, true)
	# Thumb.
	var ew := _blend("elbow_" + s, "elbow_" + s, 0.0)
	var side := signf(x)
	var thumb := [_ring(Vector3(x - side * 0.004, 0.905, -0.03), 0.011, 0.012, 0.012, skin, MAT_SKIN, ew),
		_ring(Vector3(x - side * 0.008, 0.87, -0.045), 0.010, 0.010, 0.010, skin, MAT_SKIN, ew),
		_ring(Vector3(x - side * 0.010, 0.845, -0.05), 0.007, 0.007, 0.007, skin, MAT_SKIN, ew)]
	_loft(thumb, Vector3(0, 0, -1), 8, false, true)


func _neck() -> void:
	var rings := []
	var nr := 0.066 if figure == "one" else 0.055
	for y in [1.52, 1.57, 1.62, 1.66]:
		var w := _blend("torso", "neck", inverse_lerp(1.53, 1.6, y)) if y < 1.61 else _blend("neck", "head", 0.5)
		# The front of the neck runs up into the underside of the jaw (no gap under the chin).
		var fwd := smoothstep(1.61, 1.67, y)
		rings.append(_ring(Vector3(0, y, 0.005 - 0.012 * fwd), nr * (1.05 + 0.1 * fwd), nr * (1.0 + 0.45 * fwd),
			nr * 1.05, skin, MAT_SKIN, w))
	_loft(rings, Vector3(0, 0, -1), SIDES, false, false)


# ---------------------------------------------------------------- head

## A point of the sculpted head for direction (theta from the top, phi round from the face), in head-bone space.
func head_point(theta: float, phi: float) -> Vector3:
	var d := Vector3(sin(theta) * sin(phi), cos(theta), -sin(theta) * cos(phi))
	var p := HEAD_C + d * HEAD_R
	var y := p.y   # head-local height: eyes 0.117, mouth 0.056, chin ~0
	var fig2 := figure == "two"
	# Back of the skull a little fuller; the face a little flatter.
	if d.z > 0.0:
		p.z += d.z * 0.012
	# Face width (AVA-003): mostly the sides, so the eyes and mouth stay on the face mesh's surface.
	p.x *= 1.0 + 0.06 * _f("face_width") * pow(absf(d.x), 2.0)
	# Jaw: narrows below the cheekbones to the chin.
	var jaw := clampf((0.07 - y) / 0.08, 0.0, 1.0)
	jaw = jaw * jaw * (3.0 - 2.0 * jaw)
	p.x *= 1.0 - jaw * ((0.22 if fig2 else 0.14) - 0.08 * _f("jaw"))
	# Cheekbones.
	p.x *= 1.0 + (0.04 + 0.035 * _f("cheeks")) * exp(-pow((y - 0.095) / 0.02, 2.0)) * absf(d.z)
	if d.z < 0.0:
		var front := -d.z
		var asym := _f("asymmetry")
		# Chin forward (and a little longer or shorter).
		p.z -= (0.01 + 0.008 * _f("chin")) * clampf((0.04 - y) / 0.04, 0.0, 1.0) * front
		p.y -= 0.007 * _f("chin") * clampf((0.03 - y) / 0.04, 0.0, 1.0) * front
		# Nose: bridge from the brow to the tip, narrow.
		var nose_x := p.x - 0.002 * asym
		var nw := 1.0 + 0.3 * _f("nose_width")
		var nx := exp(-pow(nose_x / ((0.011 if fig2 else 0.013) * nw), 2.0))
		var ny := clampf((0.125 - y) / 0.042, 0.0, 1.0) * clampf((y - 0.077) / 0.008, 0.0, 1.0)
		p.z -= (0.003 + 0.013 * (1.0 + 0.35 * _f("nose_length")) * ny * ny) * nx * front * (1.0 if y < 0.125 else 0.0)
		# Nostril wings.
		p.z -= 0.005 * exp(-pow(nose_x / (0.018 * nw), 2.0) - pow((y - 0.081) / 0.007, 2.0)) * front
		# Brow ridge.
		p.z -= 0.004 * exp(-pow((y - 0.135) / 0.01, 2.0)) * front
		# Eye sockets: a slight hollow under the brow so the eyes sit in, not on, the face.
		for ex in [-0.032, 0.032]:
			p.z += 0.003 * exp(-pow((p.x - ex) / 0.016, 2.0) - pow((y - 0.117) / 0.012, 2.0)) * front
	return p


## Grid spacing for the head: denser across the face (nose, lips) than over the back and top.
static func head_phi(u: float) -> float:
	var k := u * 2.0 - 1.0   # -1 … 1, 0 = the face
	return PI * signf(k) * pow(absf(k), 1.6)


static func head_theta(s: float) -> float:
	return PI * (s + 0.12 * sin(TAU * s))


func _head() -> void:
	var at: Vector3 = head_at()
	var w := _blend("head", "head", 0.0)
	var rows := _q(24)
	var cols := _q(32)
	var rings := []
	var stubble := facial_hair in ["stubble", "beard", "full_beard", "goatee", "chin_strap"]
	for i in range(1, rows):
		var theta := head_theta(float(i) / rows)
		var pts := PackedVector3Array()
		var cols_c := PackedColorArray()
		for j in cols:
			var phi := head_phi(float(j) / cols)
			var p := head_point(theta, phi)
			pts.append(at + p)
			var c := skin
			if stubble and p.y < 0.078 and p.z < HEAD_C.z and absf(p.x) < 0.085:
				var shade := 0.45 if facial_hair == "stubble" else 0.75
				if facial_hair == "goatee":
					shade *= 1.0 - smoothstep(0.022, 0.04, absf(p.x))   # chin and lip only
				elif facial_hair == "chin_strap":
					shade *= 0.35
				# Leave the lips clear.
				var lips := exp(-pow(p.x / 0.03, 2.0) - pow((p.y - 0.056) / 0.008, 2.0))
				c = skin.lerp(hair, shade * (1.0 - lips) * clampf((0.078 - p.y) / 0.012, 0.0, 1.0))
			cols_c.append(c)
		rings.append({"pts": pts, "cols": cols_c, "c": at + HEAD_C + Vector3(0, cos(theta) * HEAD_R.y, 0),
			"mat": MAT_SKIN, "w": w})
	_grid(rings, true, true, true, at + HEAD_C + Vector3(0, HEAD_R.y, 0), at + HEAD_C - Vector3(0, HEAD_R.y, 0))
	# Ears (AVA-003 size).
	var es := 1.0 + 0.2 * _f("ears")
	for side in [-1.0, 1.0]:
		var ear := []
		var ex: float = side * (HEAD_R.x * 0.93 * (1.0 + 0.06 * _f("face_width")))
		for e in [[0.128, 0.004], [0.118, 0.016], [0.100, 0.018], [0.082, 0.012], [0.072, 0.004]]:
			var ey: float = 0.1 + (e[0] - 0.1) * es
			ear.append(_ring(at + Vector3(ex + side * e[1] * 0.4 * es, ey, 0.012), e[1] * 0.45 * es, e[1] * es,
				e[1] * 0.8 * es, skin.darkened(0.04), MAT_SKIN, w))
		_loft(ear, Vector3(0, 0, -1), 8, true, true)


# ---------------------------------------------------------------- hair

## The hairline: how far down from the top (theta) hair grows at angle phi round the head (0 = the face).
func _hairline(phi: float) -> float:
	var a := absf(wrapf(phi, -PI, PI))          # 0 at the face, PI at the back
	return 0.84 + 0.52 * smoothstep(0.0, 1.65, a) + 0.72 * smoothstep(1.65, PI, a)


## Hair styles (AVA-005): a shaped shell over the scalp, plus locks, a tail or a bun where the style has them.
## Each style is a thickness profile over the head (theta from the crown down, phi round from the face).
const HAIR_THICK := {"buzz": 0.003, "short": 0.012, "long": 0.010, "bun": 0.009, "curly": 0.026,
	"side_part": 0.013, "pixie": 0.011, "undercut": 0.003, "mohawk": 0.003, "afro": 0.075, "bob": 0.011,
	"wavy": 0.012, "ponytail": 0.006, "braid": 0.006}


func _hair_lift(theta: float, phi: float, t: float, base: Vector3) -> float:
	var thick: float = HAIR_THICK.get(hair_style, 0.01)
	var big := not hood   # under a mask's hood the volume lies flat (hat-hair variant)
	if hood:
		thick = minf(thick, 0.006)
	var lift := thick * (1.0 - smoothstep(0.7, 1.0, t)) + 0.0025
	match hair_style:
		"short":
			if theta < 0.9:
				lift += 0.008 * (1.0 - theta / 0.9)   # volume on top
		"curly":
			lift += 0.006 * sin(phi * 7.0 + t * 9.0) * sin(t * 11.0) * (1.0 - t)
		"long", "bun", "wavy", "bob":
			lift += 0.004 * (1.0 - t)
		"side_part":
			# Swept from a parting on the left: fuller on the right, a small groove along the parting.
			var x := base.x
			lift += 0.006 * smoothstep(-0.03, 0.08, x) * (1.0 - t)
			lift -= 0.006 * (1.0 - smoothstep(0.0, 0.012, absf(x + 0.035))) * (1.0 - smoothstep(0.4, 1.0, t))
		"pixie":
			lift += 0.005 * (1.0 - t) + 0.003 * sin(phi * 9.0 + t * 6.0) * (1.0 - t)
		"undercut":
			if big and theta < 0.95:
				lift += 0.016 * (1.0 - smoothstep(0.6, 0.95, theta))   # long on top, clipped sides
		"mohawk":
			if big:
				lift += 0.038 * (1.0 - smoothstep(0.012, 0.03, absf(base.x))) * (1.0 - smoothstep(0.8, 1.0, t))
		"afro":
			if big:
				lift += 0.004 * sin(phi * 11.0 + t * 13.0) * sin(t * 17.0) * (1.0 - t)
	return lift


## How far down the head the shell goes for a style (the pixie has a fringe over the forehead).
func _hair_reach(phi: float) -> float:
	var h := _hairline(phi)
	match hair_style:
		"pixie", "bob":
			h += 0.14 * (1.0 - smoothstep(0.0, 0.9, absf(wrapf(phi, -PI, PI))))
		"afro":
			h += 0.06
	return h


func _hair() -> void:
	if hair_style == "bald":
		_facial()
		return
	var at: Vector3 = head_at()
	var w := _blend("head", "head", 0.0)
	var rows := _q(9)
	var cols := _q(22)
	var rings := []
	var top_lift := 0.0
	for i in range(1, rows + 1):
		var t := float(i) / rows
		var pts := PackedVector3Array()
		var cols_c := PackedColorArray()
		for j in cols:
			var phi := head_phi(float(j) / cols)
			var theta := _hair_reach(phi) * t
			var base := head_point(theta, phi)
			var n := (base - HEAD_C).normalized()
			var lift := _hair_lift(theta, phi, t, base)
			if i == 1:
				top_lift = maxf(top_lift, lift)
			pts.append(at + base + n * lift)
			cols_c.append(hair.lightened(0.05 * sin(phi * 13.0)))
		rings.append({"pts": pts, "cols": cols_c, "c": at + HEAD_C, "mat": MAT_HAIR, "w": w})
	_grid(rings, true, true, false, at + HEAD_C + Vector3(0, HEAD_R.y + top_lift + 0.008, 0), Vector3.ZERO)
	match hair_style:
		"long":
			_hair_curtain(at, w, 0.3, 0.0, 0.35)
		"wavy":
			_hair_curtain(at, w, 0.26, 0.012, 0.3)
		"bob":
			_hair_curtain(at, w, 0.13, 0.0, 0.0)
		"bun":
			var bun := []
			for b in [[0.0, 0.012], [0.02, 0.034], [0.045, 0.04], [0.07, 0.03], [0.085, 0.0]]:
				bun.append(_ring(at + Vector3(0, 0.205 + b[0] * 0.3, 0.085 + b[0]), b[1], b[1], b[1], hair,
					MAT_HAIR, w))
			_loft(bun, Vector3(0, 1, 0), 12, true, true, Vector3(0, 0, 1))
		"ponytail", "braid":
			_tail(at)
	_facial()


## A ponytail or a braid: gathered at the back of the head, hanging down between the shoulder blades. The braid
## is longer, with plaited bulges; the lower part follows the neck so it moves with the body.
func _tail(at: Vector3) -> void:
	var braid := hair_style == "braid"
	var tail := []
	var n := 12 if braid else 8
	var length := 0.34 if braid else 0.24
	tail.append(_ring(at + Vector3(0, 0.17, 0.1), 0.012, 0.012, 0.012, hair.darkened(0.2), MAT_HAIR, _blend("head", "head", 0.0)))
	for k in n:
		var t := float(k) / (n - 1)
		var r := (0.022 - 0.012 * t) if not braid else (0.017 - 0.006 * t) * (1.0 + 0.22 * absf(sin(t * PI * 6.0)))
		if k == n - 1:
			r = 0.004
		var c := Vector3(0, 0.15 - length * t, 0.118 + 0.035 * sin(minf(t * 2.2, 1.0) * PI * 0.5))
		tail.append(_ring(at + c, r, r * 0.8, r * 0.8, hair.lightened(0.04 * sin(t * 20.0)), MAT_HAIR,
			_blend("head", "neck", smoothstep(0.1, 0.6, t))))
	_loft(tail, Vector3(0, 0, 1), 8, true, true, Vector3(0, -1, 0))


## Long hair: locks falling from the hairline at the temples and round the back, framing the face. Each column
## starts on the scalp shell's edge and hangs down, flaring out over the neck (and the shoulders when `flare`).
## `wave` gives the locks a gentle S-wave.
func _hair_curtain(at: Vector3, w: Array, length := 0.3, wave := 0.0, flare := 0.35) -> void:
	var rows := []
	var cols := _q(19)
	var n_rows := _q(8)
	for i in n_rows:
		var t := float(i) / (n_rows - 1)
		var pts := PackedVector3Array()
		var cols_c := PackedColorArray()
		for j in cols:
			var phi := lerpf(0.62, TAU - 0.62, float(j) / (cols - 1))   # round the back, from temple to temple
			var top := head_point(_hair_reach(phi) * 0.93, phi)
			var horiz := Vector2(top.x, top.z - HEAD_C.z)
			var side := absf(sin(phi))
			# Fall: straight down; spread out to clear the jaw, neck and then the shoulders.
			var spread := 1.0 + 0.10 * smoothstep(0.0, 0.4, t) + flare * smoothstep(0.45, 1.0, t) * side
			spread += wave * 6.0 * sin(t * PI * 3.0 + phi * 2.0) * t
			var y := top.y - length * t * (0.85 + 0.15 * side)
			var p := Vector3(horiz.x * spread, y, HEAD_C.z + horiz.y * spread)
			# Over the shoulders the locks are pushed forward a little; down the back they hang straight.
			p.z -= 0.03 * smoothstep(0.5, 1.0, t) * side * signf(cos(phi) + 0.0001) * -1.0 * (flare / 0.35)
			pts.append(at + p + (p - HEAD_C).normalized() * 0.006)
			cols_c.append(hair.lightened(0.05 * sin(phi * 11.0 + t * 4.0)))
		rows.append({"pts": pts, "cols": cols_c, "c": at + Vector3(0, lerpf(0.06, -0.2, t), HEAD_C.z),
			"mat": MAT_HAIR, "w": _blend("head", "neck", smoothstep(0.2, 1.0, t) * 0.7)})
	_grid(rows, false, false, false, Vector3.ZERO, Vector3.ZERO, true)


## Beard as a shell round the jaw (stubble is shading on the skin, see _head); moustache over the lip.
func _facial() -> void:
	var at: Vector3 = head_at()
	var w := _blend("head", "head", 0.0)
	# Shells round the jaw: [theta from, theta to, half width round the face (phi), thickness].
	var shell: Array = {"beard": [2.15, 2.58, 1.5, 0.007], "full_beard": [2.02, 2.64, 1.62, 0.013],
		"goatee": [2.3, 2.62, 0.42, 0.007], "chin_strap": [2.42, 2.6, 1.62, 0.004]}.get(facial_hair, [])
	if not shell.is_empty():
		var rows := []
		for i in 5:
			var t := float(i) / 4.0
			var theta: float = lerpf(shell[0], shell[1], t)
			var pts := PackedVector3Array()
			var cols_c := PackedColorArray()
			for j in 11:
				var phi: float = lerpf(-shell[2], shell[2], float(j) / 10.0)
				var base := head_point(theta, phi)
				var n := (base - HEAD_C).normalized()
				var edge: float = 1.0 - absf(phi) / float(shell[2])
				pts.append(at + base + n * (shell[3] * sin(t * PI) + 0.002 + 0.004 * edge))
				cols_c.append(hair)
			rows.append({"pts": pts, "cols": cols_c, "c": at + HEAD_C, "mat": MAT_HAIR, "w": w})
		_grid(rows, false, false, false, Vector3.ZERO, Vector3.ZERO, true)
	if facial_hair in ["moustache", "beard", "full_beard", "goatee"]:
		var m := []
		for x in [-0.026, -0.012, 0.0, 0.012, 0.026]:
			var p := StandInFace.on_head(x, 0.066 + 0.004 * (1.0 - absf(x) / 0.026), 0.003)
			m.append(_ring(at + p, 0.003, 0.003, 0.002, hair, MAT_HAIR, w))
		_loft(m, Vector3(0, 0, -1), 8, true, true, Vector3(1, 0, 0))


# ---------------------------------------------------------------- wardrobe extras (AVA-007)

## A cap (crown and a curved peak) or a knitted beanie with a folded band, over the flattened hair.
func _headwear() -> void:
	if headwear == "":
		return
	var at: Vector3 = head_at()
	var w := _blend("head", "head", 0.0)
	var beanie := headwear == "beanie"
	var rows := _q(8)
	var cols := _q(22)
	var rings := []
	var edge := PackedVector3Array()
	for i in range(1, rows + 1):
		var t := float(i) / rows
		var pts := PackedVector3Array()
		var cols_c := PackedColorArray()
		for j in cols:
			var phi := head_phi(float(j) / cols)
			var a := absf(wrapf(phi, -PI, PI))
			var reach := (_hairline(phi) + 0.1) if beanie else (0.98 + 0.3 * smoothstep(0.0, PI, a))
			var theta := reach * t
			var base := head_point(theta, phi)
			var n := (base - HEAD_C).normalized()
			var lift := 0.014 + (0.012 * (1.0 - t) if beanie else 0.004 * (1.0 - t))
			if beanie and t > 0.78:
				lift += 0.004   # the folded band
			var col := hat_color.darkened(0.12) if beanie and t > 0.78 else hat_color
			if not beanie and i == rows:
				col = hat_color.darkened(0.2)
			pts.append(at + base + n * lift)
			cols_c.append(col.lightened(0.03 * sin(phi * 30.0)) if beanie else col)
			if i == rows:
				edge.append(at + base + n * lift)
		rings.append({"pts": pts, "cols": cols_c, "c": at + HEAD_C, "mat": MAT_CLOTH, "w": w})
	_grid(rings, true, true, false, at + HEAD_C + Vector3(0, HEAD_R.y + (0.027 if beanie else 0.019), 0), Vector3.ZERO)
	if beanie:
		return
	# The peak: from the cap's front edge, forward and a little down, curved across.
	var peak := []
	for k in 3:
		var f := float(k) / 2.0
		var pts := PackedVector3Array()
		var cols_c := PackedColorArray()
		for j in 11:
			var u := float(j) / 10.0 * 2.0 - 1.0
			var phi := u * 1.05
			var src := at + head_point(0.98, phi) + (head_point(0.98, phi) - HEAD_C).normalized() * 0.014
			var fwd := Vector3(sin(phi) * 0.5, -0.16, -1.0).normalized()
			var p := src + fwd * 0.07 * f * (1.0 - 0.35 * u * u)
			p.y -= 0.006 * f * u * u   # curved down at the sides
			pts.append(p)
			cols_c.append(hat_color.darkened(0.15))
		peak.append({"pts": pts, "cols": cols_c, "c": at + HEAD_C + Vector3(0, 0.3, 0), "mat": MAT_CLOTH, "w": w})
	_grid(peak, false, false, false, Vector3.ZERO, Vector3.ZERO, true)


## A thin tube along `path` (frames, chains, bands): rings of radius r, `front` across the path.
func _tube(path: Array, r: float, col: Color, mat: float, w: Array, front: Vector3) -> void:
	var rings := []
	for p in path:
		rings.append(_ring(p, r, r, r, col, mat, w))
	_loft(rings, front, 6, true, true)


## Glasses: two frames in front of the eyes, a bridge and arms back to the ears; shades have dark lenses.
func _glasses() -> void:
	if glasses == "":
		return
	var at: Vector3 = head_at()
	var w := _blend("head", "head", 0.0)
	var frame: Color = {"round": Color("b08d57"), "square": Color("161616"), "shades": Color("101010")}.get(glasses, Color("161616"))
	var mat := MAT_HARD if glasses == "round" else MAT_SHOE
	var ey := 0.118
	var lw := 0.021 if glasses != "shades" else 0.024
	var lh := 0.016 if glasses != "shades" else 0.018
	for side in [-1.0, 1.0]:
		var cx: float = side * 0.033
		var c := at + StandInFace.on_head(cx, ey, 0.013)
		var loop := []
		for k in 21:
			var a := TAU * k / 20.0
			var ox := cos(a) * lw
			var oy := sin(a) * lh
			if glasses == "square":
				ox = clampf(cos(a) * lw * 1.35, -lw, lw)
				oy = clampf(sin(a) * lh * 1.35, -lh, lh)
			loop.append(c + Vector3(ox, oy, 0.002 * absf(cos(a))))
		_tube(loop, 0.0016, frame, mat, w, Vector3(0, 0, -1))
		if glasses == "shades":
			var lens := [_ring(c + Vector3(0, 0, -0.0005), lw * 0.96, 0.0005, 0.0005, Color(0.05, 0.06, 0.07), MAT_HARD, w),
				_ring(c + Vector3(0, 0, 0.0005), lw * 0.96, 0.0005, 0.0005, Color(0.05, 0.06, 0.07), MAT_HARD, w)]
			lens[0].rx = lw * 0.96
			for l in lens:
				l.rf = lh * 0.96
				l.rb = lh * 0.96
			_loft(lens, Vector3(0, 1, 0), 12, true, true, Vector3(0, 0, 1))
		# The arm: from the outer edge of the frame back over the ear.
		var hinge: Vector3 = c + Vector3(side * lw, 0.004, 0.0)
		var ear := at + Vector3(side * (HEAD_R.x + 0.004), ey + 0.006, HEAD_C.z + 0.01)
		_tube([hinge, hinge.lerp(ear, 0.5) + Vector3(side * 0.006, 0, 0), ear], 0.0014, frame, mat, w, Vector3(0, 1, 0))
	var bl := at + StandInFace.on_head(-0.012, ey + 0.004, 0.015)
	var br := at + StandInFace.on_head(0.012, ey + 0.004, 0.015)
	_tube([bl, (bl + br) * 0.5 + Vector3(0, 0.003, -0.002), br], 0.0014, frame, mat, w, Vector3(0, 0, -1))


## Accessories: a watch on the left wrist, a thin chain over the top, or small hoops in the ears.
func _accessory() -> void:
	match accessory:
		"watch":
			var x: float = (rest["shoulder_l"] as Vector3).x * (1.0 + (width - 1.0) * 0.8)
			var k := 0.9 if figure == "two" else 1.0
			var rs := k * (1.0 if style == "tee" and outer == "none" else 1.0)
			var band := [_ring(Vector3(x, 0.968, 0), 0.037 * rs, 0.040 * rs, 0.037 * rs, Color("1c1c1e"), MAT_HARD,
				_blend("elbow_l", "elbow_l", 0.0)),
				_ring(Vector3(x, 0.952, 0), 0.037 * rs, 0.040 * rs, 0.037 * rs, Color("1c1c1e"), MAT_HARD,
				_blend("elbow_l", "elbow_l", 0.0))]
			for b in band:
				b.col_f = Color("c9ccd1")   # the steel face
				b.col_f_cut = 0.75
			_loft(band, Vector3(0, 0, -1), _q(12), true, true)
		"chain":
			var path := []
			for k in 13:
				var a := lerpf(-1.15, 1.15, k / 12.0)
				var x := sin(a) * 0.075 * width
				var y := 1.5 - 0.075 * cos(a)
				path.append(Vector3(x, y, -torso_front(y, x) - 0.004))
			_tube(path, 0.0022, Color("c9a24a"), MAT_HARD, _blend("torso", "torso", 0.0), Vector3(0, 0, -1))
		"earrings":
			var at: Vector3 = head_at()
			var w := _blend("head", "head", 0.0)
			for side in [-1.0, 1.0]:
				var ex: float = side * (HEAD_R.x * 0.93 * (1.0 + 0.06 * _f("face_width")) + 0.006)
				var hoop := []
				for k in 13:
					var a := TAU * k / 12.0
					hoop.append(at + Vector3(ex, 0.064 + 0.007 * sin(a), 0.012 + 0.007 * cos(a)))
				_tube(hoop, 0.0011, Color("d4b25a"), MAT_HARD, w, Vector3(side, 0, 0))


# ---------------------------------------------------------------- building blocks

## A cross-section ring: centre, half width (side), front and back depth, colour, material, bone weights.
func _ring(c: Vector3, rx: float, rf: float, rb: float, col: Color, mat: float, w: Array) -> Dictionary:
	return {"c": c, "rx": rx, "rf": rf, "rb": rb, "col": col, "mat": mat, "w": w}


## A ring between two of `rings` at height y (they must be sorted by height), recoloured, optionally fattened.
func _lerp_ring(rings: Array, y: float, col: Color, mat: float, grow := 1.0) -> Dictionary:
	for i in rings.size() - 1:
		var a: Dictionary = rings[i]
		var b: Dictionary = rings[i + 1]
		if a.c.y <= y and b.c.y >= y:
			var t := inverse_lerp(a.c.y, b.c.y, y)
			var w: Array = a.w if t < 0.5 else b.w
			return _ring(a.c.lerp(b.c, t), lerpf(a.rx, b.rx, t) * grow, lerpf(a.rf, b.rf, t) * grow,
				lerpf(a.rb, b.rb, t) * grow, col, mat, w)
	return rings[0]


## Weights: `t` of the way from bone a to bone b.
func _blend(a: String, b: String, t: float) -> Array:
	t = clampf(t, 0.0, 1.0)
	if a == b or t <= 0.0:
		return [PackedInt32Array([bone[a], 0, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0])]
	if t >= 1.0:
		return [PackedInt32Array([bone[b], 0, 0, 0]), PackedFloat32Array([1.0, 0.0, 0.0, 0.0])]
	return [PackedInt32Array([bone[a], bone[b], 0, 0]), PackedFloat32Array([1.0 - t, t, 0.0, 0.0])]


## Lofts rings along their centres. `front` is the direction the front depth (rf) points to; the side half
## width (rx) is across it. `axis_hint` is the loft direction when the rings aren't stacked vertically.
func _loft(rings: Array, front: Vector3, sides: int, cap_start: bool, cap_end: bool,
		_axis_hint := Vector3.ZERO) -> void:
	sides = _q(sides)
	var rows := []
	for i in rings.size():
		var r: Dictionary = rings[i]
		var prev: Dictionary = rings[maxi(i - 1, 0)]
		var next: Dictionary = rings[mini(i + 1, rings.size() - 1)]
		var t: Vector3 = (next.c - prev.c)
		if t.length() < 0.0001:
			t = _axis_hint if _axis_hint != Vector3.ZERO else Vector3.UP
		t = t.normalized()
		var f := (front - t * front.dot(t)).normalized()
		var sd := t.cross(f).normalized()
		var pts := PackedVector3Array()
		var cols := PackedColorArray()
		for j in sides:
			var a := TAU * float(j) / sides
			var ca := cos(a)
			var depth: float = r.rf if ca > 0.0 else r.rb
			pts.append(r.c + sd * sin(a) * r.rx + f * ca * depth)
			var col: Color = r.get("col_b", r.col) if ca < -0.45 else r.col
			if r.has("col_f") and ca > r.get("col_f_cut", 0.985 if style == "jacket" else 0.55):
				col = r.col_f
			cols.append(col)
		rows.append({"pts": pts, "cols": cols, "c": r.c, "mat": r.mat, "w": r.w})
	var first: Dictionary = rings[0]
	var last: Dictionary = rings[rings.size() - 1]
	_grid(rows, true, cap_start, cap_end, first.c, last.c)


## Emits a grid of rows (each a ring or an open strip of points) as smooth-shaded, indexed triangles, with caps
## closing the first and last ring at the given tips. Normals come from the grid's neighbours and face away from
## the row centre. Two-sided sheets (long hair) get a second, flipped copy.
func _grid(rows: Array, wrap: bool, cap_first: bool, cap_last: bool, first_tip: Vector3, last_tip: Vector3,
		two_sided := false) -> void:
	var n_rows := rows.size()
	var n_cols: int = (rows[0].pts as PackedVector3Array).size()
	var ids := []        # per row: PackedInt32Array of vertex ids
	var back_ids := []
	for i in n_rows:
		var row: Dictionary = rows[i]
		var pts: PackedVector3Array = row.pts
		var up: PackedVector3Array = rows[mini(i + 1, n_rows - 1)].pts
		var dn: PackedVector3Array = rows[maxi(i - 1, 0)].pts
		var cols: PackedColorArray = row.cols
		var c: Vector3 = row.c
		var w: Array = row.w
		var mat: float = row.mat
		var r_ids := PackedInt32Array()
		var b_ids := PackedInt32Array()
		for j in n_cols:
			var jl := (j - 1 + n_cols) % n_cols if wrap else maxi(j - 1, 0)
			var jr := (j + 1) % n_cols if wrap else mini(j + 1, n_cols - 1)
			var nrm := (pts[jr] - pts[jl]).cross(up[j] - dn[j])
			var outward := pts[j] - c
			if nrm.length_squared() < 1e-14:
				nrm = outward
			nrm = nrm.normalized()
			if nrm.dot(outward) < 0.0:
				nrm = -nrm
			r_ids.append(out.add(pts[j], nrm, cols[j], mat, w))
			if two_sided:
				b_ids.append(out.add(pts[j], -nrm, cols[j], mat, w))
		ids.append(r_ids)
		back_ids.append(b_ids)
	var last_col := n_cols if wrap else n_cols - 1
	for i in n_rows - 1:
		var a_row: PackedInt32Array = ids[i]
		var b_row: PackedInt32Array = ids[i + 1]
		for j in last_col:
			var j2 := (j + 1) % n_cols
			out.quad(a_row[j], a_row[j2], b_row[j2], b_row[j])
			if two_sided:
				var ba: PackedInt32Array = back_ids[i]
				var bb: PackedInt32Array = back_ids[i + 1]
				out.quad(ba[j], ba[j2], bb[j2], bb[j])
	if cap_first:
		_cap(rows[0], ids[0], first_tip, wrap)
	if cap_last:
		_cap(rows[n_rows - 1], ids[n_rows - 1], last_tip, wrap)


func _cap(row: Dictionary, ring: PackedInt32Array, tip: Vector3, wrap: bool) -> void:
	var pts: PackedVector3Array = row.pts
	var centre := Vector3.ZERO
	for p in pts:
		centre += p
	centre /= pts.size()
	var axis := tip - centre
	var nrm := axis.normalized() if axis.length() > 0.0001 else (centre - (row.c as Vector3)).normalized()
	var t := out.add(tip, nrm, (row.cols as PackedColorArray)[0], row.mat, row.w)
	var n := ring.size()
	var last := n if wrap else n - 1
	for j in last:
		out.tri(ring[j], ring[(j + 1) % n], t)


## Indexed mesh arrays with the skinning and material channels the body uses. Triangles are wound so their
## front faces outwards (Godot: clockwise seen from the front), judged by the vertex normals.
class Out:
	var detail := 0.0                ## AVA-004 skin detail bits, carried in UV.y for the shader
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var idx := PackedInt32Array()

	func add(p: Vector3, nrm: Vector3, col: Color, mat: float, weights: Array) -> int:
		v.append(p)
		n.append(nrm)
		c.append(col)
		uv.append(Vector2(mat, detail))
		uv2.append(Vector2(p.x + p.z, p.y))
		b.append_array(weights[0])
		w.append_array(weights[1])
		return v.size() - 1

	func tri(i0: int, i1: int, i2: int) -> void:
		var hint := n[i0] + n[i1] + n[i2]
		if (v[i1] - v[i0]).cross(v[i2] - v[i0]).dot(hint) > 0.0:
			idx.append_array([i0, i2, i1])
		else:
			idx.append_array([i0, i1, i2])

	func quad(i0: int, i1: int, i2: int, i3: int) -> void:
		tri(i0, i1, i2)
		tri(i0, i2, i3)

	## Appends a primitive mesh's own (already outward-wound) triangles, moved and scaled, on one bone.
	func primitive(arrays: Array, at: Vector3, scale_by: Vector3, col: Color, mat: float, weights: Array) -> void:
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var base := v.size()
		for k in verts.size():
			add(at + verts[k] * scale_by, (normals[k] / scale_by).normalized(), col, mat, weights)
		var src: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for k in src:
			idx.append(base + k)

	func arrays() -> Array:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_BONES] = b
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_INDEX] = idx
		return a
