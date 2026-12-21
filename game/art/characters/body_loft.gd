class_name BodyLoft
extends RefCounted
## The shaped body for StandInHuman (SYS-W15 v1, D-1191): one continuous skin of lofted rings instead of capsules
## stuck together. Each ring is an ellipse with real body measurements (thigh, knee, calf bulge, ankle, waist,
## chest, deltoid, forearm, wrist), and rings near a joint are weighted to both bones, so knees and elbows bend
## smoothly with no gaps. Clothes are the same rings in the clothes' colour, with a hem or cuff step where they end
## (the jacket over the trousers, the sleeve at the wrist, the trousers at the shoe). Hands and shoes are shaped
## too. Rest pose: feet at the origin, facing −Z, arms down. All in code; no files, no extra draw calls (the rings
## go into the body surface the old parts used).

const SIDES := 14                ## points around each ring
const HEAD_DROP := 0.035         ## D-1461: the head sits 3.5 cm lower than it did (the crown was at 1.86 m on a 1.78 m body)
const HEAD_Y := 1.65 - HEAD_DROP ## the head bone's rest height (hips 0.95 + neck 0.6 + head 0.065)
const HEAD_SIDES := 64           ## the head's rings: seen up close, and carrying the face's relief (D-1248)
## What each surface is, carried in the vertex colour's alpha so skin, cloth, shoes and hair shade differently in
## ONE draw call (PEOPLE shader in StandInHuman): 1.0 plain part (gun, mask…), 0.8 skin, 0.6 top, 0.4 bottom,
## 0.2 shoe, 0.0 hair.
const KIND := {"plain": 1.0, "skin": 0.8, "top": 0.6, "trim": 0.6, "bottom": 0.4, "shoe": 0.2, "sole": 0.2, "hair": 0.0}
## Garment cuts for the top (AVA-007, D-1194): a jacket (long sleeves, hem at the waist), a tee (short sleeves, bare
## forearms), a hoodie (long sleeves, the hood bunched behind the neck), a kurta (long sleeves, down to the knees,
## open at the sides so the legs move freely). Looks only: hitboxes never change.
const CUTS := ["jacket", "tee", "hoodie", "kurta"]

## A ring: [centre at rest, half-width (X), half-depth (Z), colour key, {bone: weight}].
## Colour keys: "skin", "top" (jacket), "trim" (its cuffs, a shade darker), "bottom" (trousers), "shoe".


static func torso(w: float) -> Array:
	# Bottom of the hips up to the shoulders, then the neck. Depth is front-to-back.
	return [
		# The hips carry their depth at the back (the seat), so the front stays behind the thighs: centred, it bulged
		# forward between the legs like a pouch (D-1288).
		# D-1300: the crotch sits higher and further back, so its front curves under between the thighs instead of
		# hanging in front of them; the hips are widest at the hip joint (0.9 m), wide enough to cover the thighs' tops.
		# D-1519: the seat's underside slopes down into the thighs at the back (it ended in a sharp rounded edge
		# that read, from behind, as a separate block)
		[Vector3(0, 0.815, 0.026), 0.05 * w, 0.046 * w, "bottom", {"hips": 1.0}],    # the crotch, tucked between the thighs
		[Vector3(0, 0.845, 0.018), 0.112 * w, 0.088 * w, "bottom", {"hips": 1.0}],
		# D-1528: deeper in front (the seat stays put), so the thighs' tops no longer stand out past the hips at the front
		# and draw a briefs-like V of ridges from the waist down to the crotch
		[Vector3(0, 0.90, 0.001), 0.172 * w, 0.118 * w, "bottom", {"hips": 1.0}],
		[Vector3(0, 0.97, -0.002), 0.166 * w, 0.114 * w, "bottom", {"hips": 1.0}],
		[Vector3(0, 1.02, 0.0), 0.150 * w, 0.100 * w, "bottom", {"hips": 0.6, "torso": 0.4}],
		# the jacket's hem: a step out over the trousers
		[Vector3(0, 1.00, 0.0), 0.158 * w, 0.108 * w, "top", {"hips": 0.6, "torso": 0.4}],
		[Vector3(0, 1.08, 0.0), 0.150 * w, 0.104 * w, "top", {"hips": 0.3, "torso": 0.7}],
		[Vector3(0, 1.17, -0.004), 0.152 * w, 0.106 * w, "top", {"torso": 1.0}],
		[Vector3(0, 1.28, -0.010), 0.166 * w, 0.116 * w, "top", {"torso": 1.0}],
		[Vector3(0, 1.38, -0.008), 0.178 * w, 0.118 * w, "top", {"torso": 1.0}],
		[Vector3(0, 1.44, 0.000), 0.182 * w, 0.104 * w, "top", {"torso": 1.0}],
		# D-1535: the trapezius slopes about 20 degrees from the neck to the shoulder point (it ran nearly level, so the
		# shoulders looked square, like a coat on a hanger)
		[Vector3(0, 1.466, 0.004), 0.154 * w, 0.094 * w, "top", {"torso": 1.0}],    # the trapezius slopes from the
		[Vector3(0, 1.494, 0.006), 0.110 * w, 0.082 * w, "top", {"torso": 1.0}],    # shoulders up to the neck
		# the collar, then the neck
		[Vector3(0, 1.54, 0.008), 0.072, 0.070, "top", {"torso": 0.7, "neck": 0.3}],
		[Vector3(0, 1.54, 0.008), 0.062, 0.062, "skin", {"torso": 0.6, "neck": 0.4}],
		[Vector3(0, 1.60 - HEAD_DROP * 0.7, 0.006), 0.058, 0.059, "skin", {"neck": 1.0}],                # a neck as thick as a real
		[Vector3(0, 1.66 - HEAD_DROP, 0.000), 0.057, 0.059, "skin", {"neck": 0.4, "head": 0.6}],   # one (38 cm round)
	]


