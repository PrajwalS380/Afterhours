class_name StandInFace
extends RefCounted
## The stand-in person's face (AVA-012, D-1067), built in code: eyes with irises, upper eyelids, eyebrows and a
## mouth, all on the head bone, with five blend shapes — smile, laugh, surprise, sad, wink — plus "blink" and
## "talk" (the jaw opening, driven by speech or face tracking in avatar video calls, PHN-005).
## It is its own small mesh so it can fade out with distance (faces aren't readable past ~18 m), keeping crowds
## cheap. Shapes are deliberately gentle: no shape goes far enough to look stretched or mocking (AC4).

const SHAPES := ["smile", "laugh", "surprise", "sad", "wink", "blink", "talk"]
## Expressions each emote shows (AC2: the Afterparty ids and the date/photo emotes). Anything else = neutral.
const EMOTE_FACE := {
	"laugh": "laugh", "wave": "smile", "gg": "smile", "clap": "smile", "fire": "surprise", "thanks": "smile",
	"salute": "smile", "nice_save": "surprise", "rematch": "smile", "toast": "laugh", "high_five": "laugh",
	"peace": "wink", "shrug": "sad", "hold_hands": "smile", "lean": "smile",
}
## On the Low tier only these are shown (AC3); the rest fall back to a smile or neutral.
const LOW_TIER := ["smile", "laugh"]

## The head: an ellipsoid on the head bone (matches the body's head part).
const HEAD_C := Vector3(0, 0.1, -0.005)
const HEAD_R := Vector3(0.0924, 0.1134, 0.105)
const MOUTH_W := 0.024
const MOUTH_Y := 0.041               ## ~1.8 cm under the nose's base (NOSE_PROFILE), the lips' meeting line
const SEG := 10
## The eyes (D-1258): centre of each eye's opening at (±EYE_X, EYE_Y) on the head; the ball is an ellipsoid of EYE_R
## centred EYE_IN behind the skin there. The colour alpha KIND_EYE shades it wet (PEOPLE shader).
const EYE_X := 0.032
const EYE_Y := 0.117
const EYE_R := Vector3(0.0145, 0.0085, 0.008)
const EYE_IN := 0.004
const EYE_HALF := 0.0145             ## half the opening's width
const KIND_EYE := 0.95
const EYE_SHAPES := {"": 0.0, "blink": 1.0, "smile": 0.15, "laugh": 0.35, "sad": 0.2, "surprise": -0.35}


## A point on the front of the head at (x, y), pushed `out` metres off the skin. The skin carries the face's relief
## (`relief`), so the eyes sit in their sockets and the lips on the curve of the teeth.
static func on_head(x: float, y: float, out := 0.0015) -> Vector3:
	var u := x / HEAD_R.x
	var v := (y - HEAD_C.y) / HEAD_R.y
	var k := sqrt(maxf(0.0, 1.0 - u * u - v * v))
	return Vector3(x, y, HEAD_C.z - HEAD_R.z * k - out - relief(x, y))


## The face's bone structure over the head's ellipsoid (D-1248), in metres toward the front (−z) at head-local
## (x, y): the brow ridge, eye sockets under it, temples, cheekbones and the hollows beneath them, the forward curve
## of the teeth that the lips lie on, the upper and lower lip, the dip above the chin and the chin itself. The head
## loft (BodyLoft, `relief` lofts) and everything placed with on_head use this one function, so they stay together.
const RELIEF := [
	# [x, y, sigma x, sigma y, height (+ out, − in), mirrored]
	[0.0, 0.139, 0.045, 0.0075, 0.0042, false],     # brow ridge
	[0.032, 0.118, 0.0165, 0.0105, -0.0072, true],  # eye sockets
	[0.0, 0.122, 0.006, 0.008, -0.0015, false],     # the bridge between the eyes sits back a little
	[0.074, 0.128, 0.012, 0.02, -0.0025, true],     # temples
	[0.052, 0.093, 0.017, 0.011, 0.0042, true],     # cheekbones
	[0.054, 0.062, 0.016, 0.014, -0.003, true],    # hollows under the cheekbones
	[0.0, 0.04, 0.03, 0.017, 0.0055, false],        # the curve of the teeth (the muzzle)
	[0.0, 0.0475, 0.013, 0.0042, 0.0026, false],    # upper lip (D-1440: fuller; they read as a line)
	[0.0, 0.0335, 0.0125, 0.0048, 0.0034, false],   # lower lip
	[0.027, 0.056, 0.0045, 0.013, -0.0011, true],   # the folds from the nose's wings to the mouth's corners (D-1440)
	[0.0, 0.0245, 0.014, 0.0035, -0.0018, false],   # the dip above the chin
	[0.0, 0.012, 0.016, 0.009, 0.0035, false],      # chin
]


static func relief(x: float, y: float) -> float:
	var h := 0.0
	for r: Array in RELIEF:
		var dy := (y - float(r[1])) / float(r[3])
		for sx: float in ([-1.0, 1.0] if r[5] else [1.0]):
			var dx := (x - sx * float(r[0])) / float(r[2])
			h += float(r[4]) * exp(-0.5 * (dx * dx + dy * dy))
	return h


## The eye opening's upper and lower edges at u (−1 inner corner … 1 outer), as heights from EYE_Y: the upper lid
## peaks a little toward the nose, the outer corner sits a little higher than the inner (D-1258).
static func eye_upper(u: float) -> float:
	var w := maxf(0.0, 1.0 - u * u)
	return 0.0052 * pow(w, 0.7) - 0.0006 * u * w + _tilt(u)


static func eye_lower(u: float) -> float:
	return -0.004 * pow(maxf(0.0, 1.0 - u * u), 0.8) + _tilt(u)


static func _tilt(u: float) -> float:
	return 0.0005 * u + 0.0002


## The z (front is −z) of whichever is further out at head-local (x, y): the eyeball of the eye at ex, or the skin.
static func _eye_front(ex: float, x: float, y: float) -> float:
	var c := on_head(ex, EYE_Y, -EYE_IN)
	var dx := (x - ex) / EYE_R.x
	var dy := (y - EYE_Y) / EYE_R.y
	var q := 1.0 - dx * dx - dy * dy
	var skin := on_head(x, y, 0.0).z
	if q <= 0.0:
		return skin
	return minf(c.z - EYE_R.z * sqrt(q), skin)


## Which expression to show for an emote on this tier.
static func expression_for(emote: String, low_tier := false) -> String:
	var e := str(EMOTE_FACE.get(emote, ""))
	if low_tier and e != "" and not LOW_TIER.has(e):
		return "smile" if e == "wink" else ""
	return e


