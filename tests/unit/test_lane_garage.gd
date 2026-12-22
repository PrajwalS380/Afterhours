extends "res://tests/test_case.gd"
## DR-007 The lane and the garage: hints, the searchlight, the adaptive tutor, the fight rules and checkpoints.

const PROGRESS := "user://test_lane_progress.cfg"


class FakeApi:
	var calls: Array = []

	func signed_in() -> bool:
		return true

	func tutorial_checkpoint(step: String, data: Dictionary) -> Dictionary:
		calls.append([step, data])
		return {"ok": true, "data": {}}


func _scene() -> LaneGarage:
	TutorialProgress.path = PROGRESS
	TutorialProgress.reset()
	var s: LaneGarage = load("res://game/tutorial/lane_garage.tscn").instantiate()
	s.with_backend = false
	add_child(s)
	s.controller.drive = false
	return s


func _done(s: LaneGarage) -> void:
	s.queue_free()
	TutorialProgress.reset()
	TutorialProgress.path = TutorialProgress.PATH


func test_hints_show_once_only_when_not_used_in_time() -> void:
	var h := HintOverlay.new()
	add_child(h)
	h.set_process(false)
	h.wait_s = 5.0
	h.max_hints = 4
	h.need("jump")
	h.tick(3.0)
	h.used("jump")
	h.tick(5.0)
	assert_false(h.shown.has("jump"), "used within 5 s: no hint (AC3)")
	h.need("crouch")
	h.tick(5.1)
	assert_true(h.active.has("crouch"), "not used in time: the ring shows on the control")
	h.tick(HintOverlay.SHOW_S + 0.1)
	h.need("crouch")
	h.tick(10.0)
	assert_false(h.active.has("crouch"), "never a second time for the same control")
	assert_eq(h.ring_for("cover"), h.ring_for("crouch"), "the cover lesson lights the crouch button itself")
	h.queue_free()


func test_hint_budget_is_capped() -> void:
	var h := HintOverlay.new()
	h.max_hints = 2
	for id in ["jump", "crouch", "sprint"]:
		h.need(id)
	h.tick(6.0)
	assert_eq(h.shown.size(), 2, "the tutor's hint count is a hard cap (AC7)")
	h.free()


func test_searchlight_never_fails_and_crouching_hides() -> void:
	var at := Vector3(0, 0, -18.0)
	assert_true(LaneGarage.seen_by_light(at, false, -18.5), "standing in the beam: seen")
	assert_false(LaneGarage.seen_by_light(at, true, -18.5), "crouch-walking under it: not seen")
	assert_false(LaneGarage.seen_by_light(Vector3(2.4, 0, -20.0), false, -20.0), "behind the cart: hidden")
	assert_false(LaneGarage.seen_by_light(Vector3(0, 0, -5.0), false, -5.0), "outside the sweep zone")
	var s := _scene()
	s.player.global_position = at
	s.stage = LaneGarage.Beat.LIGHT
	s._caught()
	assert_eq(s.stage, LaneGarage.Beat.LIGHT, "being seen is a hide moment, not a fail (AC4)")
	assert_near(s._follow_left, LaneGarage.FOLLOW_S, 0.01, "the light follows for 3 s")
	for i in LaneGarage.MAX_CATCHES:
		s._caught()
	assert_true(s._jeep_gone, "after a few catches the jeep leaves, so nobody gets stuck")
	assert_false(s.game_over_shown)
	_done(s)


func test_tutor_stays_inside_the_data_table() -> void:
	var t: TutorTuning = load("res://game/tutorial/tutor_tuning.tres")
	var a := AdaptiveTutor.new(t)
	assert_eq(a.level(), "normal")
	a.vault_s = 2.0
	assert_eq(a.level(), "skilled", "fast vault")
	assert_true(a.params().short_path, "skilled players get the short path (AC8)")
	assert_eq(a.params().enemies, t.enemies_skilled, "one more enemy")
	assert_true(a.params().difficulty > t.difficulty_normal, "faster enemies")
	assert_true(a.params().hints < t.hints_normal, "fewer hints")
	a.downs = 1
	assert_eq(a.level(), "struggling")
	var p := a.params()
	assert_eq(p.difficulty, t.difficulty_struggling, "slower enemies")
	assert_true(p.vest > t.vest_normal, "more health")
	assert_true(p.hints > t.hints_normal, "an extra hint")
	assert_false(p.short_path)
	for lvl in [t.difficulty_struggling, t.difficulty_normal, t.difficulty_skilled]:
		assert_between(lvl, 0.0, 1.0, "difficulty within BotBrain's range")


func test_cover_hint_only_after_near_shots_and_forced_reload() -> void:
	var s := _scene()
	s.player.global_position = Vector3(0, 0, -70.0)
	s.stage = LaneGarage.Beat.GARAGE
	s.player.give_weapon(load(LaneGarage.PISTOL))
	s._on_armed()
	assert_eq(s.player.current_weapon().ammo, 3, "the gun is nearly dry on purpose (AC5)")
	assert_false(s.hints.pending.has("cover") or s.hints.shown.has("cover"), "no cover hint before shots land near")
	s._on_enemy_shot({"position": Vector3(10, 1, -60)})
	assert_eq(s.near_shots, 0, "a far miss doesn't count")
	s._on_enemy_shot({"position": s.player.global_position + Vector3(0.8, 1.2, 0)})
	assert_eq(s.near_shots, 1)
	assert_true(s.hints.pending.has("cover"), "a near shot: now the cover hint is due")
	assert_true(s._cover_glow.visible, "and the car glows as cover")
	_done(s)


