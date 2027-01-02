extends "res://tests/test_case.gd"
## LB-4: a survival server plays no night for nobody, and nobody waits for a night in which only computers are left.

var said: Array = []


func _island() -> KvSurviveIsland:
	said = []
	var i := KvSurviveIsland.new()
	i.level = 1
	i.seed_ = 5
	i.say = func(p: int, e: Dictionary) -> void: said.append([p, str(e.type)])
	i.deliver = func(_p: int, _d: PackedByteArray) -> void: pass
	add_child(i)
	return i


func _comes(i: KvSurviveIsland, p: int, ticket: String) -> void:
	i._peers[p] = {"ticket": ticket, "guest": null}
	await _ticks(2)
	await i._event(p, {"type": "here"})


func _ticks(n: int) -> void:
	for k in n:
		await get_tree().physics_frame


func _end(i: Node) -> void:
	KvSurvivor.far_m = 40.0
	i.queue_free()
	await get_tree().process_frame


func test_the_night_waits_for_its_first_guest() -> void:
	var i := _island()
	await _ticks(KvSurviveIsland.AWAKE_T + 30)
	assert_eq(i.host.tick, KvSurviveIsland.AWAKE_T, "nobody here: it stands still")
	var first := i.host
	await _comes(i, 7, "a")
	assert_eq(i.host, first, "the night that lay ready")
	assert_eq(said[0], [7, "survive"])
	assert_true(i.host.rules.t < 2.0, "from its beginning: %.1f" % i.host.rules.t)
	var was := i.host.tick
	await _ticks(10)
	assert_true(i.host.tick >= was + 9, "and it runs")
	await _end(i)


func test_after_the_last_one_has_gone_a_new_night_lies_ready() -> void:
	var i := _island()
	await _comes(i, 7, "a")
	var first := i.host
	i._left(7)
	await _ticks(5)
	assert_eq(i.host, first, "they may have lost the line: the place is kept")
	i._empty_s = KvSurviveIsland.NOBODY_S - 1.0
	await _comes(i, 8, "a")
	assert_true(i.host == first and [8, "survive"] in said, "back in time")
	i._left(8)
	i._empty_s = KvSurviveIsland.NOBODY_S
	await _ticks(KvSurviveIsland.AWAKE_T + 60)
	assert_true(i.host != first, "another night")
	assert_eq(i.host.tick, KvSurviveIsland.AWAKE_T)
	assert_eq(i.host.guests(), [])
	await _end(i)


func test_nobody_waits_for_a_night_of_computers() -> void:
	var i := _island()
	await _comes(i, 7, "a")
	var first := i.host
	first.rules.t = first.rules.long * 0.3
	await _comes(i, 8, "b")
	assert_true([8, "later"] in said and not [8, "survive"] in said, "somebody plays in there")
	assert_eq(i.host, first)
	first.rules._out(first.rules.people[i._peers[7].guest.id])
	await i._event(8, {"type": "here"})
	await i._event(8, {"type": "here"})      # asks twice: one new night, not two
	await _ticks(20)
	assert_true(i.host != first, "a new one at once")
	assert_eq(said.filter(func(x: Array) -> bool: return x[1] == "night_soon"), [[7, "night_soon"], [8, "night_soon"]])
	await i._event(8, {"type": "here"})
	assert_true([8, "survive"] in said)
	await _end(i)


## LB-7: an update waits for the night that is played; nobody new comes in, who lost the line does, and no new night begins.
func test_an_update_waits_for_the_night() -> void:
	var i := _island()
	await _comes(i, 7, "a")
	i._peers[9] = {"ticket": "c", "guest": null}
	assert_eq(i.here(), 2)
	i.closing = true
	assert_eq(i.here(), 1, "only who plays is waited for")
	await _comes(i, 8, "b")
	assert_eq(said[-1], [8, "later"], "nobody new")
	i._left(7)
	await _comes(i, 10, "a")
	assert_eq(said[-1], [10, "survive"], "who lost the line comes back")
	said.clear()
	await i._next()
	assert_eq([i.here(), said.filter(func(x: Array) -> bool: return x[1] != "later")], [0, []], "the night is over: nothing to wait for")
	await i._event(10, {"type": "here"})
	assert_eq(said[-1], [10, "later"])
	i.closing = false
	await i._event(10, {"type": "here"})
	assert_eq(said[-1], [10, "survive"], "the update didn't come: on it goes")
	await _end(i)


func test_a_pressed_night_is_the_same_night() -> void:
	var i := _island()
	var all := i.host.all_of(i.host.join(7, "a"))
	var z := KvSurviveLink.packed(all)
	assert_eq(var_to_bytes(KvSurviveLink.unpacked(z)), var_to_bytes(all))
	assert_true(var_to_bytes(z).size() * 4 < var_to_bytes(all).size(), "%d of %d bytes" % [var_to_bytes(z).size(), var_to_bytes(all).size()])
	for bad: Dictionary in [{}, {"size": 5}, {"size": -1, "z": z.z}, {"size": 1 << 30, "z": z.z}, {"size": z.size, "z": PackedByteArray()}, KvSurviveLink.packed(z)]:
		assert_eq(KvSurviveLink.unpacked(bad), {})
	await _end(i)