## Builds the face mesh for a head bone at `head_pos` (rest, model space). Returns the ArrayMesh with blend shapes.
static func build(head_pos: Vector3, head_bone: int, skin: Color, hair: Color) -> ArrayMesh:
	var f := _Face.new()
	f.at = head_pos
	f.bone = head_bone
	var iris: Color
	# Lips: the skin a shade darker and redder (relative to the skin, so they read on every skin tone).
	# The colour's alpha says how the PEOPLE shader shades it (BodyLoft.KIND): lids, lips and nostrils as skin, brows
	# as hair, the eyes plain.
	# D-1542: toward rose-mauve, not orange (blue kept up, red down) and a little less saturated, so dark skin gets
	# deep brown-mauve lips and light skin rose ones; the old mix gave every deep skin tone bright orange lips.
	var lip_c := Color(skin.r * 0.82 + 0.02, skin.g * 0.62, skin.b * 0.8 + 0.015)
	var lip_grey := (lip_c.r + lip_c.g + lip_c.b) / 3.0
	lip_c = lip_c.lerp(Color(lip_grey, lip_grey, lip_grey), 0.12)
	var lip := Color(lip_c, BodyLoft.KIND.skin)
	var lid := Color(skin.darkened(0.03), BodyLoft.KIND.skin)
	hair = Color(hair, BodyLoft.KIND.hair)
	# Eyes part by part (D-1258): a wet eyeball shaded darker under the lid and pink toward its corners, a ringed iris
	# round the pupil, upper and lower lids with a lash line and lashes that close along the eye's own curve, the
	# pink inner corner, and brows of single hairs over a faint shadow.
	var iris_h := fposmod(skin.r * 37.0 + hair.g * 11.0, 1.0)
	iris = Color(0.3, 0.18, 0.085).lerp(Color(0.42, 0.27, 0.12), iris_h)   # brown, a little different per person
	var eye_white := Color(0.74, 0.7, 0.64)
	for side in [-1.0, 1.0]:
		var ex: float = side * EYE_X
		f.eyeball(ex, side, eye_white)
		f.iris_disc(ex, side, iris)
		f.lids(ex, side, lid, Color(hair.darkened(0.3), BodyLoft.KIND.hair))
		f.ellipsoid(Vector3(ex - side * 0.0127, EYE_Y + 0.0004, _eye_front(ex, ex - side * 0.0127, EYE_Y) + 0.0005),
			Vector3(0.0019, 0.0016, 0.0011), Color(skin.r * 0.95 + 0.1, skin.g * 0.62 + 0.02, skin.b * 0.62 + 0.02, KIND_EYE), "caruncle")
		f.brow(Vector3(ex, 0.14, 0), side, Color(skin.lerp(hair, 0.35), BodyLoft.KIND.skin))
		f.brow_hairs(Vector3(ex, 0.14, 0), side, hair)
	f.mouth(lip, skin)
	return f.commit()


