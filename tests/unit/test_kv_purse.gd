extends "res://tests/test_case.gd"
## S-24/S-25: coins once for each night, tasks, milestones; chests with true chances, a kept promise and nothing twice.

const F := "user://test_purse.cfg"
const DAY := 1798300000.0


func _purse() -> KvPurse:
	for f: String in [F, F + ".new"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	return KvPurse.kept(F)


func _story() -> KvStory:
	var s := KvStory.new()
	for k: String in KvStory.COUNTS:
		s.n[k] = 0
	return s


func test_a_night_pays_once_and_the_first_of_a_day_twice_as_much() -> void:
	var p := _purse()
	var s := _story()
	var r := p.night("a", {"lasted": 1.0, "beaten": 4, "helped": 2}, s, DAY)
	assert_eq(r.kauri, 280)
	assert_eq(p.kauri, 280)
	assert_eq(p.night("a", {"lasted": 1.0}, s, DAY).kauri, 0, "the same night again")
	assert_eq(p.night("b", {"lasted": 0.0}, s, DAY).kauri, 60)
	assert_eq(p.night("c", {"lasted": 1.0, "quit": true}, s, DAY).kauri, 0, "who runs away for shells gets none")
	assert_eq(p.night("d", {"lasted": 0.0}, s, DAY - 86400.0 * 3).kauri, 60, "a clock set back is no new morning")
	for i in 8:
		p.night("n%d" % i, {}, s, DAY)
	assert_eq(p.night("late", {"lasted": 0.0}, s, DAY).kauri, 30, "after twelve nights half")
	assert_eq(p.night("next", {"lasted": 0.0}, s, DAY + 86400.0).kauri, 120)


func test_milestones_and_levels_pay_once() -> void:
	var p := _purse()
	var s := _story()
	s.n.survived = 10
	s.arms = {"kestrel": 6, "bamboo": 60}
	s.level = 3
	var r := p.night("a", {}, s, DAY)
	assert_eq(r.stones.size(), 4, str(r.stones))
	assert_eq(r.moti, 3 * 3 + 20)
	assert_eq(p.night("b", {}, s, DAY).moti, 0)
	assert_eq(p.moti, 29)


func test_four_of_seven_tasks_of_a_week() -> void:
	var p := _purse()
	var s := _story()
	s.n.beaten = 500
	p.stones = {}
	p.turn_week(DAY, s)
	assert_eq(p.tasks(s).size(), 7)
	assert_true(p.tasks(s).all(func(t: Dictionary) -> bool: return t.got == 0), "what was before doesn't count")
	for k: String in s.n:
		s.n[k] += 4000
	var r := p.night("a", {}, s, DAY)
	assert_true(r.week)
	assert_false(p.night("b", {}, s, DAY).week, "once a week")
	p.night("c", {}, s, DAY + 8 * 86400.0)
	assert_false(p.week_paid, "a new week")


func test_it_is_all_there_after_the_app_was_closed() -> void:
	var p := _purse()
	p.kauri = 5000
	var id := KvSeaChests.open("bronze", p, "o1")
	assert_true(id != "")
	assert_eq(KvSeaChests.open("bronze", p, "o1"), id, "two touches, one chest")
	assert_eq(p.kauri, 4400)
	assert_true(p.wear(id.get_slice("/", 0), id.get_slice("/", 1)))
	assert_false(p.wear("kestrel", "nonsense"))
	assert_true(p.save())
	var q := KvPurse.kept(F)
	assert_eq([q.kauri, q.owned, q.on, int(q.dry.get("bronze", 0)), q.opened], [p.kauri, p.owned, p.on, int(p.dry.bronze), p.opened])
	assert_eq(KvSeaChests.open("bronze", q, "o1"), id)


func test_short_of_money_nothing_happens() -> void:
	var p := _purse()
	p.kauri = 599
	p.moti = 59
	for k: String in KvSeaChests.KINDS:
		assert_eq(KvSeaChests.shut(k, p), "short")
		assert_eq(KvSeaChests.open(k, p, "x" + k), "")
	assert_eq([p.kauri, p.moti, p.owned.size()], [599, 59, 0])


func test_promises_are_kept_and_nothing_comes_twice_until_everything_is_yours() -> void:
	var p := _purse()
	p.file = F
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var all := 0
	for g: Array in KvSeaChests.pool().slice(0, KvSeaChests.BEST + 1):
		all += g.size()
	var since := {"bronze": 0, "silver": 0, "gold": 0}
	for i in all:
		p.kauri = 9999
		p.moti = 99
		var kind: String = ["bronze", "bronze", "bronze", "silver", "gold"][i % 5]
		var can := KvSeaChests.promised(kind, p)
		var said := KvSeaChests.until(kind, p)
		var odds := KvSeaChests.odds(kind, p)
		assert_near(odds.reduce(func(a: float, b: float) -> float: return a + b), 100.0, 0.001)
		var id := KvSeaChests.open(kind, p, "o%d" % i, rng)
		assert_true(id != "", "chest %d" % i)
		var g := KvSeaChests.grade(id)
		assert_true(odds[g] > 0.0, "the lid said it was possible")
		if can and said == 1:
			assert_true(g >= int(KvSeaChests.KINDS[kind].least), "%s keeps its promise" % kind)
	assert_eq(p.owned.size(), all)
	assert_eq(KvSeaChests.shut("gold", p), "all")
	assert_eq(KvSeaChests.open("gold", p, "more"), "")


func test_the_lid_tells_the_truth() -> void:
	var p := _purse()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var odds := KvSeaChests.odds("bronze", p)
	var seen := [0, 0, 0, 0]
	for i in 3000:
		p.kauri = 600
		p.owned = {}
		p.dry = {}
		p.orders = []
		p.book = []
		p.file = ""
		var there := KvSeaChests.left(p)
		var id := _draw_one(p, rng, i)
		seen[KvSeaChests.grade(id)] += 1
		assert_true(there.size() == 4)
	for g in 4:
		assert_near(seen[g] / 30.0, odds[g], 2.6, "grade %d" % g)


func _draw_one(p: KvPurse, rng: RandomNumberGenerator, i: int) -> String:
	p.file = F
	return KvSeaChests.open("bronze", p, "z%d" % i, rng)


# ---------------------------------------------------------------- at home and in the night

func _home(p: KvPurse, bare := false) -> KvFireside:
	KvPurse._one = p
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	if bare:
		for slot: String in h.story.wear:
			h.story.wear[slot] = ""
	add_child(h)
	h.face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	h.face.size = Vector2(1600, 720)
	h.face.show_page("bazaar")
	h.face._in = 1.0
	return h


func _frames(h: KvFireside, n := 3) -> void:
	for i in n:
		h.face.queue_redraw()
		await get_tree().process_frame


func _touch(h: KvFireside, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(800, 300)
	h.face._gui_input(e)


func test_from_the_shell_to_the_gun_in_your_hand() -> void:
	var p := _purse()
	var dress: Array = KvSeaChests.pool()[2].filter(KvSeaChests.is_dress)
	for id: String in dress:                   # only guns are left
		p.give("wear", id.get_slice("/", 1))
	p.moti = 60
	var h := _home(p)
	await _frames(h)
	var ids := h.face._hits.map(func(q: Array) -> String: return q[1])
	assert_true("chest:open:gold" in ids)
	assert_false("chest:open:bronze" in ids, "not enough shells: nothing to touch")
	h.face.choose("chest:open:gold")
	h.face.choose("chest:open:gold")
	assert_eq([p.moti, p.owned.size()], [0, 1 + dress.size()], "yours before the lid moves, and only once")
	assert_eq(KvPurse.kept(F).owned, p.owned, "written down already")
	assert_true(h.chest != null)
	await _frames(h)
	assert_true(h.chest.at < 0.1, "it waits for your finger")
	_touch(h, true)
	for i in 10:
		h.face.bazaar.step(0.05)
	_touch(h, false)
	assert_eq(h.chest.at, 0.0, "let go too early: the lock settles")
	_touch(h, true)
	for i in 30:
		h.face.bazaar.step(0.05)
	_touch(h, false)
	assert_true(h.chest.at >= KvChest.HOLD)
	_touch(h, true)
	_touch(h, false)
	assert_true(h.chest.done, "one more touch shows all at once")
	h.face.bazaar.step(1.0)
	await _frames(h)
	ids = h.face._hits.map(func(q: Array) -> String: return q[1])
	assert_true("chest:wear" in ids and "chest:away" in ids)
	var gun: String = h.face.bazaar.got.get_slice("/", 0)
	var look: String = h.face.bazaar.got.get_slice("/", 1)
	h.face.choose("chest:wear")
	assert_eq(p.on.get(gun, ""), look)
	assert_eq(h.you.held_kind, gun)
	assert_true((h.you.held as KvGunShape).shape.wears != null, "you hold it in its look")
	assert_eq(h.face.page, "bench")
	h.face.choose("look:%s:" % gun)
	assert_true((h.you.held as KvGunShape).shape.wears == null, "as it was made")
	h.face.choose("look:%s:nonsense" % gun)
	assert_false(p.on.has(gun))
	h.free()
	KvPurse._one = null


func test_clothes_out_of_the_gold_chest_go_to_the_wardrobe() -> void:
	var p := _purse()
	p.moti = 60
	for id: String in KvSeaChests.pool()[2]:
		if not KvSeaChests.is_dress(id):
			p.owned[id] = 1
	var h := _home(p)
	await _frames(h)
	h.face.choose("chest:open:gold")
	var id: String = h.face.bazaar.got
	assert_true(KvSeaChests.is_dress(id) and p.owned.has(id), id)
	_touch(h, true)
	for i in 30:
		h.face.bazaar.step(0.05)
	_touch(h, false)
	h.face.bazaar.step(4.0)
	h.face.bazaar.step(4.0)
	await _frames(h)
	h.face.choose("chest:wear")
	assert_eq(h.face.page, "trunk")
	assert_false(p.on.keys().any(func(k: String) -> bool: return KvGuns.is_gun(k)), "clothes are not a look of a gun: %s" % [p.on])      # a sculpted piece is kept under its place on the body (D-1975)
	h.free()
	KvPurse._one = null


## Whoever has taken off everything, the rucksack too, and then finds clothes in a chest: it crashed here, and nothing lay in it.
func test_clothes_in_a_chest_for_somebody_who_wears_nothing() -> void:
	var h := _home(_purse(), true)
	assert_true(h.you.worn == null, "nothing on")
	for id: String in KvSeaChests.pool()[2]:
		if KvSeaChests.is_dress(id):
			h.land_chest("gold", id)
			assert_true(h.chest != null, id)
	h.free()
	KvPurse._one = null


func test_the_back_button_while_a_chest_stands_there_loses_nothing() -> void:
	var p := _purse()
	p.kauri = 600
	var h := _home(p)
	h.face.choose("chest:open:bronze")
	h.face.back()
	await _frames(h)
	assert_true(h.chest == null)
	assert_eq(h.face.page, "bazaar")
	assert_eq(p.fresh.size(), 1)
	h.face.back()
	assert_eq(h.face.page, "")
	h.free()
	KvPurse._one = null


func test_the_page_fits_every_screen() -> void:
	var p := _purse()
	p.kauri = 99999
	p.moti = 999
	for g: String in ["kestrel/lorry", "kestrel/fern", "kestrel/dusk", "kestrel/clockmaker"]:
		p.owned[g] = 1
	var h := _home(p)
	h.story.carry = "kestrel"
	for size: Vector2 in [Vector2(1600, 720), Vector2(1280, 720), Vector2(960, 720), Vector2(1680, 720)]:
		h.face.size = size
		for page: String in ["bazaar", "bench", ""]:
			h.face.show_page(page)
			h.face._in = 1.0
			for t in 2:
				await _frames(h)
				var hits := h.face._hits.filter(func(q: Array) -> bool: return q[1] != "back" and not str(q[1]).begins_with("page:set"))
				for i in hits.size():
					var a: Rect2 = hits[i][0]
					assert_true(a.position.x >= -1.0 and a.end.x <= size.x + 1.0 and a.end.y <= size.y, "%s in the picture %s" % [hits[i][1], a])
					for j in range(i + 1, hits.size()):
						if hits[i][1] != hits[j][1]:
							assert_false(a.grow(-2.0).intersects((hits[j][0] as Rect2).grow(-2.0)), "%s over %s at %s" % [hits[i][1], hits[j][1], size])
				if page == "bazaar":
					h.face.choose("chest:tasks")
	h.free()
	KvPurse._one = null


func test_a_night_with_your_look_and_its_shells() -> void:
	var p := _purse()
	p.give("kestrel", "lorry")
	p.wear("kestrel", "lorry")
	KvPurse._one = p
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	n.walker.look.hold("kestrel")
	assert_true((n.walker.look.held as KvGunShape).shape.wears != null)
	n.walker.look.hold("vesper")
	assert_true((n.walker.look.held as KvGunShape).shape.wears == null)
	n.rules.t = 60.0
	n._walked_out = true
	n.write_down(false)
	assert_eq(p.kauri, 0, "walked out")
	n._written = false
	n._walked_out = false
	p.orders = []
	n.write_down(false)
	assert_true(p.kauri >= 60, str(p.kauri))
	assert_eq(int(KvStory.news.kauri), p.kauri)
	KvStory.news = {}
	n.queue_free()
	await get_tree().process_frame
	KvPurse._one = null


func test_what_lies_in_which_grade() -> void:
	var pool := KvSeaChests.pool()
	for g in 3:
		for id: String in pool[g]:
			assert_false(id.begins_with("set/") or KvWakings.is_living(id), "%s never lies in a chest" % id)
	for look: String in KvGunLook.PAINTED:
		assert_eq(KvSeaChests.grade("kestrel/" + look), 2, look + " has a picture and a part of its own: Storied")
	for look: String in KvGunLook.TURNING:
		assert_eq(KvSeaChests.grade("kestrel/" + look), 0, look + ": Painted")
	var p := _purse()
	assert_true(KvSeaChests.left(p)[0].size() >= 50, "%d Painted things: a Bronze chest stays what its lid says for long" % KvSeaChests.left(p)[0].size())
	for k: String in KvSeaChests.KINDS:
		assert_eq(KvSeaChests.odds(k, p), KvSeaChests.KINDS[k].odds, "%s: nothing rolls over for a new player" % k)
		assert_near(KvSeaChests.odds(k, p).reduce(func(a: float, b: float) -> float: return a + b), 100.0, 0.001)
