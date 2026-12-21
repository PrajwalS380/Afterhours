class_name HairCards
extends RefCounted
## Hair as cards (SYS-W15 part 3, AVA-005, D-1193): thin curved strips that follow the head and carry a strand
## texture with see-through gaps and tapered tips, laid over the existing hair cap. This is how phone games draw
## believable hair cheaply: the cap gives the colour mass, the cards break up the outline and the hairline and
## add the long parts (long, wavy, ponytail). One extra draw per person, drawn only up close (like the face) and
## without shadows. Built in code from the style name; the texture is made in code too (no files).

const SEG := 6                     ## segments along a card
const NEAR_M := 18.0               ## not drawn further than this (the cap alone reads fine at a distance)

static var _tex: ImageTexture


## The head as an ellipsoid: centre offset from the head bone and radii (the head sphere in StandInHuman).
const HEAD_OFFSET := Vector3(0, 0.1, -0.005)
const HEAD_R := Vector3(0.092, 0.113, 0.105)


## The hair on the scalp (D-1260): a shell that follows the head from the crown to the hairline, thick where the
## hair has volume and thinning into the skin at the hairline (going round the ears, with sideburns in front of
## them), in place of the old scaled sphere caps with a hard edge. Its UVs run round the head (x) and down from the
## crown (y), in metres, so the PEOPLE shader draws fine strands along them.
const SCALP_DEPTH := {"buzz": 0.0025, "undercut": 0.003, "short": 0.009, "side_part": 0.01, "wavy": 0.012, "long": 0.01,
	"bun": 0.007, "ponytail": 0.006, "braid": 0.006, "curly": 0.022}
const FEATHER := 9.0                ## degrees over which the hair thins out into the skin at the hairline
static var _scalps := {}


## How far down from the crown (degrees) the scalp's hair comes at azimuth `th`: a forehead line, a notch round each
## ear, sideburns in front of them, down to the nape.
static func scalp_line(th: float) -> float:
	var a := absf(wrapf(th, -180.0, 180.0))
	for i in SCALP_KEYS.size() - 1:
		var k0: Vector2 = SCALP_KEYS[i]
		var k1: Vector2 = SCALP_KEYS[i + 1]
		if a <= k1.x:
			var t := smoothstep(0.0, 1.0, (a - k0.x) / (k1.x - k0.x))
			return lerpf(k0.y, k1.y, t)
	return SCALP_KEYS[-1].y


## [azimuth from the back (degrees), how far down from the crown] round to the face: nape, behind the ear, over the
## ear (its top is ~3.5 cm above the head bone's eye line), the sideburn in front of it, the temple, the forehead.
const SCALP_KEYS := [Vector2(0, 112), Vector2(40, 108), Vector2(70, 100), Vector2(80, 73), Vector2(99, 72),
	Vector2(106, 92), Vector2(113, 92), Vector2(124, 62), Vector2(142, 50), Vector2(162, 38), Vector2(180, 34)]


