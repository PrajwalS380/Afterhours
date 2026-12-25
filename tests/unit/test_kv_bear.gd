extends "res://tests/test_case.gd"
## The White Bear (K-45): its body and its walk.

const DT := 1.0 / 30.0


func _bear(ground := Callable()) -> KvBear:
	var b := KvBear.new()
	add_child(b)
	b.ground = ground
	b.put(Vector3.ZERO, 0.0)
	return b


func _bone(b: KvBear, n: String) -> Vector3:
	return b.global_transform * b.skeleton.get_bone_global_pose(b.skeleton.find_bone(n)).origin


func test_its_body_hangs_on_its_bones() -> void:
	for n in ["near", "far"]:
		var path := "res://game/kv/world/animals/bear_%s.res" % n
		assert_true(FileAccess.get_file_as_bytes(path).size() <= 204800, n + " is a small file")
		var a := (load(path) as ArrayMesh).surface_get_arrays(0)
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var worst := 0.0
		for i in range(0, w.size(), 4):
			worst = maxf(worst, absf(w[i] + w[i + 1] + w[i + 2] + w[i + 3] - 1.0))
		assert_true(worst < 0.01, "%s: weights add up to one (%.3f)" % [n, worst])
	var box := (load("res://game/kv/world/animals/bear_near.res") as ArrayMesh).get_aabb()
	assert_true(box.size.y > 1.2 and box.size.y < 1.5 and box.size.z > 2.4 and box.size.z < 3.0, "as big as a white bear: %s" % box.size)


## A paw that stands doesn't slide, on even ground and over humps, straight on and in a bow.
func test_its_paws_dont_slide() -> void:
	var hump := func(x: float, z: float) -> float: return 0.15 * sin(x * 0.8 + z * 0.5)
	for g: Callable in [Callable(), hump]:
		var b := _bear(g)
		var at := Vector3.ZERO
		var yaw := 0.0
		var stood := {}
		var slid := 0.0
		var off := 0.0
		for i in 400:
			yaw += (0.35 if i > 200 else 0.0) * DT
			at += Basis(Vector3.UP, yaw) * Vector3(0, 0, -1.15) * DT
			b.go(DT, at, yaw)
			for n: String in KvBear.HOME:
				var bone := n.replace("wrist", "claws").replace("heel", "toes")
				if b._feet[n].swing < 0.0:
					var p := _bone(b, bone)
					if stood.has(n):
						slid = maxf(slid, Vector2(p.x - stood[n].x, p.z - stood[n].z).length())
					stood[n] = p
					off = maxf(off, absf(p.y - b._floor(p).y - KvBear.rest()[bone].y))
				else:
					stood.erase(n)
		assert_true(slid < 0.012, "no paw slides more than a centimetre in a moment (%.4f m)" % slid)
		assert_true(off < 0.03, "a paw that stands is on the ground (%.4f m)" % off)
		assert_true(b.stepped > 25, "it made steps: %d" % b.stepped)
		b.queue_free()


func test_it_stops_on_four_paws() -> void:
	var b := _bear()
	var z := 0.0
	for i in 130:
		z -= 1.15 * DT
		b.go(DT, Vector3(0, 0, z), 0.0)
	for i in 120:
		b.go(DT, Vector3(0, 0, z), 0.0)
	for n: String in KvBear.HOME:
		assert_true(b._feet[n].swing < 0.0, n + " is down")
	b.queue_free()


## Legs reach the ground: no joint is torn from the next, wherever it goes.
func test_no_leg_is_torn() -> void:
	var b := _bear(func(x: float, z: float) -> float: return 0.3 * sin(z * 0.6) + 0.1 * x)
	var at := Vector3.ZERO
	var yaw := 0.0
	var worst := 0.0
	for i in 500:
		yaw += 0.5 * sin(i * 0.01) * DT
		at += Basis(Vector3.UP, yaw) * Vector3(0, 0, -(1.4 if i % 200 < 140 else 0.3)) * DT
		b.go(DT, at, yaw)
		for s in ["R", "L"]:
			for p: Array in [["fore", "wrist"], ["shin", "heel"], ["arm", "fore"], ["thigh", "shin"]]:
				var now := _bone(b, p[0] + s).distance_to(_bone(b, p[1] + s))
				var then: float = (KvBear.rest()[p[0] + s] as Vector3).distance_to(KvBear.rest()[p[1] + s])
				worst = maxf(worst, absf(now / then - 1.0))
	assert_true(worst < 0.12, "no bone is stretched by more than an eighth (%.3f)" % worst)
	b.queue_free()