## One leg, `s` = −1 left, +1 right. Top joins inside the hips; ends at the ankle, into the shoe.
static func leg(s: float, w: float) -> Array:
	var x := 0.095 * s
	var hip := "hip_" + ("l" if s < 0 else "r")
	var knee := "knee_" + ("l" if s < 0 else "r")
	var ankle := "ankle_" + ("l" if s < 0 else "r")
	return [
		# the thigh starts inside the hips (its top used to stand out past them as a ledge, D-1300)
		[Vector3(x * 0.8, 0.96, 0.0), 0.072 * w, 0.08 * w, "bottom", {"hips": 0.5, hip: 0.5}],
		[Vector3(x * 0.92, 0.90, 0.006), 0.084 * w, 0.098 * w, "bottom", {"hips": 0.3, hip: 0.7}],   # D-1519: fuller behind
		[Vector3(x, 0.84, 0.004), 0.084 * w, 0.094 * w, "bottom", {hip: 1.0}],
		[Vector3(x, 0.72, -0.004), 0.072 * w, 0.078 * w, "bottom", {hip: 1.0}],
		[Vector3(x, 0.58, -0.004), 0.060 * w, 0.064 * w, "bottom", {hip: 0.85, knee: 0.15}],
		[Vector3(x, 0.48, -0.006), 0.054 * w, 0.058 * w, "bottom", {hip: 0.5, knee: 0.5}],
		[Vector3(x, 0.40, 0.004), 0.054 * w, 0.060 * w, "bottom", {hip: 0.15, knee: 0.85}],
		[Vector3(x, 0.31, 0.012), 0.056 * w, 0.064 * w, "bottom", {knee: 1.0}],   # calf, fuller at the back
		[Vector3(x, 0.19, 0.006), 0.045 * w, 0.048 * w, "bottom", {knee: 1.0}],
		[Vector3(x, 0.10, 0.004), 0.044 * w, 0.046 * w, "bottom", {knee: 0.7, ankle: 0.3}],    # trouser hem, over the shoe
		[Vector3(x, 0.10, 0.004), 0.034, 0.036, "shoe", {knee: 0.4, ankle: 0.6}],
		[Vector3(x, 0.07, 0.004), 0.036, 0.040, "shoe", {ankle: 1.0}],
	]


## Shoe styles (AVA-007, D-1200): a trainer, a chunky boot with a heel, a slim low loafer.
const SHOE_STYLES := ["trainer", "boot", "loafer"]


## One shoe, lofted heel to toe (rings face along −Z). Weighted to the ankle (D-1264).
static func shoe(s: float, style := "trainer") -> Array:
	var x := 0.095 * s
	var ankle := "ankle_" + ("l" if s < 0 else "r")   # the foot rolls on the ankle (D-1264)
	if style == "boot":   # taller at the ankle, a rounder, higher toe box, a little wider all over
		return [
			[Vector3(x, 0.085, 0.050), 0.034, 0.036, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.070, 0.048), 0.046, 0.052, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.060, -0.020), 0.050, 0.052, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.052, -0.100), 0.052, 0.046, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.046, -0.165), 0.048, 0.038, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.040, -0.205), 0.032, 0.026, "shoe", {ankle: 1.0}],
		]
	if style == "loafer":   # low and slim, the foot's top shows the trouser hem
		return [
			[Vector3(x, 0.042, 0.055), 0.028, 0.030, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.040, 0.040), 0.038, 0.040, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.036, -0.020), 0.042, 0.036, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.032, -0.100), 0.044, 0.032, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.028, -0.165), 0.038, 0.025, "shoe", {ankle: 1.0}],
			[Vector3(x, 0.024, -0.200), 0.024, 0.018, "shoe", {ankle: 1.0}],
		]
	return [
		[Vector3(x, 0.050, 0.055), 0.030, 0.035, "shoe", {ankle: 1.0}],
		[Vector3(x, 0.050, 0.040), 0.040, 0.050, "shoe", {ankle: 1.0}],
		[Vector3(x, 0.045, -0.020), 0.045, 0.045, "shoe", {ankle: 1.0}],
		[Vector3(x, 0.040, -0.100), 0.048, 0.040, "shoe", {ankle: 1.0}],
		[Vector3(x, 0.035, -0.160), 0.044, 0.032, "shoe", {ankle: 1.0}],
		[Vector3(x, 0.030, -0.195), 0.030, 0.024, "shoe", {ankle: 1.0}],
	]


