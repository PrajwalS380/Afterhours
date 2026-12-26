extends "res://tests/test_case.gd"
## Living guns (K-51, chapter 67): what they may cost, that they change nothing, and that nothing hangs in the line of sight.

const LIMIT := {"near": 40000, "middle": 10000, "far": 1500}


func _triangles(m: Mesh) -> int:
	if m == null:                                                              # a gun without a magazine
		return 0
	var n := 0
	for i in m.get_surface_count():
		n += (m as ArrayMesh).surface_get_array_index_len(i) / 3
	return n


func _worn(kind: String, design := 0) -> KvGunShape:
	var g := KvGunShape.make(KvLiving.KINDS[kind].gun, "near")
	KvGunLook.on(g, kind, KvLiving.POWERS, design)
	return g


func test_limits() -> void:
	for kind: String in KvLiving.KINDS:
		var g := _worn(kind)
		for level: String in LIMIT:
			g.set_level(level)
			var n := _triangles(g.living.body.mesh) + _triangles(g.living.mag.mesh) + (_triangles(g.shape.look.mesh) if g.shape.visible else 0)
			assert_true(n <= LIMIT[level], "%s %s: %d triangles of %d" % [kind, level, n, LIMIT[level]])
		g.free()


func test_same_gun_below() -> void:
	for kind: String in KvLiving.KINDS:
		var plain := KvGunShape.make(KvLiving.KINDS[kind].gun, "near")
		var g := _worn(kind)
		for mark: String in ["muzzle", "port", "trigger", "sight_front", "sight_back"].filter(func(m: String) -> bool: return plain.shape.told.marks.has(m)):      # a revolver has no window
			assert_true(plain.place(mark).distance_to(g.place(mark)) < 0.0001, "%s: %s moved" % [kind, mark])
		for i in 2:
			assert_true(plain.shape.grip(i).origin.distance_to(g.shape.grip(i).origin) < 0.0001, "%s: hand %d moved" % [kind, i])
		assert_eq(plain.shape.parts.keys(), g.shape.parts.keys())
		plain.free()
		g.free()


## From the rear sight to the front one, and to the target, nothing stands in the way. The gun's own sights are not part of the look.
func test_sights_are_free() -> void:
	for kind: String in KvLiving.KINDS:
		var g := _worn(kind)
		var back := g.place("sight_back")
		for level: String in LIMIT:
			g.set_level(level)
			for v: Vector3 in g.living.body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if v.y > back.y and absf(v.x) < 0.010:
					if v.z > back.z - 0.006:
						assert_true(false, "%s %s: something at %s stands in the sights" % [kind, level, v])
						break
		g.free()


func test_it_lives_and_stops() -> void:
	var g := _worn("cloudburst")
	var l := g.living
	assert_true(not l.air.visible, "nothing in the air at rest")
	g.move_parts(0.0, 0.0, 1.0, 1.0)
	assert_true(l._life.w == 1.0, "a shot lights it")
	assert_true(l.air.visible)
	l.lives(0.2, 0.0, Vector3(0, 0, -1))
	assert_true(l._life.w == 0.0, "its fire is over after 0.12 s")
	assert_true(not l.air.visible)
	l.rises(1.0)
	assert_true(l.air.visible, "aiming: a cloud climbs out")
	g.shows(15, 30)
	assert_near(l._down.w, 15.0 / float(KvGuns.KINDS.kestrel.holds), 0.001)
	l.lives(3.0, 0.0, Vector3(1, 0, 0))
	assert_true(l._down.x > 0.9, "water runs to where down is")
	g.free()


func test_designs_are_colours_only() -> void:
	for kind: String in KvLiving.KINDS:
		var many: int = KvLiving.KINDS[kind].designs.size()
		assert_eq(many, 3 if kind in ["cloudburst", "tin_tiger", "kite_cutter"] else 1, "one shape, one dress (D-1931); the first three were made before that")
		var one := KvLiving.material(kind, 0, "near")
		for d in range(1, many):
			assert_true(KvLiving.material(kind, d, "near").shader == one.shader, "one shader for all")
			assert_true(KvLiving.material(kind, d, "near").get_shader_parameter("shape_tex") == one.get_shader_parameter("shape_tex"), "one picture for all")