## Helper that collects the face's vertices and, per blend shape, where each vertex moves.
class _Face:
	var at := Vector3.ZERO
	var bone := 0
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var moves := {}                     ## shape → Array[Vector3] (offset per vertex, same order as verts)

	func _add(p: Vector3, n: Vector3, c: Color, offs: Dictionary) -> void:
		verts.append(at + p)
		normals.append(n)
		colors.append(c)
		for s in StandInFace.SHAPES:
			if not moves.has(s):
				moves[s] = []
			moves[s].append(offs.get(s, Vector3.ZERO))

	## One triangle, each vertex [pos, normal, color, offsets]. D-1501: wound so its front face looks out along the
	## vertices' normals (Godot's front faces are clockwise), whatever order it was given in. The face material is
	## drawn from both sides and lights a back face with its normal flipped, so a mirrored part (the right brow, an
	## upper lid, the lower lip) that came out wound the wrong way lit from behind and rendered almost black.
	func _tri(a: Array, b: Array, c: Array) -> void:
		var pa: Vector3 = a[0]
		var face := ((b[0] as Vector3) - pa).cross((c[0] as Vector3) - pa)
		if face.dot((a[1] as Vector3) + (b[1] as Vector3) + (c[1] as Vector3)) > 0.0:
			var t := b
			b = c
			c = t
		for v in [a, b, c]:
			_add(v[0], v[1], v[2], v[3])

	func ellipsoid(center: Vector3, r: Vector3, c: Color, kind: String) -> void:
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 10
		m.rings = 6
		var arr := m.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in idx:
			var offs := {}
			if kind == "iris":     # the eyes follow the expression a touch (look up when surprised)
				offs["surprise"] = Vector3(0, 0.0012, 0)
			_add(center + vs[i] * r, (ns[i] / r).normalized(), c, offs)

	## Adds the triangles of a sheet given as rows of points per expression (`grids[shape]`, "" = at rest); each
	## vertex moves to its own point in each shape. `cols` is a colour per row. Normals face the front (−z).
	func sheet(grids: Dictionary, cols: Array) -> void:
		var base: Array = grids[""]
		for r in base.size() - 1:
			for i in (base[r] as Array).size() - 1:
				var quad := []
				for rc in [[r, i], [r, i + 1], [r + 1, i], [r + 1, i + 1]]:
					quad.append(_vert(grids, rc[0], rc[1], cols[rc[0]]))
				_tri(quad[0], quad[2], quad[1])
				_tri(quad[1], quad[2], quad[3])

	func _vert(grids: Dictionary, r: int, i: int, c: Color) -> Array:
		var base: Array = grids[""]
		var p: Vector3 = base[r][i]
		var row: Array = base[r]
		var nb_r: Array = base[mini(r + 1, base.size() - 1)] if r + 1 < base.size() else base[r - 1]
		var along: Vector3 = (row[mini(i + 1, row.size() - 1)] as Vector3) - (row[maxi(i - 1, 0)] as Vector3)
		var across: Vector3 = (nb_r[i] as Vector3) - p
		var n := along.cross(across).normalized()
		if n.z > 0.0:
			n = -n
		if n == Vector3.ZERO:
			n = Vector3(0, 0, -1)
		var offs := {}
		for shape: String in grids:
			if shape != "":
				offs[shape] = (grids[shape][r][i] as Vector3) - p
		return [p, n, c, offs]

	## The eyeball: off-white, darker under the upper lid's shadow and pinker toward the corners; shaded wet.
	func eyeball(ex: float, side: float, white: Color) -> void:
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 18
		m.rings = 10
		var arr := m.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var r := StandInFace.EYE_R
		var centre := StandInFace.on_head(ex, StandInFace.EYE_Y, -StandInFace.EYE_IN)
		for i in idx:
			var v: Vector3 = vs[i]
			var shade := 1.0 - 0.5 * smoothstep(-0.1, 0.7, v.y) - 0.2 * smoothstep(0.4, 1.0, absf(v.x))
			var veins := smoothstep(0.55, 1.0, absf(v.x))
			var c := Color(white.r * shade, white.g * shade, white.b * shade).lerp(Color(0.62, 0.36, 0.34), veins * 0.45)
			_add(centre + v * r, (ns[i] / r).normalized(), Color(c, StandInFace.KIND_EYE), {})

	## The iris on the front of the ball: pupil, a lighter ring round it, fibres, and a dark ring at its rim.
	func iris_disc(ex: float, side: float, c: Color) -> void:
		var radii := [0.0, 0.0019, 0.0026, 0.0042, 0.0055, 0.0061]
		var segs := 24
		var grids := {"": [], "surprise": []}
		var cols := []
		for ri in radii.size():
			var row := []
			var row_s := []
			for k in segs + 1:
				var a := TAU * k / segs
				var x: float = ex + cos(a) * float(radii[ri])
				var y: float = StandInFace.EYE_Y + sin(a) * float(radii[ri])
				var p := Vector3(x, y, StandInFace._eye_front(ex, x, y) - 0.00025)
				row.append(p)
				row_s.append(p + Vector3(0, 0.0012, 0))   # the eyes look up a touch when surprised
			grids[""].append(row)
			grids["surprise"].append(row_s)
		var pupil := Color(0.015, 0.012, 0.01, StandInFace.KIND_EYE)
		cols = [pupil, pupil, Color(c.lightened(0.25), StandInFace.KIND_EYE), Color(c, StandInFace.KIND_EYE),
			Color(c.darkened(0.15), StandInFace.KIND_EYE), Color(c.darkened(0.7), StandInFace.KIND_EYE)]
		sheet(grids, cols)
		# Fibres: thin darker spokes laid just over the iris.
		for k in 12:
			var a := TAU * (k + 0.5) / 12.0 + side * 0.3
			var d := Vector2(cos(a), sin(a))
			var t := Vector2(-d.y, d.x) * 0.00022
			var g := {"": [], "surprise": []}
			for rr: float in [0.0027, 0.0053]:
				var row := []
				for w: float in [-1.0, 1.0]:
					var q := d * rr + t * w
					var x := ex + q.x
					var y := StandInFace.EYE_Y + q.y
					row.append(Vector3(x, y, StandInFace._eye_front(ex, x, y) - 0.00035))
				g[""].append(row)
				var lifted := []
				for p: Vector3 in row:
					lifted.append(p + Vector3(0, 0.0012, 0))
				g["surprise"].append(lifted)
			sheet(g, [Color(c.darkened(0.45), StandInFace.KIND_EYE), Color(c.darkened(0.3), StandInFace.KIND_EYE)])

	## Both lids, the lash line and the lashes, as sheets that close along the eye's own curve: blink (and wink on the
	## left eye) brings the upper lid down onto the lower, smiling and laughing lower it a little and push the lower lid
	## up, surprise lifts it.
	func lids(ex: float, side: float, c: Color, lash: Color) -> void:
		var shapes: Dictionary = StandInFace.EYE_SHAPES.duplicate()
		if side < 0.0:
			shapes["wink"] = 1.0
		var n := 16
		var up_g := {}
		var line_g := {}
		var low_g := {}
		var wet_g := {}
		var tips := {}
		for shape: String in shapes:
			var close: float = shapes[shape]
			var lift := 0.0                                 # the lower lid rising with the cheek
			if shape == "smile":
				lift = 0.0012
			elif shape == "laugh":
				lift = 0.0022
			elif shape == "wink":
				lift = 0.0015
			var up_rows := []
			var line_rows := [[], []]
			var low_rows := []
			var wet_rows := [[], []]
			var tip_row := []
			for r in 5:
				up_rows.append([])
			for r in 4:
				low_rows.append([])
			for i in n + 1:
				var u := float(i) / n * 2.0 - 1.0
				var w := 1.0 - u * u
				var x := ex + side * u * StandInFace.EYE_HALF
				var lo := StandInFace.eye_lower(u) + lift * w
				var top := StandInFace.eye_upper(u)
				var margin := lerpf(top, lo + 0.0003, close)
				var crease := top + 0.0055 * sqrt(w) + 0.0012 + (0.0015 * w if close < 0.0 else 0.0)
				for r in 5:
					var t := r / 4.0
					var y := StandInFace.EYE_Y + lerpf(margin, crease, t)
					var z := StandInFace._eye_front(ex, x, y) - 0.0007 - 0.0009 * sin(t * PI) * w
					if r == 4:
						z = StandInFace.on_head(x, y, 0.0003).z
					up_rows[r].append(Vector3(x, y, z))
				var m: Vector3 = up_rows[0][i]
				line_rows[0].append(m)
				line_rows[1].append(Vector3(x, m.y - 0.0003, StandInFace._eye_front(ex, x, m.y - 0.0003) - 0.0001))
				# A lash from every other margin point: up and out, longer in the middle; down once the lid closes.
				var length := (0.7 + 0.45 * w) * (1.0 if i % 2 == 0 else 0.8)
				tip_row.append(m + Vector3(side * u * 0.0012, 0.0019 * (1.0 - 2.2 * maxf(close, 0.0)), -0.0045) * length)
				for r in 4:
					var t := r / 3.0
					var y := StandInFace.EYE_Y + lerpf(lo, lo - 0.0026 * sqrt(w) - 0.0006, t)
					var z := StandInFace._eye_front(ex, x, y) - 0.0006 - 0.0005 * sin(t * PI) * w
					if r == 3:
						z = StandInFace.on_head(x, y, 0.0003).z
					low_rows[r].append(Vector3(x, y, z))
				var lm: Vector3 = low_rows[0][i]
				wet_rows[0].append(lm)
				wet_rows[1].append(Vector3(x, lm.y + 0.0003, StandInFace._eye_front(ex, x, lm.y + 0.0003) - 0.0001))
			up_g[shape] = up_rows
			line_g[shape] = line_rows
			low_g[shape] = low_rows
			wet_g[shape] = wet_rows
			tips[shape] = tip_row
		var fold := Color(c.darkened(0.12), c.a)
		sheet(up_g, [Color(c.darkened(0.08), c.a), c, Color(c.lightened(0.03), c.a), fold, c])
		sheet(line_g, [Color(c.darkened(0.55), c.a), Color(0.35, 0.12, 0.1, StandInFace.KIND_EYE)])
		var rim := Color(c.r * 0.92, c.g * 0.8, c.b * 0.8, c.a)        # the lid's edge a little redder than the skin
		sheet(low_g, [rim, Color(c.darkened(0.04), c.a), Color(c.darkened(0.08), c.a), c])
		sheet(wet_g, [Color(c.r * 0.85 + 0.06, c.g * 0.6, c.b * 0.6, StandInFace.KIND_EYE), Color(c.r * 0.6, c.g * 0.35, c.b * 0.35, StandInFace.KIND_EYE)])
		# The lashes: one thin triangle per margin point, its root a short span of the margin.
		for i in n:
			var tri := []
			for which in 3:
				var offs := {}
				var base: Vector3
				var pick := func(shape: String) -> Vector3:
					var row: Array = up_g[shape][0]
					if which == 0:
						return row[i]
					if which == 1:
						return (row[i] as Vector3).lerp(row[i + 1], 0.35)
					return tips[shape][i]
				base = pick.call("")
				for shape: String in shapes:
					if shape != "":
						offs[shape] = (pick.call(shape) as Vector3) - base
				tri.append([base, Vector3(0, 0.5, -1).normalized(), lash, offs])
			_tri(tri[0], tri[1], tri[2])

	## An eyebrow: a thin bar that lifts (surprise), tilts up at the inner end (sad) or lowers a little (laugh).
	func brow(base: Vector3, side: float, c: Color) -> void:
		var n := 6
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var quad := []
			for t in [t0, t1]:
				var x: float = base.x + side * lerpf(-0.014, 0.016, t)   # t 0 = inner end
				var arch: float = sin(t * PI) * 0.003
				for dy in [0.0, 0.0045]:
					var p := StandInFace.on_head(x, base.y + arch + dy - 0.002 * t, 0.0025)
					var inner: float = 1.0 - t
					quad.append([p, Vector3(0, 0.2, -1).normalized(), c, {
						"surprise": Vector3(0, 0.007, 0), "sad": Vector3(0, 0.006 * inner, 0),
						"laugh": Vector3(0, -0.0015, 0), "wink": Vector3(0, -0.002, 0) if side < 0.0 else Vector3.ZERO}])
			_tri(quad[0], quad[1], quad[2])   # _tri faces both brows outward (D-1289, D-1501)
			_tri(quad[1], quad[3], quad[2])

	## Brow hairs (D-1258): single tapered hairs over the faint brow shadow, thick and upright at the inner end, lying
	## outward along the arch toward the tail. They move with the brow.
	func brow_hairs(base: Vector3, side: float, c: Color) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242 + int(side)
		# D-1501: more hairs over a taller band (8 → 3 mm head to tail, was 5 → 2.2), each a little off the hair
		# colour toward the skin, so the brow reads as hair over skin and not a solid black stroke.
		for k in 96:
			var t := pow(rng.randf(), 1.15)
			var x: float = base.x + side * lerpf(-0.014, 0.016, t)
			var thick := lerpf(0.0078, 0.003, t)
			var hc := Color(c.lerp(Color(0.42, 0.3, 0.22), rng.randf_range(0.1, 0.35)), c.a)
			var y: float = base.y + sin(t * PI) * 0.003 - 0.002 * t + rng.randf() * thick
			var ang := lerpf(1.25, 0.12, smoothstep(0.0, 0.45, t)) - 0.25 * smoothstep(0.7, 1.0, t) + rng.randf_range(-0.15, 0.15)
			var d := Vector2(side * cos(ang), sin(ang))
			var length := lerpf(0.0045, 0.006, rng.randf())
			var root := StandInFace.on_head(x, y, 0.0024)
			var tip := StandInFace.on_head(x + d.x * length, y + d.y * length, 0.003)
			var wv := Vector2(-d.y, d.x) * 0.00045
			var root2 := StandInFace.on_head(x + wv.x, y + wv.y, 0.0024)
			var inner: float = 1.0 - t
			var offs := {"surprise": Vector3(0, 0.007, 0), "sad": Vector3(0, 0.006 * inner, 0), "laugh": Vector3(0, -0.0015, 0),
				"wink": Vector3(0, -0.002, 0) if side < 0.0 else Vector3.ZERO}
			var n := Vector3(0, 0.2, -1).normalized()
			_tri([root, n, hc, offs], [tip, n, hc, offs], [root2, n, hc, offs])

	## The mouth: an opening whose top and bottom edges move — corners up (smile), open (laugh), round O (surprise),
	## corners down (sad) — between two lips. Closed, the opening is a thin dark line; the lips have volume (fuller in
	## the middle, the upper lip with a slight bow, the lower one fuller) and fade into the skin at their outer edge.
	func mouth(c: Color, skin: Color) -> void:
		var dark := Color(0.12, 0.04, 0.04)
		var rows := []
		for i in StandInFace.SEG + 1:
			var u := float(i) / StandInFace.SEG * 2.0 - 1.0       # −1 … 1 across the mouth
			var x := u * StandInFace.MOUTH_W
			var curve := u * u
			var open := 1.0 - curve
			# D-1497: at rest the lips meet (a 1.2 mm gap showed the teeth as a white line through a closed mouth).
			var top := StandInFace.on_head(x, StandInFace.MOUTH_Y + 0.00004, 0.0028 * open + 0.0012)
			var bot := StandInFace.on_head(x, StandInFace.MOUTH_Y - 0.00004, 0.0028 * open + 0.0012)
			var widen := Vector3(x * 0.12, 0, 0)
			var narrow := Vector3(-x * 0.45, 0, 0)
			rows.append([
				[top, Vector3(0, 0, -1), dark, {"smile": Vector3(0, 0.0085 * curve, 0) + widen, "laugh": Vector3(0, 0.008 * curve + 0.0031 * open, 0) + widen,
					"surprise": Vector3(0, 0.0056 * open, 0) + narrow, "sad": Vector3(0, -0.006 * curve, 0), "wink": Vector3(0, 0.005 * curve * (1.0 if u < 0.0 else 0.3), 0),
					"talk": Vector3(0, 0.0028 * open, 0) + narrow * 0.15}],
				[bot, Vector3(0, 0, -1), dark, {"smile": Vector3(0, 0.0085 * curve, 0) + widen, "laugh": Vector3(0, 0.008 * curve - 0.0126 * open, 0) + widen,
					"surprise": Vector3(0, -0.0126 * open, 0) + narrow, "sad": Vector3(0, -0.006 * curve + 0.001 * open, 0), "wink": Vector3(0, 0.005 * curve * (1.0 if u < 0.0 else 0.3), 0),
					"talk": Vector3(0, -0.0111 * open, 0) + narrow * 0.15}],
			])
		for i in StandInFace.SEG:
			_tri(rows[i][0], rows[i + 1][0], rows[i][1])
			_tri(rows[i + 1][0], rows[i + 1][1], rows[i][1])
		inside(rows)
		# The lips: from the opening, out over a rounded middle, back down to the skin, each row moving with the edge.
		var edge_c := Color(c.lerp(skin, 0.8), c.a)        # D-1497: the lip line fades into the skin, no hard rim
		for edge in [0, 1]:
			var up := 1.0 if edge == 0 else -1.0
			var bands := []
			for i in StandInFace.SEG + 1:
				var u := float(i) / StandInFace.SEG * 2.0 - 1.0
				var curve := u * u
				# D-1522: real lips are about 7 mm (upper) and 9 mm (lower) tall in the middle, thinning to the corners;
				# at 4–5 mm they read as one flat bar
				var h := (0.0064 if edge == 0 else 0.0082) * (1.0 - 0.6 * curve)
				if edge == 0:
					h += 0.0011 * (1.0 - absf(sin(u * PI * 1.5))) * (1.0 - curve)   # the bow of the upper lip
				var x := u * StandInFace.MOUTH_W * (1.0 + 0.04 * (1.0 - curve))
				var rim: Array = rows[i][edge]
				var full := (0.0026 if edge == 0 else 0.0032) * (1.0 - curve) + 0.0006   # D-1522: the lower lip fuller
				var mid := StandInFace.on_head(x, StandInFace.MOUTH_Y + up * (0.0006 + h * 0.45), 0.0012 + full)
				var out := StandInFace.on_head(x, StandInFace.MOUTH_Y + up * (0.0006 + h), 0.0008)
				# Each lip rolls in to the opening (facing it) and out to the skin (facing away from it).
				bands.append([
					[rim[0], Vector3(0, -up * 0.6, -1).normalized(), c, rim[3]],
					[mid, Vector3(0, 0, -1), c, rim[3]],
					[out, Vector3(0, up * 0.5, -1).normalized(), edge_c, rim[3]],
				])
			for i in StandInFace.SEG:
				for j in 2:   # _tri winds them out along their normals (the lower lip had faced in, D-1497/D-1501)
					_tri(bands[i][j], bands[i + 1][j], bands[i][j + 1])
					_tri(bands[i + 1][j], bands[i + 1][j + 1], bands[i][j + 1])

	## Inside the mouth (D-1307): the upper front teeth hang from the top edge, the lower ones stand on the bottom
	## edge, and the tongue lies behind them low in the mouth. Each is a band whose far side is a fraction of the way
	## across the opening, so closed it has no height at all and only shows as the mouth opens (laugh, surprise, talk).
	## The teeth are ivory, greyer toward the corners where the cheeks shade them, with a faint line at each tooth.
	func inside(rows: Array) -> void:
		var tooth := Color(0.8, 0.76, 0.68)
		var shade := Color(0.1, 0.05, 0.045)     # D-1497: corners fade to the dark of the mouth (a grey glint showed at a closed corner)
		var tongue := Color(0.5, 0.2, 0.2)
		# [from edge, fraction across, depth forward, width (|u| where it fades out), colour]
		for band in [[1, 0.42, 0.00004, 0.62, tongue], [0, 0.24, 0.00008, 0.78, tooth], [1, 0.13, 0.00008, 0.7, tooth]]:   # D-1501: just in front of the mouth's back (0.24 mm poked a white fleck out of a closed corner)
			var from: int = band[0]
			var frac: float = band[1]
			var fwd := Vector3(0, 0, -float(band[2]))
			var pairs := []
			for i in StandInFace.SEG * 2 + 1:
				var t := float(i) / (StandInFace.SEG * 2)
				var k := mini(int(t * StandInFace.SEG), StandInFace.SEG - 1)
				var f := t * StandInFace.SEG - k
				var near := _mix(rows[k][from], rows[k + 1][from], f)
				var far := _mix(_mix(rows[k][from], rows[k][1 - from], frac), _mix(rows[k + 1][from], rows[k + 1][1 - from], frac), f)
				var u := t * 2.0 - 1.0
				var fade := 1.0 - smoothstep(float(band[3]) * 0.55, float(band[3]), absf(u))
				var col: Color = (band[4] as Color).lerp(shade, 1.0 - fade)
				if band[4] == tooth and i % 2 == 1 and absf(u) < 0.5:
					col = col.darkened(0.12)      # the gap between two teeth
				pairs.append([[near[0] + fwd, Vector3(0, 0, -1), Color(col, StandInFace.KIND_EYE), near[3]],
					[far[0] + fwd, Vector3(0, 0, -1), Color(col.darkened(0.25 if band[4] == tooth else 0.1), StandInFace.KIND_EYE), far[3]]])
			for i in pairs.size() - 1:
				_tri(pairs[i][0], pairs[i + 1][0], pairs[i][1])
				_tri(pairs[i + 1][0], pairs[i + 1][1], pairs[i][1])

	## A point `f` of the way from vertex `a` to vertex `b` ([pos, normal, colour, offsets]), offsets blended too.
	static func _mix(a: Array, b: Array, f: float) -> Array:
		var offs := {}
		for s: String in a[3]:
			offs[s] = (a[3][s] as Vector3).lerp(b[3].get(s, Vector3.ZERO), f)
		return [(a[0] as Vector3).lerp(b[0], f), a[1], a[2], offs]

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		for i in verts.size():
			bones.append_array([bone, 0, 0, 0])
			weights.append_array([1.0, 0.0, 0.0, 0.0])
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var blends := []
		var mesh := ArrayMesh.new()
		mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED   # the shapes below are whole target positions
		for s in StandInFace.SHAPES:
			mesh.add_blend_shape(s)
			var target := PackedVector3Array()
			var offs: Array = moves[s]
			for i in verts.size():
				target.append(verts[i] + offs[i])
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			b[Mesh.ARRAY_VERTEX] = target
			b[Mesh.ARRAY_NORMAL] = normals
			blends.append(b)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, blends)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.55
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # thin lips and the mouth opening are seen from the front only
		mesh.surface_set_material(0, mat)
		return mesh