## One arm from the shoulder to the fingertips; the sleeve ends in a cuff at the wrist.
static func arm(s: float, w: float) -> Array:
	var x := 0.2 * s
	var sh := "shoulder_" + ("l" if s < 0 else "r")
	var el := "elbow_" + ("l" if s < 0 else "r")
	return [
		# the top of the shoulder, domed into the torso (the sleeve began with a flat lid, which read as boxy)
		# The cap sits on the shoulder point (about 1.46 m on a 1.78 m person) and starts inside the torso, so the
		# trapezius slopes down over it; it used to start 5 cm higher and read as padded shoulders (D-1288).
		# D-1521: the cap starts inside the torso, below its top, so its lid is hidden (it stood 7 mm proud and showed
		# as a lighter flat oval on each shoulder, like a pauldron)
		# D-1535: the cap's outline rounds over like a quarter circle from the trapezius to the deltoid (it ran flat
		# out to the shoulder's edge and dropped straight down, a right-angled corner like a coat hanger)
		[Vector3(x * 0.75, 1.458, 0.0), 0.022 * w, 0.030 * w, "top", {"torso": 0.75, sh: 0.25}],
		[Vector3(x * 0.825, 1.451, 0.0), 0.036 * w, 0.044 * w, "top", {"torso": 0.65, sh: 0.35}],
		[Vector3(x * 0.89, 1.44, 0.0), 0.048 * w, 0.055 * w, "top", {"torso": 0.5, sh: 0.5}],
		[Vector3(x * 0.94, 1.425, 0.0), 0.054 * w, 0.059 * w, "top", {"torso": 0.3, sh: 0.7}],
		# D-1439: the arm to real girths (upper arm in a sleeve ~11 cm across, forearm ~9 cm, the biceps a little
		# fuller in front, the forearm's muscle belly just below the elbow); they read as sticks before.
		[Vector3(x * 0.965, 1.405, 0.0), 0.056 * w, 0.060 * w, "top", {"torso": 0.15, sh: 0.85}],    # deltoid
		[Vector3(x, 1.36, -0.002), 0.054 * w, 0.058 * w, "top", {sh: 1.0}],
		[Vector3(x, 1.29, -0.004), 0.052 * w, 0.056 * w, "top", {sh: 0.95, el: 0.05}],       # biceps
		[Vector3(x, 1.235, -0.002), 0.049 * w, 0.051 * w, "top", {sh: 0.8, el: 0.2}],
		[Vector3(x, 1.18, 0.0), 0.046 * w, 0.048 * w, "top", {sh: 0.5, el: 0.5}],          # elbow
		[Vector3(x, 1.12, -0.004), 0.049 * w, 0.048 * w, "top", {sh: 0.15, el: 0.85}],     # forearm's belly
		[Vector3(x, 1.06, -0.004), 0.045 * w, 0.043 * w, "top", {el: 1.0}],
		[Vector3(x, 1.01, -0.004), 0.041 * w, 0.039 * w, "top", {el: 1.0}],
		[Vector3(x, 0.985, -0.004), 0.040 * w, 0.038 * w, "top", {el: 1.0}],
		# the cuff: a band in the trim colour, a little proud of the sleeve, gathered at the wrist
		[Vector3(x, 0.985, -0.004), 0.0422 * w, 0.0402 * w, "trim", {el: 1.0}],
		[Vector3(x, 0.95, -0.004), 0.0405 * w, 0.0385 * w, "trim", {el: 1.0}],
		[Vector3(x, 0.94, -0.004), 0.038 * w, 0.036 * w, "trim", {el: 1.0}],
		# The hand hangs palm in, towards the thigh (and so grips a raised gun the right way): wide front to back.
		[Vector3(x, 0.94, -0.004), 0.021, 0.025, "skin", {el: 1.0}],                       # wrist
		[Vector3(x, 0.91, -0.006), 0.018, 0.027, "skin", {el: 1.0}],
		[Vector3(x, 0.86, -0.008), 0.0165, 0.040, "skin", {el: 1.0}],                      # palm, flat
		[Vector3(x, 0.822, -0.010), 0.0122, 0.037, "skin", {el: 1.0}],                     # knuckles
		[Vector3(x, 0.808, -0.010), 0.009, 0.028, "skin", {el: 1.0}],                      # closed under the fingers
	]