func test_going_down_never_ends_the_run() -> void:
	var s := _scene()
	var tuning := s.tuning
	s.stage = LaneGarage.Beat.FIGHT
	s._spawn_enemy(0, 0.1)
	var bot := s.enemies[0]
	var killed := s.player.take_hit(500.0, "head", bot)
	assert_true(killed, "it still counts as a down for the shooter's feedback")
	assert_true(s.player.is_alive(), "no game over in the tutorial (AC6)")
	assert_near(s.player.vitals.health, tuning.recover_health, 0.01, "back up at 30%")
	assert_eq(s.downs_saved, 1)
	assert_near(s.brains[0].hold_fire_left, tuning.back_off_s, 0.01, "the bots back off for 5 s")
	assert_eq(s.tutor.level(), "struggling", "the tutor eases off after a down")
	assert_false(s.game_over_shown)
	_done(s)


func test_light_aim_assist_is_small_and_slow() -> void:
	var eye := Vector3.ZERO
	var target := Vector3(0, 0, -10).rotated(Vector3.UP, deg_to_rad(3.0))
	var a := LaneGarage.assist_step(0.0, 0.0, eye, target, 5.0, 6.0, 1.0 / 30.0)
	assert_true(a.x > 0.0 and a.x <= deg_to_rad(6.0 / 30.0) + 0.0001, "drifts slowly towards the target")
	var far := Vector3(0, 0, -10).rotated(Vector3.UP, deg_to_rad(20.0))
	assert_eq(LaneGarage.assist_step(0.0, 0.0, eye, far, 5.0, 6.0, 1.0 / 30.0), Vector2.ZERO, "outside the cone: no help")
	var near := Vector3(0, 0, -10).rotated(Vector3.UP, deg_to_rad(0.05))
	var b := LaneGarage.assist_step(0.0, 0.0, eye, near, 5.0, 6.0, 1.0)
	assert_near(b.x, deg_to_rad(0.05), 0.0001, "never pulls past the target")


func test_checkpoints_are_reported_and_resume_at_the_garage() -> void:
	var s := _scene()
	var api := FakeApi.new()
	s.api = api
	s.with_backend = true   # only for the report; finish() is not called here
	s.player.global_position = Vector3(0, 0, LaneGarage.GARAGE_Z - 0.5)
	s.stage = LaneGarage.Beat.ROAD
	s._tick_stage(0.0)
	assert_eq(s.stage, LaneGarage.Beat.GARAGE)
	assert_true(TutorialProgress.has("lane_done"), "saved on the phone at once (AC9)")
	assert_eq(api.calls.size(), 1)
	assert_eq(api.calls[0][0], "lane_done", "and sent to the server")
	s.with_backend = false
	s.queue_free()
	var again: LaneGarage = load("res://game/tutorial/lane_garage.tscn").instantiate()
	again.with_backend = false
	add_child(again)
	assert_eq(again.stage, LaneGarage.Beat.GARAGE, "a crash after the lane resumes at the garage")
	assert_true(again.player.global_position.z < LaneGarage.GARAGE_Z)
	again.stage = LaneGarage.Beat.CLEAR
	again.finish()
	assert_true(TutorialProgress.has("garage_done"))
	assert_eq(EnterNight.next_scene(), TutorialProgress.DOCKS, "the garage done: the night carries on at the docks")
	_done(again)


func test_fictional_gear_and_no_movement_code() -> void:
	var w: WeaponData = load(LaneGarage.PISTOL)
	assert_eq(w.id, "vesper9", "fictional sidearm (AC10)")
	var src := FileAccess.get_file_as_string("res://game/tutorial/lane_garage.gd")
	assert_false(src.contains("velocity"), "the tutorial adds no movement code (AC1, T-19)")
	assert_false(src.contains("move_and_slide"))


## D-1575: the traffic is real cars, and what fills the lane and garage stays against the walls.
func test_the_set_is_furnished_and_the_middle_is_clear() -> void:
	var sc: Node3D = load("res://game/tutorial/lane_garage.tscn").instantiate()
	add_child(sc)
	await get_tree().process_frame
	for car: Node3D in sc._cars:
		assert_true(car.get_node_or_null("CarLook") != null, "a real car on the road")
	var boxes := 0
	for b in sc.find_children("garage_*_box", "StaticBody3D", true, false) + sc.find_children("bicycle_box", "StaticBody3D", true, false):
		boxes += 1
		var p: Vector3 = b.global_position
		assert_true(absf(p.x) > (2.5 if p.z > -40.0 else 5.4) or p.z < -75.0, "%s stands against a wall (%s)" % [b.name, p])
		assert_true(p.distance_to(sc.STASH) > 1.8 and p.distance_to(sc.EXIT) > 1.8, "%s leaves the stash and the way out clear" % b.name)
	assert_eq(boxes, 8)   # D-1595: and the tool chest, the compressor and a tyre stack
	sc.free()
