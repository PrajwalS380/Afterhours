extends "res://tests/test_case.gd"
## The range's practice target as a mannequin part by part (D-1268): the look stands over the same hit boxes and
## falls with them; with realism off it is the plain boxes as before.


func test_the_mannequin_stands_over_the_same_hit_boxes() -> void:
	Greybox.force_realism = true
	var d := TargetDummy.new()
	add_child(d)
	var man := d.find_child("Mannequin", true, false) as MeshInstance3D
	assert_true(man != null, "a mannequin is built")
	var zones := []
	var shown := 0
	for hb in d.find_children("*", "Hitbox", true, false):
		zones.append((hb as Hitbox).zone)
		for ch in hb.get_children():
			if ch is MeshInstance3D and (ch as MeshInstance3D).visible:
				shown += 1
	assert_eq(zones.size(), 6, "head, torso and four limbs still take the hits")
	assert_eq(shown, 0, "the plain boxes are hidden under it")
	if man:
		var box := man.mesh.get_aabb()
		assert_true(box.size.y > 1.7 and box.size.y < 1.85, "person-sized (%.2f m)" % box.size.y)
		assert_true(box.position.y > -0.01, "stands on the ground")
		assert_true(man.get_parent() == d.get_child(0), "falls over with the figure when knocked down")
	Greybox.force_realism = false
	d.queue_free()
	var plain := TargetDummy.new()
	add_child(plain)
	assert_true(plain.find_child("Mannequin", true, false) == null, "without realism: the plain boxes")
	plain.queue_free()