## The four fingers of one hand: [rings] each, from the knuckle to the tip, curling towards the palm. Index at the front.
static func fingers(s: float) -> Array:
	var x := 0.2 * s
	var el := "elbow_" + ("l" if s < 0 else "r")
	var out := []
	# [offset front to back (index at the front, by the thumb), tip height, width, curl towards the palm]
	# A relaxed hand (D-1251): the fingers curl in toward the palm, the little finger most, and are a touch slimmer so
	# they read as four (at 9 mm they overlapped and looked fused). Each has its knuckle and middle joint a little
	# fuller than the bone between.
	# D-1494: a touch fuller and closer, so a relaxed hand's fingers lie against each other instead of reading as
	# separate prongs, and the tips round off instead of tapering to points.
	for f: Array in [[-0.0242, 0.741, 0.0091, 0.017], [-0.0080, 0.731, 0.0094, 0.021], [0.0080, 0.737, 0.0091, 0.024],
			[0.0232, 0.754, 0.0080, 0.025]]:
		var fz := -0.010 + float(f[0])
		var tip := float(f[1])
		var r := float(f[2])
		var curl := float(f[3]) * -s          # the palm faces the body's middle
		# D-1530: the knuckles lie on an arc (the middle finger's lowest) and stand out on the back of the hand, and
		# each finger starts inside the palm: they began level with its closed end, which drew a straight cut across
		# the hand where the fingers came out.
		var top := 0.812 + absf(float(f[0]) + 0.004) * 0.14
		var span := top - tip
		out.append([
			[Vector3(x - s * 0.002, top + 0.016, fz), r * 0.8, r * 0.9, "skin", {el: 1.0}],                   # inside the palm
			[Vector3(x + s * 0.0035, top, fz), r * 1.02, r * 1.04, "skin", {el: 1.0}],                       # knuckle
			[Vector3(x + curl * 0.06, top - span * 0.2, fz), r * 0.8, r * 0.88, "skin", {el: 1.0}],
			[Vector3(x + curl * 0.2, top - span * 0.42, fz), r * 0.84, r * 0.92, "skin", {el: 1.0}],         # middle joint
			[Vector3(x + curl * 0.42, top - span * 0.62, fz), r * 0.72, r * 0.8, "skin", {el: 1.0}],
			[Vector3(x + curl * 0.62, top - span * 0.78, fz), r * 0.7, r * 0.78, "skin", {el: 1.0}],         # end joint
			[Vector3(x + curl * 0.85, tip + 0.005, fz), r * 0.66, r * 0.72, "skin", {el: 1.0}],              # fingertip
			[Vector3(x + curl * 0.95, tip + 0.0015, fz), r * 0.5, r * 0.55, "skin", {el: 1.0}],
			[Vector3(x + curl, tip, fz), r * 0.27, r * 0.29, "skin", {el: 1.0}],
		])
	return out


## Where each fingernail sits on one hand (D-1251): [centre, half sizes] on the back of each fingertip, in the
## body's rest frame.
static func nails(s: float) -> Array:
	var out := []
	for f: Array in fingers(s):
		var tip: Array = f[f.size() - 3]   # the fingertip ring (D-1494 added one before the point)
		var c: Vector3 = tip[0]
		out.append([c + Vector3(s * float(tip[1]) * 0.78, 0.0035, 0), Vector3(0.0016, 0.0062, float(tip[2]) * 0.78)])
	return out


## A thumb: from the front edge of the palm, angled forward and in, towards the palm.
static func thumb(s: float) -> Array:
	var x := 0.2 * s
	var el := "elbow_" + ("l" if s < 0 else "r")
	return [
		# D-1301: the ball of the thumb is a real muscle pad on the palm side, starting inside the palm near the wrist
		[Vector3(x - 0.001 * s, 0.912, -0.016), 0.010, 0.011, "skin", {el: 1.0}],
		[Vector3(x - 0.004 * s, 0.892, -0.027), 0.0145, 0.0158, "skin", {el: 1.0}],         # the ball of the thumb
		# D-1494: the rest of the thumb stands clear in front of the index finger, as a relaxed thumb does (lying
		# along the palm's edge it read as a ridge down the hand), and ends in a rounded tip.
		[Vector3(x - 0.008 * s, 0.872, -0.040), 0.0118, 0.0124, "skin", {el: 1.0}],
		# D-1531: a knuckle, a slimmer joint, then the broad, flattened pad of the last segment bending in toward the
		# palm (it was one even taper, a sausage)
		[Vector3(x - 0.011 * s, 0.856, -0.049), 0.0104, 0.0108, "skin", {el: 1.0}],         # thumb knuckle
		[Vector3(x - 0.015 * s, 0.84, -0.055), 0.0084, 0.0088, "skin", {el: 1.0}],
		[Vector3(x - 0.018 * s, 0.83, -0.058), 0.0082, 0.0086, "skin", {el: 1.0}],          # the last joint
		[Vector3(x - 0.022 * s, 0.817, -0.06), 0.0078, 0.0092, "skin", {el: 1.0}],          # the pad, broad and flat
		[Vector3(x - 0.024 * s, 0.808, -0.06), 0.0058, 0.0068, "skin", {el: 1.0}],
		[Vector3(x - 0.025 * s, 0.804, -0.06), 0.0026, 0.003, "skin", {el: 1.0}],
	]


