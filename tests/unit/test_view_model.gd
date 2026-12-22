extends "res://tests/test_case.gd"
## First-person gun and hands (D-1212).


func _rig_with_body(weapon: String) -> Array:
	var body: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(body)
	body.give_weapon(load("res://game/data/weapons/%s.tres" % weapon))
	var rig: CameraRig = preload("res://game/camera/camera_rig.tscn").instantiate()
	add_child(rig)
	rig.target = body
	return [body, rig]


func _free(a: Array) -> void:
	for n: Node in a:
		n.queue_free()


func test_first_person_shows_the_gun_and_hands() -> void:
	var a := _rig_with_body("kestrel_ar")
	var rig: CameraRig = a[1]
	rig.set_view(CameraRig.View.FPP)
	rig._process(1.0 / 30.0)
	var vm := rig.view_model
	assert_true(vm != null and vm.shown, "a gun out in first person shows the view model")
	assert_true(vm.find_children("Hands", "", true, false).size() == 1, "with hands on it")
	assert_true(vm.find_children("*", "MeshInstance3D", true, false).size() >= 3, "gun + hands are real meshes")
	rig.set_view(CameraRig.View.TPP)
	rig._process(1.0 / 30.0)
	assert_false(vm.visible, "third person hides it (the body holds the gun there)")
	_free(a)


func test_aiming_puts_the_sight_on_the_eye_line() -> void:
	var a := _rig_with_body("kestrel_ar")
	var body: PlayerBody = a[0]
	var rig: CameraRig = a[1]
	rig.set_view(CameraRig.View.FPP)
	body.ads_amount = 1.0
	for i in 40:
		rig._process(1.0 / 30.0)
	var vm := rig.view_model
	var eye := (vm._gun.transform * vm._sight) * ViewModel.SCALE
	assert_true(absf(eye.x) < 0.004 and absf(eye.y) < 0.004, "the sight is centred on screen (%s)" % eye)
	assert_true(eye.z < -camera_near(rig), "and in front of the near plane")
	body.ads_amount = 0.0
	for i in 40:
		rig._process(1.0 / 30.0)
	var hip := (vm._gun.transform * vm._sight) * ViewModel.SCALE
	assert_true(hip.x > 0.02 and hip.y < -0.02, "at the hip it sits low and right")
	_free(a)


func camera_near(rig: CameraRig) -> float:
	return rig.camera.near


func test_attachments_and_optics_follow_the_weapon() -> void:
	var a := _rig_with_body("kestrel_ar")
	var body: PlayerBody = a[0]
	var rig: CameraRig = a[1]
	rig.set_view(CameraRig.View.FPP)
	body.current_weapon().attach("optic_4x")
	rig._process(1.0 / 30.0)
	var vm := rig.view_model
	assert_true(vm._gun.attachments_shown().has("optic"), "the scope is on the first-person gun")
	assert_true(vm._scope, "aiming looks through the scope")
	body.ads_amount = 1.0
	for i in 40:
		rig._process(1.0 / 30.0)
	assert_true(vm._reticle.visible, "with its reticle and the dark ring")
	_free(a)


func test_a_shot_kicks_the_gun_back() -> void:
	var a := _rig_with_body("kestrel_ar")
	var body: PlayerBody = a[0]
	var rig: CameraRig = a[1]
	rig.set_view(CameraRig.View.FPP)
	for i in 30:
		rig._process(1.0 / 30.0)
	var rest := rig.view_model._gun.position
	body.fired.emit(Vector3.ZERO, Vector3.FORWARD, "kestrel_ar")
	for i in 3:
		rig._process(1.0 / 30.0)
	assert_true(rig.view_model._gun.position.z > rest.z + 0.005, "recoil pushes it back toward the eye")
	_free(a)


