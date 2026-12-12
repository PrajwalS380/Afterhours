class_name RangeDummy
extends RefCounted
## The Training Range's practice target, part by part (realism pass, D-1268): a faceless polymer range mannequin on
## a steel post in a cast-iron base. Lathed legs with knees and ankles, a pelvis, a lofted torso with a flat chest
## carrying painted scoring rings, jointed arms with seams at the shoulders and elbows, mitten hands, an egg head
## painted orange as the head zone. It has been shot before: tape patches over old holes, a few fresh ones, scuffs.
## Looks only: the hit zones stay the boxes TargetDummy has always had. Feet at the origin, facing +Z (the shooter).

const BODY := Color(0.6, 0.48, 0.32)
const SEAM := Color(0.12, 0.1, 0.08)
const HEAD := Color(0.76, 0.43, 0.3)
const RING := Color(0.12, 0.11, 0.1)
const TAPE := [Color(0.78, 0.7, 0.52), Color(0.1, 0.1, 0.1), Color(0.86, 0.84, 0.8)]
const STEEL := Color(0.22, 0.23, 0.24)
const IRON := Color(0.16, 0.16, 0.17)
const CHEST_Y := 1.3
const CHEST_Z := 0.112                ## the chest's front at the rings


## Builds the mannequin into `k` (one shared mesh: call once and cache).
static func build(k: PartKit) -> void:
	_stand(k)
	for s: float in [-1.0, 1.0]:
		_leg(k, s)
		_arm(k, s)
	# Pelvis and torso: a lofted shell, the chest flattened in front where the rings are painted.
	k.blob("polymer", BODY, Vector3(0, 0.93, 0), Vector3(0.165, 0.1, 0.105), Basis.IDENTITY, 0.55, 18, 10)
	var path := PackedVector3Array([Vector3(0, 0.95, 0), Vector3(0, 1.05, 0), Vector3(0, 1.18, 0),
		Vector3(0, CHEST_Y, 0.0), Vector3(0, 1.42, 0), Vector3(0, 1.5, 0), Vector3(0, 1.535, 0)])
	var sections := [Vector4(0.15, 0.1, 0.7, 0.0), Vector4(0.14, 0.095, 0.7, 0.0), Vector4(0.16, 0.1, 0.6, 0.0),
		Vector4(0.19, CHEST_Z, 0.5, 0.0), Vector4(0.205, 0.11, 0.55, 0.0), Vector4(0.19, 0.09, 0.7, 0.0),
		Vector4(0.1, 0.07, 0.9, 0.0)]
	k.loft("polymer", BODY, path, sections, Vector3.RIGHT, 24)
	k.torus("rubber", SEAM, Vector3(0, 0.985, 0), Vector3.UP, 0.148, 0.006, 28, 6)   # waist seam
	# Scoring rings painted on the flat of the chest: the centre spot, two rings, a cross for the centre line.
	var front := Vector3(0, CHEST_Y, CHEST_Z + 0.002)
	k.annulus("paint_matte", RING, front, Vector3.BACK, 0.0, 0.018, 0.002, 20)
	for r: float in [0.055, 0.1]:
		k.annulus("paint_matte", RING, front, Vector3.BACK, r - 0.004, r, 0.002, 32)
	k.box("paint_matte", RING, front + Vector3(0, 0.0, 0.0005), Vector3(0.003, 0.24, 0.002))
	# Neck and head.
	k.cyl("polymer", BODY, Vector3(0, 1.52, 0), Vector3(0, 1.6, 0), 0.05, 0.045, 14)
	k.torus("rubber", SEAM, Vector3(0, 1.585, 0), Vector3.UP, 0.046, 0.005, 18, 6)
	k.blob("polymer", HEAD, Vector3(0, 1.675, 0.008), Vector3(0.092, 0.118, 0.104), Basis(Vector3.RIGHT, 0.08), 0.85, 20, 14)
	k.annulus("paint_matte", RING, Vector3(0, 1.675, 0.11), Vector3.BACK, 0.028, 0.032, 0.002, 24)   # head ring
	_wear(k)


static func _stand(k: PartKit) -> void:
	# Cast-iron base with a rubber rim, a square steel post up behind the legs into a clamp under the pelvis.
	k.lathe("cast", IRON, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.3, 0.025),
		Vector2(0.27, 0.045), Vector2(0.06, 0.06), Vector2(0.0, 0.06)]), 28)
	k.torus("rubber", Color(0.06, 0.06, 0.06), Vector3(0, 0.012, 0), Vector3.UP, 0.302, 0.012, 32, 6)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		k.bolt(Vector3(cos(a) * 0.2, 0.05, sin(a) * 0.2), Vector3.UP, 0.009, Color(0.45, 0.46, 0.47))
	k.box("metal_dark", STEEL, Vector3(0, 0.47, -0.12), Vector3(0.05, 0.86, 0.05))
	k.box("metal_dark", STEEL, Vector3(0, 0.08, -0.12), Vector3(0.09, 0.04, 0.09))          # foot collar
	k.box("metal_dark", STEEL, Vector3(0, 0.88, -0.1), Vector3(0.09, 0.1, 0.09))            # clamp
	k.cyl("metal_bright", Color(0.6, 0.6, 0.6), Vector3(0.045, 0.88, -0.1), Vector3(0.09, 0.88, -0.1), 0.007, -1.0, 8)
	k.lathe("polymer", Color(0.08, 0.08, 0.08), Vector3(0.09, 0.88, -0.1), Vector3.RIGHT, PackedVector2Array([
		Vector2(0.018, 0.0), Vector2(0.018, 0.012), Vector2(0.0, 0.014)]), 10)              # wing knob


