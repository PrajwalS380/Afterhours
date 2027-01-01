extends "res://tests/test_case.gd"
## LB-10: a server makes everything once before the night, and no coat for bodies nobody sees.

func test_everything_is_made_once() -> void:
	KvWarm._done = false
	assert_true(KvWarm.up() > 40, "guns, tins, coats, sounds and bodies")
	assert_eq(KvWarm.up(), 0, "and never again")
	var t := Time.get_ticks_usec()
	KvCrates.sound("off")
	KvPieceShapes.folded("wool")
	assert_true(Time.get_ticks_usec() - t < 2000, "ready when the first crate opens")
	KvWarm._bodies.clear()
	KvWarm._done = false


func test_a_body_nobody_sees_wears_nothing_but_knows_what() -> void:
	var b := KvBody.new()
	b.who = "sohan"
	b.unseen = true
	add_child(b)
	b.wear(["coat"])
	assert_eq(b._found, ["coat"])
	assert_eq(b.worn, null)
	b.free()


func test_what_the_second_thread_made_is_the_same() -> void:
	var plan := KvLanePlan.make(true)
	KvWarm.soon(plan)
	var direct := KvHiding.new(plan)
	var hiding: KvHiding = KvWarm.got("hiding", Callable())
	assert_true(hiding._edges.size() > 20)
	assert_eq(hiding._edges, direct._edges)
	assert_eq(hiding._by_cell, direct._by_cell)
	var bank := KvCrates._bank
	KvCrates._bank = {}
	KvWarm.drop("crate/off")
	KvWarm.begin("crate/off", KvCrates._make.bind("off"))
	assert_eq(KvCrates.sound("off").data, KvCrates._make("off").data)
	KvCrates._bank = bank
	for k: String in KvWarm._jobs.keys():
		KvWarm.drop(k)
	assert_eq(KvWarm.got("never begun", func() -> int: return 7), 7)
