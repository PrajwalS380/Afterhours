extends "res://tests/test_case.gd"
## GFX-005 AC2: big solid map boxes become occluders; glass, neon, water and small props don't.

var _root: Node3D


func _setup() -> void:
	_root = Node3D.new()
	add_child(_root)


func _cleanup() -> void:
	remove_child(_root)
	_root.free()


func test_which_boxes_hide_things() -> void:
	assert_true(GreyboxBatch.occludes("wall", Vector3(10, 4, 0.3)), "a wall piece")
	assert_true(GreyboxBatch.occludes("container", Vector3(2.4, 2.6, 6)), "a container")
	assert_true(GreyboxBatch.occludes("floor", Vector3(20, 0.3, 12)), "a floor hides the hall below")
	assert_false(GreyboxBatch.occludes("glass", Vector3(10, 4, 0.1)), "glass is see-through")
	assert_false(GreyboxBatch.occludes("neon_pink", Vector3(6, 3, 0.1)))
	assert_false(GreyboxBatch.occludes("crate", Vector3(1, 1, 1)), "small props don't")
	assert_false(GreyboxBatch.occludes("wall", Vector3(0.25, 6, 0.25)), "a lamp post doesn't")


func test_one_occluder_per_piece_with_the_right_shape() -> void:
	_setup()
	var batch := GreyboxBatch.new(_root, Greybox.new(_root))
	batch.box("docks", Vector3(0, 2, 0), Vector3(10, 4, 0.3), "wall")
	batch.box("docks", Vector3(5, 2, 5), Vector3(10, 4, 0.3), "wall", Vector3(0, 90, 0))
	batch.box("docks", Vector3(0, 2, 9), Vector3(10, 4, 0.1), "glass")
	batch.box("docks", Vector3(0, 0.5, 3), Vector3(6, 1, 2), "car", Vector3.ZERO, false)   # not solid
	batch.finish()
	var occ := _root.find_children("*", "OccluderInstance3D", true, false)
	assert_eq(occ.size(), 1, "one per chunk")
	var shape: ArrayOccluder3D = (occ[0] as OccluderInstance3D).occluder
	assert_eq(shape.vertices.size(), 16, "two walls × 8 corners; glass and props left out")
	assert_eq(shape.indices.size(), 72, "12 triangles each")
	var lo := INF
	var hi := -INF
	for v in shape.vertices.slice(8, 16):
		lo = minf(lo, v.x)
		hi = maxf(hi, v.x)
	assert_near(lo, 4.85, 0.01, "the turned wall keeps its rotation (0.3 m thick along x)")
	assert_near(hi, 5.15, 0.01)
	_cleanup()


func test_occluders_can_be_switched_off() -> void:
	_setup()
	var batch := GreyboxBatch.new(_root, Greybox.new(_root))
	batch.occluders = false
	batch.box("docks", Vector3(0, 2, 0), Vector3(10, 4, 0.3), "wall")
	batch.finish()
	assert_eq(_root.find_children("*", "OccluderInstance3D", true, false).size(), 0)
	_cleanup()
