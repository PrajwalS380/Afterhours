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


## One mesh (two rails and the rungs) so a ladder costs a single draw call.
func _build_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var rail := BoxMesh.new()
		rail.size = Vector3(0.05, height + 0.9, 0.05)   # rails reach above the ledge: something to hold
		st.append_from(rail, 0, Transform3D(Basis(), Vector3(side * WIDTH * 0.5, (height + 0.9) * 0.5, 0.08)))
	var y := RUNG_EVERY
	while y < height + 0.1:
		var rung := BoxMesh.new()
		rung.size = Vector3(WIDTH, 0.035, 0.035)
		st.append_from(rung, 0, Transform3D(Basis(), Vector3(0, y, 0.08)))
		y += RUNG_EVERY
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.33, 0.3)
	mat.metallic = 0.7
	mat.roughness = 0.5
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("far_fade", true)
	add_child(mi)