## All the body's lofts: [rings, axis]. The axis is the direction the rings run along (it fixes their plane).
static func all(w: float, cut := "jacket", shoe_style := "trainer") -> Array:
	var out := [[torso(w), Vector3.UP]]
	for s in [-1.0, 1.0]:
		out.append([leg(s, w), Vector3.DOWN])
		out.append([toe(shoe(s, shoe_style)), Vector3.FORWARD])
		out.append([toe(sole(s, shoe_style)), Vector3.FORWARD])
		var a := arm(s, w)
		if cut == "tee":
			a = bare_below(a, 1.30, 0.9)
		out.append([a, Vector3.DOWN])
		out.append([thumb(s), Vector3.DOWN])
		for f: Array in fingers(s):
			out.append([f, Vector3.DOWN])
	match cut:
		"hoodie":
			out.append([hood(w), Vector3.UP])
		"kurta":
			out.append([kurta(w), Vector3.DOWN])
	if cut == "jacket" or cut == "kurta":
		out[0][0] = stand_collar(out[0][0], 0.055 if cut == "jacket" else 0.032)   # a jacket's collar, a kurta's mandarin
	out.append([head(), Vector3.UP, HEAD_SIDES])
	return out   # the nose is its own patch of skin over the face now (StandInFace.nose_mesh, D-1259)


## A standing collar: the flat collar ring at the neck becomes a band `h` metres tall round the neck, in the trim
## colour, a little narrower at the top where it hugs the neck.
static func stand_collar(rings: Array, h: float) -> Array:
	var out: Array = []
	for r: Array in rings:
		var c: Vector3 = r[0]
		if is_equal_approx(c.y, 1.54) and r[3] == "top":
			var base := Vector3(c.x, 1.53, c.z)
			var top := Vector3(c.x, 1.53 + h, c.z)
			out.append([base, 0.076, 0.074, "top", r[4]])
			out.append([base, 0.0775, 0.0755, "trim", r[4]])
			out.append([top, 0.068, 0.068, "trim", {"torso": 0.4, "neck": 0.6}])
			out.append([top, 0.0555, 0.0585, "skin", {"torso": 0.3, "neck": 0.7}])
		elif is_equal_approx(c.y, 1.54) and r[3] == "skin":
			continue   # the neck comes out of the collar's top instead
		elif r[3] == "skin" and c.y < 1.53 + h + 0.005:
			continue   # inside the collar
		else:
			out.append(r)
	return out


## The head as one smooth skin, from under the jaw to the crown. Above the mouth it is exactly the old head
## ellipsoid (StandInFace.HEAD_C / HEAD_R on the head bone), so the face, hair, hats and glasses still sit on it;
## below, a jaw line about as wide as the cheeks and a chin just behind the lips (an ellipsoid alone narrowed to a
## point there, which made every neck look long). Finer rings than the body: it is seen close up.
static func head() -> Array:
	var c := Vector3(0, HEAD_Y, 0) + StandInFace.HEAD_C
	var r := StandInFace.HEAD_R
	var out := [
		[Vector3(0, 1.632 - HEAD_DROP, -0.030), 0.030, 0.038, "skin", {"head": 1.0}],    # under the chin, closed inside the neck
		[Vector3(0, 1.640 - HEAD_DROP, -0.0125), 0.05, 0.0675, "skin", {"head": 1.0}],  # under the jaw
		[Vector3(0, 1.652 - HEAD_DROP, -0.014), 0.058, 0.074, "skin", {"head": 1.0}],    # the jaw line
		[Vector3(0, 1.668 - HEAD_DROP, -0.011), 0.066, 0.079, "skin", {"head": 1.0}],    # chin
	]
	for y: float in [1.68, 1.69, 1.7, 1.71, 1.72, 1.73, 1.74, 1.75, 1.76, 1.77, 1.78, 1.79, 1.8, 1.81, 1.82, 1.84, 1.855, 1.8625]:
		y -= HEAD_DROP
		var v := (y - c.y) / r.y
		var f := sqrt(maxf(0.0, 1.0 - v * v))
		out.append([Vector3(0, y, c.z), r.x * f, r.z * f, "skin", {"head": 1.0}])
	return out


