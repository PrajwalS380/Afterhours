extends "res://tests/test_case.gd"
## HUB-003 (D-1069): the Night Market hub — packets, the hub server's checks (30 max, speed, bounds, personal space,
## blocks, hiding, rate limits) and the hub scene (people appear, move, vanish when blocked; the approach prompt).

var events: Array = []                  ## [peer, event]
var packets: Array = []                 ## [peer, bytes]


func _hub() -> HubServer:
	events.clear()
	packets.clear()
	var h := HubServer.new()
	h.empty_exit_s = 0.0
	h.send_event = func(peer: int, ev: Dictionary) -> void: events.append([peer, ev])
	h.send_packet = func(peer: int, data: PackedByteArray) -> void: packets.append([peer, data])
	add_child(h)
	h.set_physics_process(false)
	return h


func _join(h: HubServer, peer: int, name: String) -> Dictionary:
	NetService.peer_hello[peer] = {"name": name, "avatar": "", "ticket": "t%d" % peer}
	h.join(peer)
	return h.people.get(peer, {})


func _events_for(peer: int, type: String) -> Array:
	return events.filter(func(e: Array) -> bool: return (e[0] == peer or e[0] == 0) and str(e[1].get("type", "")) == type)


func test_packets_round_trip() -> void:
	var pos := HubProtocol.decode_pos(HubProtocol.encode_pos(Vector3(1.5, 0.0, -3.25), 1.0, HubProtocol.FLAG_SIT))
	assert_near(pos.pos.z, -3.25, 0.001)
	assert_near(pos.yaw, 1.0, 0.001)
	assert_eq(pos.flags, HubProtocol.FLAG_SIT)
	assert_true(HubProtocol.decode_pos(PackedByteArray([HubProtocol.POS, 1, 2])).is_empty(), "short packets are ignored")
	var snap := HubProtocol.decode_snap(HubProtocol.encode_snap(77, [{"id": 3, "pos": Vector3(2, 0, 4), "yaw": 0.5, "flags": 0, "emote": 2, "line": 1}]))
	assert_eq(snap.tick, 77)
	assert_eq(snap.people[0].emote, "laugh")
	assert_eq(snap.people[0].line, 1)
	var bad := HubProtocol.encode_snap(1, [{"id": 3, "pos": Vector3.ZERO, "yaw": 0.0, "flags": 0, "emote": 99, "line": 99}])
	assert_eq(HubProtocol.decode_snap(bad).people[0].emote, HubProtocol.EMOTES[-1], "out-of-range indexes are clamped")


func test_at_most_30_people() -> void:
	var h := _hub()
	for i in 30:
		_join(h, 100 + i, "P%d" % i)
	assert_eq(h.people.size(), 30)
	_join(h, 200, "Late")
	assert_eq(h.people.size(), 30, "AC1: the 31st is turned away")
	assert_eq(_events_for(200, "full").size(), 1)
	var spots := {}
	for i in 30:
		var a := HubServer.spawn_point(i)
		for j in i:
			assert_true(a.distance_to(HubServer.spawn_point(j)) >= PlayerBody.PERSONAL_SPACE_M, "nobody spawns in someone's space")
	h.free()


func test_server_checks_every_position() -> void:
	var h := _hub()
	var a := _join(h, 1, "A")
	var b := _join(h, 2, "B")
	a.pos = Vector3(5, 0, 10)
	b.pos = Vector3(-5, 0, 10)
	var far := h.checked_move(a, Vector3(5, 0, -10), 0.1)
	assert_true(far.distance_to(Vector3(5, 0, 10)) <= HubServer.MAX_SPEED * 0.1 + HubServer.SLACK_M + 0.01, "no teleporting")
	a.pos = Vector3(0, 0, 3.0)
	assert_true(Vector2(h.checked_move(a, Vector3(0, 0, 0.5), 1.0).x, h.checked_move(a, Vector3(0, 0, 0.5), 1.0).z).length() >= HubDistrict.FOUNTAIN_R - 0.01, "not inside the fountain")
	a.pos = Vector3(10.5, 0, 0)
	assert_true(h.checked_move(a, Vector3(30, 0, 0), 5.0).x <= HubDistrict.HALF.x, "inside the district")
	a.pos = Vector3(-4, 0, 10)
	var close := h.checked_move(a, Vector3(-4.7, 0, 10), 0.5)
	assert_true(Vector2(close.x - b.pos.x, close.z - b.pos.z).length() >= PlayerBody.PERSONAL_SPACE_M - 0.01, "AC4: personal space")
	h.on_packet(1, HubProtocol.encode_pos(Vector3(-4.2, 0, 10), 0.0, 0))
	assert_true(Vector2(a.pos.x - b.pos.x, a.pos.z - b.pos.z).length() >= PlayerBody.PERSONAL_SPACE_M - 0.01)
	h.free()


