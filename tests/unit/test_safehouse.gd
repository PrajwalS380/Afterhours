extends "res://tests/test_case.gd"
## The partners' safehouse on the phone and in the room (DR-076 part 2, D-1128): picking, upgrades, leads without
## names, the raid button, practice raids, the safehouse interior and the two-person raid. Part 3 (D-1134): partner
## requests on the phone, the duo record and the last stand.

const Scene := preload("res://game/business/raid_scene.gd")
const Duo := preload("res://game/business/duo_scene.gd")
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
	func partner_get() -> Dictionary:
		return {"ok": true, "data": {"partner": {"user_id": "u2", "username": "Mira"}}}
	func duo_record(_w: String) -> Dictionary:
		return {"ok": true, "data": {"modes": {"last_stand": {"plays": 3, "wins": 2, "best": 4}}, "titles": ["Not Today"]}}
	func partner_requests() -> Dictionary:
		return {"ok": true, "data": {"requests": [{"from": "u9", "username": "Kiran", "at": 1}]}}
	func connection_list() -> Dictionary:
		return {"ok": true, "data": {"connections": [{"user_id": "u7", "username": "Asha", "kind": "met", "status": "online"}]}}
	func partner_request(target: String) -> Dictionary:
		calls.append("ask " + target)
		return {"ok": true, "data": {"ok": true}}
	func partner_respond(from: String, accept: bool) -> Dictionary:
		calls.append("respond %s %s" % [from, accept])
		return {"ok": true, "data": {"ok": true}}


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
	assert_true((s.find_child("DuoRecord", true, false) as Label).text.contains("2 won"))
	assert_true((s.find_child("DuoRecord", true, false) as Label).text.contains("Not Today"))
	var stands := []
	s.start_duo = func() -> void: stands.append([Duo.safehouse_next, Duo.partner_next])
	(s.find_child("LastStand", true, false) as Button).pressed.emit()
	assert_eq(stands.back(), ["boat", "Mira"])
	assert_true(s.find_child("Ask_u7", true, false) == null, "no asking once partnered")
	Duo.partner_next = ""
	s.queue_free()


class NoPartner extends FakeCity:
	func safehouse_get(_w: String) -> Dictionary:
		return {"ok": false, "error": "A safehouse is for partners."}
	func partner_get() -> Dictionary:
		return {"ok": true, "data": {"partner": null}}


func test_without_a_partner_the_page_explains() -> void:
	var s := SafehouseScreen.new()
	var fake := NoPartner.new()
	s.api = fake
	s.world_id = "kalapur"
	add_child(s)
	for i in 6:
		await get_tree().process_frame
	assert_false(s.partnered)
	assert_true(s.find_child("House", true, false) == null)
	assert_true(s.find_child("Spot_houseboat", true, false) == null, "no picking without a partner")
	assert_true(s.find_child("RaidLead_mill_attic", true, false) != null, "crew leads still show")
	assert_true(s.find_child("LastStand", true, false) == null, "duo missions are for partners")
	(s.find_child("Ask_u7", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_true(fake.calls.has("ask u7"))
	(s.find_child("Decline_u9", true, false) as Button).pressed.emit()
	for i in 6:
		await get_tree().process_frame
	assert_true(fake.calls.has("respond u9 false"))
	assert_true((s.find_child("Message", true, false) as Label).text.contains("aren't told"))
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
	assert_true(Scene.summary_lines(m.results)[0].contains("burned"))
	m.queue_free()
	await get_tree().process_frame


func test_the_last_stand_comes_in_waves_and_patches_you_up_between() -> void:
	var m := LastStandMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(5)
	assert_eq(m.kind, "basement")
	assert_eq(m.defenders.size(), 2, "back to back")
	assert_true(m.attackers.is_empty(), "a breather first")
	assert_eq(Duo.wave_line(m), "Next wave in 3 s")
	var frames := 0
	while m.wave == 0 and frames < 200:
		await get_tree().physics_frame
		frames += 1
	assert_eq(m.attackers.size(), C.LAST_STAND_WAVES[0])
	assert_eq(Duo.wave_line(m), "Wave 1 of 4")
	assert_true(Duo.state_line_duo(m).begins_with("2 left"))
	for a in m.attackers:
		a.take_hit(500.0, "torso", m.partner)
	m.partner.take_hit(60.0, "torso", null)
	for i in 3:
		await get_tree().physics_frame
	assert_eq(m.cleared, 1)
	assert_true(m.attackers.is_empty(), "the wave is cleared away")
	assert_true(m.partner.vitals.health >= 99.0, "wounds dressed between waves")
	assert_eq(Duo.duo_lines({"result": "won", "waves": 4, "of": 4})[1], "Waves held: 4 of 4")
	assert_eq(SafehouseScreen.duo_line({}), "Last stand: not played yet.")
	m.queue_free()
	await get_tree().process_frame
