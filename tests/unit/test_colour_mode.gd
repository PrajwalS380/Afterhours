extends "res://tests/test_case.gd"
## Colour-blind modes (UX-004, D-1072).

const SettingsPanel := preload("res://game/ui/settings_panel.gd")


## Rough colour-vision simulation (Machado et al. 2009, severity 1.0) to check the palettes really separate.
static func _simulate(c: Color, m: String) -> Vector3:
	var v := Vector3(c.r, c.g, c.b)
	var rows := {
		"protanopia": [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)],
		"deuteranopia": [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)],
		"tritanopia": [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)],
	}
	if not rows.has(m):
		return v
	var r: Array = rows[m]
	return Vector3(r[0].dot(v), r[1].dot(v), r[2].dot(v)).clamp(Vector3.ZERO, Vector3.ONE)


func test_three_presets_and_all_roles() -> void:
	assert_eq(ColourMode.MODES.size(), 4, "Normal plus three colour-blind presets (AC1)")
	for m in ColourMode.MODES:
		for role in ColourMode.ROLES:
			assert_true(ColourMode.PALETTES[m].has(role), "%s has %s" % [m, role])
		assert_eq((ColourMode.PALETTES[m].teams as Array).size(), 6, "%s has 6 team colours" % m)


func test_ally_and_enemy_stay_apart_for_each_eye() -> void:
	# Seen through each colour-blindness, ally vs enemy (and enemy vs objective) must differ clearly.
	for m in ["protanopia", "deuteranopia", "tritanopia"]:
		var ally := _simulate(ColourMode.get_color("ally", m), m)
		var enemy := _simulate(ColourMode.get_color("enemy", m), m)
		var obj := _simulate(ColourMode.get_color("objective", m), m)
		assert_true(ally.distance_to(enemy) > 0.45, "%s: ally vs enemy %.2f" % [m, ally.distance_to(enemy)])
		assert_true(enemy.distance_to(obj) > 0.2, "%s: enemy vs objective %.2f" % [m, enemy.distance_to(obj)])
	# The normal palette's red/cyan collapse for deuteranopes more than the preset's do (why presets exist).
	var n_gap := _simulate(ColourMode.get_color("ally", "normal"), "deuteranopia").distance_to(
		_simulate(ColourMode.get_color("enemy", "normal"), "deuteranopia"))
	var d_gap := _simulate(ColourMode.get_color("ally", "deuteranopia"), "deuteranopia").distance_to(
		_simulate(ColourMode.get_color("enemy", "deuteranopia"), "deuteranopia"))
	assert_true(d_gap > n_gap, "the preset separates ally/enemy better than normal (%.2f > %.2f)" % [d_gap, n_gap])


func test_mode_changes_ui_and_team_colours() -> void:
	ColourMode.set_mode("deuteranopia")
	assert_eq(ColourMode.mode(), "deuteranopia")
	assert_eq(UiKit.BAD, ColourMode.get_color("enemy"), "UiKit status colours follow the mode (AC2)")
	assert_eq(UiKit.OK, ColourMode.get_color("safe"))
	assert_eq(ColourMode.team(1), ColourMode.PALETTES.deuteranopia.teams[1])
	ColourMode.set_mode("bogus")
	assert_eq(ColourMode.mode(), "normal", "unknown values fall back to Normal")
	assert_eq(UiKit.BAD, Color("ff5d5d"))


func test_settings_preview_updates() -> void:
	var panel := SettingsPanel.new()
	add_child(panel)
	var preview := panel.find_child("ColourPreview", true, false) as HFlowContainer
	assert_true(preview != null, "the setting shows a preview (AC4)")
	var first := (preview.get_child(0) as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(first.border_color, ColourMode.get_color("enemy", "normal"))
	var btn := panel.find_child("Mode_tritanopia", true, false) as Button
	btn.pressed.emit()
	assert_eq(ColourMode.mode(), "tritanopia")
	await get_tree().process_frame
	var chip := preview.get_child(0) as PanelContainer
	var st := chip.get_theme_stylebox("panel") as StyleBoxFlat
	assert_eq(st.border_color, ColourMode.get_color("enemy", "tritanopia"))
	var lbl := chip.get_child(0) as Label
	assert_true(lbl.text.begins_with("▼"), "each mark has a shape as well as a colour (AC3)")
	ColourMode.set_mode("normal")
	panel.queue_free()
	await get_tree().process_frame
