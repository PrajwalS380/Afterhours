class_name Ladder
extends Node3D
## A ladder up a wall (CBT-001 AC1). Place it with its origin on the ground against the wall and its +Z pointing
## away from the wall (where the climber stands). Bodies find ladders through the "ladder" group; climbing itself is
## in PlayerBody.apply_command() like every other move (T-19). No collision: the wall behind it is the solid part.

const GROUP := "ladder"
const WIDTH := 0.5
const RUNG_EVERY := 0.3

@export var height := 3.0                ## m from the ground to the ledge you step onto


func _ready() -> void:
	add_to_group(GROUP)
	if DisplayServer.get_name() != "headless":
		_build_mesh()


## [bottom, top, out] in world space: where the climb starts, the ledge height above it, and the side to stand on.
func data() -> Array:
	var out := global_transform.basis.z
	out.y = 0.0
	return [global_position, global_position + Vector3(0, height, 0), out.normalized()]


## A fixed steel wall ladder (D-1444): flat-bar stringers with round rungs, wall brackets every 1.5 m on base plates
## with anchor bolts, the stringers running on above the ledge to grab-rail tops bent back to the wall, foot plates,
## and close up the weld beads, the knurled bands on the rungs and rust at the feet. The main mesh is one draw call
## (one material); the close-up layer is a second one that only exists near you.
func _build_mesh() -> void:
	var k := PartKit.new()
	var key := "ladder_%.2f" % height
	if not PartKit.cached(key):
		parts(k, height)
	var made := k.commit(self, "Ladder", 260.0, key)
	for mi in made:
		if mi:
			(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if made[0]:
		(made[0] as MeshInstance3D).set_meta("far_fade", true)


static func parts(k: PartKit, h: float) -> void:
	var galv := Color(0.42, 0.43, 0.41)
	var z := 0.1                          # the stringers' middle, out from the wall (where the climber's hands are)
	var top := h + 0.9
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDTH * 0.5 + 0.006)
		k.box("metal", galv, Vector3(x, top * 0.5, z), Vector3(0.012, top, 0.065))                  # stringer
		k.box("metal", galv, Vector3(x, top + 0.006, z - 0.08), Vector3(0.012, 0.012, 0.18))         # bent back over
		k.box("metal", galv, Vector3(x, top - 0.2, z - 0.165), Vector3(0.012, 0.4, 0.012))           # down to the wall
		k.box("metal", galv.darkened(0.1), Vector3(x, 0.004, z), Vector3(0.09, 0.008, 0.12))        # foot plate
		var b := 1.0
		while b < top - 0.2:                                                                    # wall brackets
			k.box("metal", galv, Vector3(x, b, z * 0.5 - 0.005), Vector3(0.01, 0.05, z - 0.02))
			k.box("metal", galv.darkened(0.08), Vector3(x, b, 0.006), Vector3(0.1, 0.12, 0.012))
			b += 1.5
	var y := RUNG_EVERY
	while y < h + 0.1:
		k.cyl("metal", galv.lightened(0.04), Vector3(-WIDTH * 0.5, y, z), Vector3(WIDTH * 0.5, y, z), 0.0135, -1.0, 8)
		y += RUNG_EVERY
	k.fine = true
	for side: float in [-1.0, 1.0]:
		var x := side * (WIDTH * 0.5 + 0.006)
		var b := 1.0
		while b < top - 0.2:
			for dy: float in [-0.035, 0.035]:   # anchor bolts with their nuts
				k.cyl("metal_bright", Color(0.6, 0.6, 0.57), Vector3(x, b + dy, 0.012), Vector3(x, b + dy, 0.03), 0.007, -1.0, 6)
			b += 1.5
		k.box("metal_dark", Color(0.28, 0.17, 0.09), Vector3(x, 0.09, z), Vector3(0.014, 0.18, 0.067))   # rust at the foot
		y = RUNG_EVERY
		while y < h + 0.1:   # weld beads where the rungs pass through
			k.cyl("metal", galv.darkened(0.15), Vector3(x - side * 0.008, y, z), Vector3(x - side * 0.016, y, z), 0.02, -1.0, 8)
			y += RUNG_EVERY
	y = RUNG_EVERY
	while y < h + 0.1:
		for i in 3:   # the knurled band down the middle of each rung
			k.cyl("metal_dark", galv.darkened(0.35), Vector3(-0.1 + i * 0.07, y, z), Vector3(-0.07 + i * 0.07, y, z), 0.0142, -1.0, 8)
		y += RUNG_EVERY
	k.fine = false
