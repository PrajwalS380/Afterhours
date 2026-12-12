extends "res://tests/test_case.gd"
## Cloth creases where it bends (D-1266): BodyLoft.crease puts them behind the knee, inside the elbow, across the lap,
## round the hem and the waist, never on skin or shoes; the body mesh carries them in UV2.x for the PEOPLE shader.


func _ring(rings: Array, y: float) -> Array:
	for r: Array in rings:
		if absf((r[0] as Vector3).y - y) < 0.001 and r[3] != "shoe":
			return r
	return []


func test_creases_follow_the_bend() -> void:
	var leg := BodyLoft.leg(1.0, 1.0)
	var knee := _ring(leg, 0.48)
	assert_true(BodyLoft.crease(knee, Vector3.BACK) > BodyLoft.crease(knee, Vector3.FORWARD) * 2.0, "behind the knee more than in front")
	assert_true(BodyLoft.crease(_ring(leg, 0.72), Vector3.BACK) == 0.0, "the middle of the thigh stays smooth")
	var hem := _ring(leg, 0.10)
	assert_true(BodyLoft.crease(hem, Vector3.FORWARD) > 0.3, "the hem stacks on the shoe")
	var top := _ring(leg, 0.94)
	assert_true(BodyLoft.crease(top, Vector3.FORWARD) > BodyLoft.crease(top, Vector3.BACK), "across the lap, not the seat")
	var arm := BodyLoft.arm(1.0, 1.0)
	var elbow := _ring(arm, 1.18)
	assert_true(BodyLoft.crease(elbow, Vector3.FORWARD) > BodyLoft.crease(elbow, Vector3.BACK) * 2.0, "inside the elbow")
	for r: Array in arm:
		if r[3] == "skin":
			assert_true(BodyLoft.crease(r, Vector3.FORWARD) == 0.0, "skin never creases")
	assert_true(BodyLoft.crease(_ring(arm, 1.488), Vector3.UP) == 0.0, "the shoulders' slope stays smooth")


func test_the_body_mesh_carries_its_creases() -> void:
	Greybox.force_realism = true
	var h := StandInHuman.new()
	add_child(h)
	var arr := h.mesh_instance().mesh.surface_get_arrays(0)
	var uv2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	assert_true(uv2.size() == cols.size(), "every vertex has a crease value")
	var creased := 0
	var skin_creased := 0
	for i in uv2.size():
		if uv2[i].x > 0.05:
			creased += 1
			if absf(cols[i].a - BodyLoft.KIND.skin) < 0.01:
				skin_creased += 1
	assert_true(creased > 200, "the clothes crease in places (%d)" % creased)
	assert_eq(skin_creased, 0, "never the skin")
	Greybox.force_realism = false
	h.queue_free()