static func _leg(k: PartKit, s: float) -> void:
	var x := 0.11 * s
	k.lathe("polymer", BODY, Vector3(x, 0.0, 0.0), Vector3.UP, PackedVector2Array([
		Vector2(0.0, 0.065), Vector2(0.04, 0.07), Vector2(0.045, 0.12), Vector2(0.058, 0.26), Vector2(0.06, 0.33),
		Vector2(0.05, 0.45), Vector2(0.054, 0.5), Vector2(0.068, 0.62), Vector2(0.078, 0.76), Vector2(0.08, 0.86),
		Vector2(0.0, 0.9)]), 18)
	k.torus("rubber", SEAM, Vector3(x, 0.475, 0), Vector3.UP, 0.05, 0.0035, 20, 6)   # knee seam
	k.torus("rubber", SEAM, Vector3(x, 0.84, 0), Vector3.UP, 0.078, 0.0035, 20, 6)     # hip seam
	k.blob("polymer", BODY, Vector3(x, 0.04, 0.05), Vector3(0.048, 0.04, 0.12), Basis.IDENTITY, 0.6, 14, 8)   # foot


static func _arm(k: PartKit, s: float) -> void:
	var sh := Vector3(0.235 * s, 1.455, 0.0)
	var el := Vector3(0.29 * s, 1.18, 0.02)
	var wr := Vector3(0.31 * s, 0.94, 0.05)
	k.blob("polymer", BODY, sh, Vector3(0.058, 0.058, 0.058), Basis.IDENTITY, 0.9, 14, 10)
	k.cyl("polymer", BODY, sh + (el - sh) * 0.15, el, 0.05, 0.042, 14)
	k.blob("polymer", BODY, el, Vector3(0.043, 0.043, 0.043), Basis.IDENTITY, 0.9, 12, 8)
	k.cyl("polymer", BODY, el, wr, 0.04, 0.03, 14)
	k.torus("rubber", SEAM, sh + (el - sh) * 0.2, (el - sh).normalized(), 0.046, 0.003, 18, 6)
	k.torus("rubber", SEAM, el + (wr - el) * 0.08, (wr - el).normalized(), 0.037, 0.003, 18, 6)
	var hand_dir := (wr - el).normalized()
	k.blob("polymer", BODY, wr + hand_dir * 0.075, Vector3(0.03, 0.085, 0.045),
		Basis(Vector3.FORWARD, -0.08 * s), 0.7, 12, 8)


## Old holes taped over, a few fresh holes, scuffs where the bullets hit most: the chest, the head, the left arm.
static func _wear(k: PartKit) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7311
	for i in 14:
		var y := CHEST_Y + rng.randf_range(-0.2, 0.17)
		var x := rng.randf_range(-0.13, 0.13) * (1.0 - absf(y - CHEST_Y) * 1.5)
		var z := CHEST_Z * (1.0 - pow(absf(x) / 0.2, 3.0)) + 0.0015
		var col: Color = TAPE[i % TAPE.size()]
		var w := rng.randf_range(0.028, 0.045)
		k.box("paint_matte", col.darkened(rng.randf_range(0.0, 0.15)), Vector3(x, y, z), Vector3(w, w * rng.randf_range(0.6, 1.0), 0.0012),
			Basis(Vector3.BACK, rng.randf_range(-0.7, 0.7)))
	for i in 9:
		var y := CHEST_Y + rng.randf_range(-0.16, 0.16)
		var x := rng.randf_range(-0.12, 0.12)
		var z := CHEST_Z * (1.0 - pow(absf(x) / 0.2, 3.0)) + 0.0025
		k.annulus("paint_matte", Color(0.33, 0.25, 0.17), Vector3(x, y, z), Vector3.BACK, 0.0, 0.009, 0.0012, 10)   # torn rim
		k.annulus("paint_matte", Color(0.03, 0.03, 0.03), Vector3(x, y, z + 0.0008), Vector3.BACK, 0.0, 0.0045, 0.0012, 8)
	for i in 3:   # in the head
		var a := rng.randf_range(-0.5, 0.5)
		var p := Vector3(sin(a) * 0.094, 1.675 + rng.randf_range(-0.05, 0.05), cos(a) * 0.104 + 0.008)
		k.annulus("paint_matte", Color(0.03, 0.03, 0.03), p, Vector3(sin(a), 0, cos(a)), 0.0, 0.005, 0.002, 8)
	k.box("paint_matte", TAPE[1], Vector3(0.06, 1.72, 0.105), Vector3(0.035, 0.024, 0.0012), Basis(Vector3.BACK, 0.3))