## The owner's rule: no file over 200 KB without a yes. Only the near ones have asked. All of one look: 1.8 MB.
func test_files_are_small() -> void:
	for kind: String in KvLiving.KINDS:
		var sum := 0
		for level: String in LIMIT:
			for end: String in [".res", "_shape.webp"]:
				var bytes := FileAccess.get_file_as_bytes(KvLiving.DIR + "%s_%s%s" % [kind, level, end]).size()
				sum += bytes
				if level != "near":
					assert_true(bytes <= 204800, "%s_%s%s: %d bytes of 204800" % [kind, level, end, bytes])
		assert_true(sum <= 1800 * 1024, "%s: %d KB of 1800" % [kind, sum / 1024])


## People choose the order, so every power works alone and leaves the others asleep.
func test_every_power_alone() -> void:
	for power: String in KvLiving.POWERS + [""]:
		var g := KvGunShape.make("kestrel", "near")
		var l := KvGunLook.on(g, "cloudburst", [power] if power else [])
		l.lives(1.0, 0.7, Vector3(1, 0, 0))
		assert_eq(l._life.x > 0.0, power == "breath", power + ": it breathes")
		assert_eq(l._down.x > 0.5, power == "breath", power + ": water runs")
		l.fired()
		assert_eq(l._life.w > 0.0, power == "voice", power + ": its own fire")
		l.rises(1.0)
		assert_eq(l._life.z > 0.0, power == "rising", power + ": it opens")
		l.grown(3)
		assert_eq(l._grown > 0.0, power == "rising", power + ": deeds light it")
		l.left(0.5)
		l.loads(0.2)
		l.loads(0.9)
		assert_eq(l._down.w < 0.01, power == "hands", power + ": water runs out")
		l.loads(0.5)
		l.loads(0.0)
		assert_eq(l._strike > 0.0, power == "hands", power + ": a bolt fills it")
		assert_near(l._down.w, 0.5, 0.001, power + ": as full as it is")
		g.free()


func test_deeds_light_five_parts() -> void:
	var g := _worn("cloudburst")
	for n in 8:
		g.living.grown(n)
		assert_near(g.living._grown, minf(n, 5) / 5.0, 0.001)
	g.living.grown(0)
	assert_near(g.living._grown, 0.0, 0.001, "in the morning it sleeps again")
	g.free()


func test_what_leaves_the_gun() -> void:
	for kind: String in KvLiving.KINDS:
		assert_eq(KvGunLook.sign(kind).get_size(), Vector2(512, 160))
		var t := KvGunLook.touch(kind, Vector3(1, 2, 3), Vector3.UP)
		assert_true(t.basis.z.dot(Vector3.UP) > 0.99, "it lies on what was hit")
		add_child(t)
		for i in 40:
			await get_tree().physics_frame
		assert_true(not is_instance_valid(t), "and goes by itself")
		for what: String in KvLivingVoice.SAYS[kind]:
			var w := KvLivingVoice.sound(kind, what)
			assert_between(w.data.size() / 2.0 / w.mix_rate, 0.2, 0.7, what)
			var sum := 0.0
			for i in range(0, w.data.size(), 2):
				sum += pow(w.data.decode_s16(i) / 32768.0, 2.0)
			assert_between(sqrt(sum / (w.data.size() / 2.0)), 0.01, 0.40, kind + " " + what + ": heard, and nothing that runs away")


## The bare gun under a look has the parts of the whole gun, in the same order: a look changes nothing about rounds, slides or triggers.
func test_bare_guns() -> void:
	for kind: String in KvLiving.KINDS:
		var whole: Array = KvMachine.table()[KvGunShape.IS[str(KvLiving.KINDS[kind].gun)]].parts
		var bare: Array = KvMachine.table()[KvLiving.KINDS[kind].core].parts
		assert_eq(bare.map(func(p: Dictionary) -> String: return p.name), whole.map(func(p: Dictionary) -> String: return p.name), kind)