## Short sleeves: the "top" rings below `y` become bare arm (a little thinner than the sleeve), with a hem step
## where the sleeve ends.
static func bare_below(rings: Array, y: float, thin: float) -> Array:
	var out: Array = []
	var hemmed := false
	for r: Array in rings:
		var c: Vector3 = r[0]
		if (r[3] == "top" or r[3] == "trim") and c.y < y:
			if not hemmed:
				hemmed = true
				var last: Array = out[-1]
				out.append([Vector3(c.x, y, c.z), float(last[1]) * 1.04, float(last[2]) * 1.04, "top", last[4]])   # the hem
				out.append([Vector3(c.x, y, c.z), float(last[1]) * thin, float(last[2]) * thin, "skin", last[4]])
			out.append([c, float(r[1]) * thin, float(r[2]) * thin, "skin", r[4]])
		elif r[3] == "skin" and hemmed and out[-1][3] == "skin" and is_equal_approx(c.y, (out[-1][0] as Vector3).y):
			continue   # the old cuff/wrist pair: the arm is already bare
		else:
			out.append(r)
	return out


## The hood of a hoodie, bunched behind and round the neck.
static func hood(w: float) -> Array:
	return [
		[Vector3(0, 1.47, 0.020), 0.120 * w, 0.090 * w, "top", {"torso": 1.0}],
		[Vector3(0, 1.52, 0.030), 0.105, 0.095, "top", {"torso": 0.8, "neck": 0.2}],
		[Vector3(0, 1.57, 0.050), 0.085, 0.080, "top", {"torso": 0.5, "neck": 0.5}],
		[Vector3(0, 1.59, 0.070), 0.050, 0.045, "top", {"torso": 0.4, "neck": 0.6}],
	]


## The long body of a kurta below the waist, flaring a little to the knees; the lower part follows both thighs half
## each (real kurtas are slit at the sides, so a leg showing through when you walk is right).
static func kurta(w: float) -> Array:
	return [
		[Vector3(0, 1.03, 0.0), 0.156 * w, 0.106 * w, "top", {"hips": 0.6, "torso": 0.4}],
		[Vector3(0, 0.92, 0.0), 0.172 * w, 0.120 * w, "top", {"hips": 1.0}],
		[Vector3(0, 0.78, 0.0), 0.185 * w, 0.132 * w, "top", {"hips": 0.6, "hip_l": 0.2, "hip_r": 0.2}],
		[Vector3(0, 0.62, 0.0), 0.196 * w, 0.140 * w, "top", {"hips": 0.3, "hip_l": 0.35, "hip_r": 0.35}],
		[Vector3(0, 0.56, 0.0), 0.198 * w, 0.141 * w, "top", {"hips": 0.3, "hip_l": 0.35, "hip_r": 0.35}],
	]


## A thin, slightly wider sole under each shoe (lighter than the upper, like a trainer's).
## A rounded toe (D-1305): the last ring used to be capped flat, so every shoe and sole ended in a blunt, squared-off
## face. A smaller ring 1.2 cm further on, a little lower, closes it the way a toe box curves down to the sole.
static func toe(rings: Array) -> Array:
	var out := rings.duplicate()
	var last: Array = out[out.size() - 1]
	var c: Vector3 = last[0]
	var down := 0.004 if last[3] != "sole" else 0.0
	out.append([c + Vector3(0, -down, -0.012), float(last[1]) * 0.5, float(last[2]) * 0.55, last[3], last[4]])
	return out


static func sole(s: float, style := "trainer") -> Array:
	var x := 0.095 * s
	var ankle := "ankle_" + ("l" if s < 0 else "r")   # the foot rolls on the ankle (D-1264)
	var t := {"boot": 2.2, "loafer": 0.7}.get(style, 1.0) as float   # sole thickness: lug sole on boots, thin on loafers
	var rings := [
		[Vector3(x, 0.012, 0.060), 0.034, 0.012, "sole", {ankle: 1.0}],
		[Vector3(x, 0.012, 0.040), 0.046, 0.013, "sole", {ankle: 1.0}],
		[Vector3(x, 0.012, -0.100), 0.052, 0.013, "sole", {ankle: 1.0}],
		[Vector3(x, 0.014, -0.170), 0.046, 0.013, "sole", {ankle: 1.0}],
		[Vector3(x, 0.018, -0.205), 0.028, 0.012, "sole", {ankle: 1.0}],
	]
	for r: Array in rings:
		r[2] = float(r[2]) * t
		r[0] = Vector3((r[0] as Vector3).x, (r[0] as Vector3).y * t, (r[0] as Vector3).z)
	return rings


