extends "res://tests/test_case.gd"
## The living map (S-22): the picture is the island itself, both maps show it at the right place, fingers move it.


func _chart(land: String, wide := Vector2(1200, 540)) -> KvChart:
	var c := KvChart.new()
	c.land = land
	add_child(c)
	c.size = wide
	return c


## A house stands on the map where it stands in the world: beside each outer edge of its roof the picture changes.
func test_the_picture_lies_exactly_on_the_island() -> void:
	for land: String in KvChart.LANDS:
		var b := KvChart.box_of(land)
		var m := Image.load_from_file(ProjectSettings.globalize_path(KvChart.DIR + str(KvChart.LANDS[land].file)))
		assert_near(m.get_width() / b.size.x, m.get_height() / b.size.y, 0.02, land)
		var k := m.get_width() / b.size.x
		var look := func(x: float, z: float) -> Color: return m.get_pixel(clampi(int((x - b.position.x) * k), 0, m.get_width() - 1), clampi(int((z - b.position.y) * k), 0, m.get_height() - 1))
		assert_true(look.call(30.0, 0.0).a > 0.9 and look.call(-14.0, 3.0).a < 0.1, "%s: the lane is land, before it's the sea" % land)
		# the quay's edge: the last clear and the first solid point of the picture at the water steps
		var edge := 99.0
		var x := -12.0
		while x < 4.0:
			if look.call(x, 6.0).a > 0.5:
				edge = x
				break
			x += 0.05
		assert_near(edge, 0.0, 0.5, "%s: the first house of the south side begins at 0 m" % land)
	if KvChart.LANDS.has("quarter"):
		var m := Image.load_from_file(ProjectSettings.globalize_path(KvChart.DIR + "quarter.webp"))
		var b := KvChart.box_of("quarter")
		for p: Array in KvQuarterPlan.shelters():
			if p[0] == "ship":
				continue
			var q := (Vector2(p[5].x, -p[5].y) - b.position) * m.get_width() / b.size.x
			assert_true(m.get_pixelv(Vector2i(q)).a > 0.9, "the shelter %s stands on land" % p[0])


func test_metres_and_points() -> void:
	for land: String in KvChart.LANDS:
		var c := _chart(land)
		for turn: float in [0.0, 1.1, PI / 2, -2.4]:
			c.turn = turn
			c.px = 7.3
			c.mid = Vector2(12, 40)
			for m: Vector2 in [Vector2(3, 9), Vector2(-20, 66)]:
				assert_true(c.metre(c.on_it(m)).distance_to(m) < 0.01)
		c.free()


## Opened, the island's edges are at the edges of every screen, and it can't be lost.
func test_it_fits_every_screen() -> void:
	for land: String in KvChart.LANDS:
		for s: Vector2 in [Vector2(1200, 540), Vector2(1280, 800), Vector2(1920, 1080), Vector2(960, 540)]:
			var m := KvMap.new()
			m.chart.land = land
			add_child(m)
			m.size = s
			m.whole()
			var w: Rect2 = KvChart.LANDS[land].whole
			var r := Rect2(m.chart.on_it(w.position), Vector2.ZERO).expand(m.chart.on_it(w.end))
			assert_true(r.position.x > -1.0 and r.position.y > -1.0 and r.end.x < s.x + 1.0 and r.end.y < s.y + 1.0, "%s %s: all of it" % [land, s])
			assert_true(absf(r.size.x - s.x) < 2.0 or absf(r.size.y - s.y) < 2.0, "%s %s: edge at edge" % [land, s])
			m.chart.px = 400.0
			m.chart.mid = Vector2(9000, -9000)
			m._settle(1.0)
			assert_true(KvChart.box_of(land).grow(0.1).has_point(m.chart.mid))
			assert_true(m.chart.px <= KvMap.CLOSEST * s.y / 1080.0 + 0.01)
			m.free()