## A nest: as large as the tin trunk, nothing solid in it, opens to the hands, goes by itself.
func test_nests() -> void:
	for kind: String in KvNest.KINDS:
		var n := KvGunLook.nest(kind)
		add_child(n)
		var box := AABB()
		var many := {"middle": 0, "far": 0}
		for m in n._all:
			var b := (n.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
			many["middle" if m.visibility_range_begin == 0.0 else "far"] += _triangles(m.mesh)
		assert_between(box.size.x, 0.75, 1.25, kind + " wide")
		assert_between(box.size.z, 0.35, 0.70, kind + " deep")
		assert_between(box.size.y, 0.30, 0.70, kind + " high")
		assert_between(box.position.y, -0.03, 0.01, kind + " stands on the ground")
		assert_true(many.middle <= 9000 and many.far <= 1000, "%s: %s triangles" % [kind, many])
		assert_eq(n.find_children("*", "CollisionObject3D", true, false).size(), 0)
		var edge := func() -> Vector3: return n.global_transform.affine_inverse() * n._lid.global_transform * Vector3(0, -KvNest.KINDS[kind].edge, 0)      # the lid's front edge
		assert_true(edge.call().z > 0.15, "shut: its edge lies in front")
		n.opens(1.0)
		if KvNest.KINDS[kind].has("sinks"):                         # no lid: water, which must be below the floor on which the things lie
			assert_true(edge.call().y < 0.03, "open: the water ran off, %s" % edge.call())
		else:
			assert_true(edge.call().z < 0.10 and edge.call().y > 0.35, "open: it went up and back, %s" % edge.call())
		var sum := 0
		for level: String in ["middle", "far"]:
			for end: String in [".res", "_shape.webp"]:
				var bytes := FileAccess.get_file_as_bytes(KvLiving.DIR + KvNest.KINDS[kind].file + "_" + level + end).size()
				assert_true(bytes <= 204800, "%s%s: %d bytes" % [level, end, bytes])
				sum += bytes
		assert_true(sum < 400 * 1024)
		n.empty()
		for i in 60:
			await get_tree().physics_frame
		assert_true(not is_instance_valid(n), "it is gone")


func test_soul_and_line() -> void:
	for kind: String in KvLiving.KINDS:
		var soul := KvGunLook.soul(kind, Vector3(3, 0, 1))
		add_child(soul)
		var low := func() -> float:                                          # the lowest point of all that is drawn
			var y := INF
			for m: MeshInstance3D in soul.find_children("*", "MeshInstance3D", true, false) + [soul]:
				if m.mesh:
					for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
						y = minf(y, (m.global_transform * v).y)
			return y
		var line := KvGunLook.line(kind, Vector3.ZERO, Vector3(0, 0, -40))
		add_child(line)
		for i in 10:
			await get_tree().physics_frame
			assert_true(low.call() > 3.25, "%s: it hides nobody, %.2f m" % [kind, low.call()])
		assert_true(not is_instance_valid(line), "the line is over")
		assert_true(is_instance_valid(soul), "the creature still there")
		for i in 60:
			await get_tree().physics_frame
		assert_true(not is_instance_valid(soul), "gone after 2 s")


## When time stands still only a gun with a Soul goes on.
func test_time_stands() -> void:
	KvLiving.stands = true
	for power: String in ["soul", "voice"]:
		var g := KvGunShape.make("kestrel", "near")
		var l := KvGunLook.on(g, "cloudburst", ["breath", power])
		add_child(g)
		var was := l._life.x
		l._process(0.5)
		assert_eq(l._life.x > was, power == "soul", power)
		g.queue_free()
	KvLiving.stands = false


func test_one_near_look() -> void:
	var was: int = Graphics.tier
	Graphics.tier = Graphics.Tier.MEDIUM                                      # whatever an earlier test left
	for tier: int in [Graphics.Tier.LOW, Graphics.Tier.MEDIUM]:
		assert_eq(KvLiving.look_for("near", false, tier), "near", "nobody said whose it is")
	var a := _worn("cloudburst")
	var b := _worn("cloudburst")
	KvGunLook.mine(a)
	assert_eq(KvLiving.look_for("near", true, Graphics.Tier.LOW), "middle")
	assert_eq(KvLiving.look_for("near", true, Graphics.Tier.MEDIUM), "near")
	for level: String in LIMIT:
		assert_eq(KvLiving.look_for(level, false, Graphics.Tier.HIGH), "far", "somebody else's")
	b.set_level("middle")
	assert_eq(b.living.level, "far")
	KvGunLook.mine(null)
	assert_true(not KvLiving._pictures.has("cloudburst_near"), "given back when the night ends")
	# in a night it is unfolded beside the game: the middle one until then
	add_child(a)
	KvGunLook.mine(a)
	a.set_level("middle")
	a.set_level("near")
	assert_eq(a.living.level, "middle", "waits")
	for i in 200:
		if a.living.level == "near":
			break
		OS.delay_msec(5)
		a.living._process(0.01)
	assert_eq(a.living.level, "near")
	KvGunLook.mine(null)
	Graphics.tier = was
	a.queue_free()
	b.free()
