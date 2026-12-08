extends "res://tests/test_case.gd"
## HUB-002 AC2 + edge case: counts and typical wait on the online modes; no server → greyed with the reason.

const TEST_PATH := "user://test_mode_stats.cfg"


class FakeApi:
	extends RefCounted
	var up := true

	func signed_in() -> bool:
		return true

	func mm_stats() -> Dictionary:
		return {"ok": true, "data": {"servers_up": up, "modes": {
			"last_call": {"playing": 12, "searching": 3, "wait_s": 21}, "clue_hunt": {"playing": 0, "searching": 1, "wait_s": 4}}}}


func test_stats_line() -> void:
	var boot = load("res://game/scenes/boot/boot.gd")
	assert_eq(boot.stats_line({"playing": 12, "searching": 3, "wait_s": 21}), "12 playing · 3 searching · usually about 20 s")
	assert_eq(boot.stats_line({"playing": 0, "searching": 0, "wait_s": 4}), "0 playing · 0 searching · usually under 10 s")
	assert_eq(boot.stats_line({"playing": 1, "searching": 0, "wait_s": 150}), "1 playing · 0 searching · usually about 3 min")


func _open(up: bool) -> Control:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_from_disk(TEST_PATH)
	Settings.set_value("profile", "intro_seen", true)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	var api := FakeApi.new()
	api.up = up
	lobby.api = api
	lobby.open_mode_select()
	await get_tree().process_frame
	await get_tree().process_frame
	return lobby


func _done(lobby: Control) -> void:
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_online_modes_show_counts() -> void:
	var lobby := await _open(true)
	var online: Button = lobby.mode_cards["online"]
	assert_true(online.text.ends_with("12 playing · 3 searching · usually about 20 s"), online.text)
	assert_true((lobby.mode_cards["clue_hunt"] as Button).text.ends_with("0 playing · 1 searching · usually under 10 s"))
	assert_false((lobby.mode_cards["bots"] as Button).text.contains("playing"), "offline modes have no counts")
	_done(lobby)


func test_no_server_greys_online_modes() -> void:
	var lobby := await _open(false)
	var online: Button = lobby.mode_cards["online"]
	assert_true(online.disabled, "edge case: no server → offline modes only")
	assert_true(online.text.contains("No game server online right now"))
	assert_false((lobby.mode_cards["bots"] as Button).disabled)
	_done(lobby)
