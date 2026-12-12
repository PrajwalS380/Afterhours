extends "res://tests/test_case.gd"
## CBT-017 (D-1059): shot effects follow the blood setting (Normal by default, Reduced = grey), never gore;
## the trigger signal fires once per shot, and effects are looks only.

const PlayerScene := preload("res://game/actors/player.tscn")
const DT := 1.0 / 30.0


func test_normal_is_the_default_and_reduced_turns_the_mist_grey() -> void:
	var before = Settings.get_value("accessibility", "reduced_blood")
	Settings.set_value("accessibility", "reduced_blood", false)
	assert_false(Settings.DEFAULTS.accessibility.reduced_blood, "Normal is the default (AC4)")
	var root := Node3D.new()
	add_child(root)
	var fx := ShotFx.new()
	root.add_child(fx)
	var body: PlayerBody = PlayerScene.instantiate()
	root.add_child(body)
	fx.watch([body])
	body.shot_fired.emit({"hit": true, "position": Vector3(0, 1, -5), "damage": 20.0})
	assert_eq(fx._mist[0].color, ShotFx.MIST, "a body hit shows the mist")
	Settings.set_value("accessibility", "reduced_blood", true)
	body.shot_fired.emit({"hit": true, "position": Vector3(0, 1, -5), "damage": 20.0})
	assert_eq(fx._mist[1].color, ShotFx.MIST_REDUCED, "Reduced: grey, no red spray (AC3)")
	body.shot_fired.emit({"hit": true, "position": Vector3(3, 1, -5), "damage": 0.0})
	assert_true(fx._dust[2].emitting and fx._chips[2].emitting, "a wall hit: dust and chips")
	assert_false(fx._sparks[2].emitting, "concrete doesn't spark; metal does (D-1270)")
	assert_false(fx._mist[2].emitting, "no mist on walls")
	for n in fx.find_children("*", "", true, false):
		assert_false(n is Decal, "no decals on any setting")
	Settings.set_value("accessibility", "reduced_blood", before)
	root.free()


func test_trigger_signal_once_per_shot_and_tracers_every_second_shot() -> void:
	var root := Node3D.new()
	add_child(root)
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 1, 50)
	shape.shape = box
	floor_body.add_child(shape)
	floor_body.position = Vector3(0, -0.5, 0)
	root.add_child(floor_body)
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var wb := BoxShape3D.new()
	wb.size = Vector3(20, 6, 1)
	ws.shape = wb
	wall.add_child(ws)
	wall.position = Vector3(0, 3, -20)
	root.add_child(wall)
	var fx := ShotFx.new()
	root.add_child(fx)
	var body: PlayerBody = PlayerScene.instantiate()
	root.add_child(body)
	body.give_weapon(preload("res://game/data/weapons/breaker.tres"))   # a shotgun: many pellets, one shot
	fx.watch([body])
	var shots := []
	body.fired.connect(func(o: Vector3, d: Vector3, w: String) -> void: shots.append(w))
	var cmd := InputCommand.new()
	cmd.buttons = InputCommand.Flag.FIRE
	for i in 3:
		await get_tree().physics_frame
		body.apply_command(cmd, DT)
	assert_eq(shots.size(), 1, "one trigger signal for a shotgun blast, not one per pellet")
	assert_eq(shots[0], "breaker")
	var lit := fx._lights.filter(func(l: OmniLight3D) -> bool: return l.visible or l.light_energy > 0.0)
	assert_eq(lit.size(), 1, "a muzzle flash")
	assert_eq(fx._tracer_state.filter(func(t: Array) -> bool: return not t.is_empty()).size(), 0, "first shot: no tracer")
	fx._on_fired(body, body.eye_position(), Vector3.FORWARD)
	assert_eq(fx._tracer_state.filter(func(t: Array) -> bool: return not t.is_empty()).size(), 1, "second shot: a tracer")
	root.free()


func test_the_setting_is_in_the_settings_panel() -> void:
	var panel: Node = load("res://game/ui/settings_panel.gd").new()
	add_child(panel)
	await get_tree().process_frame
	assert_true(panel.find_child("ReducedBlood", true, false) != null, "Reduced blood switch (AC1)")
	panel.queue_free()
	await get_tree().process_frame
