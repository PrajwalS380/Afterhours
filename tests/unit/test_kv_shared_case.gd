extends "res://tests/test_case.gd"
## A case that only the server knows, played on the phone in the real lane. The line between them is a function here.

class Wire:
	extends KvLink
	var island: KvIsland
	var g: KvIsland.Guest
	var silent := false

	func request(what: String, payload := {}) -> Dictionary:
		await get_tree().process_frame
		if silent:
			return {"lost": true}
		g.body.global_position = walker.body.global_position
		island.tick += 20
		return bytes_to_var(var_to_bytes(await island.case(g, what, payload)))


func _pair(n_case := 0) -> Array:
	await get_tree().process_frame
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_shared.json"
	get_tree().root.add_child(n)
	var i := KvIsland.new()
	get_tree().root.add_child(i)
	i.set_physics_process(false)
	n.folk.still = true
	var w := Wire.new()
	w.island = i
	w.walker = n.walker
	w.g = i._seat(0, "")
	w.g.keeper = KvCaseKeeper.new(KvPractice.new(n_case), i.lane, i.names)
	w.g.keeper.practice.another = i._another.bind(w.g.seat)
	n.add_child(w)
	n.link = w
	n.case.share(w)
	for k in 6:
		await get_tree().physics_frame
	return [n, i, w]


func _near(n: KvNight, at: Vector3) -> void:
	n.walker.body.global_position = at + Vector3(0, -0.9, 0)


func test_a_whole_case_that_only_the_server_knows() -> void:
	var p: Array = await _pair()
	var n: KvNight = p[0]
	var c := n.case
	var k: KvCaseKeeper = p[2].g.keeper
	assert_eq(c.book.suspects.size(), 4, "four faces")
	assert_true(c.where.is_empty() and c.told_by.is_empty() and c.carrier == "", "the phone knows no place and no name")
	_near(n, k.where["c0"])
	await c._do({"id": "watch", "verb": "watch"})
	assert_false(c.away, "no watch before the board is open")
	for id: String in k.where.keys():
		var at: Vector3 = k.where[id]
		_near(n, at)
		await c._do({"id": "spot/" + id, "at": at, "verb": "search"})
		assert_true(c.book.has_clue(id), "found " + id)
	assert_true(k.where.is_empty(), "nothing left")
	for id: String in k.told_by.keys():
		var who: String = k.told_by[id]
		n.walker.body.global_position = n.folk.at(who)
		await c.talk(who)
	assert_true(k.told_by.is_empty(), "all told")
	var stranger := k.carrier
	n.walker.body.global_position = n.folk.at(stranger)
	for again in 2:
		await c.talk(stranger)
		assert_eq(c.carrier, stranger, "now the phone has seen the note")
		assert_true(c.round_.is_open(), "three ways")
		c.round_.close()
		await c._choose("talk")
	for f in 4:
		await get_tree().process_frame
	_near(n, KvPlaces.at(KvPlaces.ROOM, "c0", n.lane))
	await c._do({"id": "watch", "verb": "watch"})
	assert_true(c.away and n.past.on, "the watch")
	c.came_back(true)
	assert_eq(c.book.clues.size(), 9, "all nine")
	var truth: Dictionary = k.practice.cases[0].truth
	var proofs := []
	var seen := {}
	for q: Dictionary in k.practice.cases[0].clues:
		if q.clears.size() > 0 and not seen.has(q.clears[0]) and proofs.size() < 2:
			seen[q.clears[0]] = true
			proofs.append(q.id)
	assert_eq(await c.book.accuse(truth.who, proofs), "right", "solved")
	await c.start(true)
	assert_true(k.practice.n != 0 and c.book.state == "open" and c.book.clues.is_empty(), "the next night, another case")
	for night in 100:                         # also when every case was had long ago
		var next: int = (p[1] as KvIsland).fresh(p[2].g)
		assert_true(next != k.practice.n, "never the case they just had")
		k.practice.n = next
	n.free()
	p[1].free()


