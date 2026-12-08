extends "res://tests/test_case.gd"
## GFX-004 AC3 / GFX-001 AC7: phone heat lowers effects one step per warning; GFX-001 edge case: a one-time note
## in the match HUD when the fallback lowers what the player picked by hand.


func test_warning_only_when_heat_rises_to_moderate_or_more() -> void:
	assert_false(ThermalWatch.is_warning(0, 1), "light: no")
	assert_true(ThermalWatch.is_warning(1, 2), "moderate: yes")
	assert_false(ThermalWatch.is_warning(2, 2), "staying hot: not again")
	assert_true(ThermalWatch.is_warning(2, 3), "hotter: one more step")
	assert_false(ThermalWatch.is_warning(3, 1), "cooling down: no")
	assert_true(ThermalWatch.is_warning(1, 2), "hot again after cooling: yes")


func test_feed_counts_warnings_and_desktop_has_no_sensor() -> void:
	var w := ThermalWatch.new()
	add_child(w)
	assert_false(w.available, "no thermal API off Android: the frame-time fallback stays the safety net")
	var got: Array = []
	w.warned.connect(func(s: int) -> void: got.append(s))
	for s in [0, 1, 2, 2, 3, 1, 2]:
		w.feed(s)
	assert_eq(got, [2, 3, 2])
	w.queue_free()


func test_graphics_has_the_watch_and_a_warning_steps_down() -> void:
	assert_true(Graphics.thermal != null)
	var before := Graphics.ladder.step
	var max_before := Graphics.ladder.max_step
	Graphics.ladder.max_step = maxi(max_before, before + 1)
	Graphics.thermal_warning()
	assert_eq(Graphics.ladder.step, before + 1, "one step down per warning")
	Graphics.ladder.step = before
	Graphics.ladder.max_step = max_before
	Graphics.refresh()


func test_hud_shows_the_lowered_note_for_a_few_seconds() -> void:
	var hud := CombatHud.new()
	add_child(hud)
	Graphics.auto_lowered.emit("Lowered some effects to keep the game smooth")
	hud._process(0.0)
	assert_true(hud._toast_label.text.contains("Lowered some effects"))
	hud._toasts[0][0] -= 3.0                       # 3 s later: still there (normal toasts last 2 s)
	hud._process(0.0)
	assert_true(hud._toast_label.text.contains("Lowered some effects"))
	hud._toasts[0][0] -= 3.0
	hud._process(0.0)
	assert_false(hud._toast_label.text.contains("Lowered some effects"), "gone after 5 s")
	hud.queue_free()
