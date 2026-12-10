class_name StandInFace
extends RefCounted
## The stand-in person's face (AVA-012, D-1067), built in code: eyes with irises, upper eyelids, eyebrows and a
## mouth, all on the head bone, with five blend shapes — smile, laugh, surprise, sad, wink — plus "blink".
## It is its own small mesh so it can fade out with distance (faces aren't readable past ~18 m), keeping crowds
## cheap. Shapes are deliberately gentle: no shape goes far enough to look stretched or mocking (AC4).

const SHAPES := ["smile", "laugh", "surprise", "sad", "wink", "blink"]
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
const MOUTH_Y := 0.056
const SEG := 10


## A point on the front of the head at (x, y), pushed `out` metres off the skin.
static func on_head(x: float, y: float, out := 0.0015) -> Vector3:
	var u := x / HEAD_R.x
	var v := (y - HEAD_C.y) / HEAD_R.y
	var k := sqrt(maxf(0.0, 1.0 - u * u - v * v))
	return Vector3(x, y, HEAD_C.z - HEAD_R.z * k - out)


## Which expression to show for an emote on this tier.
static func expression_for(emote: String, low_tier := false) -> String:
	var e := str(EMOTE_FACE.get(emote, ""))
	if low_tier and e != "" and not LOW_TIER.has(e):
		return "smile" if e == "wink" else ""
	return e


## Builds the face mesh for a head bone at `head_pos` (rest, model space). Returns the ArrayMesh with blend shapes.
## `face` (AVA-003): slider → −1 … 1 from AvatarRecipe.face_value — eye size and tilt, brows, lips, asymmetry.
static func build(head_pos: Vector3, head_bone: int, skin: Color, hair: Color, face := {},
		iris := Color(0.16, 0.1, 0.06)) -> ArrayMesh:
	var f := _Face.new()
	f.at = head_pos
	f.bone = head_bone
	var white := Color(0.92, 0.9, 0.86)
	var lip := skin.darkened(0.45).lerp(Color(0.45, 0.12, 0.12), 0.35)
	var lid := skin.darkened(0.08)
	var size := 1.0 + 0.12 * float(face.get("eye_size", 0.0))
	var tilt := 0.14 * float(face.get("eye_tilt", 0.0))
	var asym := float(face.get("asymmetry", 0.0))
	var brow_up := 0.004 * float(face.get("brows", 0.0))
	f.lip_scale = 1.0 + 0.5 * float(face.get("lips", 0.0))
	f.mouth_scale = 1.0 + 0.1 * float(face.get("lips", 0.0))
	for side in [-1.0, 1.0]:
		var ex: float = side * 0.032
		var ey := 0.117 - (0.0015 * asym if side < 0.0 else 0.0)
		f.tilt = tilt * side
		f.ellipsoid(on_head(ex, ey, -0.004), Vector3(0.016, 0.011, 0.008) * size, white, "eye")
		f.ellipsoid(on_head(ex, ey, 0.0035), Vector3(0.0085, 0.0095, 0.003) * size, iris, "iris")
		f.lid(on_head(ex, ey + 0.0155 * size, 0.004), side, lid, size)
		f.tilt = 0.0
		f.brow(Vector3(ex, 0.14 + brow_up + (0.003 * asym if side < 0.0 else 0.0), 0), side, hair,
			1.0 + 0.3 * float(face.get("brows", 0.0)))
	f.mouth(lip)
	return f.commit()