func test_cheating_gives_nothing() -> void:
	var p: Array = await _pair()
	var i: KvIsland = p[1]
	var g: KvIsland.Guest = p[2].g
	var k := g.keeper
	var some: String = k.where.keys().filter(func(id: String) -> bool: return id not in ["c0", "c2"])[0]
	var at: Vector3 = k.where[some]
	i.tick = 1000
	g.body.global_position = KvIsland.START
	if at.distance_to(KvIsland.START) > 5.0:
		assert_eq(await i.case(g, "search", {"at": at}), {}, "not from far away")
	g.body.global_position = at + Vector3(0, -0.9, 0)
	i.tick += 3
	assert_eq(await i.case(g, "search", {"at": at}), {}, "not many in a moment")
	i.tick += 20
	assert_eq(await i.case(g, "search", {"at": at + Vector3(0.9, 0, 0)}), {}, "not beside it")
	i.tick += 20
	assert_eq(await i.case(g, "note", {"who": k.carrier}), {}, "not without having met them")
	for bad: Dictionary in [{}, {"at": 5}, {"at": Vector3(NAN, 0, 0)}, {"who": []}, {"who": "nobody"}, {"name": 7, "payload": "x"}, {"name": "kv_case_accuse", "payload": {"who": 1, "proofs": {}}}]:
		for what: String in ["search", "talk", "note", "watch", "ask", "truth"]:
			i.tick += 20
			await i.case(g, what, bad)
	assert_eq(k.practice.found.size(), 0, "nothing was found")
	assert_eq(k.practice.wrong, 0, "and no try was lost")
	var view: Dictionary = await i.case(g, "ask", {"name": "kv_case", "payload": {}})
	assert_false("truth" in view.data or "where" in str(view.data), "the view says nothing of places or the answer")
	p[0].free()
	i.free()


func test_no_two_players_have_the_same_case_and_a_cut_line_is_said() -> void:
	var p: Array = await _pair()
	var i: KvIsland = p[1]
	var cases := {p[2].g.keeper.practice.n: true}
	for s in KvIsland.MOST - 1:
		var g := i._seat(0, "")
		i.deal(g)
		assert_false(cases.has(g.keeper.practice.n), "another case for each")
		cases[g.keeper.practice.n] = true
	p[2].silent = true
	var c: KvCaseNight = p[0].case
	await c._do({"id": "spot/x", "at": Vector3.ZERO, "verb": "search"})
	var gone: WeakRef = weakref(p[2].g.keeper)
	i._leave(p[2].g)
	p[2].g = null
	assert_true(gone.get_ref() == null, "a player who left is forgotten")
	assert_true("answer" in c.say.text and not c.looked.has("spot/x") and not c._waits, "say it, and it can be tried again")
	p[0].free()
	i.free()


func test_hints_come_from_the_server_and_say_only_about_where() -> void:
	var p: Array = await _pair()
	var n: KvNight = p[0]
	var i: KvIsland = p[1]
	var g: KvIsland.Guest = p[2].g
	n.offers.on = false
	g.body.global_position = Vector3(40, i.lane.plan.street(40) + 0.05, 0)
	assert_eq(i.hint(g, "all of them"), {}, "only what the director knows")
	var h := i.hint(g, "clatter")
	assert_true(h.at is Vector3 and h.at.distance_to(g.body.global_position) > KvOffers.NEAR - KvIsland.ABOUT, "a noise somewhere")
	var gap := INF
	for at: Vector3 in g.keeper.where.values():
		gap = minf(gap, at.distance_to(h.at))
	assert_true(gap > KvCaseKeeper.NEAR and gap <= KvIsland.ABOUT + 0.01, "about there, not exactly: %.2f" % gap)
	assert_eq(i.hint(g, "clatter"), {}, "not twice in a minute")
	i.tick += int(61 * Engine.physics_ticks_per_second)
	g.keeper.told_by = {"c5": "farid"}
	var came := 0
	for x in range(4, 116, 4):
		g.hinted = -INF
		g.body.global_position = Vector3(x, i.lane.plan.street(x) + 0.05, 0)
		var v := i.hint(g, "visitor")
		came += int(v.get("who", "") == "farid")
	assert_true(came > 2, "somebody who knows something would come: from %d places" % came)
	g.keeper.where = {}
	g.keeper.told_by = {}
	g.hinted = -INF
	assert_eq(i.hint(g, "clatter"), {}, "nothing left to point at")
	n.free()
	i.free()


func test_the_phone_carries_a_hint_out_and_pays_nothing_for_none() -> void:
	var p: Array = await _pair()
	var n: KvNight = p[0]
	var g: KvIsland.Guest = p[2].g
	var o := n.offers
	o.on = false
	n.walker.body.global_position = Vector3(40, n.lane.plan.street(40) + 0.05, 0)
	assert_true("clatter" in o.possible() and "visitor" in o.possible())
	g.keeper.where = {"c1": n.walker.body.global_position + Vector3(14, 1.5, 0), "c2": n.walker.body.global_position + Vector3(-14, 1.5, 0)}
	n.walker.eye.look_at(n.walker.eye.global_position + Vector3(1, 0, 0))
	g.last.yaw = -PI / 2
	await o.offer("clatter")
	assert_eq(o.doing.get("what", ""), "clatter", "a tin falls")
	assert_true(o.doing.at.x < n.walker.body.global_position.x, "behind you, never where you look")
	assert_false("clatter" in o.possible(), "then a minute of rest")
	o.doing = {}
	o.director.budget = 10
	o.director.log_ = [{"what": "lamp"}]
	await o.offer("lamp")
	assert_true(o.doing.is_empty() and o.director.budget == 11, "the server had nothing: the point comes back")
	n.free()
	p[1].free()


