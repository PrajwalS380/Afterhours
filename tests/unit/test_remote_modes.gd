extends "res://tests/test_case.gd"
## HUB-002 AC4: modes come and go through remote config (flags `mode_<id>`, value `mode_order`), no app release.

const Boot := preload("res://game/scenes/boot/boot.gd")


func _ids(modes: Array) -> Array:
	return modes.map(func(m: Array) -> String: return m[0])


func test_no_config_shows_every_mode_in_code_order() -> void:
	assert_eq(_ids(Boot.visible_modes(Boot.MODES, {}, {})), _ids(Boot.MODES))


func test_a_flag_hides_a_mode_but_bots_always_stays() -> void:
	var ids := _ids(Boot.visible_modes(Boot.MODES, {"mode_clue_hunt": false, "mode_bots": false}, {}))
	assert_false(ids.has("clue_hunt"), "switched off by the owner")
	assert_true(ids.has("bots"), "LAST CALL vs bots can't be switched off: there is always something to play")
	assert_eq(ids.size(), Boot.MODES.size() - 1)


func test_order_from_config_puts_listed_modes_first() -> void:
	var ids := _ids(Boot.visible_modes(Boot.MODES, {}, {"mode_order": ["case_files", "online"]}))
	assert_eq(ids.slice(0, 2), ["case_files", "online"])
	assert_eq(ids.size(), Boot.MODES.size(), "the rest keep their places after them")
	assert_eq(_ids(Boot.visible_modes(Boot.MODES, {}, {"mode_order": "junk"})), _ids(Boot.MODES), "a bad value is ignored")
