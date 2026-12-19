extends "res://tests/test_case.gd"
## Quality tiers (GFX-001/003/005), generated audio and footsteps (UX-001).

const PlayerScene := preload("res://game/actors/player.tscn")


func test_tier_detection() -> void:
	assert_eq(Graphics.classify(3.8, "adreno (tm) 730"), Graphics.Tier.LOW, "4 GB phones get Low whatever the GPU")
	assert_eq(Graphics.classify(6.0, "mali-g57 mc2"), Graphics.Tier.LOW, "entry GPU → Low")
	assert_eq(Graphics.classify(8.0, "adreno (tm) 740"), Graphics.Tier.HIGH, "owner's Neo9 Pro class → High (D-29)")
	assert_eq(Graphics.classify(6.0, "adreno (tm) 710"), Graphics.Tier.MEDIUM, "mid-range → Medium")
	assert_eq(Graphics.classify(12.0, "llvmpipe"), Graphics.Tier.MEDIUM, "unknown GPU → Medium")


func test_manual_override_and_profiles() -> void:
	var old := str(Settings.get_value("graphics", "quality_tier"))
	Settings.set_value("graphics", "quality_tier", "low")
	Graphics.refresh()
	assert_eq(Graphics.tier, Graphics.Tier.LOW)
	assert_near(get_viewport().scaling_3d_scale, 0.7, 0.001, "Low renders at 70 % resolution")
	assert_false(Graphics.profile().shadows)
	Settings.set_value("graphics", "quality_tier", "high")
	Graphics.refresh()
	assert_true(Graphics.profile().shadows)
	assert_true(int(Graphics.profile().rain) > int(Graphics.PROFILES[Graphics.Tier.LOW].rain))
	Settings.set_value("graphics", "quality_tier", old)
	Graphics.refresh()


func test_texture_detail_per_tier() -> void:
	var old := str(Settings.get_value("graphics", "quality_tier"))
	var bias := {}
	for name in ["low", "medium", "high"]:
		Settings.set_value("graphics", "quality_tier", name)
		Graphics.refresh()
		bias[name] = get_viewport().texture_mipmap_bias
	assert_true(bias.low > bias.medium and bias.medium > bias.high, "lower tiers sample smaller mipmaps (GFX-006)")
	assert_near(bias.high, 0.0, 0.001, "High uses full texture detail")
	Settings.set_value("graphics", "quality_tier", old)
	Graphics.refresh()


func test_apply_sets_shadows_and_far_fade() -> void:
	var root := Node3D.new()
	add_child(root)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	root.add_child(sun)
	var mi := MeshInstance3D.new()
	mi.set_meta("far_fade", true)
	root.add_child(mi)
	var old := str(Settings.get_value("graphics", "quality_tier"))
	Settings.set_value("graphics", "quality_tier", "low")
	Graphics.refresh()
	Graphics.apply(root)
	assert_false(sun.shadow_enabled, "no shadows on Low")
	assert_near(mi.visibility_range_end, float(Graphics.PROFILES[Graphics.Tier.LOW].far_fade), 0.01)
	Settings.set_value("graphics", "quality_tier", old)
	Graphics.refresh()
	root.free()


func test_sounds_are_generated() -> void:
	for s in [SoundBank.gunshot, SoundBank.gunshot_far, SoundBank.footstep_hard, SoundBank.footstep_metal, SoundBank.thunder, SoundBank.rain_loop]:
		assert_true(s != null and s.data.size() > 1000, "sound synthesised")
	assert_eq(SoundBank.rain_loop.loop_mode, AudioStreamWAV.LOOP_FORWARD, "rain loops")


func test_footsteps_have_takes_per_surface() -> void:
	# D-1290: four different takes for concrete, steel and wet concrete; none clips; steel rings on longer.
	var tail := func(w: AudioStreamWAV) -> float:   # loudness of the last third (how long it rings)
		var n := w.data.size() / 2
		var sum := 0.0
		for i in range(n * 2 / 3, n):
			sum += absf(float(w.data.decode_s16(i * 2)))
		return sum / maxf(n / 3.0, 1.0)
	for kind: String in ["hard", "metal", "wet"]:
		var takes: Array = SoundBank.footsteps[kind]
		assert_eq(takes.size(), 4, "%s: four takes" % kind)
		var seen := {}
		for w: AudioStreamWAV in takes:
			var peak := 0
			for i in w.data.size() / 2:
				peak = maxi(peak, absi(w.data.decode_s16(i * 2)))
			assert_true(peak > 4000 and peak < 32000, "%s: heard and not clipped (peak %d)" % [kind, peak])
			seen[w.data.slice(2000, 2400).hex_encode()] = true
		assert_eq(seen.size(), 4, "%s: no two takes alike" % kind)
	assert_true(float(tail.call(SoundBank.footsteps.metal[0])) > float(tail.call(SoundBank.footsteps.hard[0])),
		"a steel roof rings on after concrete has gone quiet")


func test_gunshots_have_takes_built_off_the_main_thread() -> void:
	# D-1293: three takes near and far, made on a worker thread; far ones start softer (the crack is thin from afar)
	# and ring on longer (the street's echoes); hardly anything clips.
	for i in 600:
		if SoundBank.shots_ready():
			break
		await get_tree().process_frame
	assert_true(SoundBank.shots_ready(), "the takes arrive")
	assert_eq(SoundBank.gunshots.size(), 3, "three near takes")
	assert_eq(SoundBank.gunshots_far.size(), 3, "three far takes")
	var stats := func(w: AudioStreamWAV) -> Array:   # [onset peak in the first 5 ms, clipped samples, length]
		var onset := 0
		var clipped := 0
		var n := w.data.size() / 2
		for j in n:
			var v := absi(w.data.decode_s16(j * 2))
			if j < 110:
				onset = maxi(onset, v)
			clipped += int(v >= 32000)
		return [onset, clipped, n]
	var near: Array = stats.call(SoundBank.gunshots[0])
	var far: Array = stats.call(SoundBank.gunshots_far[0])
	assert_true(int(far[0]) < int(near[0]), "far shots start softer")
	assert_true(int(far[2]) > int(near[2]), "far shots ring on longer")
	for w: AudioStreamWAV in SoundBank.gunshots + SoundBank.gunshots_far:
		assert_true(int(stats.call(w)[1]) < 5, "hardly any clipping")
	assert_true(SoundBank.gunshots[0].data.slice(4000, 4400) != SoundBank.gunshots[1].data.slice(4000, 4400), "takes differ")


func test_footsteps_follow_the_stride() -> void:
	var world := Node3D.new()
	add_child(world)
	var floor_body := StaticBody3D.new()
	floor_body.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100, 1, 100)
	cs.shape = box
	floor_body.add_child(cs)
	world.add_child(floor_body)
	var p: PlayerBody = PlayerScene.instantiate()
	world.add_child(p)
	var steps := []
	p.footstep.connect(func(surface: String, loud: float) -> void: steps.append(loud))
	for i in 60:   # 2 s of walking ≈ 7.5 m
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.move = Vector2(0, 1)
		p.apply_command(c, 1.0 / 30.0)
	assert_between(steps.size(), 8, 13, "about one step per 0.7 m")
	assert_near(float(steps[-1]), 0.6, 0.001, "walking volume")
	world.free()


func test_map_is_drawn_in_fading_pieces() -> void:
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	var fading := map.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.has_meta("far_fade"))
	assert_true(fading.size() > 60, "map split into 100 m pieces that can fade (%d)" % fading.size())
	map.free()