func test_it_is_one_draw_and_light_enough() -> void:
	for t in 3:
		var many: int = KvFur.coat("res://game/kv/world/animals/bear_near.res", KvBear.COATS[0][t]).surface_get_array_index_len(0) / 3
		assert_true(many <= [40000, 72000, 110000][t], "%d faces on level %d" % [many, t])


## At 9 m/s both hind paws come down in front of where the front ones stood, and paws that stand still don't slide.
func test_it_gallops() -> void:
	var b := _bear()
	var z := 0.0
	var prints := []
	b.steps.connect(func(p: Vector3, front: bool) -> void: prints.append([p.z, front]))
	var slid := 0.0
	var stood := {}
	var straight := 0.0
	for i in 60 * 5:
		z -= 9.0 / 60.0
		b.go(1.0 / 60.0, Vector3(0, 0, z), 0.0)
		if i < 90:
			prints.clear()
			continue
		for n: String in KvBear.HOME:
			var p: Vector3 = b._feet[n].at
			if b._feet[n].swing < 0.0:
				if stood.has(n):
					slid = maxf(slid, p.distance_to(stood[n]))
				stood[n] = p
			else:
				stood.erase(n)
		for s in ["R", "L"]:
			var long: float = (KvBear.rest()["fore" + s] as Vector3).distance_to(KvBear.rest()["arm" + s]) + (KvBear.rest()["fore" + s] as Vector3).distance_to(KvBear.rest()["wrist" + s])
			straight = maxf(straight, _bone(b, "arm" + s).distance_to(_bone(b, "wrist" + s)) / long)
	assert_true(slid < 0.001, "no paw slides: %.4f m" % slid)
	assert_true(straight < 1.06, "no front leg is pulled longer: %.2f" % straight)
	var over := 0
	var rounds := 0
	for i in prints.size() - 3:
		if prints[i][1] and prints[i + 1][1] and not prints[i + 2][1] and not prints[i + 3][1]:
			rounds += 1
			over += int(minf(prints[i][0], prints[i + 1][0]) > maxf(prints[i + 2][0], prints[i + 3][0]))
	assert_true(rounds >= 6, "%d bounds in 3.5 s" % rounds)
	assert_eq(over, rounds, "hind paws land before the front ones' prints")
	b.queue_free()


func test_its_moves() -> void:
	var b := _bear()
	var top := func() -> float:
		return _bone(b, "head").y + 0.17
	var wait := func(s: float) -> void:
		for i in int(s * 60.0):
			b.go(1.0 / 60.0, Vector3.ZERO, 0.0)
	b.act("stand")
	wait.call(1.5)
	assert_between(top.call(), 2.35, 2.85, "it stands 2.6 m tall")
	wait.call(2.6)
	assert_eq(b.doing, "none")
	assert_between(top.call(), 1.0, 1.5, "and comes down again")
	for side in ["left", "right"]:
		var at := []
		var once := func(p: Vector3) -> void: at.append(p)
		b.hits.connect(once)
		b.act("strike_" + side)
		assert_near(b.time_to_hit(), KvBear.HIT_S, 0.001)
		wait.call(0.40)
		assert_true(at.is_empty() and b.time_to_hit() < 0.06)
		wait.call(0.10)
		assert_eq(at.size(), 1, "it strikes once")
		assert_between(-at[0].z, 1.2, 1.9, "in front of it")
		assert_true(b.time_to_hit() == INF)
		wait.call(1.0)
		b.hits.disconnect(once)
		for n: String in KvBear.HOME:
			assert_near(b._feet[n].at.y, 0.0, 0.001, n + " is back on the ground")
	b.look_at_ = Vector3(0.05, 0.18, -1.70)
	b.act("smell")
	wait.call(2.0)
	assert_true(b._nose.distance_to(b.look_at_) < 0.30, "its nose is at the face: %.2f m" % b._nose.distance_to(b.look_at_))
	wait.call(3.5)
	b.act("sleep")
	wait.call(6.0)
	assert_eq(b.doing, "sleep")
	assert_true(top.call() < 0.65, "it lies: %.2f" % top.call())
	b.act("wake")
	wait.call(3.0)
	assert_between(top.call(), 1.0, 1.5, "it's up")
	b.queue_free()


func test_its_voice() -> void:
	for n: String in KvBearVoice.ALL:
		var w := KvBearVoice.sound(n)
		assert_between(w.get_length(), 0.25, 2.6, n)
		assert_true(is_same(w, KvBearVoice.sound(n)), "made once")
		var sum := 0.0
		for i in range(0, w.data.size() - 1, 2):
			sum += absf(w.data.decode_s16(i) / 32768.0)
		assert_between(sum / w.data.size() * 2.0, 0.01, 0.6, n + " can be heard and isn't one block")
