extends "res://tests/test_case.gd"
## Customizable on-screen buttons (CBT-010): move, resize, opacity, 3 saved layouts, reset.
## Uses a throwaway settings file so the phone's real settings are never touched.

const TEST_PATH := "user://test_hud_settings.cfg"


func _begin() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	Settings.load_from_disk(TEST_PATH)


func _end() -> void:
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func _make_touch() -> TouchControls:
	var tc := TouchControls.new()
	add_child(tc)
	return tc


func _centre(tc: TouchControls, id: String) -> Vector2:
	return (tc.layout[id][0] as Vector2) * tc.get_viewport_rect().size


func test_defaults_when_nothing_saved() -> void:
	_begin()
	var tc := _make_touch()
	assert_eq(tc.layout["jump"][0], TouchControls.DEFAULT_LAYOUT["jump"][0])
	assert_eq(HudLayouts.active_slot(), 0)
	tc.free()
	_end()


func test_saved_layout_moves_resizes_and_fades_buttons() -> void:
	_begin()
	HudLayouts.save_slot(1, {"jump": [0.5, 0.5, 1.5, 0.4]})
	var tc := _make_touch()
	assert_eq(tc.layout["jump"][0], Vector2(0.5, 0.5))
	assert_near(tc.layout["jump"][1], 1.5, 0.001)
	assert_near(tc.opacity["jump"], 0.4, 0.001)
	assert_eq(tc.button_at(tc.get_viewport_rect().size * 0.5, false), "jump", "tapping the new spot hits JUMP")
	assert_eq(tc.layout["fire"][0], TouchControls.DEFAULT_LAYOUT["fire"][0], "untouched buttons stay put")
	tc.free()
	_end()


func test_sanitize_rejects_junk_and_clamps() -> void:
	var clean := HudLayouts.sanitize({"jump": [2.0, -1.0, 9.0, 0.0], "nope": [0.1, 0.1, 1, 1], "fire": "bad"})
	assert_eq(clean.keys(), ["jump"])
	assert_eq(clean["jump"], [1.0, 0.0, HudLayouts.MAX_SIZE, HudLayouts.MIN_OPACITY])


func test_labels_survive_a_layout_change() -> void:
	_begin()
	var tc := _make_touch()
	tc.set_button_label("interact", "PICK UP")
	tc.apply_layout({"interact": [0.4, 0.4, 1.0, 1.0]})
	assert_eq(tc.layout["interact"][2], "PICK UP")
	tc.free()
	_end()


func test_editor_drag_resize_save_and_switch_layouts() -> void:
	_begin()
	var tc := _make_touch()
	tc.set_button_visible("bandage", false)
	var editor := HudEditor.new()
	editor.setup(tc)
	add_child(editor)
	assert_false(tc.enabled, "controls are off while editing")
	assert_eq(tc.button_at(_centre(tc, "bandage"), true), "bandage", "hidden buttons can be edited too")

	# Drag CROUCH to the middle of the screen with a finger.
	var screen := tc.get_viewport_rect().size
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = _centre(tc, "crouch")
	editor._input(press)
	assert_eq(editor.selected, "crouch")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = screen * 0.5
	editor._input(drag)
	press.pressed = false
	editor._input(press)
	assert_true((tc.layout["crouch"][0] as Vector2).distance_to(Vector2(0.5, 0.5)) < 0.01, "moved live")

	editor._size_slider.value = 1.4
	editor._opacity_slider.value = 0.5
	assert_near(tc.layout["crouch"][1], 1.4, 0.001)
	assert_near(tc.opacity["crouch"], 0.5, 0.001)

	# Off-screen drags are kept on screen.
	editor.move_selected_to(Vector2(-500, -500))
	assert_true(_centre(tc, "crouch").x >= tc.button_radius("crouch") - 0.5)

	editor._show_slot(2)
	assert_eq(tc.layout["crouch"][0], TouchControls.DEFAULT_LAYOUT["crouch"][0], "layout 3 is still default")
	editor._show_slot(0)
	editor.save()
	assert_true(tc.enabled, "controls back on")
	assert_eq(HudLayouts.active_slot(), 0)
	assert_near(HudLayouts.active()["crouch"][2], 1.4, 0.001, "saved to the phone")

	# Reloading from disk gives the same layout (survives an app restart).
	Settings.load_from_disk(TEST_PATH)
	assert_near(HudLayouts.load_slot(0)["crouch"][3], 0.5, 0.001)
	editor.free()
	tc.free()
	_end()


func test_editor_cancel_and_reset() -> void:
	_begin()
	HudLayouts.save_slot(0, {"jump": [0.3, 0.3, 1.0, 1.0]})
	var tc := _make_touch()
	var editor := HudEditor.new()
	editor.setup(tc)
	add_child(editor)
	editor.select("fire")
	editor.move_selected_to(Vector2(100, 100))
	editor.cancel()
	assert_eq(tc.layout["fire"][0], TouchControls.DEFAULT_LAYOUT["fire"][0], "cancel throws changes away")
	editor.free()

	editor = HudEditor.new()
	editor.setup(tc)
	add_child(editor)
	editor.reset_slot()
	assert_eq(tc.layout["jump"][0], TouchControls.DEFAULT_LAYOUT["jump"][0], "reset shows defaults")
	editor.save()
	assert_true(HudLayouts.active().is_empty(), "reset layout saved")
	editor.free()
	tc.free()
	_end()


func test_settings_panel_opens_editor() -> void:
	_begin()
	var tc := _make_touch()
	var panel := SettingsPanel.new()
	panel.touch = tc
	add_child(panel)
	var editor := panel.open_hud_editor()
	assert_false(panel.visible)
	editor.cancel()
	assert_true(panel.visible, "back to settings after closing the editor")
	panel.free()
	tc.free()
	_end()
