extends "res://tests/test_case.gd"
## AVA-009: wave, toast, high five (paired), laugh, salute, sit; no mocking emotes over downed players.


func test_the_six_emotes_and_rules() -> void:
	assert_eq(Emotes.ALL, ["wave", "toast", "high_five", "laugh", "salute", "sit", "sleep"])
	assert_eq(Emotes.solo(), ["wave", "laugh", "salute", "sit", "sleep"], "paired ones need the other person (Afterparty)")
	assert_true(Emotes.allowed("laugh", false))
	assert_false(Emotes.allowed("laugh", true), "no laughing at a downed player")
	assert_true(Emotes.allowed("salute", true), "a salute is respectful")
	assert_false(Emotes.allowed("dab", false), "unknown")
	for e in Emotes.ALL:
		if e in ["sit", "sleep"]:
			continue                        # whole movements: test_body_moves.gd
		assert_false(Emotes.pose(e, 0.5).is_empty(), e + " moves something")


func _person() -> StandInHuman:
	var h := StandInHuman.new()
	add_child(h)
	await get_tree().process_frame
	return h


func test_wave_raises_the_arm_then_ends() -> void:
	var h := await _person()
	var rest: Quaternion = h._skel.get_bone_pose_rotation(h._bone.shoulder_r)
	assert_true(h.play_emote("wave"))
	for i in 20:
		await get_tree().process_frame
	var up: Quaternion = h._skel.get_bone_pose_rotation(h._bone.shoulder_r)
	assert_true(rest.angle_to(up) > 1.0, "arm up")
	h._emote_t = 10.0
	await get_tree().process_frame
	assert_eq(h.emote, "", "a wave ends by itself")
	h.free()


func test_sit_holds_and_moving_stops_it() -> void:
	var h := await _person()
	h.play_emote("sit")
	for i in 20:
		await get_tree().process_frame
	assert_true(h._cur.hips_y < 0.7, "sitting down")
	h._emote_t = 60.0
	await get_tree().process_frame
	assert_eq(h.emote, "sit", "held until you move")
	h.pose = StandInHuman.Pose.CROUCH
	await get_tree().process_frame
	assert_eq(h.emote, "")
	h.pose = StandInHuman.Pose.DOWNED
	assert_false(h.play_emote("wave"), "not while downed")
	h.free()


func test_lobby_emote_bar_plays_on_my_avatar() -> void:
	Settings.load_from_disk("user://test_emotes_settings.cfg")
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	var bar: HBoxContainer = lobby.toggle_emotes()
	var names := bar.get_children().map(func(b: Button) -> String: return b.text)
	assert_eq(names, ["Wave", "Laugh", "Salute", "Sit"])
	(bar.get_child(0) as Button).pressed.emit()
	assert_eq(lobby.backdrop.person.emote, "wave")
	assert_false(lobby.backdrop.play_emote("toast"), "paired: not alone on the rooftop")
	assert_eq(lobby.toggle_emotes(), null, "tap again to hide")
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute("user://test_emotes_settings.cfg")
