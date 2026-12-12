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
const MOUTH_Y := 0.041               ## ~1.5 cm under the nose (BodyLoft.nose), the lips' meeting line
const SEG := 10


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
	[0.0, 0.0475, 0.013, 0.0038, 0.0018, false],    # upper lip
	[0.0, 0.0335, 0.012, 0.0042, 0.0024, false],    # lower lip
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
	var white := Color(0.92, 0.9, 0.86)
	var iris := Color(0.16, 0.1, 0.06)
	# Lips: the skin a shade darker and redder (relative to the skin, so they read on every skin tone).
	# The colour's alpha says how the PEOPLE shader shades it (BodyLoft.KIND): lids, lips and nostrils as skin, brows
	# as hair, the eyes plain.
	var lip := Color(skin.r * 0.86 + 0.03, skin.g * 0.66, skin.b * 0.68, BodyLoft.KIND.skin)
	var lid := Color(skin.darkened(0.03), BodyLoft.KIND.skin)
	hair = Color(hair, BodyLoft.KIND.hair)
	for side in [-1.0, 1.0]:
		var ex: float = side * 0.032
		var ey := 0.117
		# Real proportions: the eye opening ~29 mm wide, the iris ~12 mm across with a ~4 mm pupil.
		f.ellipsoid(on_head(ex, ey, -0.004), Vector3(0.0145, 0.0085, 0.008), white, "eye")
		f.ellipsoid(on_head(ex, ey, 0.0032), Vector3(0.0061, 0.0063, 0.0025), iris, "iris")
		f.ellipsoid(on_head(ex, ey, 0.0046), Vector3(0.0022, 0.0022, 0.0012), Color(0.02, 0.015, 0.012), "iris")   # pupil
		f.lid(on_head(ex, ey + 0.0098, 0.0012), side, lid)
		f.brow(Vector3(ex, 0.14, 0), side, hair)
	for side in [-1.0, 1.0]:   # the nostrils, under the nose's tip (BodyLoft.nose)
		f.ellipsoid(Vector3(side * 0.0058, 0.0625, -0.1075 - relief(0.0, 0.0625)), Vector3(0.0032, 0.0012, 0.0045), Color(skin.darkened(0.6), BodyLoft.KIND.skin), "nostril")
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

	func _tri(a: Array, b: Array, c: Array) -> void:   # each: [pos, normal, color, offsets]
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

	## The upper eyelid: a skin-coloured cap resting above the eye; blink (and wink on the left eye) lowers it
	## over the eye; surprise lifts it; laugh and smile lower it a little (smiling eyes).
	func lid(center: Vector3, side: float, c: Color) -> void:
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 10
		m.rings = 6
		var arr := m.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var r := Vector3(0.0155, 0.0045, 0.0075)
		for i in idx:
			var p: Vector3 = vs[i]
			var down := Vector3(0, -0.0135, 0)
			var offs := {"blink": down, "smile": down * 0.25, "laugh": down * 0.5, "surprise": Vector3(0, 0.003, 0), "sad": down * 0.2}
			if side < 0.0:
				offs["wink"] = down
			_add(center + p * r, (ns[i] / r).normalized(), c, offs)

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
			_tri(quad[0], quad[2], quad[1])
			_tri(quad[1], quad[2], quad[3])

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
			var top := StandInFace.on_head(x, StandInFace.MOUTH_Y + 0.0006, 0.0028 * open + 0.0012)
			var bot := StandInFace.on_head(x, StandInFace.MOUTH_Y - 0.0006, 0.0028 * open + 0.0012)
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
		# The lips: from the opening, out over a rounded middle, back down to the skin, each row moving with the edge.
		var edge_c := Color(c.lerp(skin, 0.55), c.a)
		for edge in [0, 1]:
			var up := 1.0 if edge == 0 else -1.0
			var bands := []
			for i in StandInFace.SEG + 1:
				var u := float(i) / StandInFace.SEG * 2.0 - 1.0
				var curve := u * u
				var h := (0.0042 if edge == 0 else 0.0052) * (1.0 - 0.45 * curve)
				if edge == 0:
					h += 0.0008 * (1.0 - absf(sin(u * PI * 1.5)))   # the bow of the upper lip
				var x := u * StandInFace.MOUTH_W * (1.0 + 0.04 * (1.0 - curve))
				var rim: Array = rows[i][edge]
				var full := 0.0022 * (1.0 - curve) + 0.0006
				var mid := StandInFace.on_head(x, StandInFace.MOUTH_Y + up * (0.0006 + h * 0.45), 0.0012 + full)
				var out := StandInFace.on_head(x, StandInFace.MOUTH_Y + up * (0.0006 + h), 0.0008)
				# Each lip rolls in to the opening (facing it) and out to the skin (facing away from it).
				bands.append([
					[rim[0], Vector3(0, -up * 0.6, -1).normalized(), c, rim[3]],
					[mid, Vector3(0, 0, -1), c, rim[3]],
					[out, Vector3(0, up * 0.5, -1).normalized(), edge_c, rim[3]],
				])
			for i in StandInFace.SEG:
				for j in 2:
					_tri(bands[i][j], bands[i + 1][j], bands[i][j + 1])
					_tri(bands[i + 1][j], bands[i + 1][j + 1], bands[i][j + 1])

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
	var outline := func(t: float) -> Vector3:   # t: 0 = front-bottom, round the top and back to the lobe
		var a := lerpf(-PI * 0.62, PI * 1.25, t)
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
		var t := 0.12 + 0.86 * i / 16.0
		var o: Vector3 = outline.call(t)
		rim.append((lift.call(o, 1.0) as Vector3) + Vector3(side * 0.0006, 0, 0))
	k.tube("paint_matte", c, rim, 0.0032, 8, true)                                                         # helix
	var fold := PackedVector3Array()
	for i in 9:
		var t := 0.35 + 0.5 * i / 8.0
		var o: Vector3 = outline.call(t)
		fold.append((lift.call(Vector3(0, o.y * 0.58, 0.003 + (o.z - 0.003) * 0.58), 0.58) as Vector3) + Vector3(side * 0.0028, 0, 0))
	k.tube("paint_matte", c, fold, PackedFloat32Array([0.0012, 0.002, 0.0024, 0.0024, 0.0024, 0.0022, 0.002, 0.0016, 0.0012]), 6, true)  # antihelix
	k.blob("paint_matte", c, Vector3(side * 0.006, -0.027, 0.006), Vector3(0.0042, 0.0085, 0.0075), Basis.IDENTITY, 1.0, 10, 6)   # lobe
	k.blob("paint_matte", c, Vector3(side * 0.0055, -0.004, -0.011), Vector3(0.003, 0.0048, 0.0032), Basis.IDENTITY, 1.0, 8, 5)   # tragus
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
		if (rings[i + 1][0] as Vector3).y - 1.65 >= y:
			lo = rings[i]
			hi = rings[i + 1]
			break
	var y0 := (lo[0] as Vector3).y - 1.65
	var y1 := (hi[0] as Vector3).y - 1.65
	var t := clampf((y - y0) / maxf(y1 - y0, 0.0001), 0.0, 1.0)
	var c := ((lo[0] as Vector3).lerp(hi[0], t)) - Vector3(0, 1.65, 0)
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
