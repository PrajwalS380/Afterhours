extends "res://tests/test_case.gd"
## Chapter 69: the wreck of the month. Ten hatches, ten things, nothing twice, never more than ten prices; and no Living look
## anywhere else.

const F := "user://test_wreck.cfg"


func _purse(mohar := 3000) -> KvPurse:
	for f: String in [F, F + ".new"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	var p := KvPurse.kept(F)
	p.mohar = mohar
	return p


func test_every_ship_is_whole() -> void:
	assert_true(KvWreck.told().wrecks.size() >= 3)
	var tops := {}
	for w: Dictionary in KvWreck.told().wrecks:
		var all: Array = w.with + [w.top]
		assert_eq(all.size(), KvWreck.HOLDS)
		assert_eq(all.size(), all.reduce(func(d: Dictionary, x: String) -> Dictionary: d[x] = 1; return d, {}).size(), "%s: nothing twice" % w.id)
		assert_eq(KvSeaChests.grade(w.top), 3, "%s brings a Living look" % w.id)
		assert_true(KvWreck.word(w.id) != w.id, "it has a name")
		tops[w.top] = 1
		for it: String in w.with:
			assert_true(KvSeaChests.grade(it) < 3 or KvSet.is_set(it), "beside it only Storied guns, and sets: " + it)
			if KvSet.is_set(it):
				tops[it] = 1
		for it: String in all:
			assert_true(KvSeaChests.is_look(it), it)
			assert_true(ResourceLoader.exists(KvWreckPage.DIR + it.replace("/", "_") + ".webp"), "a picture of " + it)
	for it: String in KvSeaChests.pool()[3]:
		assert_true(tops.has(it), "%s can be got somewhere" % it)
	assert_eq(KvWreckPage.HATCH.size(), KvWreck.HOLDS)


func test_no_ship_in_a_release_until_somebody_says_so() -> void:
	assert_eq(KvWreck.told().mode.release, "off", "a lawyer and the owner first (D-1623)")


func test_months() -> void:
	assert_eq(KvWreck.month(1798265600.0), 0, "December 2026")
	assert_eq(KvWreck.month(1798761600.0), 1, "the first second of January 2027")
	assert_eq(KvWreck.month(1798761599.0), 0)
	assert_eq(KvWreck.days_left(1798761599.0), 1)
	assert_eq(KvWreck.days_left(1798761600.0), 31)
	assert_eq(KvWreck.month(0.0), 0, "a phone without a clock")
	assert_true(KvWreck.tonight(1798265600.0).id != KvWreck.tonight(1798761600.0).id)


func test_ten_hatches_ten_things_and_no_more() -> void:
	var p := _purse(KvWreck.price() * KvWreck.HOLDS)
	var id := "rainkeeper"
	assert_eq(KvWreck.rest(id, p), p.mohar)
	var got := {}
	for i in KvWreck.HOLDS:
		var it := KvWreck.open(id, i, p, "o%d" % i)
		assert_true(it != "" and not got.has(it), "hatch %d" % i)
		got[it] = 1
		assert_eq(KvWreck.open(id, i, p, "again%d" % i), "", "an open hatch costs nothing")
	assert_eq(p.mohar, 0)
	assert_true(p.owned.has("kestrel/cloudburst"))
	assert_eq(KvWreck.rest(id, p), 0)
	var q := KvPurse.kept(F)
	assert_eq([q.mohar, q.owned, q.wrecks], [0, p.owned, p.wrecks])


func test_what_lies_where_is_settled_before_and_kept() -> void:
	var p := _purse()
	var was := KvWreck.holds("tin_circus", p)
	assert_true(p.save())
	assert_eq(KvWreck.holds("tin_circus", KvPurse.kept(F)), was)
	assert_eq(KvWreck.open("tin_circus", 4, p, "a"), was[4])
	assert_eq(KvWreck.open("tin_circus", 5, p, "a"), "", "the same order twice")
	assert_eq(p.mohar, 3000 - KvWreck.price())
	p.mohar = KvWreck.price() - 1
	assert_eq(KvWreck.open("tin_circus", 6, p, "b"), "", "too little")
	assert_eq(KvWreck.open("tin_circus", 11, p, "c"), "")
	assert_eq(KvWreck.open("nowhere", 1, p, "d"), "")


func test_every_hatch_is_the_same_try() -> void:
	var at := []
	at.resize(KvWreck.HOLDS)
	at.fill(0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var p := _purse()
	for i in 4000:
		p.wrecks = {}
		at[KvWreck.holds("paper_sail", p, rng).find("vesper/kite_cutter")] += 1
	for n: int in at:
		assert_between(n, 330, 470, str(at))


func test_in_order_there_is_no_chance() -> void:
	var was: String = KvWreck.told().mode.test
	KvWreck.told().mode.test = "ordered"
	var p := _purse()
	var w := KvWreck.of("tin_circus")
	assert_eq(KvWreck.holds("tin_circus", p), w.with + [w.top], "everybody sees the same order")
	assert_eq(KvWreck.open("tin_circus", 3, p, "a"), "", "only the next one")
	assert_eq(KvWreck.open("tin_circus", 0, p, "b"), w.with[0])
	assert_eq(KvWreck.open("tin_circus", 1, p, "c"), w.with[1])
	KvWreck.told().mode.test = "off"
	assert_eq(KvWreck.open("tin_circus", 2, p, "d"), "")
	assert_eq(KvWreck.open_all("tin_circus", p, "e"), [])
	KvWreck.told().mode.test = was


func test_a_broken_file_is_laid_out_again() -> void:
	var p := _purse()
	p.wrecks.rainkeeper = ",".join(range(10).map(func(_i: int) -> String: return "kestrel/cloudburst"))
	assert_eq(KvWreck.holds("rainkeeper", p).count("kestrel/cloudburst"), 1)
	p.wrecks.rainkeeper = "x,,y"
	assert_eq(KvWreck.holds("rainkeeper", p).size(), 10)


func test_what_you_have_already_you_dont_pay_for() -> void:
	var p := _purse()
	p.give("kestrel", "clockmaker")
	assert_eq(KvWreck.rest("rainkeeper", p), KvWreck.price() * 9)
	var all := KvWreck.open_all("rainkeeper", p, "all")
	assert_eq(all.size(), 9)
	assert_true("kestrel/cloudburst" in all)
	assert_eq(p.mohar, 3000 - 9 * KvWreck.price())
	assert_eq(KvWreck.open_all("rainkeeper", p, "more"), [])


func test_living_looks_are_in_no_chest_and_no_gift() -> void:
	var p := _purse(0)
	for k: String in KvSeaChests.KINDS:
		assert_eq(KvSeaChests.odds(k, p)[3], 0.0, k)
	for q: Array in KvPurse.GIFTS:
		assert_true(q[2] <= KvSeaChests.BEST)
	assert_near(KvSeaChests.odds("gold", p)[2], 100.0, 0.001, "Gold: always Storied")
	assert_near(KvSeaChests.dresses("gold", p), KvSeaChests.DRESS, 0.001, "and clothes among it")
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var clothes := 0
	for i in 600:
		p.owned.clear()
		p.dry = {}
		p.moti = 60
		var id := KvSeaChests.open("gold", p, "g%d" % i, rng)
		assert_eq(KvSeaChests.grade(id), 2)
		clothes += 1 if KvSeaChests.is_dress(id) else 0
	assert_between(clothes, 145, 215, "3 in 10")


func test_clothes_from_a_chest_and_from_the_trail() -> void:
	var p := _purse(0)
	var s := KvStory.new()
	s.chests = p.owned
	assert_false(s.has("oilskin"))
	p.give("wear", "oilskin")
	assert_true(s.has("oilskin"), "you can put it on")
	p.trail = {"cape": 1}
	assert_false("wear/cape" in KvSeaChests.left(p)[2], "the trail gave it: no chest brings it")
	for k: String in KvStory.COUNTS:
		s.n[k] = 0
	s.owned.oilskin = 1
	var r := p.night("n", {}, s, 1798300000.0)
	assert_eq(r.moti, KvPurse.TWICE_MOTI, "the trail came to it later")
	assert_eq(p.night("m", {}, s, 1798300000.0).moti, 0)
	var was := p.remember()
	p.owned.erase("wear/oilskin")
	p.go_back(was)
	assert_true(s.has("oilskin"), "the story still sees the same things")
	for g: Array in KvSeaChests.CLOTHES:
		for k: String in g:
			assert_true(KvWardrobe.PIECES.has(k) and KvTrail.lamp_of(k) > 0, k)


func test_the_page() -> void:
	var p := _purse(KvWreck.price() * 10)
	KvPurse._one = p
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	h.face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for size: Vector2 in [Vector2(1600, 720), Vector2(1280, 720), Vector2(960, 720), Vector2(1680, 720)]:
		h.face.size = size
		for page: String in ["", "wreck"]:
			h.face.show_page(page)
			h.face._in = 1.0
			for i in 3:
				h.face.queue_redraw()
				await get_tree().process_frame
			var hits := h.face._hits.filter(func(q: Array) -> bool: return q[1] != "back")
			for i in hits.size():
				var a: Rect2 = hits[i][0]
				assert_true(a.position.x >= -1.0 and a.end.x <= size.x + 1.0 and a.end.y <= size.y, "%s in the picture %s" % [hits[i][1], a])
				for j in range(i + 1, hits.size()):
					if hits[i][1] != hits[j][1]:
						assert_false(a.grow(-3.0).intersects((hits[j][0] as Rect2).grow(-3.0)), "%s over %s at %s" % [hits[i][1], hits[j][1], size])
	var id: String = h.face.wreck.id
	var top: String = KvWreck.of(id).top
	assert_eq(h.you.held_kind, top.get_slice("/", 0), "you hold it before it's yours")
	h.face.choose("wreck:open")
	assert_eq(p.owned.size(), 0, "no hatch was chosen")
	h.face.choose("wreck:hatch:3")
	h.face.choose("wreck:open")
	h.face.choose("wreck:open")
	assert_eq([p.owned.size(), p.mohar], [1, KvWreck.price() * 9])
	var there := func(what: String) -> bool:
		h.face.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		return h.face._hits.any(func(q: Array) -> bool: return q[1] == what)
	assert_true(await there.call("wreck:carry"), "what you found can be carried")
	h.face.choose("wreck:hatch:%d" % KvWreck.shut(id, p)[0])
	assert_true(await there.call("wreck:open"), "and the next hatch can be opened")
	h.face.choose("wreck:all")
	assert_eq(p.owned.size(), 1, "so much is never one touch")
	h.face.choose("wreck:all")
	assert_eq([p.owned.size(), p.mohar], [10, 0])
	assert_false(h.filming(), "first the hatches open")
	h._run_film(2.75)
	assert_true(h.filming(), "then the film of the great one")
	assert_true(h.film_page() > 0.95)
	h._run_film(1.0)
	assert_eq(h.film_page(), 0.0, "the page is gone")
	assert_true(h.land.bright < 0.01, "all dark")
	assert_false(h.you.held.living.is_processing(), "it sleeps")
	h._run_film(1.0)
	assert_true(h.you.held.living.is_processing(), "it wakes")
	h.film_skip()
	h._run_film(1.0)
	assert_eq([h.filming(), h.land.bright, h.film_page()], [false, 1.0, 1.0])
	h.find(top, 0.0)
	h._run_film(1.2)
	h.face.choose("wreck:carry")                 # leaving the page ends it
	assert_eq([h.filming(), h.land.bright], [false, 1.0])
	assert_eq([h.face.page, p.on.get(top.get_slice("/", 0), "")], ["bench", top.get_slice("/", 1)])
	h.free()
	KvPurse._one = null


## A sculpted piece out of the Gold Chest (D-1975): worn by itself or over a set, at home and out there, and everybody sees it.
func test_single_pieces_go_over_a_set() -> void:
	var p := _purse()
	assert_false(p.wear("head", "copper_helmet"), "not yours yet")
	p.give("wear", "copper_helmet")
	p.give("wear", "band_coat")
	p.give("set", "rainkeeper")
	assert_false(p.wear("feet", "copper_helmet"), "a helmet is no boot")
	assert_false(p.wear("head", "strawhat"), "what is found isn't a look")
	assert_true(p.wear("head", "copper_helmet") and p.wear("set", "rainkeeper"))
	assert_false(p.fresh.has("wear/copper_helmet"), "seen")
	p.save()
	p = KvPurse.kept(F)
	assert_eq(p.worn(), {"set": "rainkeeper,copper_helmet"}, "one word for all of it, kept on the phone")
	assert_eq(KvWakings.clean(p.worn()), p.worn(), "a server passes it on")
	assert_eq(KvSet.clean("copper_helmet,nonsense,copper_helmet_alone,copper_helmet,rain_hat"), "copper_helmet", "and only what there is")
	var b := KvBody.new()
	add_child(b)
	b.looks = p.worn()
	b.wear(["oilskin"])
	assert_eq(str(b.worn.on.head).trim_suffix("_alone"), "copper_helmet", "over the set's hat")
	assert_eq([b.worn.on.body, b.worn.on.feet], ["rain_coat", "rain_boots"])
	b.set_over("band_coat")
	assert_eq(b.worn.on, {"body": "band_coat"}, "one piece over the found coat")
	b.free()


func test_the_trunk_puts_them_on() -> void:
	var p := _purse()
	KvPurse._one = p
	for id: String in ["copper_helmet", "band_coat"]:
		p.give("wear", id)
	p.give("set", "rainkeeper")
	var h := KvFireside.new()
	add_child(h)
	h.story.file = F + ".story"
	h.story.chests = p.owned
	h.story.owned.cap = 1
	h.face.put("head", "cap")
	h.face.put("head", "copper_helmet")
	assert_eq([h.face.in_slot("head"), str(h.you.worn.on.head)], ["copper_helmet", "copper_helmet"])
	h.face.put("head", "cap")
	assert_eq([h.face.in_slot("head"), str(h.you.worn.on.head)], ["cap", "cap"], "what you touch is what you get")
	h.face.put("body", "band_coat")
	h.face.put("set", "rainkeeper")
	assert_eq(p.worn(), {"set": "rainkeeper"}, "an outfit is seen whole")
	h.face.put("body", "band_coat")
	assert_eq(str(h.you.worn.on.body), "band_coat", "then a piece goes over it")
	h.face.put("body", "band_coat")
	assert_eq(str(h.you.worn.on.body), "rain_coat", "and off again")
	assert_true("band_coat" in h.face.choices("body"))
	h.free()
	KvPurse._one = null


## A whole set of clothes behind a hatch (D-1963): bought once, put on, taken off, and over what was found on the island.
func test_a_set_is_worn_over_what_was_found() -> void:
	var p := _purse()
	var id := "set/rainkeeper"
	p.mohar = 5000
	KvWreck.open_all("rainkeeper", p, "all2")
	assert_true(p.owned.has(id))
	assert_true(p.wear("set", "rainkeeper"))
	p.save()
	assert_eq(KvPurse.kept(F).worn().get("set", ""), "rainkeeper", "kept on the phone")
	assert_eq(KvWakings.clean({"set": "rainkeeper"}), {"set": "rainkeeper"}, "a server passes it on")
	assert_eq(KvWakings.clean({"set": "../../x"}), {}, "and nothing else")
	for g: Array in KvSeaChests.pool().slice(0, KvSeaChests.BEST + 1):
		assert_false(id in g, "in no chest")
	var b := KvBody.new()
	add_child(b)
	b.looks = p.worn()
	b.wear([""])
	assert_true(b.worn == null or b.worn.on.is_empty(), "nothing found yet: a shirt like everybody")
	b.wear(["oilskin"])
	assert_eq(str(b.worn.on.get("body", "")), "rain_coat")
	assert_eq(str(b.worn.on.get("head", "")), "rain_hat")
	b.set_over("")
	assert_eq(str(b.worn.on.get("body", "")), "oilskin", "taken off, the found coat is there")
	b.set_when = "never"
	b.set_over("rainkeeper")
	assert_eq(str(b.worn.on.get("body", "")), "oilskin", "where coats tell sides it stays away")
	b.free()
	assert_true(p.wear("set", "") and not p.worn().has("set"))
