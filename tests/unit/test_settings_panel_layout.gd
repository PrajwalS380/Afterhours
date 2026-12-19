extends "res://tests/test_case.gd"
## The in-match settings panel opens centred, fits the screen, and closes from the ✕ in its header
## (owner's phone test 2026-12-12: it opened bottom-right in the tutorial and could not be closed).


func test_panel_is_centred_inside_the_screen_and_closes() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := SettingsPanel.new()
	layer.add_child(panel)
	await get_tree().process_frame
	await get_tree().process_frame
	var screen := panel.get_viewport_rect()
	var r := panel.get_global_rect()
	assert_true(screen.encloses(r), "inside the screen: %s in %s" % [r, screen])
	assert_between(r.get_center().x, screen.get_center().x - 2.0, screen.get_center().x + 2.0, "centred across")
	assert_between(r.get_center().y, screen.get_center().y - 2.0, screen.get_center().y + 2.0, "centred down")
	var x := panel.find_child("Close", true, false) as Button
	assert_true(x != null, "a close button in the header")
	assert_true(screen.encloses(x.get_global_rect()), "the close button is on screen")
	assert_true(x.get_global_rect().get_center().x > r.get_center().x, "on the right")
	var closed := [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	x.pressed.emit()
	assert_true(closed[0], "✕ closes the panel")
	layer.free()