func test_the_hands_are_the_players_own() -> void:          # D-1607
	MatchPerson.force = true
	var who := StandInHuman.new()
	var t0 := Time.get_ticks_msec()
	RealHands.warm(who)
	print("      hands cut in %d ms" % (Time.get_ticks_msec() - t0))
	for gun: String in GunLook.HOLDS:
		var h := RealHands.build(gun, who)
		var skins := h.find_children("skin_*", "MeshInstance3D", true, false)
		assert_false(h.loader.visible, "the magazine hand waits for a reload")
		assert_true(skins.size() == 4, "%s: two bare hands, and the left one again round a magazine and throwing" % gun)
		assert_true(h.find_children("cloth_*", "MeshInstance3D", true, false).size() == 4, "%s: with their sleeves" % gun)
		var spec: Dictionary = GunLook.HOLDS[gun]
		var grip := GunLook.P(spec.grip[0], spec.grip[1])
		for m: MeshInstance3D in skins:
			if not String(m.name).ends_with("r"):
				continue
			var near := 9.0
			var tip := 0.0
			for v in (m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var p := (m.get_parent() as Node3D).transform * (m.transform * v)
				near = minf(near, p.distance_to(grip))
				if absf(p.x) < 0.05:
					tip = minf(tip, p.z - grip.z)
			assert_true(near < 0.035, "%s: the hand is on the grip (%.3f)" % [gun, near])
			if DisplayServer.get_name() == "headless":
				continue                          # no renderer, no finger shapes
			assert_true(tip < -0.06 and tip > -0.16, "%s: the first finger lies forward along the frame (%.3f)" % [gun, tip])
		h.free()
	who.free()
	MatchPerson.force = false


func test_hands_close_on_the_realistic_body() -> void:      # D-1606
	MatchPerson.force = true
	var h := StandInHuman.new()
	add_child(h)
	h.driven = true
	h.fight = "guard"
	for i in 30:
		h._pose(0.1)
	var closed := 0.0
	for m in h._person:
		if m.has_meta("hands"):
			closed = m.get_blend_shape_value(m.get_meta("hands").x)
	assert_true(closed > 0.8, "a fighter's hands are fists (%.2f)" % closed)
	h.free()
	MatchPerson.force = false


func test_a_reload_takes_the_magazine_out_and_puts_it_back() -> void:      # D-1609
	for shells: bool in [false, true]:
		for u: float in [0.0, 1.0]:
			var end := ViewModel.reload_step(u, shells)
			assert_true(end.hand == 0.0 and end.jolt == 0.0, "nothing moves before and after")
	assert_eq(ViewModel.reload_step(0.0, false).off, Vector3.ZERO)
	assert_true(ViewModel.reload_step(0.4, false).off.y < -0.3, "half way, the magazine is down out of sight")
	assert_true(ViewModel.reload_step(0.72, false).off.length() < 0.001, "then it is home")
	assert_true(ViewModel.reload_step(0.98, false).hand < 0.01, "and the hand is back on the fore-end")
	var last := ViewModel.reload_step(0.01, false)
	for i in range(2, 100):                                    # no jumps
		var s := ViewModel.reload_step(i / 100.0, false)
		assert_true((s.off as Vector3).distance_to(last.off) < 0.06 and absf(s.hand - last.hand) < 0.2, "smooth at %d%%" % i)
		last = s


func test_the_left_hand_reloads_in_third_person() -> void:      # D-1609
	var h := StandInHuman.new()
	add_child(h)
	h.driven = true
	h.armed = true
	h.gun_id = "kestrel_ar"
	for i in 40:
		h._pose(0.1)
	var on_gun := h.palm("l")
	h.reload_u = 0.4
	for i in 40:
		h._pose(0.1)
	assert_true(h.palm("l").y < on_gun.y - 0.15, "the hand goes down for a magazine (%.2f → %.2f)" % [on_gun.y, h.palm("l").y])
	h.free()


func test_only_the_first_person_gun_is_in_two_pieces() -> void:
	for id: String in GunLook.HOLDS:
		var g := GunLook.build(id)
		var v := GunLook.build(id, true)
		assert_true(g.mag == null and v.mag != null, id)
		g.free()
		v.free()


func test_first_aid_in_first_person() -> void:      # D-1610
	MatchPerson.force = true
	var who := StandInHuman.new()
	for med: String in ItemTable.MEDS:
		var c := CareHands.build(med, who)
		c.pose(0.5)
		assert_true(c.position.y > -0.01, "%s: the hands are up at work" % med)
		if med != "adrenaline":
			var shown := c._bands.filter(func(b: MeshInstance3D) -> bool: return b.visible).size()
			c.pose(0.9)
			var later := c._bands.filter(func(b: MeshInstance3D) -> bool: return b.visible).size()
			assert_true(shown > 0 and later == CareHands.TURNS, "%s: the gauze goes on turn by turn (%d, then %d)" % [med, shown, later])
		c.pose(1.0)
		assert_true(c.position.y < -0.25, "%s: and away again" % med)
		c.free()
	who.free()
	MatchPerson.force = false


func test_first_aid_seen_from_outside() -> void:      # D-1610
	var h := StandInHuman.new()
	add_child(h)
	h.driven = true
	h.care = "bandage"
	h.care_u = 0.5
	for i in 40:
		h._pose(0.1)
	assert_true(h.palm("l").distance_to(h.palm("r")) < 0.25, "both hands meet at the forearm")
	h.care = ""
	h.tending = true
	for i in 40:
		h._pose(0.1)
	assert_true(h._cur.hips_y < 0.6 and h._cur.knee_r < -1.5, "down on one knee over a teammate")
	h.free()