static var _ears := {}
static var _noses := {}

## The nose's profile down its middle (D-1259): [head-local y, height off the face, lateral half-width]. From the
## root between the eyes, down the bridge to the rounded tip, then under it to where it meets the upper lip.
const NOSE_PROFILE := [
	[0.128, 0.0, 0.0068], [0.118, 0.0035, 0.0064], [0.105, 0.0075, 0.0068], [0.092, 0.0108, 0.0078],
	[0.081, 0.0142, 0.0096], [0.074, 0.0172, 0.0114], [0.069, 0.018, 0.0124], [0.0655, 0.0162, 0.013],
	[0.063, 0.0118, 0.0136], [0.0612, 0.0062, 0.014], [0.0598, 0.0022, 0.0142], [0.0588, 0.0, 0.0143],
]
const NOSE_HALF := 0.027             ## half the width of the patch that carries it (it fades to nothing there)


## The nose's height off the face at head-local (x, y on the profile row `v`, 0 … 1): the middle ridge with rounded
## sides, the nostril wings either side near its base, the crease round each wing, and the nostrils pressed in under
## the tip.
static func nose_height(x: float, v: float) -> float:
	var p := _nose_row(v)
	var ax := absf(x)
	var h := float(p[1]) * exp(-pow(ax / float(p[2]), 2.2))   # D-1520: rounder sides (2.6 made a hard ridge that caught a white streak)
	var y := float(p[0])
	# D-1520: a real nose is about 3.5 cm across its wings and 2.5 cm across the tip; it was a thin ridge with two dots
	var wing := 0.0098 * smoothstep(0.083, 0.068, y) * smoothstep(0.0586, 0.062, y)
	h += wing * exp(-pow((ax - 0.0136) / 0.0054, 2.0))
	h -= 0.0011 * exp(-pow((ax - 0.0205) / 0.0022, 2.0)) * smoothstep(0.083, 0.07, y) * smoothstep(0.0575, 0.0615, y)
	return h


