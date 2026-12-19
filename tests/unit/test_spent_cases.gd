extends "res://tests/test_case.gd"
## Spent cases (D-1269): thrown out to the right of the gun, tumbling, bouncing at most twice, lying on their side a
## few seconds, then gone. Brass for the pistol, SMG and rifles, a red hull for the shotgun, nothing for the taser.


func _fx() -> ShotFx:
	var fx := ShotFx.new()
	add_child(fx)
	if fx._case_mm.is_empty():   # the Low tier skips them; build them anyway for the test
		fx._build_cases()
	return fx


func test_a_case_flies_right_bounces_and_lies_down() -> void:
	var fx := _fx()
	var muzzle := Vector3(0, 1.4, 0)
	var dir := Vector3.FORWARD
	fx.eject("kestrel_ar", muzzle, dir)
	assert_eq(fx._cases.size(), 1, "one case per shot")
	var c: Dictionary = fx._cases[0]
	var right := dir.cross(Vector3.UP)
	assert_true((c.vel as Vector3).dot(right) > 1.5 and (c.vel as Vector3).y > 0.5, "thrown out right and up")
	var landed_at := -1
	var bounced := false
	for i in 150:
		fx._step_cases(1.0 / 30.0)
		bounced = bounced or int(c.bounces) > 0
		if c.rest and landed_at < 0:
			landed_at = i
	assert_true(bounced, "it rings off the ground before it stops")
	assert_true(landed_at > 0 and landed_at < 60, "it comes to rest within two seconds")
	assert_true((c.pos as Vector3).y < float(c.ground) + 0.01, "it lies on the ground")
	var up := ShotFx.case_transform(c).basis.y.normalized()
	assert_true(absf(up.y) < 0.05, "on its side")
	assert_true(fx._case_mm[0].visible, "the brass is drawn")
	for i in int(ShotFx.CASE_REST * 30.0) + 5:
		fx._step_cases(1.0 / 30.0)
	assert_true(float(c.life) <= 0.0 and not fx._case_mm[0].visible, "gone after a few seconds")
	fx.free()


func test_each_gun_throws_its_own_case() -> void:
	var fx := _fx()
	fx.eject("volt_t2", Vector3.ZERO, Vector3.FORWARD)
	assert_eq(fx._cases.size(), 0, "the taser throws nothing")
	fx.eject("breaker", Vector3.ZERO, Vector3.FORWARD)
	fx.eject("vesper9", Vector3.ZERO, Vector3.FORWARD)
	fx.eject("longshot", Vector3.ZERO, Vector3.FORWARD)
	assert_eq(int(fx._cases[0].kind), 1, "the shotgun: a hull")
	assert_true((fx._cases[1].size as Vector2).y < 0.5, "the pistol's case is short")
	assert_true((fx._cases[2].size as Vector2).y > 1.2, "the rifle's is long")
	for i in ShotFx.CASINGS + 5:
		fx.eject("mamba", Vector3.ZERO, Vector3.FORWARD)
	assert_eq(fx._cases.size(), ShotFx.CASINGS, "a fixed pool: the oldest are reused")
	fx._step_cases(0.01)
	assert_true(fx._case_mm[0].multimesh.instance_count == ShotFx.CASINGS, "one MultiMesh for all the brass")
	fx.free()
