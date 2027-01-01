extends "res://tests/test_case.gd"
## Computer players' ways over the big island (chapter 70): from everywhere to everywhere, dry, open and not steep.

const PLACES := {"tram": Vector2(126, 0), "pans": Vector2(150, 142), "hill": Vector2(462, 205), "stepwell": Vector2(292, -34), "mill": Vector2(478, -62), "beach": Vector2(235, -262),
	"mangroves": Vector2(440, -170), "north cape": Vector2(330, 270), "east": Vector2(560, 60), "south of the port": Vector2(40, -236)}


func _ground() -> KvGround:
	KvGroundPlan.wanted = true
	var g := KvGround.of(true, "boat", "lies")
	KvGroundPlan.wanted = true
	return g


func test_only_where_there_is_land() -> void:
	assert_true(KvGround.of(true, "boat", "lies").wide != null)
	assert_true(KvGround.of(false).wide == null)


func test_everywhere_to_everywhere() -> void:
	var g := _ground()
	var w := g.wide
	var slow := 0
	for a: String in PLACES:
		for b: String in PLACES:
			if a == b:
				continue
			var t := Time.get_ticks_usec()
			var p := w.way(PLACES[a], PLACES[b])
			slow = maxi(slow, Time.get_ticks_usec() - t)
			assert_true(p.size() > 1, "from %s to %s there's a way" % [a, b])
			var long := 0.0
			for i in range(1, p.size()):
				long += p[i].distance_to(p[i - 1])
			assert_true(long < PLACES[a].distance_to(PLACES[b]) * 2.2 + 100.0, "from %s to %s: %.0f m" % [a, b, long])
	assert_true(slow < 60000, "the longest took %.1f ms" % (slow / 1000.0))


func test_from_the_streets_and_back() -> void:
	var g := _ground()
	for street: Vector2 in [Vector2(30, 0.5), Vector2(110, 0), Vector2(22, -120), Vector2(-9, -60), Vector2(60, -190)]:
		for b: String in PLACES:
			for back: bool in [false, true]:
				var from := PLACES[b] as Vector2 if back else street
				var to := street if back else PLACES[b] as Vector2
				var p := g.way(from, to)
				assert_true(p[0].distance_to(from) < 0.1 and p[-1].distance_to(to) < 0.1, "%s to %s" % [from, to])
				for i in range(1, p.size()):
					var far := p[i].distance_to(p[i - 1])
					assert_true(far < 160.0, "from %s to %s: %.0f m in one go at %s" % [from, to, far, p[i]])


func test_nobody_strays_into_a_rock() -> void:
	var g := _ground()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var at := Vector2(200, 0)
	for i in 200:
		at = g.stray(at, rng)
		assert_true(g.wide.open_at(at), "%s" % at)