## The point where the nostrils sit (dark, pressed in): 0 … 1 at head-local (x, y) on the nose's underside.
static func nostril(x: float, y: float) -> float:
	# D-1520: teardrop-wide ovals, angled in toward the tip (round black dots read as a cartoon's)
	var dx := absf(x) - 0.0068 - (y - 0.0618) * 0.6
	var d := pow(dx / 0.0042, 2.0) + pow((y - 0.0618) / 0.0021, 2.0)
	return 1.0 - smoothstep(0.55, 1.0, d)


static func _nose_row(v: float) -> Array:
	var n := NOSE_PROFILE.size() - 1
	var f := clampf(v, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	var t := f - i
	var a: Array = NOSE_PROFILE[maxi(i - 1, 0)]
	var b: Array = NOSE_PROFILE[i]
	var c: Array = NOSE_PROFILE[i + 1]
	var d: Array = NOSE_PROFILE[mini(i + 2, n)]
	var out := []
	for k in 3:   # Catmull-Rom through the profile, so the nose has no kinks
		var p0 := float(a[k])
		var p1 := float(b[k])
		var p2 := float(c[k])
		var p3 := float(d[k])
		out.append(0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t))
	out[1] = maxf(float(out[1]), 0.0)
	return out


## The nose (D-1259), in the head bone's frame: a patch of skin over the face that rises out of it — so it blends in
## with no edge — into the bridge, the rounded tip and the nostril wings, and turns under the tip to the nostrils and
## the upper lip. Its own colours (the skin; the nostrils dark), cached per skin colour.
## The head loft's skin UV (BodyLoft.add) at head-frame point (x, y) on the face: u is the distance round the ring
## from the head's right side (angle / TAU × the ring's length round), v the height in the body. A patch laid on the
## face with these UVs (the nose) shows the same pores and blotches as the skin under it, so its edge disappears.
## D-1498: without UVs the nose shaded as plain skin and showed as a lighter rectangle from the brow to the lip.
static func head_uv(x: float, y: float) -> Vector2:
	var v := clampf((y - HEAD_C.y) / HEAD_R.y, -0.999, 0.999)
	var k := sqrt(1.0 - v * v)
	var ra := HEAD_R.x * k
	var rb := HEAD_R.z * k
	var round_len := PI * (3.0 * (ra + rb) - sqrt((3.0 * ra + rb) * (ra + 3.0 * rb)))
	var a := acos(clampf(x / ra, -1.0, 1.0))      # the face is the front half: 0 at the right side, PI/2 ahead
	return Vector2(a / TAU * round_len, BodyLoft.HEAD_Y + y)


