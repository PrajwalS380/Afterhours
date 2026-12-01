extends "res://tests/test_case.gd"
## Health / downed / revive rules (CBT-004, CBT-005) — pure logic.


func test_damage_then_downed_with_teammate() -> void:
	var v := Vitals.new()
	assert_eq(v.take_damage(60.0, true), Vitals.Life.ALIVE)
	assert_eq(v.take_damage(50.0, true), Vitals.Life.DOWNED)
	assert_near(v.health, 0.0, 0.001)


func test_straight_to_dead_without_teammate() -> void:
	var v := Vitals.new()
	assert_eq(v.take_damage(120.0, false), Vitals.Life.DEAD)


func test_bleed_out_after_30_seconds() -> void:
	var v := Vitals.new()
	v.take_damage(200.0, true)
	for i in 29 * 30:
		v.tick(1.0 / 30.0, false)
	assert_eq(v.life, Vitals.Life.DOWNED, "still alive at 29 s")
	for i in 2 * 30:
		v.tick(1.0 / 30.0, false)
	assert_eq(v.life, Vitals.Life.DEAD, "bled out by 31 s")


func test_being_revived_pauses_bleeding_and_completes() -> void:
	var v := Vitals.new()
	v.take_damage(200.0, true)
	var done := false
	for i in int(Vitals.REVIVE_TIME * 30) + 1:
		v.tick(1.0 / 30.0, true)
		done = v.add_revive(1.0 / 30.0) or done
	assert_true(done)
	assert_eq(v.life, Vitals.Life.ALIVE)
	assert_near(v.health, Vitals.REVIVED_HEALTH, 0.001)


func test_interrupted_revive_starts_over() -> void:
	var v := Vitals.new()
	v.take_damage(200.0, true)
	for i in 60:
		v.add_revive(1.0 / 30.0)
	v.tick(1.0 / 30.0, false)   # reviver stepped away
	assert_near(v.revive_progress, 0.0, 0.001)


func test_finishing_a_downed_player() -> void:
	var v := Vitals.new()
	v.take_damage(150.0, true)
	assert_eq(v.take_damage(60.0, true), Vitals.Life.DOWNED)
	assert_eq(v.take_damage(60.0, true), Vitals.Life.DEAD, "downed players can be finished")
