extends "res://tests/test_case.gd"
## The nine wakings of a Living gun (chapter 67), and what it does in a night.

const ID := "kestrel/cloudburst"
const F := "user://test_wakings.cfg"


func _purse(nights := 0, awake := "") -> KvPurse:
	for f: String in [F, F + ".new"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var p := KvPurse.kept(F)
	p.give("kestrel", "cloudburst")
	p.used[ID] = nights
	if awake != "":
		p.woken[ID] = awake
	return p


func test_it_grows_only_with_nights_and_you_choose_the_road() -> void:
	var p := _purse(1)
	assert_eq([KvWakings.due(p, ID), KvWakings.nights_left(p, ID)], [0, 1])
	var two := KvWakings.offered(p, ID)
	assert_eq(two.size(), 2)
	assert_eq(two, KvWakings.offered(p, ID), "the same two until you have chosen")
	assert_eq(KvWakings.wake(p, ID, two[0], "a"), "short")
	p.used[ID] = 2
	assert_eq(KvWakings.wake(p, ID, "soul", "b"), "not", "the last one comes last")
	assert_eq(KvWakings.wake(p, ID, two[1], "c"), "")
	assert_eq(KvWakings.woken(p, ID), [two[1]])
	assert_eq(KvWakings.wake(p, ID, KvWakings.offered(p, ID)[0], "d"), "short", "one for each step")
	p.moti = 20
	assert_eq(KvWakings.wake(p, ID, KvWakings.offered(p, ID)[0], "e"), "")
	assert_eq(p.moti, 0)


func test_forty_nights_wake_all_and_the_soul_is_last() -> void:
	var p := _purse(40)
	var order := []
	for i in 8:
		assert_eq(KvWakings.due(p, ID), 8 - i)
		var w: String = KvWakings.offered(p, ID)[0]
		assert_eq(KvWakings.wake(p, ID, w, "n%d" % i), "")
		order.append(w)
	assert_eq(order[-1], "soul")
	assert_eq([KvWakings.offered(p, ID), KvWakings.due(p, ID), KvWakings.nights_left(p, ID)], [[], 0, 0])
	p.design[ID] = 2
	assert_true(p.save())
	var q := KvPurse.kept(F)
	assert_eq([KvWakings.woken(q, ID), q.used, KvWakings.shape_of(q, ID)], [order, {ID: 40}, 0])


func test_a_word_from_outside_breaks_nothing() -> void:
	assert_eq(KvWakings.read("cloudburst|voice,flame|1"), {"kind": "cloudburst", "powers": ["voice", "flame"], "design": 1})
	assert_eq(KvWakings.read("cloudburst"), {"kind": "cloudburst", "powers": [], "design": 0})
	assert_eq(KvWakings.read("cloudburst|x,,voice|99|7"), {"kind": "cloudburst", "powers": ["voice"], "design": 2})
	for s: String in ["", "|", "lorry", "../x|voice|0"]:
		assert_eq(KvWakings.read(s), {})


func test_a_night_with_it_counts_and_gifts_come() -> void:
	var p := _purse()
	for k: String in KvLiving.KINDS:         # one who has them all
		p.give(KvLiving.KINDS[k].gun, k)
	p.wear("kestrel", "cloudburst")
	var s := KvStory.new()
	s.level = 5
	var d := {"quit": false, "lasted": 1.0, "beaten": 0}
	var out := p.night("n1", d, s, 1.8e9, ["kestrel"])
	assert_eq(p.used[ID], 1)
	assert_eq(out.gifts.size(), 1, "a Storied one; there is no Living one left")
	assert_eq(p.gifts, out.gifts)
	assert_false(p.stones.has("gift_5"), "it comes when there is a new one")
	p.night("n2", d, s, 1.8e9 + 600, [])
	d.quit = true
	p.night("n3", d, s, 1.8e9 + 1200, ["kestrel"])
	assert_eq(p.used[ID], 1)
	p.owned.erase(ID)
	p.on.clear()
	d.quit = false
	assert_eq(p.night("n4", d, s, 1.8e9 + 1800).gifts, [ID], "at level 5 the first Living gun is a gift")
	var q := KvPurse.new()                   # and somebody who begins: three different ones on the way to level 20
	s.level = 20
	var got: Array = q.night("m1", d, s, 1.8e9).gifts.filter(KvWakings.is_living)
	var differ := {}
	for id: String in got:                   # which ones is decided by the dice, and there are more of them with every ticket
		differ[id.get_slice("/", 1)] = true
	assert_eq([got.size(), differ.size()], [3, 3], str(got))


func test_the_page_shows_every_power_and_leaves_the_gun_as_it_was() -> void:
	var p := _purse(2)
	p.moti = 400
	p.wear("kestrel", "cloudburst")
	KvPurse._one = p
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	h.story.carry = "kestrel"
	h.hold()
	h.face.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for size: Vector2 in [Vector2(1600, 720), Vector2(960, 720)]:
		h.face.size = size
		h.face.show_page("bench")
		h.face.choose("look:kestrel:cloudburst")
		assert_eq(h.face.page, "wakes")
		h.face._in = 1.0
		for w: String in KvLiving.POWERS:
			h.face.choose("wakes:show:" + w)
			for i in 9:
				h.face.wakes.step(0.4)
				if w == "rising" and i == 3:
					assert_true(h.you.living().air.visible and h.you.living()._life.z > 0.9, "its cloud climbs out")
			h.face.queue_redraw()
			await get_tree().process_frame
			await get_tree().process_frame
			var hits := h.face._hits
			for i in hits.size():
				var a: Rect2 = hits[i][0]
				assert_true(a.position.x >= -1.0 and a.end.x <= size.x + 1.0 and a.end.y <= size.y, "%s %s" % [hits[i][1], a])
				for j in range(i + 1, hits.size()):
					assert_false(a.grow(-3.0).intersects((hits[j][0] as Rect2).grow(-3.0)), "%s over %s at %s" % [hits[i][1], hits[j][1], size])
			assert_eq(h.you.living().powers, KvWakings.woken(p, ID), "asleep again after it has shown " + w)
		h.face.back()
		assert_eq(h.face.page, "bench")
	h.face.choose("look:kestrel:cloudburst")
	var w: String = KvWakings.offered(p, ID)[0]
	h.face.choose("wakes:show:" + w)
	h.face.choose("wakes:wake")
	assert_eq([KvWakings.woken(p, ID), p.moti], [[w], 400], "the nights were enough")
	h.face.choose("wakes:colour:1")
	assert_eq(h.you.living().design(), 0, "no versions by colour (D-1931)")
	h.free()
	KvPurse._one = null


func test_in_a_night_it_does_what_is_awake() -> void:
	var p := _purse(40, "voice,touch,nest,flame,soul")
	p.wear("kestrel", "cloudburst")
	KvPurse._one = p
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	n.walker.look.hold("kestrel")
	var l := n.walker.look.living()
	assert_true(l != null)
	assert_eq(l.powers, ["voice", "touch", "nest", "flame", "soul"])
	var before := n.guns.get_child_count()
	n.guns.fire("kestrel", Vector3(0, 1, 0), Vector3.BACK, {"at": Vector3(0, 1, 5), "normal": Vector3.FORWARD, "wall": true, "who": "", "far": 5.0}, Vector3.INF, l)
	var made := n.guns.get_children().slice(before)
	assert_true(made.any(func(q: Node) -> bool: return q is KvLivingLoose), "its bolt")
	assert_true(made.any(func(q: Node) -> bool: return q is KvLivingTouch), "where it lands")
	assert_true(n.guns.shots._flames[0].light.visible and not n.guns.shots._flames[0].flame.visible, "no orange flame")
	var d := n.trunks.put(Vector3(0, 0, 3), 0.0, {}, n.walker.look.looks.kestrel)
	assert_true(d.lid is KvNest)
	n.trunks.open(d, "me")
	assert_true(d.open)
	var t := n.trunks.put(Vector3(1, 0, 3), 0.0, {}, "cloudburst||0")
	assert_false(t.lid is KvNest, "Nest isn't awake: a tin trunk")
	assert_true(KvTakedown.style("cloudburst|flame|0").has("living"))
	assert_eq(KvTakedown.style("cloudburst|voice|0"), KvTakedown.PLAIN)
	n._wave("still")
	n.queue_free()
	await get_tree().process_frame
	KvLiving.stands = false
	KvBody.still = false
	KvPurse._one = null


func test_only_real_looks_go_over_the_line() -> void:
	assert_eq(KvWakings.clean({"kestrel": "cloudburst|voice,rubbish|7", "vesper": "cloudburst|voice|0", "tank": "x", "shikra": KvGunLook.PAINTED.keys()[0], "winch": "../../x", 5: 6, "rifle": 9}),
		{"kestrel": "cloudburst|voice|2", "shikra": KvGunLook.PAINTED.keys()[0]})
	assert_eq([KvWakings.clean(null), KvWakings.clean("x"), KvWakings.clean({"kestrel": "a".repeat(500)})], [{}, {}, {}])
