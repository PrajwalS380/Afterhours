class_name KvGreyLane
extends Node3D
## A grey practice lane to walk in while the real one is built: a flat piece, a slope of 1 in 8, eight real steps, a
## landing with a wall and a low ledge. Steps are made the way every stair must be: a smooth ramp for the body on
## layer 1, and the true treads for the feet on layer 5 (KvWalker.FEET_LAYER).

const RISE := 0.17
const GO := 0.28
const STEPS := 8
const STAIR_Z := -14.0                   ## the lane runs towards −Z


func _ready() -> void:
	box(Vector3(0, -0.25, 0), Vector3(8, 0.5, 12))
	var up := atan(1.0 / 8.0)
	var slope := box(Vector3(0, 0.5, -10), Vector3(8, 0.5, 8.0 / cos(up)))
	slope.rotation.x = up
	slope.position = Vector3(0, 0.5, -10) - slope.basis.y * 0.25
	stairs(Vector3(0, 1.0, STAIR_Z), STEPS, 8.0)
	var top := 1.0 + STEPS * RISE
	var end := STAIR_Z - STEPS * GO
	box(Vector3(0, top - 0.25, end - 4.0), Vector3(8, 0.5, 8))
	box(Vector3(0, top + 1.5, end - 8.1), Vector3(8, 3, 0.2))
	box(Vector3(4.1, 2.5, -9), Vector3(0.2, 6, 30))
	box(Vector3(-2.0, top + 0.225, end - 5.0), Vector3(1.6, 0.45, 0.6))


func box(at: Vector3, size: Vector3, layer := 1, seen := true) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1 << (layer - 1)
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	if seen:
		var m := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45, 0.44, 0.42)
		mat.roughness = 0.9
		mesh.material = mat
		m.mesh = mesh
		b.add_child(m)
	b.position = at
	add_child(b)
	return b


func stairs(from: Vector3, n: int, wide: float) -> void:
	for i in n:
		var h := RISE * (i + 1)
		box(from + Vector3(0, h * 0.5, -GO * (i + 0.5)), Vector3(wide, h, GO), KvWalker.FEET_LAYER)
	# The ramp touches the front edges of the treads, one tread early at the foot.
	var long := Vector2(GO * n, RISE * n)
	var a := long.angle()
	var ramp := box(Vector3.ZERO, Vector3(wide, 0.2, long.length()), 1, false)
	ramp.rotation.x = a
	ramp.position = from + Vector3(0, long.y * 0.5, GO * 0.0 - long.x * 0.5) - ramp.basis.y * 0.1