## The brain, played by its own recorded replies (server/test/kv_case_calls.test.js writes them).
class Recorded:
	extends RefCounted
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/kv_brain.json"))
	var moved := false
	var solved := false
	var down := false
	var asked := []

	func ask(what: String, p: Dictionary) -> Dictionary:
		await Engine.get_main_loop().process_frame
		asked.append(what)
		if down:
			return {"lost": true}
		if p.ticket != "me.sig" or p.token != NetService.match_token():
			return {"error": "This ticket isn't valid."}
		match what:
			"kv_case":
				if p.get("next", false):
					solved = false
					return d.next.view.duplicate(true)
				return d.view.duplicate(true)
			"kv_case_places":
				return (d.next.places if "right" in asked else d.moved.places if moved else d.places).duplicate(true)
			"kv_case_find":
				return d.finds.get(p.clue_id, {"error": "No such clue."}).duplicate(true)
			"kv_case_board":
				return d.board
			"kv_case_accuse":
				if p.who == d.who and p.proofs == d.proofs:
					asked.append("right")
					return d.right
				moved = true
				return d.moved.reply
		return {"error": "Unknown"}


func test_a_real_case_from_the_brain() -> void:
	await get_tree().process_frame
	var i := KvIsland.new()
	get_tree().root.add_child(i)
	i.set_physics_process(false)
	var b := Recorded.new()
	i.brain = b.ask
	var g := i._seat(0, "me.sig")
	i.open_case(g)
	var view: Dictionary = await i.case(g, "ask", {"name": "kv_case", "payload": {}})      # asked before the case is there: it waits
	assert_true(g.keeper.practice is KvBrainCase and view.data.suspects.size() == 4, "from the brain")
	assert_false("where" in str(view) or "truth" in str(view), "no place and no answer")
	var k := g.keeper
	assert_eq(k.where.size() + k.told_by.size() + (1 if k.carrier != "" else 0) + (1 if b.d.places.watch != "" else 0), 9, "every clue lies somewhere")
	var before := k.where.duplicate()
	await k.ask("kv_case_accuse", {"who": b.d.who, "proofs": []})
	assert_true(k.where != before, "after a mistake things lie elsewhere")
	b.down = true
	assert_eq(await k.search(k.where["c0"]), {"lost": true}, "the line to the brain is cut: said, not 'only dust'")
	b.down = false
	for id: String in k.where.keys():
		assert_eq((await k.search(k.where[id])).clue.id, id, "found " + id)
	var w := await k.watch()
	assert_true(w.has("hand") and w.clue.text != "", "the watch shows the hand")
	assert_true((await k.ask("kv_case_board", {"version": 0, "cards": [], "threads": []})).ok, "the wall")
	var r := await k.ask("kv_case_accuse", {"who": b.d.who, "proofs": b.d.proofs})
	assert_eq([r.data.result, k.practice.state], ["right", "solved"], "solved")
	r = await k.ask("kv_case", {"next": true})
	assert_eq([r.data.suspects, k.practice.state], [b.d.next.view.suspects, "open"], "the next one")
	assert_true(k.where.has("c0"), "with its own places")
	i.free()


func test_without_an_answer_there_is_still_a_night() -> void:
	await get_tree().process_frame
	var i := KvIsland.new()
	get_tree().root.add_child(i)
	i.set_physics_process(false)
	var b := Recorded.new()
	i.brain = b.ask
	var forged := i._seat(0, "me.fake")
	await i.open_case(forged)
	assert_true(forged.keeper.practice is KvPractice, "a false ticket gets a practice case")
	b.down = true
	var g := i._seat(0, "me.sig")
	await i.open_case(g)
	assert_true(g.keeper.practice is KvPractice, "and so does everybody when the brain sleeps")
	var gone := i._seat(0, "me.sig")
	i.open_case(gone)
	i._leave(gone)
	assert_eq(await i.case(gone, "ask", {"name": "kv_case", "payload": {}}), {"lost": true}, "left while waiting")
	i.free()
