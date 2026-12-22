extends "res://tests/test_case.gd"
## Raids on a business (DR-070 part 3, D-1126): the front takes longer with shutters, cameras give a warning, the
## hidden room keeps the ledgers, the escape exit, damage, and the Business page's raid buttons.

const C := preload("res://game/business/business_config.gd")
const Scene := preload("res://game/business/raid_scene.gd")
const T := preload("res://tests/unit/test_business.gd")


func _match(rk: String, fort: Dictionary, hold := 30.0) -> RaidMatch:
	var m := RaidMatch.new()
	m.with_environment = false
	m.kind = "garage"
	m.raid_kind = rk
	m.fortify = fort
	m.hold_s = hold
	add_child(m)
	m.setup(7)
	return m


func test_fortifications_change_the_raid() -> void:
	var bare := _match("police", {})
	assert_eq(bare.breach_need(), C.RAID_BREACH_S)
	assert_true(bare.attackers[0].global_position.z < 8.0, "no cameras: they start at the door")
	assert_true(RaidMatch.opening_line("police", false).contains("door"))
	bare.queue_free()
	var full := _match("police", {"shutters": true, "cameras": true, "hidden_room": true, "escape_exit": true})
	assert_eq(full.breach_need(), C.RAID_BREACH_SHUTTERS_S)
	assert_true(full.attackers[0].global_position.z > 12.0, "cameras: seen gathering across the street")
	assert_true(full.door != null, "the front is barred")
	assert_eq(RaidMatch.damage_for("lost", true, true), 35)
	assert_eq(RaidMatch.damage_for("held", false, false), 5)
	full.player.global_position = C.RAID_EXIT + Vector3(0, 0.05, 0)
	await get_tree().physics_frame
	assert_eq(full.use_label(), "SLIP OUT")
	assert_true(full.escape())
	assert_eq(full.results.result, "lost")
	assert_true(full.results.escaped)
	full.queue_free()
	await get_tree().process_frame


func test_a_raid_plays_out_to_a_result() -> void:
	var m := _match("police", {"hidden_room": true}, 40.0)
	var ended := []
	m.ended.connect(func(r: Dictionary) -> void: ended.append(r))
	var frames := 0
	while m.result == "" and frames < 30 * 60:
		await get_tree().physics_frame
		frames += 1
	assert_eq(ended.size(), 1, "a result within a minute")
	assert_true(m.breached, "the bare door gave way %s" % str(m.results))
	assert_true(m.results.result in ["held", "lost"], "result " + str(m.results))
	assert_true(m.evidence_moved, "the staff bot hid the ledgers " + str(m.results))
	assert_true(Scene.summary_lines(m.results)[1 if not m.results.escaped else 2].contains("Ledgers hidden"), str(Scene.summary_lines(m.results)))
	assert_true(Scene.state_line(m) != "")
	m.queue_free()
	await get_tree().process_frame


func test_the_business_page_calls_raids_repairs_and_drills() -> void:
	var b := BusinessScreen.new()
	var fake := T.FakeCity.new()
	b.api = fake
	b.world_id = "kalapur"
	b.my_name = "me"
	var raids := []
	b.start_raid = func() -> void: raids.append([Scene.kind_next, Scene.raid_next, Scene.fortify_next])
	add_child(b)
	for i in 5:
		await get_tree().process_frame
	(b.find_child("Raid_oldport_cafe_police", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("raid oldport_cafe police"))
	assert_true((b.find_child("Message", true, false) as Label).text.contains("300"))
	(b.find_child("Repair_docks_garage", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("repair docks_garage"))
	for i in 4:
		await get_tree().process_frame
	(b.find_child("Drill_docks_garage", true, false) as Button).pressed.emit()
	assert_eq(raids.back(), ["garage", "police", {"safe": true}], "a drill with my own upgrades")
	(b.find_child("PracticeRaid_rival", true, false) as Button).pressed.emit()
	assert_eq(raids.back()[1], "rival")
	assert_true(BusinessScreen.raid_line({"kind": "police", "status": "lost", "evidence": true, "taken": 500}).contains("500"))
	assert_true(BusinessScreen.call_line({"fight": true}).contains("fight"))
	Scene.fortify_next = {}
	b.queue_free()