## Helper that collects the face's vertices and, per blend shape, where each vertex moves.
class _Face:
	var at := Vector3.ZERO
	var bone := 0
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var moves := {}                     ## shape → Array[Vector3] (offset per vertex, same order as verts)
	var tilt := 0.0                     ## AVA-003 eye tilt: the eye and lid turn round the view axis
	var lip_scale := 1.0
	var mouth_scale := 1.0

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
			_add(center + (vs[i] * r).rotated(Vector3.BACK, tilt), (ns[i] / r).normalized(), c, offs)

	## The upper eyelid: a skin-coloured cap resting above the eye; blink (and wink on the left eye) lowers it
	## over the eye; surprise lifts it; laugh and smile lower it a little (smiling eyes).
	func lid(center: Vector3, side: float, c: Color, size := 1.0) -> void:
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = 10
		m.rings = 6
		var arr := m.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var r := Vector3(0.018, 0.0065, 0.009) * size
		for i in idx:
			var p: Vector3 = vs[i]
			var down := Vector3(0, -0.017, 0)
			var offs := {"blink": down, "smile": down * 0.25, "laugh": down * 0.5, "surprise": Vector3(0, 0.003, 0), "sad": down * 0.2}
			if side < 0.0:
				offs["wink"] = down
			_add(center + (p * r).rotated(Vector3.BACK, tilt), (ns[i] / r).normalized(), c, offs)

	## An eyebrow: a thin bar that lifts (surprise), tilts up at the inner end (sad) or lowers a little (laugh).
	func brow(base: Vector3, side: float, c: Color, thick := 1.0) -> void:
		var n := 6
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var quad := []
			for t in [t0, t1]:
				var x: float = base.x + side * lerpf(-0.014, 0.016, t)   # t 0 = inner end
				var arch: float = sin(t * PI) * 0.003
				for dy in [0.0, 0.0045 * thick]:
					var p := StandInFace.on_head(x, base.y + arch + dy - 0.002 * t, 0.0025)
					var inner: float = 1.0 - t
					quad.append([p, Vector3(0, 0.2, -1).normalized(), c, {
						"surprise": Vector3(0, 0.007, 0), "sad": Vector3(0, 0.006 * inner, 0),
						"laugh": Vector3(0, -0.0015, 0), "wink": Vector3(0, -0.002, 0) if side < 0.0 else Vector3.ZERO}])
			_tri(quad[0], quad[2], quad[1])
			_tri(quad[1], quad[2], quad[3])

	## The mouth: a strip whose top and bottom edges move — corners up (smile), open (laugh), round O (surprise),
	## corners down (sad). Closed it is a soft line of lip colour.
	func mouth(c: Color) -> void:
		var dark := Color(0.12, 0.04, 0.04)
		var rows := []
		for i in StandInFace.SEG + 1:
			var u := float(i) / StandInFace.SEG * 2.0 - 1.0       # −1 … 1 across the mouth
			var x := u * StandInFace.MOUTH_W * mouth_scale
			var curve := u * u
			var open := 1.0 - curve
			var top := StandInFace.on_head(x, StandInFace.MOUTH_Y + 0.0022, 0.002)
			var bot := StandInFace.on_head(x, StandInFace.MOUTH_Y - 0.0022, 0.002)
			var widen := Vector3(x * 0.12, 0, 0)
			var narrow := Vector3(-x * 0.45, 0, 0)
			rows.append([
				[top, Vector3(0, 0, -1), c, {"smile": Vector3(0, 0.0085 * curve, 0) + widen, "laugh": Vector3(0, 0.008 * curve + 0.0015 * open, 0) + widen,
					"surprise": Vector3(0, 0.004 * open, 0) + narrow, "sad": Vector3(0, -0.006 * curve, 0), "wink": Vector3(0, 0.005 * curve * (1.0 if u < 0.0 else 0.3), 0)}],
				[bot, Vector3(0, 0, -1), dark, {"smile": Vector3(0, 0.0085 * curve, 0) + widen, "laugh": Vector3(0, 0.008 * curve - 0.011 * open, 0) + widen,
					"surprise": Vector3(0, -0.011 * open, 0) + narrow, "sad": Vector3(0, -0.006 * curve + 0.001 * open, 0), "wink": Vector3(0, 0.005 * curve * (1.0 if u < 0.0 else 0.3), 0)}],
			])
		for i in StandInFace.SEG:
			_tri(rows[i][0], rows[i + 1][0], rows[i][1])
			_tri(rows[i + 1][0], rows[i + 1][1], rows[i][1])
		# The lips: a thin band above and below the opening that moves with it.
		for edge in [0, 1]:
			for i in StandInFace.SEG:
				var a: Array = rows[i][edge]
				var b: Array = rows[i + 1][edge]
				var lift := Vector3(0, 0.0028 if edge == 0 else -0.0028, -0.0004) * Vector3(1, lip_scale, 1)
				var a2 := [a[0] + lift, a[1], c, a[3]]
				var b2 := [b[0] + lift, b[1], c, b[3]]
				var a1 := [a[0], a[1], c, a[3]]
				var b1 := [b[0], b[1], c, b[3]]
				_tri(a1, b1, a2)
				_tri(b1, b2, a2)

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
