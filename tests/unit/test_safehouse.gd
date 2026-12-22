extends "res://tests/test_case.gd"
## The partners' safehouse on the phone and in the room (DR-076 part 2, D-1128): picking, upgrades, leads without
## names, the raid button, practice raids, the safehouse interior and the two-person raid.

const Scene := preload("res://game/business/raid_scene.gd")
const C := preload("res://game/business/business_config.gd")


class FakeCity:
	var calls: Array = []
	var house = null
	func safehouse_get(_w: String) -> Dictionary:
		return {"ok": true, "data": {"house": house}}
	func safehouse_spots(_w: String) -> Dictionary:
		return {"ok": true, "data": {"spots": [{"id": "houseboat", "name": "A houseboat at the far mooring", "kind": "boat", "taken": false},
			{"id": "net_shed", "name": "A net shed", "kind": "loft", "taken": true}]}}
	func safehouse_pick(_w: String, spot: String) -> Dictionary:
		calls.append("pick " + spot)
		house = {"spot": spot, "name": "A houseboat at the far mooring", "kind": "boat", "fortify": {}, "watched": 1, "burned": false,
			"move_free": false, "raids": [], "upgrades": [{"id": "trap", "price": 2500, "effect": "A trap."}]}
		return {"ok": true, "data": {"house": house}}
	func safehouse_fortify(_w: String, up: String) -> Dictionary:
		calls.append("fortify " + up)
		house.fortify[up] = true
		return {"ok": true, "data": {}}
	func safehouse_leads(_w: String) -> Dictionary:
		return {"ok": true, "data": {"leads": [{"spot": "mill_attic", "name": "An attic over the flour mill", "clues": 2, "found": true},
			{"spot": "dredger", "name": "A dredger", "clues": 1, "found": false}]}}
	func safehouse_raid_call(_w: String, spot: String) -> Dictionary:
		calls.append("raid " + spot)
		return {"ok": true, "data": {"fight": false}}


func test_partners_pick_fortify_and_raid_leads() -> void:
	var s := SafehouseScreen.new()
	var fake := FakeCity.new()
	s.api = fake
	s.world_id = "kalapur"
	var raids := []
	s.start_raid = func() -> void: raids.append([Scene.kind_next, Scene.fortify_next])
	add_child(s)
	for i in 4:
		await get_tree().process_frame
	assert_true((s.find_child("Spot_net_shed", true, false) as Button).disabled, "taken")
	(s.find_child("Spot_houseboat", true, false) as Button).pressed.emit()
	for i in 4:
		await get_tree().process_frame
	assert_true(fake.calls.has("pick houseboat"))
	assert_true(s.find_child("House", true, false) != null)
	assert_true((s.find_child("Watched", true, false) as Label).text.contains("1"))
	(s.find_child("Fortify_trap", true, false) as Button).pressed.emit()
	for i in 4:
		await get_tree().process_frame
	assert_true(fake.calls.has("fortify trap"))
	assert_true(s.find_child("RaidLead_dredger", true, false) == null, "one sighting isn't enough")
	(s.find_child("RaidLead_mill_attic", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("raid mill_attic"))
	assert_false(SafehouseScreen.lead_line({"name": "X", "clues": 1}).contains("found"))
	for i in 4:
		await get_tree().process_frame
	(s.find_child("Drill", true, false) as Button).pressed.emit()
	assert_eq(raids.back(), ["boat", {"trap": true}])
	Scene.fortify_next = {}
	s.queue_free()


class NoPartner extends FakeCity:
	func safehouse_get(_w: String) -> Dictionary:
		return {"ok": false, "error": "A safehouse is for partners."}


func test_without_a_partner_the_page_explains() -> void:
	var s := SafehouseScreen.new()
	s.api = NoPartner.new()
	s.world_id = "kalapur"
	add_child(s)
	for i in 4:
		await get_tree().process_frame
	assert_false(s.partnered)
	assert_true(s.find_child("House", true, false) == null)
	assert_true(s.find_child("Spot_houseboat", true, false) == null, "no picking without a partner")
	assert_true(s.find_child("RaidLead_mill_attic", true, false) != null, "crew leads still show")
	s.queue_free()


func test_the_safehouse_raid_is_two_against_three_with_the_trap_and_the_way_out() -> void:
	var m := RaidMatch.new()
	m.with_environment = false
	m.kind = "loft"
	m.raid_kind = "rival"
	m.fortify = {"trap": true}
	add_child(m)
	m.setup(5)
	assert_eq(m.defenders.size(), 2, "the partners")
	assert_eq(m.attackers.size(), C.RAID_SAFEHOUSE_ATTACKERS)
	assert_true(m.venue.props.has("trap"))
	assert_true(m.venue.props.has("escape_exit"), "the escape route always exists")
	assert_true(m.fortify.get("escape_exit", false) or m.venue.fortify.get("escape_exit", false))
	m.fortify["escape_exit"] = true
	m.player.global_position = C.RAID_EXIT + Vector3(0, 0.05, 0)
	await get_tree().physics_frame
	assert_true(m.escape())
	assert_eq(m.results.result, "escaped")
	assert_eq(m.results.damage, 0)
	assert_true(Scene.summary_lines(m.results)[0].to_lower().contains("burned"))
	m.queue_free()
	await get_tree().process_frame
