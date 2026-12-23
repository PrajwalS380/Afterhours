extends "res://tests/test_case.gd"
## Warm and dry (chapter 8, piece 17).

const RAINY := {"temperature": 19.0, "wind": 4.0, "rain": 0.8}


func _minutes(n: KvNeeds, m: float, air: Dictionary, place := {}, effort := 0.3, dt := 0.5) -> void:
	for i in int(m * 60.0 / dt):
		n.step(dt, air, place, effort)


func test_a_whole_wet_night_without_shelter() -> void:
	var n := KvNeeds.new()
	var told := []
	n.sign_wanted.connect(func(w: String) -> void: told.append(w))
	_minutes(n, 6.0, RAINY)
	assert_true(n.wet > 95.0, "soaked after six minutes: %.0f" % n.wet)
	assert_true(n.warmth > 85.0, "but not cold yet: %.0f" % n.warmth)
	_minutes(n, 34.0, RAINY)
	assert_true(n.warmth > 5.0 and n.warmth < 40.0, "forty minutes hurt but don't end the night: %.0f" % n.warmth)
	assert_eq(told[0], "wet", "first sign")
	assert_true(told.count("wet") == 1 and told.count("cold") <= 1, "each told once")


func test_a_fire_mends_it_in_a_few_minutes() -> void:
	var n := KvNeeds.new()
	n.restore({"warmth": 20, "wet": 100})
	assert_eq(n.job_time(), 2.0, "cold hands are slow")
	_minutes(n, 3.0, RAINY, {"roof": 1.0, "walls": 0.8, "fire": 1.0}, 0.0)
	assert_true(n.warmth > 90.0, "warm: %.0f" % n.warmth)
	assert_true(n.wet < 35.0, "nearly dry: %.0f" % n.wet)
	assert_eq(n.job_time(), 1.0, "good hands")


func test_found_clothes_help() -> void:
	var bare := KvNeeds.new()
	var coat := KvNeeds.new()
	coat.coat = {"rain": 0.9, "wind": 0.7, "warm": 0.3}
	_minutes(bare, 15.0, RAINY)
	_minutes(coat, 15.0, RAINY)
	assert_true(coat.wet < 40.0 and coat.warmth > bare.warmth + 12.0, "a raincoat: %.0f against %.0f" % [coat.warmth, bare.warmth])


func test_mountain_cold_ends_in_the_nearest_shelter() -> void:
	var n := KvNeeds.new()
	var out := [0]
	n.blacked_out.connect(func() -> void: out[0] += 1)
	_minutes(n, 30.0, {"temperature": -20.0, "wind": 8.0, "rain": 0.0})
	assert_eq(out[0], 1, "once, not every tick")
	n.wake_up()
	assert_true(n.warmth >= 40.0, "wakes able to act")
	var dressed := KvNeeds.new()
	dressed.coat = {"rain": 0.5, "wind": 0.9, "warm": 0.95}
	_minutes(dressed, 30.0, {"temperature": -20.0, "wind": 8.0, "rain": 0.0})
	assert_true(dressed.warmth > 40.0, "right clothes carry you through: %.0f" % dressed.warmth)


func test_step_length_doesnt_matter() -> void:
	var a := KvNeeds.new()
	var b := KvNeeds.new()
	_minutes(a, 20.0, RAINY, {}, 0.3, 0.5)
	_minutes(b, 20.0, RAINY, {}, 0.3, 0.05)
	assert_near(a.warmth, b.warmth, 0.3, "same night on every phone")


func test_broken_numbers_harm_nobody() -> void:
	var n := KvNeeds.new()
	n.step(0.5, {"temperature": NAN, "wind": INF, "rain": "much"}, {"roof": null, "fire": -9})
	n.restore({"warmth": NAN, "wet": 5000})
	assert_eq(n.warmth, 100.0, "warmth")
	assert_eq(n.wet, 100.0, "wet, within its limits")
	n.step(1e9, RAINY)
	assert_true(n.warmth > 90.0, "a long pause (phone asleep) doesn't freeze you")
