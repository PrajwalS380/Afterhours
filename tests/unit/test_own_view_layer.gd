extends "res://tests/test_case.gd"
## Only the body the camera follows is hidden from the first-person camera and lit by its fill light (D-1537).


func _layers(body: PlayerBody) -> Array:
	var out := []
	for m in body.find_children("*", "MeshInstance3D", true, false):
		out.append((m as MeshInstance3D).layers)
	return out


func test_only_the_followed_body_is_on_the_own_view_layer() -> void:
	var a: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(a)
	add_child(b)
	var rig: CameraRig = preload("res://game/camera/camera_rig.tscn").instantiate()
	add_child(rig)
	rig.target = a
	var own := 1 << (PlayerBody.OWN_BODY_RENDER_LAYER - 1)
	assert_true(a.is_own_view() and not b.is_own_view(), "the camera follows a only")
	assert_true(not _layers(a).is_empty() and _layers(a).all(func(l: int) -> bool: return l == own), "a's meshes are on the own-view layer")
	assert_true(_layers(b).all(func(l: int) -> bool: return l & own == 0), "b stays visible to the first-person camera")
	rig.set_view(CameraRig.View.FPP)
	for l: int in _layers(b):
		assert_true(rig.camera.cull_mask & l != 0, "another player is seen in first person")
	# spectating someone else moves the layer with the camera
	rig.target = b
	assert_true(b.is_own_view() and not a.is_own_view(), "the layer follows the camera to b")
	assert_true(_layers(a).all(func(l: int) -> bool: return l & own == 0), "a is visible again")
	for n: Node in [a, b, rig]:
		n.queue_free()