func test_fingers() -> void:
	var m := KvMap.new()
	m.facts = {"at": Vector3(30, 0, 0), "yaw": 0.0}
	add_child(m)
	m.size = Vector2(1200, 540)
	m.whole()
	var said := []
	m.marked.connect(func(p: Vector2) -> void: said.append(p))
	m.closed.connect(func() -> void: said.append("closed"))
	var at := Vector2(500, 260)
	var here := m.chart.metre(at)
	m.finger_down(0, at)                     # a tap
	m.finger_up(0, at)
	assert_true(m.facts.pin.distance_to(here) < 0.01)
	m.finger_down(0, at)                     # once more on it
	m.finger_up(0, at)
	assert_false(m.facts.has("pin"))
	assert_eq(said.size(), 2)
	m.finger_down(0, Vector2(500, 260))      # two fingers: what lies between them stays there
	m.finger_down(1, Vector2(700, 260))
	var mid := m.chart.metre(Vector2(600, 260))
	var px := m.chart.px
	m.finger_move(0, Vector2(450, 260))
	m.finger_move(1, Vector2(750, 260))
	assert_near(m.chart.px, px * 1.5, 0.01)
	assert_true(m.chart.metre(Vector2(600, 260)).distance_to(mid) < 0.05)
	m.finger_up(0, Vector2(450, 260))
	m.finger_up(1, Vector2(750, 260))
	assert_eq(said.size(), 2, "no mark from that")
	m.finger_down(0, m.me_at())
	m.finger_up(0, m.me_at())
	assert_true(m.chart.mid.distance_to(Vector2(30, 0)) < 0.01, "to yourself")
	m.finger_down(3, m.shut_at())
	m.finger_up(3, m.shut_at())
	assert_eq(said[-1], "closed")
	m.free()


## On the small one what you look at is above, whichever way you look.
func test_the_small_one_turns_with_you() -> void:
	var s := KvScreen.new()
	add_child(s)
	s.size = Vector2(1200, 540)
	for yaw: float in [0.0, 0.7, PI, -2.0]:
		s.chart.facts = {"at": Vector3(30, 2, 1), "yaw": yaw}
		s._place_chart()
		assert_true(s.chart.visible)
		var p := s.chart.on_it(Vector2(30, 1) + Vector2(sin(yaw), cos(yaw)) * 10.0) - s.chart.size / 2.0
		assert_true(absf(p.x) < 0.1 and p.y < -5.0, "%.1f: %s" % [yaw, p])
	var said := [0]
	s.map_pressed.connect(func() -> void: said[0] += 1)
	s.finger_down(0, s.spot("map"))
	s.finger_up(0, s.spot("map"))
	assert_eq(said[0], 1)
	assert_eq(s._stick, -1, "no walking from that")
	s.places.hide("map", true)
	s._place_chart()
	assert_false(s.chart.visible)
	s.free()


## The big island has a map of its own, and what stands in the world lies on it where it is drawn (chapter 70).
func test_the_big_island_is_on_its_map() -> void:
	KvGroundPlan.wanted = true
	assert_eq(KvChart.land_of(true), "island", "its land")
	var picture := KvChart.picture("island").get_image()
	if picture.is_compressed():
		picture.decompress()
	var box := KvChart.box_of("island")
	var land := KvGroundPlan.the()
	var right := 0
	var all_ := 0
	for i in 40:
		for j in 40:
			var p := box.position + box.size * Vector2(i + 0.5, j + 0.5) / 40.0
			var y := land.level(p.x, p.y)
			if not KvGroundPlan.beyond(p.x, p.y) or absf(y - 1.0) < 0.5:
				continue
			var c := picture.get_pixelv(Vector2i((p - box.position) / box.size * Vector2(picture.get_size())))
			all_ += 1
			right += 1 if (c.a > 0.5) == (y > 1.0) else 0
	assert_true(right > all_ * 0.985, "land is land and sea is sea: %d of %d" % [right, all_])
	KvGroundPlan.wanted = false
	assert_eq(KvChart.land_of(true), "quarter", "and the port alone keeps its own")
	KvGroundPlan.wanted = true
