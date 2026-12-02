extends "res://tests/test_case.gd"
## Automatic quality fallback (GFX-001, D-65): the ladder logic with synthetic frame times.


func _run(l: FallbackLadder, from: float, to: float, ms: float, fps: float = 30.0) -> Array:
	var changes: Array = []
	var t := from
	while t < to:
		var c := l.feed(t, ms)
		if c != 0:
			changes.append([t, c])
		t += 1.0 / fps
	return changes


func test_steps_down_after_ten_slow_seconds() -> void:
	var l := FallbackLadder.new()
	l.budget_ms = 33.3
	l.max_step = 5
	var ch := _run(l, 0.0, 14.0, 45.0)
	assert_eq(ch.size(), 1, "one step down")
	assert_between(float(ch[0][0]), 12.0, 13.0, "only after 10 s over budget (plus the 2.5 s warm-up)")
	assert_eq(l.step, 1)


func test_short_spike_is_ignored() -> void:
	var l := FallbackLadder.new()
	l.budget_ms = 33.3
	assert_eq(_run(l, 0.0, 8.0, 20.0).size(), 0)
	assert_eq(_run(l, 8.0, 10.0, 80.0).size(), 0, "a 2-second spike never steps")
	assert_eq(_run(l, 10.0, 30.0, 20.0).size(), 0)
	assert_eq(l.step, 0)


func test_steps_up_only_after_a_calm_minute_and_not_near_combat() -> void:
	var l := FallbackLadder.new()
	l.budget_ms = 33.3
	l.step = 2
	assert_eq(_run(l, 0.0, 50.0, 15.0).size(), 0, "not before 60 s")
	l.note_combat(55.0)
	var ch := _run(l, 50.0, 66.0, 15.0)
	assert_eq(ch.size(), 1, "steps up once combat is 10 s old")
	assert_true(float(ch[0][0]) >= 65.0, "never within 10 s of combat")
	assert_eq(l.step, 1)


func test_never_past_the_ends() -> void:
	var l := FallbackLadder.new()
	l.budget_ms = 16.7
	l.max_step = 2
	_run(l, 0.0, 200.0, 60.0)
	assert_eq(l.step, 2, "stops at max_step")
	l.step = 0
	_run(l, 200.0, 400.0, 5.0)
	assert_eq(l.step, 0, "never below 0")


func test_thermal_warning_steps_down_at_once() -> void:
	var l := FallbackLadder.new()
	assert_eq(l.thermal_warning(1.0), 1)
	assert_eq(l.step, 1)


func test_ladder_maps_to_tiers_and_cuts() -> void:
	var H := Graphics.Tier.HIGH
	assert_eq(Graphics.effective(H, 0), {"tier": H, "cuts": 0})
	assert_eq(Graphics.effective(H, 5), {"tier": H, "cuts": 5})
	assert_eq(Graphics.effective(H, 6), {"tier": Graphics.Tier.MEDIUM, "cuts": 0}, "after all cuts: the next tier")
	assert_eq(Graphics.effective(Graphics.Tier.LOW, 9), {"tier": Graphics.Tier.LOW, "cuts": 5}, "never below Low")
	assert_eq(Graphics.max_step_for(H), 17)


func test_cuts_follow_the_ladder_order() -> void:
	var M := Graphics.Tier.MEDIUM
	var base := Graphics.cut_profile(M, 0)
	assert_true(base.volumetric and base.ssr)
	assert_false(Graphics.cut_profile(M, 1).volumetric, "1: volumetric fog first")
	assert_true(Graphics.cut_profile(M, 1).ssr)
	assert_false(Graphics.cut_profile(M, 2).ssr, "2: reflections")
	assert_eq(int(Graphics.cut_profile(M, 3).shadow_size), int(base.shadow_size) / 2, "3: shadows")
	assert_eq(int(Graphics.cut_profile(M, 4).rain), int(base.rain) / 2, "4: rain")
	assert_true(float(Graphics.cut_profile(M, 5).scale) < float(base.scale), "5: resolution")
	assert_true(float(Graphics.cut_profile(Graphics.Tier.LOW, 5).scale) >= Graphics.MIN_SCALE)


func test_fog_is_fair_on_every_tier_and_step() -> void:
	for t in [Graphics.Tier.LOW, Graphics.Tier.MEDIUM, Graphics.Tier.HIGH]:
		assert_true(bool(Graphics.PROFILES[t].fog), "distance fog on every tier, so Low never sees further")
	var env := Environment.new()
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	var root := Node3D.new()
	root.add_child(we)
	Settings.set_value("graphics", "quality_tier", "high")
	Graphics.refresh()
	Graphics.ladder.step = 1
	Graphics.apply(root)
	if Graphics.auto_fallback_active():
		assert_false(env.volumetric_fog_enabled, "step 1 removes volumetric fog")
		assert_true(env.fog_enabled and env.fog_density >= 0.03, "…and replaces it with distance fog that hides as much")
	Graphics.ladder.step = 0
	Settings.set_value("graphics", "quality_tier", "auto")
	Graphics.refresh()
	root.free()
