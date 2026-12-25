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