## Adds one loft's triangles (with end caps) to `st`. `bones` maps bone name → index, `colors` colour key → Color.
static func add(st: SurfaceTool, rings: Array, axis: Vector3, bones: Dictionary, colors: Dictionary, sides := SIDES,
		with_relief := false) -> void:
	var side := Vector3.RIGHT
	var front := axis.cross(side).normalized()
	if front.length() < 0.5:
		side = Vector3.UP
		front = axis.cross(side).normalized()
	var pts: Array = []      # per ring: [positions, normals]
	var vs: Array[float] = []   # distance along the loft (metres): the cloth pattern's v
	var u_len: Array[float] = []   # ring's distance round (metres): the cloth pattern's u
	for r in rings:
		vs.append((r[0] as Vector3).dot(axis))
		var ra := float(r[1])
		var rb := float(r[2])
		u_len.append(PI * (3.0 * (ra + rb) - sqrt((3.0 * ra + rb) * (ra + 3.0 * rb))))   # Ramanujan
		var p: Array[Vector3] = []
		var n: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			var c := cos(a)
			var sn := sin(a)
			p.append((r[0] as Vector3) + side * c * float(r[1]) + front * sn * float(r[2]))
			n.append((side * c / float(r[1]) + front * sn / float(r[2])).normalized())
		pts.append([p, n])
	if with_relief:
		_relief(pts, sides)
	# Tilt each normal to follow the surface along the loft (a shoulder's slope, the underside of the jaw), so the
	# light falls on slopes as it should. At a step (two rings at one height: a hem, a cuff) each side keeps its own.
	for i in rings.size():
		var at: float = vs[i]
		var prev := i - 1 if i > 0 and absf(vs[i - 1] - at) > 0.0005 else i
		var next := i + 1 if i < rings.size() - 1 and absf(vs[i + 1] - at) > 0.0005 else i
		if prev == next or with_relief:
			continue
		for k in sides:
			var t: Vector3 = (pts[next][0][k] as Vector3) - (pts[prev][0][k] as Vector3)
			if t.length() < 1e-6:
				continue
			t = t.normalized()
			var n0: Vector3 = pts[i][1][k]
			var n1 := n0 - t * n0.dot(t)
			if n1.length() > 0.2:
				pts[i][1][k] = n1.normalized()
	# Which way round the sides go depends on the loft's direction (up the torso, down the legs): decide it once from
	# the quad that shows it most clearly, so flat steps (a sleeve's cuff) wind the same way as their neighbours.
	var flip := false
	var best := 0.0
	for i in rings.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var p0: Vector3 = pts[i][0][k]
			var face := ((pts[i][0][k2] as Vector3) - p0).cross((pts[i + 1][0][k] as Vector3) - p0)
			var d := face.normalized().dot((pts[i][1][k] as Vector3) + (pts[i][1][k2] as Vector3)) if face.length() > 1e-9 else 0.0
			if absf(d) > best:
				best = absf(d)
				flip = d > 0.0
	for i in rings.size() - 1:
		var ra: Array = rings[i]
		var rb: Array = rings[i + 1]
		for k in sides:
			var k2 := (k + 1) % sides
			var ua := float(k) / sides
			var ub := float(k + 1) / sides
			var a0 := Vector2(ua * u_len[i], vs[i])
			var a1 := Vector2(ub * u_len[i], vs[i])
			var b0 := Vector2(ua * u_len[i + 1], vs[i + 1])
			var b1 := Vector2(ub * u_len[i + 1], vs[i + 1])
			var v00 := [pts[i][0][k], pts[i][1][k], ra, a0]
			var v01 := [pts[i][0][k2], pts[i][1][k2], ra, a1]
			var v10 := [pts[i + 1][0][k], pts[i + 1][1][k], rb, b0]
			var v11 := [pts[i + 1][0][k2], pts[i + 1][1][k2], rb, b1]
			for tri: Array in ([[v00, v10, v01], [v01, v10, v11]] if flip else [[v00, v01, v10], [v01, v11, v10]]):
				for v: Array in tri:
					_vert(st, v[0], v[1], v[2], bones, colors, v[3])
	# Caps: a fan at each end, facing out along the axis.
	for end in [0, rings.size() - 1]:
		var r: Array = rings[end]
		var out_n := -axis if end == 0 else axis
		var centre: Vector3 = r[0]
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Vector3 = pts[end][0][k]
			var b: Vector3 = pts[end][0][k2]
			_tri(st, [centre, out_n, r, Vector2.ZERO], [a, out_n, r, Vector2.ZERO], [b, out_n, r, Vector2.ZERO], bones, colors)


