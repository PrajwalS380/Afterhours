class_name ClubFront
extends RefCounted
## The Nightclub's frontage, part by part (realism pass, D-1478), in place of the two flat glowing bars it had.
## Frame: origin at the Nightclub sector's centre; the club is the 40 × 30 m, two-floor block centred 15 m north,
## its south face (with the door) at z = 0.15, its west face at x = −20.15, its roof at y = 6.
##   • a rooftop name sign: "VELVET" bent in glass neon tube (bevelled bends, dark electrode caps where each tube
##     ends and turns back into the raceway, glass standoffs), on a painted raceway bar, held up by a steel frame
##     of box posts with back braces, base plates and bolts, a transformer box and its conduit;
##   • an entrance canopy over the door: steel channel frame, a dark fascia with neon along its top and bottom
##     edges, a deck with a drip lip, tie rods back to wall plates, and a row of lit discs underneath;
##   • thin neon outline tubes on clips along the roof edge of the south and west faces.
## All the glowing glass uses the sector's neon material, so a power cut switches it off with the rest.

const NAME := "VELVET"
const TUBE_R := 0.045
const GLASS := Color(1, 1, 1)
const STEEL := Color(0.075, 0.075, 0.08)
const PAINT := Color(0.035, 0.02, 0.04)
const FASCIA := Color(0.1, 0.03, 0.08)

## Letter strokes in a unit box (x 0..1 left to right, y 0..1 bottom to top); each stroke is one bent tube.
const STROKES := {
	"V": [[Vector2(0, 1), Vector2(0.5, 0), Vector2(1, 1)]],
	"E": [[Vector2(0.95, 1), Vector2(0, 1), Vector2(0, 0), Vector2(0.95, 0)], [Vector2(0, 0.52), Vector2(0.75, 0.52)]],
	"L": [[Vector2(0, 1), Vector2(0, 0), Vector2(0.9, 0)]],
	"T": [[Vector2(0, 1), Vector2(1, 1)], [Vector2(0.5, 1), Vector2(0.5, 0)]],
}


static func build(k: PartKit, neon: Material) -> void:
	k.custom_mats["neon"] = neon
	_roof_sign(k)
	_canopy(k)
	_outline(k, Vector3(-19.7, 6.85, 0.15), Vector3(19.7, 6.85, 0.15), Vector3(0, 0, 1))
	_outline(k, Vector3(-20.15, 6.85, -29.6), Vector3(-20.15, 6.85, -0.5), Vector3(-1, 0, 0))