func test_blocked_people_never_see_each_other() -> void:
	var h := _hub()
	var a := _join(h, 1, "A")
	var b := _join(h, 2, "B")
	var c := _join(h, 3, "C")
	h.apply_blocks([a, b, c], {"users": ["ua", "ub", ""], "pairs": [[0, 1]]})
	assert_eq(a.user_id, "ua")
	assert_eq(c.user_id, "", "an unverified ticket gets no id")
	var seen_by_a := h.visible_to(a).map(func(p: Dictionary) -> int: return p.id)
	assert_false(seen_by_a.has(b.id), "blocked: not in A's snapshots")
	assert_true(seen_by_a.has(c.id))
	assert_false(h.roster_for(b).map(func(p: Dictionary) -> int: return p.id).has(a.id), "both ways")
	assert_false(h.wave(a, b.id), "no waving across a block")
	h.free()


func test_hidden_people_cant_be_approached() -> void:
	var h := _hub()
	var a := _join(h, 1, "A")
	var b := _join(h, 2, "B")
	h.on_event(2, {"type": "hub_hidden", "on": true})
	assert_true(b.hidden)
	assert_false(h.wave(a, b.id), "AC3: no waves at someone hiding from approaches")
	h.on_event(2, {"type": "hub_hidden", "on": false})
	assert_true(h.wave(a, b.id))
	assert_false(h.wave(a, b.id), "one wave per 8 s")
	assert_eq(_events_for(2, "hub_waved").size(), 1)
	h.free()


func test_only_fixed_emotes_and_lines_and_they_expire() -> void:
	var h := _hub()
	var a := _join(h, 1, "A")
	h.on_event(1, {"type": "hub_say", "line": 999})
	assert_eq(a.line, 0, "unknown lines are ignored")
	h.on_event(1, {"type": "hub_say", "text": "anything I like"})
	assert_eq(a.line, 0, "no free text (AC2)")
	h.on_event(1, {"type": "hub_emote", "emote": "clap"})
	assert_eq(HubProtocol.EMOTES[a.emote], "clap")
	for i in int(HubServer.EMOTE_S * 30) + 2:
		h.step(1.0 / 30.0)
	assert_eq(a.emote, 0, "emotes end")
	assert_true(packets.size() > 0, "snapshots 10 times a second")
	a.events = []
	for i in 6:
		h.on_event(1, {"type": "hub_say", "line": 1 + i % 3})
	assert_eq(a.events.size(), HubServer.EVENT_BURST, "rate limited")
	h.free()


func _scene() -> HubScene:
	var s := HubScene.new()
	s.auto_connect = false
	s.leave_to = ""
	s.send_every = 0.0
	s.send_event = func(ev: Dictionary) -> void: events.append([1, ev])
	s.send_packet = func(peer: int, data: PackedByteArray) -> void: packets.append([peer, data])
	add_child(s)
	return s