## The head loft's normal near head-frame (x, y): the face (ellipsoid + relief) sampled as coarsely as the loft's
## rings and sides, so a patch's edge shades exactly like the skin beside it (D-1498).
static func head_normal(x: float, y: float) -> Vector3:
	var d := 0.009   # the loft takes its normals across two rings (1 cm apart) and two sides (~9 mm apart)
	var a := on_head(x + d, y, 0.0) - on_head(x - d, y, 0.0)
	var b := on_head(x, y + d, 0.0) - on_head(x, y - d, 0.0)
	var n := a.cross(b).normalized()
	return n if n.z < 0.0 else -n


static func nose_mesh(skin: Color) -> ArrayMesh:
	var key := skin.to_html()
	if _noses.has(key):
		return _noses[key]
	var cols := 29
	var rows := 56
	var grid := []
	for j in rows + 1:
		var v := float(j) / rows
		var p := _nose_row(v)
		var row := []
		for i in cols + 1:
			var x := lerpf(-NOSE_HALF, NOSE_HALF, float(i) / cols)
			x = signf(x) * pow(absf(x) / NOSE_HALF, 1.35) * NOSE_HALF   # finer near the middle
			var y := float(p[0])
			var h := nose_height(x, v) - 0.0016 * nostril(x, y) * smoothstep(0.066, 0.063, y)
			row.append(on_head(x, y, h + 0.0002))
		grid.append(row)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var out := Vector3(0, -0.35, -1).normalized()
	for j in rows + 1:
		for i in cols + 1:
			var p: Vector3 = grid[j][i]
			var a: Vector3 = grid[j][mini(i + 1, cols)] - grid[j][maxi(i - 1, 0)]
			var b: Vector3 = grid[mini(j + 1, rows)][i] - grid[maxi(j - 1, 0)][i]
			var n := a.cross(b).normalized()
			# D-1496: outward from the head's upright axis, not one fixed forward vector: on the nose's sides the
			# normal faces sideways, the test against "forward" was a coin toss and flipped some inward (lit white).
			var away := Vector3(p.x, 0.0, p.z - HEAD_C.z) + out * 0.02
			if n.dot(away) < 0.0:
				n = -n
			# D-1498: toward its edges the patch takes the head's own normal (the loft samples the face ~9 mm apart,
			# so its shading is softer than this fine grid's): the shade then runs on across the edge with no step.
			var xf := absf(lerpf(-1.0, 1.0, float(i) / cols))
			var vf := float(j) / rows
			# Under the tip the nose turns down into the lip: the turn is eased over its last third (a fully
			# downward face ended in a hard, dark horizontal line across the wings).
			var inner := smoothstep(1.0, 0.55, xf) * smoothstep(0.0, 0.25, vf) * lerpf(0.0, 1.0, smoothstep(1.0, 0.7, vf))
			n = head_normal(p.x, p.y).lerp(n, inner).normalized()
			verts.append(p)
			normals.append(n)
			uvs.append(head_uv(p.x, p.y))
			var dark := nostril(p.x, p.y) * smoothstep(0.066, 0.063, p.y)
			var tip := exp(-pow(p.x / 0.009, 2.0) - pow((p.y - 0.07) / 0.007, 2.0))   # the tip a touch redder
			# D-1496: every colour keeps the skin's alpha (the PEOPLE shader's material kind); the dark nostrils were
			# alpha 1, so the blend toward them passed through 0.95, the wet-eye kind, and lit a glossy white ring.
			var c := skin.lerp(Color(skin.r * 1.02, skin.g * 0.9, skin.b * 0.88, skin.a), tip * 0.5)
			colors.append(c.lerp(Color(skin.r * 0.3, skin.g * 0.19, skin.b * 0.17, skin.a), dark * 0.92))
	var idx := PackedInt32Array()
	for j in rows:
		for i in cols:
			var q := [j * (cols + 1) + i, j * (cols + 1) + i + 1, (j + 1) * (cols + 1) + i, (j + 1) * (cols + 1) + i + 1]
			for t in [[q[0], q[2], q[1]], [q[1], q[2], q[3]]]:
				var fa: Vector3 = verts[t[0]]
				var fn := (verts[t[1]] - fa).cross(verts[t[2]] - fa)
				if fn.dot(normals[t[0]] + normals[t[1]] + normals[t[2]]) > 0.0:   # the body's winding (BodyLoft._tri)
					idx.append_array([t[0], t[2], t[1]])
				else:
					idx.append_array([t[0], t[1], t[2]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.set_meta("own_colors", true)
	mesh.set_meta("own_uv", true)   # D-1498: the head's own skin UVs, so the pores and blotches run on across the nose
	_noses[key] = mesh
	return mesh


## An ear (D-1248), in the head bone's frame relative to where it joins the head, for side −1 (left) or +1: a shell
## that flares out from the head toward its rim and dips into the bowl (concha), the rolled rim (helix) round the top
## and back, the inner fold (antihelix), the lobe and the little flap in front of the ear hole (tragus). About 6 cm
## tall, standing ~1.8 cm off the head at the back. One indexed surface of plain geometry (the body's material).
static func ear(side: float) -> ArrayMesh:
	if _ears.has(side):
		return _ears[side]
	var k := PartKit.new(false)
	var c := Color.WHITE
	var ry := 0.031
	# t: 0 = front, at the ear hole's height; up the front, over the top, down the back, under the lobe and up to
	# the front again below the hole. The open notch left at the front (t 1 → 0) is where the hole and tragus are
	# (D-1297: the gap used to be at the back, which turned the ear back to front).
	var outline := func(t: float) -> Vector3:
		var a := lerpf(0.0, PI * 1.85, t)
		var rz := 0.0165 + 0.004 * maxf(0.0, sin(a))
		return Vector3(0, ry * sin(a) + 0.002, -rz * cos(a) + 0.003)
	var lift := func(p: Vector3, s: float) -> Vector3:   # how far out from the head: more at the back and top
		var back := clampf((p.z + 0.012) / 0.03, 0.0, 1.0)
		var x := (0.002 + 0.016 * s * s) * (0.3 + 0.7 * back) - 0.004 * (1.0 - s) * (1.0 - s)
		return Vector3(side * x, p.y, p.z)
	var n := 22
	for face: float in [1.0, -1.0]:                # the front of the ear and its back, a skin's thickness apart
		var rows := []
		for j in 6:
			var s := j / 5.0
			var row := []
			for i in n + 1:
				var o: Vector3 = outline.call(float(i) / n)
				var p: Vector3 = lift.call(Vector3(0, o.y * s, 0.003 + (o.z - 0.003) * s), s)
				row.append(p + Vector3(side * (0.0 if face > 0.0 else -0.0022), 0, 0))
			rows.append(row)
		k.grid("paint_matte", c, rows, false, false, func(_m: Vector3) -> Vector3: return Vector3(side * face, 0, 0))
	var rim := PackedVector3Array()
	for i in 17:
		var t := 0.03 + 0.74 * i / 16.0      # from the root just above the hole, round the top and back, into the lobe
		var o: Vector3 = outline.call(t)
		rim.append((lift.call(o, 1.0) as Vector3) + Vector3(side * 0.0006, 0, 0))
	rim.insert(0, (lift.call(Vector3(0, 0.003, -0.004), 0.45) as Vector3) + Vector3(side * 0.0012, 0, 0))   # crus, in the bowl
	k.tube("paint_matte", c, rim, 0.0032, 8, true)                                                         # helix
	var fold := PackedVector3Array()
	for i in 9:
		var t := 0.2 + 0.55 * i / 8.0
		var o: Vector3 = outline.call(t)
		fold.append((lift.call(Vector3(0, o.y * 0.58, 0.003 + (o.z - 0.003) * 0.58), 0.58) as Vector3) + Vector3(side * 0.0028, 0, 0))
	k.tube("paint_matte", c, fold, PackedFloat32Array([0.0012, 0.002, 0.0024, 0.0024, 0.0024, 0.0022, 0.002, 0.0016, 0.0012]), 6, true)  # antihelix
	k.blob("paint_matte", c, Vector3(side * 0.0045, -0.025, 0.0), Vector3(0.0028, 0.0095, 0.0105), Basis(Vector3.RIGHT, 0.25), 0.85, 12, 6)   # lobe: a soft flat flap
	k.blob("paint_matte", c, Vector3(side * 0.0068, -0.0055, -0.0135), Vector3(0.0028, 0.0055, 0.0035), Basis.IDENTITY, 0.9, 8, 5)   # tragus, at the front edge
	k.blob("paint_matte", c, Vector3(side * 0.0078, -0.0175, 0.0035), Vector3(0.0026, 0.0038, 0.005), Basis.IDENTITY, 0.9, 8, 5)    # antitragus, behind the notch above the lobe
	var tmp := Node3D.new()
	var mesh := (k.commit(tmp, "Ear", 30.0)[0] as MeshInstance3D).mesh as ArrayMesh
	tmp.free()
	_ears[side] = mesh
	return mesh


static var _beards := {}


## A point on the head's skin at ring angle `a` (radians, π/2 = the front, 0 = the right side, as BodyLoft lays its
## rings) and head-local height `y`, from the head loft's own rings (chin and jaw included) with the face's relief.
static func skin_at(a: float, y: float) -> Vector3:
	var rings: Array = BodyLoft.head()
	var lo: Array = rings[0]
	var hi: Array = rings[rings.size() - 1]
	for i in rings.size() - 1:
		if (rings[i + 1][0] as Vector3).y - BodyLoft.HEAD_Y >= y:
			lo = rings[i]
			hi = rings[i + 1]
			break
	var y0 := (lo[0] as Vector3).y - BodyLoft.HEAD_Y
	var y1 := (hi[0] as Vector3).y - BodyLoft.HEAD_Y
	var t := clampf((y - y0) / maxf(y1 - y0, 0.0001), 0.0, 1.0)
	var c := ((lo[0] as Vector3).lerp(hi[0], t)) - Vector3(0, BodyLoft.HEAD_Y, 0)
	var rx := lerpf(float(lo[1]), float(hi[1]), t)
	var rz := lerpf(float(lo[2]), float(hi[2]), t)
	var p := Vector3(c.x + cos(a) * rx, y, c.z - sin(a) * rz)
	var front := clampf(sin(a) * 1.6, 0.0, 1.0)
	return p + Vector3(0, 0, -relief(p.x, y) * front)


## How much beard grows at (a, y): 0 none, 1 full. "beard": the jaw, chin, cheeks below a line from the sideburns to
## the mouth's corners, the moustache, and under the chin, with the lips left clear; "stubble" the same, shorter;
## "moustache" only over the upper lip. Soft at the edges so it thins out into the skin.
static func beard_cover(kind: String, a: float, y: float) -> float:
	var p := skin_at(a, y)
	var lips := smoothstep(0.022, 0.03, absf(p.x)) if y > 0.029 and y < 0.049 else 1.0
	var tache := (1.0 - smoothstep(0.026, 0.034, absf(p.x))) * smoothstep(0.046, 0.049, y) * (1.0 - smoothstep(0.055, 0.059, y))
	if kind == "moustache":
		return tache
	var s := sin(a)
	if s < 0.0:
		return 0.0
	var cheek_line := lerpf(0.112, 0.062, smoothstep(0.25, 0.9, s))     # the sideburns high, down to the mouth's corners
	var below := 1.0 - smoothstep(cheek_line - 0.012, cheek_line, y)
	var sides := smoothstep(0.0, 0.12, s)                               # stops at the sideburns, in front of the ears
	return maxf(below * sides * lips, tache)


## The beard, stubble or moustache as a shell over the skin (D-1250), in the head bone's frame: thickest at the chin,
## clumped a little, thinning to nothing at its edges. Coloured and shaded as hair by the body material.
static func beard(kind: String, hair := Color(0.08, 0.06, 0.05), skin := Color(0.6, 0.45, 0.35)) -> ArrayMesh:
	var key := "%s/%s/%s" % [kind, hair.to_html(false), skin.to_html(false)]
	if _beards.has(key):
		return _beards[key]
	var depth: float = {"beard": 0.0075, "stubble": 0.0012, "moustache": 0.004}.get(kind, 0.0)
	var mesh := ArrayMesh.new()
	if depth <= 0.0:
		_beards[key] = mesh
		return mesh
	var na := 48
	var ny := 40
	var y_lo := -0.019
	var y_hi := 0.118
	var pts := []
	var cover := []
	for j in ny + 1:
		var y := lerpf(y_lo, y_hi, float(j) / ny)
		var row := []
		var crow := []
		for i in na + 1:
			var a := lerpf(-0.05, PI + 0.05, float(i) / na)
			var m := beard_cover(kind, a, y)
			var on := skin_at(a, y)
			var out := (on - skin_at(a, y + 0.002)).cross(skin_at(a + 0.02, y) - on) * -1.0
			out = out.normalized() if out.length() > 1e-9 else Vector3.FORWARD
			if out.dot(on - Vector3(0, 0.06, -0.005)) < 0.0:   # away from the middle of the head
				out = -out
			var chin := 1.0 + 0.6 * (1.0 - smoothstep(0.0, 0.05, y)) * sin(a)
			var clump := 0.85 + 0.15 * sin(a * 23.0 + y * 310.0)
			row.append(on + out * (0.0006 + depth * m * chin * clump))
			crow.append(m)
		pts.append(row)
		cover.append(crow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny:
		for i in na:
			if minf(minf(cover[j][i], cover[j][i + 1]), minf(cover[j + 1][i], cover[j + 1][i + 1])) < 0.05:
				continue
			var q := [pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var v0: Vector3 = q[t[0]]
				var v1: Vector3 = q[t[1]]
				var v2: Vector3 = q[t[2]]
				var centre := (v0 + v1 + v2) / 3.0
				var face := (v1 - v0).cross(v2 - v0)
				var head_out := centre - Vector3(0, 0.06, -0.005)
				if face.dot(head_out) > 0.0:   # Godot's front faces are clockwise (as BodyLoft._tri)
					var sw := v1
					v1 = v2
					v2 = sw
				for v: Vector3 in [v0, v1, v2]:   # the colour thins from hair into the skin toward the edges
					var thick := clampf((v - _nearest_skin(v)).length() / maxf(depth * 0.6, 0.0008), 0.0, 1.0)
					st.set_color(skin.lerp(hair, 0.35 + 0.65 * thick))
					st.add_vertex(v)
	st.index()
	st.generate_normals()
	mesh = st.commit()
	mesh.set_meta("own_colors", true)   # StandInHuman keeps these colours (skin into hair at the edges)
	_beards[key] = mesh
	return mesh


## The skin point under `v` (straight in toward the head's middle): near enough for how thick the beard is there.
static func _nearest_skin(v: Vector3) -> Vector3:
	var a := atan2(-(v.z + 0.005), v.x)
	return skin_at(a, v.y)