## A stroke's points with each bend bevelled into three (glass is bent round a radius, never a sharp corner).
static func bent(pts: Array, r: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i == 0 or i == pts.size() - 1:
			out.append(p)
			continue
		var a := (pts[i - 1] - p) as Vector3
		var b := (pts[i + 1] - p) as Vector3
		var ra := minf(r, a.length() * 0.4)
		var rb := minf(r, b.length() * 0.4)
		out.append(p + a.normalized() * ra)
		out.append(p + (a.normalized() * ra + b.normalized() * rb) * 0.22)
		out.append(p + b.normalized() * rb)
	return out


static func _roof_sign(k: PartKit) -> void:
	var lw := 1.15          # letter width
	var lh := 1.8           # letter height
	var gap := 0.38
	var total := NAME.length() * lw + (NAME.length() - 1) * gap
	var y0 := 7.5           # letters' foot, clear of the 1 m parapet
	var z := -0.55          # tube centre line
	var rz := z - 0.1       # raceway face
	# Raceway: a painted bar behind the letters' middle, with end caps.
	var ry := y0 + lh * 0.5
	k.box("paint", PAINT, Vector3(0, ry, rz - 0.05), Vector3(total + 0.5, 0.16, 0.1))
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", STEEL, Vector3(sx * (total * 0.5 + 0.26), ry, rz - 0.05), Vector3(0.02, 0.2, 0.12))
	# The letters.
	for i in NAME.length():
		var left := -total * 0.5 + i * (lw + gap)
		for stroke: Array in STROKES[NAME[i]]:
			var pts := []
			for q: Vector2 in stroke:
				pts.append(Vector3(left + q.x * lw, y0 + q.y * lh, z))
			var path := bent(pts, 0.11)
			k.tube("neon", GLASS, path, TUBE_R, 8)
			# Each end: a dark electrode cap, and the tube turning back into the raceway.
			for e: Vector3 in [path[0], path[path.size() - 1]]:
				k.cyl("metal_dark", STEEL, e + Vector3(0, 0, -0.005), e + Vector3(0, 0, -0.07), 0.03, 0.028, 8)
				k.cyl("rubber", Color(0.02, 0.02, 0.02), e + Vector3(0, 0, -0.07), Vector3(e.x, lerpf(e.y, ry, 0.5), rz), 0.008, -1.0, 5)
			# Glass standoffs every ~0.4 m along the stroke, from the tube back to the raceway's plane.
			var run := 0.0
			for j in range(1, path.size()):
				var a := path[j - 1]
				var b := path[j]
				var seg := a.distance_to(b)
				run += seg
				if run > 0.4:
					run = 0.0
					var m := (a + b) * 0.5
					k.cyl("glass", Color(0.7, 0.75, 0.75), m + Vector3(0, 0, -TUBE_R), m + Vector3(0, 0, -0.1), 0.012, 0.016, 6)
	# Ladder rails the letters' standoffs reach, top and bottom.
	for yy: float in [y0 + 0.08, y0 + lh - 0.08]:
		k.box("metal_dark", STEEL, Vector3(0, yy, rz - 0.03), Vector3(total + 0.3, 0.03, 0.03))
	# Steel frame: box posts, back braces to the roof, base plates with bolts.
	var top := y0 + lh + 0.18
	for px: float in [-total * 0.5 - 0.1, -total * 0.17, total * 0.17, total * 0.5 + 0.1]:
		k.box("metal_dark", STEEL, Vector3(px, (6.0 + top) * 0.5, rz - 0.14), Vector3(0.08, top - 6.0, 0.08))
		var foot := Vector3(px, 6.02, rz - 1.5)
		var head := Vector3(px, top - 0.25, rz - 0.18)
		k.box("metal_dark", STEEL, (foot + head) * 0.5, Vector3(0.05, 0.05, foot.distance_to(head)),
			Basis.looking_at((head - foot).normalized(), Vector3.UP))
		for at: Vector3 in [Vector3(px, 6.0, rz - 0.14), foot]:
			k.box("metal_dark", STEEL, at + Vector3(0, 0.006, 0), Vector3(0.22, 0.012, 0.22))
			for b: Vector2 in [Vector2(-0.08, -0.08), Vector2(0.08, -0.08), Vector2(-0.08, 0.08), Vector2(0.08, 0.08)]:
				k.cyl("metal", Color(0.3, 0.3, 0.32), at + Vector3(b.x, 0.012, b.y), at + Vector3(b.x, 0.032, b.y), 0.009, -1.0, 6)
	for yy: float in [6.35, top - 0.04]:
		k.box("metal_dark", STEEL, Vector3(0, yy, rz - 0.14), Vector3(total + 0.35, 0.06, 0.06))
	# Transformer box on the roof by the left post, and its conduit up into the raceway.
	var tb := Vector3(-total * 0.5 + 0.4, 6.0, rz - 0.6)
	k.box("paint", Color(0.16, 0.17, 0.17), tb + Vector3(0, 0.22, 0), Vector3(0.42, 0.44, 0.26))
	k.box("metal_dark", STEEL, tb + Vector3(0, 0.45, 0), Vector3(0.46, 0.02, 0.3))
	k.tube("metal", Color(0.25, 0.25, 0.26), PackedVector3Array([tb + Vector3(0.12, 0.44, 0), tb + Vector3(0.12, 0.6, 0),
		tb + Vector3(0.12, 0.62, 0.3), Vector3(tb.x + 0.12, ry - 0.08, rz - 0.1)]), 0.012, 6)


static func _canopy(k: PartKit) -> void:
	var w := 4.4
	var depth := 1.5
	var y := 2.8            # underside
	var t := 0.32           # fascia height
	var f := 0.15           # wall face
	var cz := f + depth * 0.5
	# Deck, with a drip lip and a channel frame round it.
	k.box("paint", PAINT, Vector3(0, y + t - 0.03, cz), Vector3(w, 0.04, depth))
	k.box("metal_dark", STEEL, Vector3(0, y + t + 0.01, f + depth), Vector3(w + 0.04, 0.025, 0.04))
	for sx: float in [-1.0, 1.0]:
		k.box("metal_dark", STEEL, Vector3(sx * w * 0.5, y + t * 0.5, cz), Vector3(0.06, t, depth))
	k.box("metal_dark", STEEL, Vector3(0, y + 0.02, cz), Vector3(w, 0.04, depth - 0.1))
	# Fascia and its two neon edges.
	k.box("paint", FASCIA, Vector3(0, y + t * 0.5, f + depth - 0.02), Vector3(w, t, 0.05))
	for yy: float in [y + 0.05, y + t - 0.05]:
		k.tube("neon", GLASS, PackedVector3Array([Vector3(-w * 0.5 + 0.08, yy, f + depth + 0.03),
			Vector3(w * 0.5 - 0.08, yy, f + depth + 0.03)]), 0.016, 8)
		for sx: float in [-1.0, 1.0]:
			k.cyl("metal_dark", STEEL, Vector3(sx * (w * 0.5 - 0.08), yy, f + depth + 0.03), Vector3(sx * (w * 0.5 - 0.02), yy, f + depth + 0.03), 0.024, -1.0, 8)
	# Lit discs underneath.
	for i in 4:
		var x := -w * 0.5 + w * (i + 0.5) / 4.0
		k.cyl("metal_dark", STEEL, Vector3(x, y + 0.04, cz), Vector3(x, y + 0.0, cz), 0.075, -1.0, 12)
		k.cyl("neon", GLASS, Vector3(x, y + 0.002, cz), Vector3(x, y - 0.004, cz), 0.055, -1.0, 12)
	# Tie rods from the front corners back up to plates on the wall, with turnbuckles.
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sx * (w * 0.5 - 0.1), y + t, f + depth - 0.06)
		var b := Vector3(sx * (w * 0.5 - 0.1), y + t + 1.1, f + 0.02)
		k.cyl("metal", Color(0.22, 0.22, 0.23), a, b, 0.012, -1.0, 6)
		k.cyl("metal_dark", STEEL, a.lerp(b, 0.45), a.lerp(b, 0.6), 0.02, -1.0, 6)
		k.box("metal_dark", STEEL, b + Vector3(0, 0, -0.005), Vector3(0.14, 0.18, 0.012))
		k.cyl("metal", Color(0.3, 0.3, 0.32), b + Vector3(0, 0.05, 0), b + Vector3(0, 0.05, 0.02), 0.01, -1.0, 6)
	# The wall plate the canopy's back edge hangs on.
	k.box("metal_dark", STEEL, Vector3(0, y + t * 0.5, f + 0.02), Vector3(w, t, 0.04))


## A neon line along a wall just under the roof: the tube, its clips and standoffs every ~1.2 m, end electrodes.
static func _outline(k: PartKit, a: Vector3, b: Vector3, out: Vector3) -> void:
	var off := out * 0.13
	k.tube("neon", GLASS, PackedVector3Array([a + off, b + off]), 0.035, 8)
	for e: Vector3 in [a, b]:
		var dir := (b - a).normalized() * (1.0 if e == b else -1.0)
		k.cyl("metal_dark", STEEL, e + off, e + off + dir * 0.06, 0.024, -1.0, 8)
		k.cyl("rubber", Color(0.02, 0.02, 0.02), e + off + dir * 0.06, e + out * 0.01 + dir * 0.06, 0.007, -1.0, 5)
	var n := int(a.distance_to(b) / 1.2)
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		k.cyl("glass", Color(0.7, 0.75, 0.75), p + out * 0.01, p + off - out * 0.017, 0.01, 0.013, 6)
		k.box("metal_dark", STEEL, p + out * 0.012, Vector3(0.05, 0.05, 0.05) * (Vector3.ONE - out.abs() * 0.8))