func test_scene_people_appear_move_and_vanish() -> void:
	events.clear()
	packets.clear()
	var s := _scene()
	await get_tree().process_frame
	s.on_event(1, {"type": "hub_join", "you": 1, "pos": Vector3(0, 0, 20)})
	s.apply_roster([{"id": 1, "name": "me"}, {"id": 2, "name": "nova", "user_id": "u2"}, {"id": 3, "name": "kite", "user_id": "u3", "hidden": true}])
	assert_eq(s.others.size(), 2, "me excluded")
	assert_eq(s.player.keep_out_of.size(), 2, "AC4: their personal space")
	s.apply_snapshot({"tick": 1, "people": [{"id": 2, "pos": Vector3(0, 0, 18.5), "yaw": 0.0, "flags": HubProtocol.FLAG_SIT, "emote": "wave", "line": 1},
		{"id": 3, "pos": Vector3(4, 0, 12), "yaw": 0.0, "flags": 0, "emote": "", "line": 0}]})
	for i in 5:
		await get_tree().process_frame
	var nova: PlayerBody = s.others[2]
	assert_true(nova.visible and nova.global_position.distance_to(Vector3(0, 0, 18.5)) < 0.3)
	assert_true(nova.seated)
	assert_eq(nova.emote, "wave")
	assert_true((nova.get_node("Bubble") as Label3D).visible, "the quick line shows")
	s.player.rotation.y = 0.0
	assert_eq(s.nearest(), 2)
	await get_tree().process_frame
	assert_true(s.find_child("PromptWave", true, false) != null, "Wave at the person in front")
	assert_true(s.find_child("PromptBlock", true, false) != null)
	s.near_id = 3
	s._render_prompt()
	assert_true(s.find_child("PromptWave", true, false) == null, "AC3: no Wave for someone hidden")
	assert_true(s.find_child("PromptReport", true, false) != null, "Report always there")
	s.apply_roster([{"id": 1, "name": "me"}, {"id": 3, "name": "kite", "user_id": "u3", "hidden": true}])
	assert_false(s.others.has(2), "gone when blocked or left")
	assert_eq(s.player.keep_out_of.size(), 1)
	s.send_position()
	assert_eq(HubProtocol.decode_pos(packets[-1][1]).pos.z, s.player.global_position.z)
	s.free()


func test_scene_emotes_lines_and_hiding() -> void:
	events.clear()
	var s := _scene()
	await get_tree().process_frame
	s.emote("clap")
	assert_eq(s.player.emote, "clap")
	assert_eq(events[-1][1], {"type": "hub_emote", "emote": "clap"})
	s.say(1)
	assert_eq(events[-1][1], {"type": "hub_say", "line": 1})
	s.set_hidden(true)
	assert_eq(events[-1][1], {"type": "hub_hidden", "on": true})
	assert_true(bool(Settings.get_value("social", "hub_hidden")), "remembered")
	s.set_hidden(false)
	s.free()


func test_sitting_and_sleeping_last_until_the_person_walks_off() -> void:
	var h := _hub()
	var a := _join(h, 1, "A")
	h.on_event(1, {"type": "hub_emote", "emote": "sleep"})
	for i in 300:
		h.step(1.0 / 30.0)
	assert_eq(HubProtocol.EMOTES[a.emote], "sleep", "still asleep after 10 s")
	a.pos += Vector3(0.5, 0, 0)
	h.step(1.0 / 30.0)
	h.step(1.0 / 30.0)
	assert_eq(a.emote, 0, "up and walking")
	h.free()


## D-1578: trees and lanterns stand clear of the lane, and no two stalls side by side sell the same.
func test_the_market_is_varied_and_the_lane_is_clear() -> void:
	var root := Node3D.new()
	add_child(root)
	HubDistrict.build(root)
	var trees: MultiMeshInstance3D = root.get_node("Trees")
	assert_eq(trees.multimesh.instance_count, 8)
	assert_true(root.get_node_or_null("Lanterns") != null, "lanterns over the lane")
	for p in HubDistrict.tree_spots():
		assert_true(absf(p.x) > HubDistrict.HALF.x, "the tree stands off the lane")
		for id in HubDistrict.OPEN:
			var at := Vector2(float(HubDistrict.OPEN[id][0]) * HubDistrict.STALL_X, HubDistrict.slot_z(int(HubDistrict.OPEN[id][1])))
			assert_true(at.distance_to(Vector2(p.x, p.z)) > 2.0, "the %s cart can be reached" % id)
	for i in HubDistrict.STALLS - 1:
		for off in [0, 3]:
			assert_true(HubDistrict.LINE_UP[(i * 5 + off) % 7] != HubDistrict.LINE_UP[((i + 1) * 5 + off) % 7], "neighbours differ")
	root.free()
