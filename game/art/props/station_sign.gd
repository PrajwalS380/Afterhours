class_name StationSign
extends RefCounted
## The Sodium Bay station's name sign over the street (realism pass, D-1487), in place of the glowing text that
## floated above the canopy. Frame: origin at the box's centre, the lit face towards +z.
##   • a backlit box: a white lit face, a dark housing, an aluminium frame round the face, a drip cap on top and a
##     bolt at each corner;
##   • the line's badge on the left: a green disc with a white "1" (the line is fictional, so is the badge);
##   • the name "SODIUM BAY" in navy letters;
##   • two square steel legs down to the canopy, each with a base plate, a raking brace behind and a cable conduit
##     down the right leg.

const NAVY := Color(0.01, 0.03, 0.12)
const ALU := Color(0.5, 0.52, 0.55)
const STEEL := Color(0.1, 0.11, 0.12)
const LINE_GREEN := Color(0.02, 0.3, 0.1)
const W := 6.8
const H := 1.0
const DEPTH := 0.32
const LEG := 0.9          ## from the box's bottom down to the canopy


static func build(k: PartKit, glow: Material) -> void:
	k.custom_mats["box_glow"] = glow
	var z := DEPTH * 0.5
	k.box("box_glow", Color.WHITE, Vector3(0, 0, z + 0.002), Vector3(W - 0.1, H - 0.1, 0.006))
	k.box("paint", Color(0.14, 0.15, 0.16), Vector3.ZERO, Vector3(W, H, DEPTH))
	for sy: float in [-1.0, 1.0]:
		k.box("metal", ALU, Vector3(0, sy * (H * 0.5 - 0.025), z + 0.012), Vector3(W + 0.02, 0.05, 0.03))
	for sx: float in [-1.0, 1.0]:
		k.box("metal", ALU, Vector3(sx * (W * 0.5 - 0.025), 0, z + 0.012), Vector3(0.05, H, 0.03))
		k.box("metal", ALU, Vector3(sx * W * 0.5, 0, 0), Vector3(0.02, H, DEPTH + 0.02))
		for sy: float in [-1.0, 1.0]:
			k.cyl("metal", ALU.darkened(0.3), Vector3(sx * (W * 0.5 - 0.025), sy * (H * 0.5 - 0.025), z + 0.026),
				Vector3(sx * (W * 0.5 - 0.025), sy * (H * 0.5 - 0.025), z + 0.036), 0.012, -1.0, 8)
	k.box("metal", ALU, Vector3(0, H * 0.5 + 0.01, 0.02), Vector3(W + 0.08, 0.014, DEPTH + 0.08))   # drip cap
	# The line badge.
	var e := Vector3(-W * 0.5 + 0.55, 0, z + 0.006)
	k.cyl("paint", LINE_GREEN, e, e + Vector3(0, 0, 0.006), 0.37, -1.0, 32)
	k.cyl("paint", Color(0.92, 0.94, 0.96), e - Vector3(0, 0, 0.001), e + Vector3(0, 0, 0.005), 0.41, -1.0, 32)
	_letters(k, "1", Vector3(e.x - 2.5 * 0.07, 0, e.z + 0.008), 0.07, Color(0.95, 0.96, 0.98))
	# The name.
	_letters(k, "SODIUM BAY", Vector3(-W * 0.5 + 1.25, 0, z + 0.008), 0.086, NAVY)
	# The legs, the braces and the conduit.
	for sx: float in [-1.0, 1.0]:
		var x := sx * (W * 0.5 - 0.9)
		var foot := Vector3(x, -H * 0.5 - LEG, -0.02)
		k.box("metal", STEEL, Vector3(x, -H * 0.5 - LEG * 0.5, -0.02), Vector3(0.09, LEG + 0.1, 0.09))
		k.box("metal", STEEL, foot + Vector3(0, 0.01, 0), Vector3(0.24, 0.02, 0.24))
		for bx: float in [-1.0, 1.0]:
			for bz: float in [-1.0, 1.0]:
				k.cyl("metal", ALU.darkened(0.4), foot + Vector3(bx * 0.085, 0.02, bz * 0.085), foot + Vector3(bx * 0.085, 0.045, bz * 0.085), 0.012, -1.0, 6)
		k.tube("metal", STEEL, PackedVector3Array([Vector3(x, 0.1, -DEPTH * 0.5 - 0.02), foot + Vector3(0, 0.02, -0.75)]), 0.03, 6)
		k.box("metal", STEEL, foot + Vector3(0, 0.01, -0.75), Vector3(0.16, 0.02, 0.16))
	var cx := W * 0.5 - 0.9 + 0.08
	k.tube("paint", Color(0.2, 0.21, 0.22), PackedVector3Array([Vector3(cx, -H * 0.5 + 0.05, -0.1), Vector3(cx, -H * 0.5 - 0.1, -0.1),
		Vector3(cx, -H * 0.5 - LEG + 0.03, -0.1)]), 0.016, 6)


## `text` in the sign font, left edge at `at.x`, centred on `at.y`, `px` metres a pixel.
static func _letters(k: PartKit, text: String, at: Vector3, px: float, ink: Color) -> void:
	var top := at.y + 3.5 * px
	for run: Array in FixtureParts.letter_runs(text):
		var x0: float = at.x + (run[0] + run[2] * 0.5) * px
		var y: float = top - (run[1] + 0.5) * px
		k.box("paint", ink, Vector3(x0, y, at.z), Vector3(run[2] * px + px * 0.1, px * 1.1, 0.006))
