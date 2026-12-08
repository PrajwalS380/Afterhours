extends "res://tests/test_case.gd"
## ACC-003 AC3: a first night played as a guest moves to the account at sign-in (only when the server is behind).


class Api:
	extends RefCounted
	var server_done: Array = []
	var sent: Array = []

	func tutorial_state() -> Dictionary:
		return {"ok": true, "data": {"done": server_done}}

	func tutorial_checkpoint(step: String, data: Dictionary = {}, replay := false) -> Dictionary:
		sent.append(step)
		return {"ok": true, "data": {}}


var _old_path := ""


func before_each() -> void:
	_old_path = TutorialProgress.path
	TutorialProgress.path = "user://test_guest_progress.cfg"
	TutorialProgress.reset()


func after_each() -> void:
	TutorialProgress.reset()
	TutorialProgress.path = _old_path


func test_guest_steps_go_to_the_account() -> void:
	before_each()
	TutorialProgress.mark("decoded")
	var api := Api.new()
	api.server_done = ["lane_done"]
	assert_eq(await TutorialProgress.sync_to_account(api), "decoded", "the furthest step on this phone")
	assert_eq(api.sent, ["decoded"], "one call: the server fills in the earlier steps")
	after_each()


func test_nothing_sent_when_the_server_knows_or_nothing_was_played() -> void:
	before_each()
	var api := Api.new()
	assert_eq(await TutorialProgress.sync_to_account(api), "", "nothing played as a guest")
	TutorialProgress.mark("garage_done")
	api.server_done = ["lane_done", "garage_done", "meera_met"]
	assert_eq(await TutorialProgress.sync_to_account(api), "", "the account is already further")
	TutorialProgress.replay = true
	api.server_done = []
	assert_eq(await TutorialProgress.sync_to_account(api), "", "a replay never sends")
	TutorialProgress.replay = false
	assert_eq(api.sent, [])
	after_each()
