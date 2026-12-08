extends "res://tests/test_case.gd"
## SP-006: the Training Range works with no network and grants nothing offline.

const TEST_PATH := "user://test_offline_settings.cfg"


func test_training_range_makes_no_backend_requests() -> void:
	Settings.load_from_disk(TEST_PATH)
	var status_before: int = BackendService.status
	BackendService.status = BackendService.Status.FAILED     # no network
	var before: int = BackendService.requests_made
	var range_scene: Node = load("res://game/scenes/training/training_range.tscn").instantiate()
	add_child(range_scene)
	await get_tree().process_frame
	range_scene.start_tutorial()
	var p: PlayerBody = range_scene.player
	assert_true(p != null, "the range runs and has a player")
	for i in 45:
		p.global_position += Vector3(0.1, 0, 0)
		await get_tree().physics_frame
	assert_eq(BackendService.requests_made, before, "nothing sent: no rewards, no progress, no network needed")
	range_scene.free()
	BackendService.status = status_before
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_offline_note_says_nothing_is_earned() -> void:
	var boot := load("res://game/scenes/boot/boot.gd")
	var note: String = boot.offline_note(BackendService.Status.FAILED)
	assert_true(note.contains("Training Range") and note.contains("nothing offline earns"), note)
	assert_eq(boot.offline_note(BackendService.Status.CONNECTED), "", "signed in: no note")


func test_mode_select_shows_the_note_offline() -> void:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	var status_before: int = BackendService.status
	BackendService.status = BackendService.Status.NOT_CONFIGURED
	var page: Control = lobby.open_mode_select()
	var labels := page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(labels.any(func(t: String) -> bool: return t.begins_with("You're offline.")), str(labels))
	BackendService.status = status_before
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)
