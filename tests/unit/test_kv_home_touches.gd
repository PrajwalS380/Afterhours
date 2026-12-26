extends "res://tests/test_case.gd"
## A finger that touches only what it sees on the home pages: whatever it does, it finds a way back, and every shut thing that
## can be paid for can be opened. (A test that calls choose() by itself once missed a button that wasn't there.)

const LEAVES := ["go", "speed", "page:set", "page:room", "name"]

var _home: KvFireside
var _seen := {}


func _start(coins := 20000) -> void:
	var p := KvPurse.new()
	p.file = "user://test_touches.cfg"
	p.kauri = coins
	p.moti = coins / 50
	p.mohar = coins
	p.give("kestrel", "cloudburst")
	KvPurse._one = p
	KvStory.news = {}
	KvHomeFace._shown_once = true
	_home = KvFireside.new()
	add_child(_home)
	_home.face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_home.face.size = Vector2(1600, 720)


func _end() -> void:
	_home.free()
	KvPurse._one = null


func _look() -> Array:
	_home.face._in = 1.0
	_home.face.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	return _home.face._hits.map(func(q: Array) -> String: return q[1]).filter(func(s: String) -> bool: return s != "")


func _touch(what: String) -> bool:
	var there: Array = await _look()
	if what not in there:
		return false
	_home.face.choose(what)
	return true


func test_every_hatch_opens_one_after_the_other() -> void:
	_start(KvWreck.price() * KvWreck.HOLDS)
	KvPurse._one.owned.clear()
	assert_true(await _touch("page:wreck"), "the ship is on the home page")
	for i in KvWreck.HOLDS:
		assert_true(await _touch("wreck:hatch:%d" % i), "hatch %d" % i)
		assert_true(await _touch("wreck:open"), "hatch %d can be opened" % i)
		_home.film_off()
	assert_eq([KvPurse._one.owned.size(), KvPurse._one.mohar], [KvWreck.HOLDS, 0])
	assert_true(await _touch("wreck:carry"))
	assert_true(await _touch("back"))
	_end()


func test_a_finger_always_finds_a_way_back() -> void:
	_start()
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var lost := ""
	var doors: Array = (await _look()).filter(func(q: String) -> bool: return q.begins_with("page:") and q not in LEAVES)
	for i in doors.size() * 45:
		var f := _home.face
		if _home.filming():
			_home.film_off()
		if _home.chest:                          # the finger stays on the lock until it gives
			f._from = Vector2(800, 620)
			for k in 60:
				if _home.chest.done:
					break
				f.bazaar.step(0.1)
				f.bazaar.press(true)             # and one more touch shows everything at once
			f._from = Vector2.INF
			f.bazaar.step(1.0)
		var there: Array = (await _look()).filter(func(s: String) -> bool: return not LEAVES.any(func(l: String) -> bool: return s.begins_with(l)))
		if there.is_empty() or f.page != "" and _home.chest == null and "back" not in there:
			lost = "%s after %s" % [f.page, _seen.keys().slice(-3)]
			break
		if i % 45 == 0 and _home.chest == null:      # each page from home gets its turn
			while f.page != "":
				f.back()
			assert_true(await _touch(doors[i / 45]), "from home: " + doors[i / 45])
			_seen[doors[i / 45]] = true
			continue
		var fresh := there.filter(func(s: String) -> bool: return not _seen.has(s) and s != "back")      # rather what it hasn't touched yet
		var what: String = there[rng.randi() % there.size()] if fresh.is_empty() or rng.randf() < 0.25 else fresh[rng.randi() % fresh.size()]
		_seen[what] = true
		f.choose(what)
		var p := KvPurse._one
		if p.kauri < 0 or p.moti < 0 or p.mohar < 0:
			lost = "debt after " + what
			break
	assert_eq(lost, "")
	var n := 0
	while _home.face.page != "" and n < 4:
		_home.face.back()
		n += 1
	assert_eq(_home.face.page, "", "home again")
	var kinds := {}
	for s: String in _seen:
		var q := s.split(":")
		kinds[q[0] + (":" + q[1] if q[0] in ["page", "chest", "wakes", "wreck"] else "")] = true
	print("touched %d things of %d kinds: %s" % [_seen.size(), kinds.size(), ", ".join(kinds.keys())])
	for k: String in ["page:story", "page:trunk", "page:bench", "page:sky", "page:bazaar", "page:wreck", "page:trail", "page:frames", "chest:open", "wreck:hatch", "wreck:open", "wreck:see", "slot", "put", "carry", "look", "frame", "sky"]:
		assert_true(kinds.has(k), "never seen: " + k)
	_end()