## The scalp shell for a style, in the head bone's frame (head-local, as StandInFace), with its own colours (hair,
## into the skin at the edge) and UVs. Empty for bald.
static func scalp(style: String, hair: Color, skin: Color) -> ArrayMesh:
	var key := "%s/%s/%s" % [style, hair.to_html(false), skin.to_html(false)]
	if _scalps.has(key):
		return _scalps[key]
	var depth: float = SCALP_DEPTH.get(style, 0.0)
	var mesh := ArrayMesh.new()
	if depth <= 0.0:
		_scalps[key] = mesh
		return mesh
	var nth := 72
	var nphi := 44
	var c := StandInFace.HEAD_C
	var r := StandInFace.HEAD_R
	var pts := []
	var cols := []
	var uvs := []
	for j in nphi + 1:
		var row := []
		var crow := []
		var urow := []
		for i in nth + 1:
			var th := -180.0 + 360.0 * i / nth
			var line := scalp_line(th) + FEATHER * 0.35
			var phi := line * (1.0 - pow(1.0 - float(j) / nphi, 1.7))   # rows closer together toward the hairline
			var d := dir(phi, th)
			var n := (d / r).normalized()
			var p := c + d * r
			p.z -= StandInFace.relief(p.x, p.y) * clampf(-n.z * 1.6, 0.0, 1.0)
			var edge := smoothstep(line, line - FEATHER, phi)          # 1 inside, 0 at the very edge
			var volume := 0.75 + 0.5 * cos(deg_to_rad(phi))           # fuller on top
			if style == "curly":
				volume *= 0.85 + 0.15 * sin(th * 0.21) * sin(phi * 0.37)
			row.append(p + n * (0.0004 + depth * volume * edge))
			crow.append(skin.lerp(hair, 0.25 + 0.75 * edge).darkened(0.08 * (1.0 - edge)))
			urow.append(Vector2(deg_to_rad(th) * r.x * sin(deg_to_rad(phi)), deg_to_rad(phi) * r.y))
		pts.append(row)
		cols.append(crow)
		uvs.append(urow)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := c
	for j in nphi:
		for i in nth:
			var q := [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				var vs := []
				for k in t:
					vs.append(q[k])
				var v0: Vector3 = pts[vs[0][0]][vs[0][1]]
				var v1: Vector3 = pts[vs[1][0]][vs[1][1]]
				var v2: Vector3 = pts[vs[2][0]][vs[2][1]]
				var face := (v1 - v0).cross(v2 - v0)
				if face.length() < 1e-12:
					continue   # the crown, where the rows meet
				if face.dot((v0 + v1 + v2) / 3.0 - mid) > 0.0:   # Godot's front faces are clockwise (BodyLoft._tri)
					var sw = vs[1]
					vs[1] = vs[2]
					vs[2] = sw
				for v: Array in vs:
					st.set_color(cols[v[0]][v[1]])
					st.set_uv(uvs[v[0]][v[1]])
					st.add_vertex(pts[v[0]][v[1]])
	st.index()
	st.generate_normals()
	mesh = st.commit()
	mesh.set_meta("own_colors", true)
	mesh.set_meta("own_uv", true)
	_scalps[key] = mesh
	return mesh


## Which styles have cards ("buzz" and "bald" are the cap only; "braid" is built from shapes in StandInHuman).
static func has_cards(style: String) -> bool:
	return not (style in ["buzz", "bald", "braid", ""])


## The mesh for one style, every vertex on the head bone. Empty mesh for styles without cards.
## `capped`: a cap is worn, so only the hanging parts show below it.
static func build(head_pos: Vector3, head_bone: int, style: String, color: Color, capped := false) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var cards := cards_for(style)
	if capped:
		cards = cards.filter(func(cd: Dictionary) -> bool: return float(cd.get("drop", 0.0)) > 0.0)
	if cards.is_empty():
		return mesh
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_4_WEIGHTS)
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := head_pos + HEAD_OFFSET
	var bones := PackedInt32Array([head_bone, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	for card: Dictionary in cards:
		_card(st, c, card, color, bones, weights)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
	mesh.surface_set_material(0, material())
	return mesh


## Two-sided, alpha-tested (no sorting problems, works on every tier), tinted by the vertex colour.
static func material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	# D-1536: a little light through the strands from behind, as real hair lets through
	m.backlight_enabled = true
	m.backlight = Color(0.3, 0.3, 0.3)
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED   # a highlight on cards seen edge-on flared white (D-1248)
	return m


## A strand texture: thin strands of slightly different shade, gaps between them, tips that thin out.
static func texture() -> ImageTexture:
	if _tex:
		return _tex
	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var strand: Array[float] = []
	var shade: Array[float] = []
	var ends: Array[float] = []
	for x in w:
		strand.append(1.0 if rng.randf() < 0.74 else 0.0)   # D-1536: fuller (0.62 read as thin wires)
		shade.append(rng.randf_range(0.8, 1.0))   # a touch darker than the cap: strands shade each other
		ends.append(rng.randf_range(0.6, 1.0))         # where this strand stops
	for y in h:
		var v := float(y) / (h - 1)
		for x in w:
			var edge := minf(float(x), float(w - 1 - x)) / (w * 0.5)
			var inside := smoothstep(0.0, 0.35, edge)    # cards are thinner at their edges
			var a := strand[x] * (1.0 - smoothstep(ends[x] - 0.12, ends[x], v)) * inside
			if v < 0.12:
				a = maxf(a, inside * 0.9)                 # solid at the root, so the cap never shows through
			var s := shade[x] * lerpf(0.85, 1.05, v)      # roots a little darker
			img.set_pixel(x, y, Color(s, s, s, a))
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex


## Direction on the head: `phi` degrees from the top, `th` degrees round from the back (+Z) — 180 is the face.
static func dir(phi: float, th: float) -> Vector3:
	var p := deg_to_rad(phi)
	var t := deg_to_rad(th)
	return Vector3(sin(p) * sin(t), cos(p), sin(p) * cos(t))


## How far down the hairline comes at azimuth `th`: low at the nape, above the ears at the sides, high at the
## forehead.
static func hairline(th: float) -> float:
	var a := absf(wrapf(th, -180.0, 180.0)) / 180.0
	return lerpf(112.0, 88.0, a * 2.0) if a < 0.5 else lerpf(88.0, 54.0, (a - 0.5) * 2.0)


## The cards of a style: {from, to (directions), lift, drop, width, wobble}.
static func cards_for(style: String) -> Array:
	var out: Array = []
	match style:
		"short":
			_cover(out, 24, 0.03, 0.045, 0.0)
		"side_part":
			for i in 24:   # swept from a part on the left over to the right
				var th := -180.0 + i * 15.0
				out.append({"from": dir(18, th), "to": dir(hairline(th - 28.0) * 0.97, th - 28.0), "lift": 0.04, "width": 0.05})
		"long":
			_cover(out, 22, 0.04, 0.05, 0.0)
			# D-1536: back and sides only (nothing hangs across the face), overlapping, over a darker under-layer that
			# fills the gaps: 13 cards 18 degrees apart read as a fringe of wires over a smooth helmet
			for i in 10:   # the under-layer, close over the fall of hair
				var th := -99.0 + i * 22.0
				out.append({"from": dir(20, th), "to": dir(hairline(th), th), "lift": 0.035, "drop": 0.24, "width": 0.08,
					"bulge": 0.45, "shade": 0.8})
			for i in 19:
				var th := -108.0 + i * 12.0
				out.append({"from": dir(12, th), "to": dir(hairline(th), th), "lift": 0.05, "drop": 0.27 - 0.03 * absf(th) / 108.0,
					"width": 0.07, "wobble": 0.002})
		"wavy":
			_cover(out, 22, 0.05, 0.05, 0.004)
			for i in 13:
				var th := -108.0 + i * 18.0
				out.append({"from": dir(12, th), "to": dir(hairline(th), th), "lift": 0.07, "drop": 0.13, "width": 0.06,
					"wobble": 0.012})
		"bun":
			_cover(out, 24, 0.012, 0.045, 0.0)
		"curly":
			for layer: float in [5.0, 38.0]:
				for i in 28:
					var th: float = -180.0 + i * (360.0 / 28.0) + layer * 0.3
					out.append({"from": dir(layer, th), "to": dir(minf(layer + 50.0, hairline(th)), th), "lift": 0.11,
						"width": 0.05, "wobble": 0.01})
		"ponytail":
			_cover(out, 24, 0.012, 0.045, 0.0)
			for i in 7:   # gathered at the back of the head, hanging to the upper back
				var th := -18.0 + i * 6.0
				out.append({"from": dir(78, th), "to": dir(92, th * 0.6), "lift": 0.06, "drop": 0.28, "width": 0.045,
					"wobble": 0.003})
		"undercut":
			for i in 9:   # longer on top, swept back over the crown; the sides are the buzzed cap
				var lat := -40.0 + i * 10.0
				out.append({"from": dir(50, 180.0 + lat * 0.8), "to": dir(62, lat * 0.6), "lift": 0.07, "width": 0.05})
	return out


## Cards all round from the crown to the hairline.
static func _cover(out: Array, n: int, lift: float, width: float, wobble: float) -> void:
	for i in n:
		var th := -180.0 + i * (360.0 / n)
		out.append({"from": dir(8, th), "to": dir(hairline(th) * 0.97, th), "lift": lift, "width": width, "wobble": wobble})


static func _card(st: SurfaceTool, c: Vector3, card: Dictionary, color: Color, bones: PackedInt32Array,
		weights: PackedFloat32Array) -> void:
	var from: Vector3 = card.from
	var to: Vector3 = card.to
	var lift := float(card.get("lift", 0.03))
	var drop := float(card.get("drop", 0.0))
	var width := float(card.get("width", 0.045))
	var wobble := float(card.get("wobble", 0.0))
	var bulge := float(card.get("bulge", 1.0))
	var tint := color.darkened(1.0 - float(card.get("shade", 1.0)))
	# Points along the card: over the head surface first, then hanging straight down for `drop` metres.
	var on_head := (from.angle_to(to)) * HEAD_R.y
	var total := on_head + drop
	var pts: Array[Vector3] = []
	var nrm: Array[Vector3] = []
	var end_out := Vector3(to.x, 0.0, to.z).normalized() if Vector2(to.x, to.z).length() > 0.01 else Vector3.BACK
	for s in SEG + 1:
		var t := float(s) / SEG
		var along := t * total
		var p: Vector3
		var n: Vector3
		if along <= on_head or drop <= 0.0:
			var k := along / maxf(on_head, 0.0001)
			var d := from.slerp(to, k).normalized()
			p = c + d * HEAD_R * (1.02 + lift * k)
			n = (d / HEAD_R).normalized()
		else:
			var hang := along - on_head
			var e := c + to * HEAD_R * (1.02 + lift)
			# Clear of the hair mass underneath (the long fall in StandInHuman), bulging over it the way a fall
			# of hair does: lying on it, the cards z-fought it and showed as a dark smear (D-1362).
			var f := clampf(hang / maxf(drop, 0.0001), 0.0, 1.0)
			p = e + Vector3.DOWN * hang + end_out * (0.012 + 0.014 * sin(PI * minf(f * 1.25, 1.0)) + 0.012 * f) * bulge
			n = end_out
		pts.append(p)
		nrm.append(n)
	for s in SEG:
		var a := pts[s]
		var b := pts[s + 1]
		var tan := (b - a).normalized()
		var side_a := tan.cross(nrm[s]).normalized()
		var side_b := tan.cross(nrm[s + 1]).normalized()
		var wa := width * (1.0 - 0.35 * float(s) / SEG)
		var wb := width * (1.0 - 0.35 * float(s + 1) / SEG)
		var oa := side_a * sin(float(s) * 1.7) * wobble
		var ob := side_b * sin(float(s + 1) * 1.7) * wobble
		var va := float(s) / SEG
		var vb := float(s + 1) / SEG
		var quad := [[a + oa - side_a * wa * 0.5, Vector2(0, va), nrm[s]], [a + oa + side_a * wa * 0.5, Vector2(1, va), nrm[s]],
			[b + ob - side_b * wb * 0.5, Vector2(0, vb), nrm[s + 1]], [b + ob + side_b * wb * 0.5, Vector2(1, vb), nrm[s + 1]]]
		# D-1536: clockwise seen from outside (Godot's front face), so the outside is lit with the normal as given; wound
		# the other way, every card's outside drew as a back face, its normal flipped into the head, and went dark
		for idx in [0, 2, 1, 1, 2, 3]:
			st.set_color(tint)
			st.set_uv(quad[idx][1])
			st.set_normal(quad[idx][2])
			st.set_bones(bones)
			st.set_weights(weights)
			st.add_vertex(quad[idx][0])
