extends "res://tests/test_case.gd"
## Wolves and the snow leopard (K-46): their bodies, how they go, what they can do.

const DT := 1.0 / 30.0
const DIR := "res://game/kv/world/animals/"
const FEET := ["heelR", "heelL", "wristR", "wristL"]


func _beast(kind: String, ground := Callable()) -> KvBeast:
	var b := KvBeast.make(kind)
	add_child(b)
	b.ground = ground
	b.put(Vector3.ZERO, 0.0)
	return b


func _bone(b: KvBeast, n: String) -> Vector3:
	return b.global_transform * b.skeleton.get_bone_global_pose(b.skeleton.find_bone(n)).origin


func _toe(n: String) -> String:
	return n.replace("wrist", "claws").replace("heel", "toes")


func test_their_bodies_hang_on_their_bones() -> void:
	for kind: String in KvBeast.KINDS:
		for n: String in ["near", "far"]:
			var path := "%s%s_%s.res" % [DIR, kind, n]
			assert_true(FileAccess.get_file_as_bytes(path).size() <= 204800, n + " is a small file")
			var w: PackedFloat32Array = (load(path) as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
			var worst := 0.0
			for i in range(0, w.size(), 4):
				worst = maxf(worst, absf(w[i] + w[i + 1] + w[i + 2] + w[i + 3] - 1.0))
			assert_true(worst < 0.01, "%s %s: weights add up to one (%.3f)" % [kind, n, worst])
	var wolf := (load(DIR + "wolf_near.res") as ArrayMesh).get_aabb().size
	assert_between(wolf.y, 0.95, 1.15, "a wolf to the tips of its ears")
	assert_between(wolf.z, 1.55, 1.95, "and long")
	var cat := (load(DIR + "leopard_near.res") as ArrayMesh).get_aabb().size
	assert_between(cat.y, 0.60, 0.80, "the leopard is lower")
	assert_between(cat.z, 2.1, 2.5, "its tail nearly as long as itself")


## Walking, trotting, galloping, over humps and in a bow: a paw that stands doesn't slide and is on the ground.
func test_their_paws_dont_slide() -> void:
	var hump := func(x: float, z: float) -> float: return 0.10 * sin(x * 0.8 + z * 0.5)
	for kind: String in KvBeast.KINDS:
		for v: float in [1.0, 2.8, 9.0]:
			for g: Callable in [Callable(), hump]:
				var b := _beast(kind, g)
				var at := Vector3.ZERO
				var yaw := 0.0
				var stood := {}
				var slid := 0.0
				var off := 0.0
				for i in 260:
					yaw += (0.35 if i > 150 else 0.0) * DT
					at += Basis(Vector3.UP, yaw) * Vector3(0, 0, -v * smoothstep(0.0, 60.0, i)) * DT
					b.go(DT, at, yaw)
					for n: String in FEET:
						if b._feet[n].swing >= 0.0:
							stood.erase(n)
							continue
						var p := _bone(b, _toe(n))
						if stood.has(n):
							slid = maxf(slid, Vector2(p.x - stood[n].x, p.z - stood[n].z).length())
						stood[n] = p
						off = maxf(off, absf(p.y - b._floor(p).y - (b._rest[_toe(n)] as Vector3).y))
				assert_true(slid < 0.012, "%s at %.1f m/s: no paw slides (%.4f m)" % [kind, v, slid])
				assert_true(off < 0.03, "%s at %.1f m/s: paws are on the ground (%.4f m)" % [kind, v, off])
				assert_true(b.stepped > 20, "it made steps: %d" % b.stepped)
				b.queue_free()


## In a trot two paws come down together, crosswise; walking they come down one after the other: hind, then front of the same side.
func test_how_they_go() -> void:
	var b := _beast("wolf")
	for v: float in [1.0, 2.8]:
		b.put(Vector3.ZERO, 0.0)
		var z := 0.0
		var came := []
		var was := {}
		for i in 400:
			z -= v / 60.0
			b.go(1.0 / 60.0, Vector3(0, 0, z), 0.0)
			for n: String in FEET:
				if was.get(n, -1.0) >= 0.0 and b._feet[n].swing < 0.0 and i > 200:
					came.append([n, i])
				was[n] = b._feet[n].swing
		var k := 0
		while came[k][0] != "heelR":
			k += 1
		var order := came.slice(k, k + 4).map(func(c: Array) -> String: return c[0])
		if v < 1.3:
			assert_eq(order, ["heelR", "wristR", "heelL", "wristL"], "a walk")
		else:
			assert_true("wristL" in came.slice(maxi(k - 1, 0), k + 2).map(func(c: Array) -> String: return c[0]), "crosswise: %s" % [order])
	b.queue_free()


func test_no_leg_is_torn() -> void:
	for kind: String in KvBeast.KINDS:
		var b := _beast(kind, func(x: float, z: float) -> float: return 0.2 * sin(z * 0.6) + 0.1 * x)
		var at := Vector3.ZERO
		var yaw := 0.0
		var worst := 0.0
		var v := 0.0
		for i in 700:
			yaw += 0.5 * sin(i * 0.01) * DT
			v = move_toward(v, [1.0, 0.3, 2.8, 8.0][i / 175], 10.0 * DT)            # as hard as an animal can start
			at += Basis(Vector3.UP, yaw) * Vector3(0, 0, -v) * DT
			b.go(DT, at, yaw)
			worst = maxf(worst, _torn(b))
		assert_true(worst < 0.12, "%s: no bone is stretched by more than an eighth (%.3f)" % [kind, worst])
		b.queue_free()


func _torn(b: KvBeast) -> float:
	var worst := 0.0
	for s: String in ["R", "L"]:
		for p: Array in [["fore", "wrist"], ["shin", "heel"], ["arm", "fore"], ["thigh", "shin"]]:
			var then: float = (b._rest[p[0] + s] as Vector3).distance_to(b._rest[p[1] + s])
			worst = maxf(worst, absf(_bone(b, p[0] + s).distance_to(_bone(b, p[1] + s)) / then - 1.0))
	return worst


## Everything it can do: no leg is torn, nothing goes through the ground, it ends, and it stands on four paws again.
func test_what_they_can_do() -> void:
	for kind: String in KvBeast.KINDS:
		for what: String in KvBeast.ACTS:
			var b := _beast(kind)
			for i in 30:
				b.go(DT, Vector3.ZERO, 0.0)
			b.act(what)
			var worst := 0.0
			var low := INF
			for i in 160:
				if what in ["sit", "lie", "flee"] and i == 90:
					b.act("none")
				var on := Vector3(0, 0, -2.5)
				b.go(DT, KvBeast.flight(Vector3.ZERO, on, b.did + DT if b.doing == "leap" else 9.0) if what == "leap" else Vector3.ZERO, 0.0)
				worst = maxf(worst, _torn(b))
				for n: String in ["head", "jaw", "neck", "chest", "back", "hips", "tail3", "foreR", "shinL", "heelR"]:
					low = minf(low, _bone(b, n).y)
			assert_true(worst < 0.14, "%s %s: no bone is stretched (%.3f)" % [kind, what, worst])
			assert_true(low > 0.0, "%s %s: nothing goes under the ground (%.3f)" % [kind, what, low])
			assert_eq(b.doing, "none", what + " ends")
			for n: String in FEET:
				assert_true(b._feet[n].swing < 0.0 and _bone(b, _toe(n)).y < 0.06, "%s %s: %s stands again" % [kind, what, n])
			b.queue_free()


func test_a_leap_says_when_it_arrives() -> void:
	var b := _beast("leopard")
	var from := Vector3(0, 4.0, 0)
	var to := Vector3(0, 0, -3.5)
	b.ground = func(_x: float, z: float) -> float: return 4.0 if z > -0.5 else 0.0
	b.put(from, 0.0)
	var hit := [-1.0]
	b.hits.connect(func(_p: Vector3) -> void: hit[0] = b.did)
	b.act("leap")
	assert_near(b.time_to_hit(), KvBeast.CROUCH_S + KvBeast.FLIES_S, 0.001, "it says so before")
	var high := 0.0
	for i in 60:
		var p := KvBeast.flight(from, to, b.did + DT)
		b.go(DT, p, 0.0)
		high = maxf(high, p.y)
		if b.flies():
			assert_near(b.global_position.y, p.y, 0.01, "in the air it is where it was put")
	assert_near(hit[0], KvBeast.CROUCH_S + KvBeast.FLIES_S, DT * 1.5, "it lands when it said")
	assert_true(high > 4.2, "in a bow: %.2f" % high)
	assert_true(KvBeast.flight(from, to, 0.2).is_equal_approx(from) and KvBeast.flight(from, to, 5.0).is_equal_approx(to), "from here to there")
	b.queue_free()


func test_they_are_one_draw_and_light() -> void:
	for kind: String in KvBeast.KINDS:
		for t in 3:
			var many: int = KvFur.coat("%s%s_near.res" % [DIR, kind], KvBeast.COATS[0][t]).surface_get_array_index_len(0) / 3
			assert_true(many <= [30000, 54000, 78000][t], "%s: %d faces on level %d" % [kind, many, t])
			var away: int = KvFur.coat("%s%s_far.res" % [DIR, kind], KvBeast.COATS[2][t]).surface_get_array_index_len(0) / 3
			assert_true(away <= 8000, "%s far away: %d faces" % [kind, away])
		var b := _beast(kind)
		assert_eq(b.skin.mesh.get_surface_count(), 1, "one draw")
		b.queue_free()
	assert_true(is_same(KvFur.spots(), KvFur.spots()), "spots are made once")


func test_their_voices() -> void:
	for n: String in KvBeastVoice.ALL:
		var w := KvBeastVoice.sound(n)
		assert_between(w.get_length(), 0.20, 4.1, n)
		assert_true(is_same(w, KvBeastVoice.sound(n)), "made once")
		var sum := 0.0
		for i in range(0, w.data.size() - 1, 2):
			sum += absf(w.data.decode_s16(i) / 32768.0)
		assert_between(sum / w.data.size() * 2.0, 0.01, 0.6, n + " can be heard and isn't one block")
