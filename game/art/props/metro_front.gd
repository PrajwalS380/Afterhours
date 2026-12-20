class_name MetroFront
extends RefCounted
## The metro station's entrance, part by part (realism pass, D-1481), in place of the long pink bar it had.
## Frame: origin at the foot of the hall's south door, on the wall's centre line; front +z (the wall's face at
## z = 0.15); the door is 2.2 m wide and 2.4 m tall, the first-floor windows start 4 m up.
##   • a backlit station-name box along the canopy's front edge: a white face with the name "BANDAR" (port) in navy letters and
##     "METRO" smaller beside it, the line's emblem (a navy disc with a white wave and a rail under it, fictional),
##     an aluminium frame and a drip cap;
##   • a cantilevered glass canopy: a wall beam, five tapered steel arms with knee braces, glass panes between with
##     glazing bars, a downpipe at one end, and three lit discs underneath.
## The lit face and discs use the material passed in, which a power cut switches off.

const NAVY := Color(0.01, 0.03, 0.12)
const ALU := Color(0.5, 0.52, 0.55)
const STEEL := Color(0.1, 0.11, 0.12)


static func build(k: PartKit, glow: Material) -> void:
	k.custom_mats["box_glow"] = glow
	_name_box(k)
	_canopy(k)


static func _name_box(k: PartKit) -> void:
	# On the canopy's front edge (the wall above the door has the first floor's window units on it).
	var w := 6.6
	var h := 0.62
	var mid := Vector3(0, 2.76, 0.15 + 2.4 + 0.13)
	var z := mid.z + 0.1                           # the lit face
	k.box("box_glow", Color.WHITE, Vector3(mid.x, mid.y, z), Vector3(w - 0.08, h - 0.08, 0.006))
	k.box("paint", Color(0.14, 0.15, 0.16), mid, Vector3(w, h, 0.2))
	for sy: float in [-1.0, 1.0]:
		k.box("metal", ALU, mid + Vector3(0, sy * (h * 0.5 - 0.02), 0.102), Vector3(w + 0.02, 0.045, 0.03))
	for sx: float in [-1.0, 1.0]:
		k.box("metal", ALU, mid + Vector3(sx * (w * 0.5 - 0.02), 0, 0.102), Vector3(0.045, h, 0.03))
		k.box("metal", ALU, mid + Vector3(sx * w * 0.5, 0, 0), Vector3(0.02, h, 0.22))
	k.box("metal", ALU, mid + Vector3(0, h * 0.5 + 0.01, 0), Vector3(w + 0.06, 0.012, 0.24))   # drip cap
	# The emblem: a navy disc with a white wave and a rail under it.
	var e := Vector3(-2.35, mid.y, z + 0.004)
	k.cyl("paint", NAVY, e, e + Vector3(0, 0, 0.006), 0.25, -1.0, 28)
	var wave := PackedVector3Array()
	for i in 13:
		var t := float(i) / 12.0
		wave.append(e + Vector3(-0.16 + 0.32 * t, 0.045 + 0.045 * sin(t * TAU * 1.5), 0.008))
	k.tube("paint", Color(0.92, 0.94, 0.96), wave, 0.017, 6)
	k.box("paint", Color(0.92, 0.94, 0.96), e + Vector3(0, -0.09, 0.008), Vector3(0.32, 0.03, 0.006))
	for i in 5:
		k.box("paint", Color(0.92, 0.94, 0.96), e + Vector3(-0.13 + i * 0.065, -0.12, 0.008), Vector3(0.018, 0.04, 0.006))
	# The name, then "METRO" smaller: navy letters on the lit face.
	_letters(k, "BANDAR", Vector3(-1.95, mid.y, z + 0.006), 0.062)
	_letters(k, "METRO", Vector3(0.4, mid.y - 0.06, z + 0.006), 0.042)


## `text` in the sign font, left edge at `at.x`, centred on `at.y`, `px` metres a pixel.
static func _letters(k: PartKit, text: String, at: Vector3, px: float) -> void:
	var top := at.y + 3.5 * px
	for run: Array in FixtureParts.letter_runs(text):
		var x0: float = at.x + (run[0] + run[2] * 0.5) * px
		var y: float = top - (run[1] + 0.5) * px
		k.box("paint", NAVY, Vector3(x0, y, at.z), Vector3(run[2] * px + px * 0.1, px * 1.1, 0.006))


static func _canopy(k: PartKit) -> void:
	var f := 0.15
	var w := 6.4
	var out := 2.4
	var y := 2.72               # underside at the wall
	# Wall beam.
	k.box("metal_dark", STEEL, Vector3(0, y + 0.09, f + 0.06), Vector3(w + 0.1, 0.18, 0.12))
	# Arms: tapered I-ish beams falling slightly to the front, each with a knee brace to the wall.
	var arms := 5
	for i in arms:
		var x := -w * 0.5 + w * i / float(arms - 1)
		var a := Vector3(x, y + 0.1, f + 0.12)
		var b := Vector3(x, y + 0.02, f + out)
		k.loft("metal_dark", STEEL, PackedVector3Array([a, b]), [Vector4(0.04, 0.12, 0.2, 0.0), Vector4(0.035, 0.05, 0.2, 0.0)], Vector3.RIGHT, 8)
		var kb := Vector3(x, y - 0.55, f + 0.02)
		var kt := Vector3(x, y + 0.04, f + 0.95)
		k.box("metal_dark", STEEL, (kb + kt) * 0.5, Vector3(0.035, 0.035, kb.distance_to(kt)), Basis.looking_at((kt - kb).normalized(), Vector3.UP))
		k.box("metal_dark", STEEL, Vector3(x, y - 0.55, f + 0.008), Vector3(0.12, 0.18, 0.016))
		k.bolt(Vector3(x, y - 0.5, f + 0.016), Vector3.BACK)
	# Glass between the arms, with a bar across the middle of each pane.
	for i in arms - 1:
		var x0 := -w * 0.5 + w * i / float(arms - 1)
		var x1 := -w * 0.5 + w * (i + 1) / float(arms - 1)
		var cx := (x0 + x1) * 0.5
		var mid := Vector3(cx, y + 0.13, f + out * 0.5 + 0.06)
		var tilt := Basis(Vector3.RIGHT, 0.035)
		k.box("glass", Color(0.55, 0.65, 0.7), mid, Vector3(x1 - x0 - 0.06, 0.012, out - 0.1), tilt)
		k.box("metal", ALU, mid + Vector3(0, 0.012, 0), Vector3(x1 - x0 - 0.06, 0.015, 0.03), tilt)
	# Gutter along the front, its downpipe at one end into the ground.
	var gz := f + out + 0.02
	k.tube("metal", ALU.darkened(0.25), PackedVector3Array([Vector3(w * 0.5 + 0.02, y + 0.02, gz), Vector3(w * 0.5 + 0.1, y - 0.08, gz - 0.1),
		Vector3(w * 0.5 + 0.1, y - 0.3, f + 0.12), Vector3(w * 0.5 + 0.1, 0.12, f + 0.12), Vector3(w * 0.5 + 0.1, 0.02, f + 0.3)]), 0.035, 8)
	# Lit discs under the canopy.
	for x: float in [-2.0, 0.0, 2.0]:
		var p := Vector3(x, y + 0.02, f + out * 0.55)
		k.cyl("metal_dark", STEEL, p + Vector3(0, 0.05, 0), p, 0.09, -1.0, 14)
		k.cyl("box_glow", Color.WHITE, p, p + Vector3(0, -0.006, 0), 0.07, -1.0, 14)