## The head loft takes on the face's relief (StandInFace.relief, D-1248): each point on the front of the head moves
## toward the front by the relief there (fading out round the sides), then the normals are worked out again from the
## moved points so the brow, sockets and cheekbones catch the light.
static func _relief(pts: Array, sides: int) -> void:
	for ring: Array in pts:
		for k in sides:
			var p: Vector3 = ring[0][k]
			var n: Vector3 = ring[1][k]
			var front := clampf(-n.z * 1.6, 0.0, 1.0)
			ring[0][k] = p + Vector3(0, 0, -StandInFace.relief(p.x, p.y - HEAD_Y) * front)
	for i in pts.size():
		var lo := maxi(i - 1, 0)
		var hi := mini(i + 1, pts.size() - 1)
		var fresh: Array[Vector3] = []
		for k in sides:
			var around: Vector3 = (pts[i][0][(k + 1) % sides] as Vector3) - (pts[i][0][(k + sides - 1) % sides] as Vector3)
			var along: Vector3 = (pts[hi][0][k] as Vector3) - (pts[lo][0][k] as Vector3)
			var n := around.cross(along)
			var old: Vector3 = pts[i][1][k]
			if n.length() < 1e-9:
				fresh.append(old)
				continue
			n = n.normalized()
			fresh.append(n if n.dot(old) >= 0.0 else -n)
		for k in sides:
			pts[i][1][k] = fresh[k]


## One triangle, wound so its front face looks out along the vertices' normals (Godot's front faces are clockwise).
## A fixed vertex order turned lofts that run up the body inside out: they still looked lit (the normals are set by
## hand) but the depth was the far wall's, so anything worn on the near side showed through the body.
static func _tri(st: SurfaceTool, a: Array, b: Array, c: Array, bones: Dictionary, colors: Dictionary) -> void:
	var pa: Vector3 = a[0]
	var face := ((b[0] as Vector3) - pa).cross((c[0] as Vector3) - pa)
	var out: Vector3 = (a[1] as Vector3) + (b[1] as Vector3) + (c[1] as Vector3)
	if face.dot(out) > 0.0:
		var t := b
		b = c
		c = t
	for v: Array in [a, b, c]:
		_vert(st, v[0], v[1], v[2], bones, colors, v[3])


## How creased the cloth is at a ring point (D-1266), carried in UV2.x for the PEOPLE shader: cloth bunches where it
## bends, so a ring shared between two bones (a joint) creases most when it is shared half and half. Where the creases
## fall round the joint follows the bend: behind the knee, inside the elbow, across the lap at the top of the thigh;
## all round at the trouser hem (the leg stacks on the shoe) and a little all round the waist. Skin, shoes and the
## shoulders' slope never crease.
static func crease(ring: Array, n: Vector3) -> float:
	if ring[3] not in ["top", "trim", "bottom"]:
		return 0.0
	var ws: Dictionary = ring[4]
	if ws.size() < 2:
		return 0.0
	var names: Array = ws.keys()
	var a: String = names[0]
	var b: String = names[1]
	var share := 4.0 * float(ws[a]) * float(ws[b])
	var pair := a + "+" + b
	if "knee" in pair and "ankle" in pair:
		return share * 0.9                                           # the hem stacking on the shoe
	if "knee" in pair:
		return share * (0.25 + 0.75 * clampf(n.z * 1.5, 0.0, 1.0))  # behind the knee (the front is -Z)
	if "elbow" in pair:
		return share * (0.25 + 0.75 * clampf(-n.z * 1.5, 0.0, 1.0)) # inside the elbow
	if "hip_" in pair:
		return share * 0.7 * (0.3 + 0.7 * clampf(-n.z * 1.5, 0.0, 1.0))   # the lap
	if "hips" in pair and "torso" in pair:
		return share * 0.45                                          # the waist
	return 0.0


static func _vert(st: SurfaceTool, p: Vector3, n: Vector3, ring: Array, bones: Dictionary, colors: Dictionary, uv := Vector2.ZERO) -> void:
	var ids := PackedInt32Array([0, 0, 0, 0])
	var ws := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	var i := 0
	var total := 0.0
	for b in (ring[4] as Dictionary):
		if i < 4:
			ids[i] = int(bones[b])
			ws[i] = float(ring[4][b])
			total += ws[i]
			i += 1
	for j in 4:
		ws[j] /= maxf(total, 0.0001)
	var c: Color = colors[ring[3]]
	c.a = KIND[ring[3]]
	st.set_color(c)
	st.set_uv(uv)
	st.set_uv2(Vector2(crease(ring, n), 0.0))
	st.set_normal(n)
	st.set_bones(ids)
	st.set_weights(ws)
	st.add_vertex(p)
