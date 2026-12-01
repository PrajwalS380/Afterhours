extends "res://tests/test_case.gd"
## First-time tutorial (Step 2.10): each step ticks only when the player really does it; finishing is remembered.

const TEST_PATH := "user://test_tutorial_settings.cfg"


func test_steps_tick_in_order_and_finish() -> void:
	Settings.load_from_disk(TEST_PATH)
	var range_scene: Node = load("res://game/scenes/training/training_range.tscn").instantiate()
	add_child(range_scene)
	await get_tree().process_frame
	var guide: TutorialGuide = range_scene.start_tutorial()
	await get_tree().process_frame
	var p: PlayerBody = range_scene.player
	assert_eq(guide.step, 0)
	await get_tree().process_frame
	assert_eq(guide.step, 0, "standing still doesn't count")
	p.global_position += Vector3(4, 0, 0)          # move
	await get_tree().process_frame
	p.rotation.y += 1.4                             # look
	await get_tree().process_frame
	p.is_sprinting = true                           # sprint
	await get_tree().process_frame
	p.is_sprinting = false
	p.stance = PlayerBody.Stance.CROUCH             # crouch
	await get_tree().process_frame
	p.stance = PlayerBody.Stance.PRONE              # prone
	await get_tree().process_frame
	assert_eq(guide.step, 5, "five steps done")
	p._mantle_path = PackedVector3Array([p.global_position, p.global_position + Vector3.UP])   # vault
	await get_tree().process_frame
	p._mantle_path = PackedVector3Array()
	p.shot_fired.emit({"zone": "torso", "damage": 30.0, "killed": false, "weapon": "kestrel_ar",   # hit a target
		"position": p.global_position + Vector3(0, 1.2, -10), "origin": p.global_position + Vector3(0, 1.6, 0),
		"distance": 10.0, "normal": Vector3.BACK, "collider": null})
	await get_tree().process_frame
	var w := p.current_weapon()
	assert_true(w != null, "the range gives a weapon")
	w.ammo = 1
	w.start_reload()                                # reload
	await get_tree().process_frame
	assert_eq(guide.step, TutorialGuide.STEPS.size(), "all steps done")
	var play := [false]
	guide.finished.connect(func(now: bool) -> void: play[0] = now)
	guide._finish(false)
	assert_true(bool(Settings.get_value("profile", "tutorial_done")), "remembered")
	range_scene.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_lobby_offers_the_tutorial_once() -> void:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	assert_true(lobby.tutorial_card != null, "new player sees the offer")
	lobby.skip_tutorial()
	lobby.free()
	lobby = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	assert_true(lobby.tutorial_card == null, "not offered again after Skip")
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)
