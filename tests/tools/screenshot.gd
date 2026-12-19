extends Node
## Dev tool: renders a scene on a (virtual) screen and saves screenshots, so changes can be
## checked visually without a phone. Not part of the game build (tests/ is excluded from export).
## Usage (needs a display; in CI/containers use xvfb-run + Mesa's software Vulkan):
##   godot --path . --resolution 1280x720 res://tests/tools/screenshot.tscn -- --out /tmp/shots --view tpp
##   … -- --scene docks | harbour --out /tmp/shots   (realism spots: the Docks; the Containers yard and Fish Market)
## Saves <out>/<view>_start.png and <view>_walked.png. `--weather snow` draws a server weather type (SYS-C4).

const Cmdline := preload("res://game/core/cmdline.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var out := str(args.get("out", "user://shots"))
	var view := str(args.get("view", "tpp"))
	DirAccess.make_dir_recursive_absolute(out)
	Settings.set_value("controls", "camera_view", view)
	if args.has("weather"):               # SYS-C4: draw a server weather type (snow, fog, sandstorm, …)
		Weather.apply_shared({"type": str(args.weather)})
	if str(args.get("scene", "")) == "lastcall":
		await _last_call(out, view)
		get_tree().quit()
		return
	if str(args.get("scene", "")) == "docks":
		await _docks(out)
	if str(args.get("scene", "")) == "harbour":
		await _harbour(out)
		get_tree().quit()
		return
	if str(args.get("scene", "")) == "social":
		await _social(out)
		get_tree().quit()
		return
	if str(args.get("scene", "")) == "practice":
		await _practice(out, view)
		get_tree().quit()
		return
	var range_scene: Node = load("res://game/scenes/training/training_range.tscn").instantiate()
	add_child(range_scene)
	range_scene.player.inventory.add_med("bandage", 3)
	range_scene.player.inventory.add_med("medkit", 1)
	range_scene.controller.yaw = -0.9   # look right, towards the weapon rack
	range_scene.player.global_position = range_scene.SPAWN + Vector3(3.5, 0, 1)
	range_scene.player.reset_physics_interpolation()
	await _frames(20)
	_save(out.path_join(view + "_start.png"))
	range_scene.controller.yaw = 0.0
	# Walk forward-left, look slightly right and down, crouch: shows movement, camera and HUD.
	range_scene.controller.body = null   # the tool drives the body itself
	range_scene.controller.yaw = -0.35
	range_scene.controller.pitch = -0.15
	var cmd_move := Vector2(-0.3, 1.0)
	for i in 45:
		var c := InputCommand.new()
		c.move = cmd_move
		c.yaw = range_scene.controller.yaw
		c.pitch = range_scene.controller.pitch
		c.buttons = InputCommand.Flag.SPRINT
		await get_tree().physics_frame
		range_scene.player.apply_command(c, 1.0 / 30.0)
	await _frames(10)
	_save(out.path_join(view + "_walked.png"))
	if str(args.get("scenario", "")) == "shoot":
		await _shoot(range_scene, out, view)
	if str(args.get("scenario", "")) == "hud":
		await _hud_editor(range_scene, out)
	get_tree().quit()


## The button layout editor (CBT-010) with CROUCH selected and moved.
func _hud_editor(range_scene: Node, out: String) -> void:
	range_scene._open_settings()
	await _frames(5)
	var editor: HudEditor = range_scene._settings.open_hud_editor()
	await _frames(2)
	editor.select("crouch")
	editor.move_selected_to(get_viewport().get_visible_rect().size * Vector2(0.75, 0.75))
	editor._size_slider.value = 1.3
	await _frames(5)
	_save(out.path_join("hud_editor.png"))
	editor.cancel()


## Shoots the 25 m dummy: once from the hip (TPP/FPP), once aiming down sights mid-burst.
func _shoot(range_scene: Node, out: String, view: String) -> void:
	var body: PlayerBody = range_scene.player
	var extra := str(Cmdline.current().get("attach", ""))     # --attach optic_4x,muzzle_comp: fit these first
	for a in extra.split(",", false):
		body.current_weapon().attach(a, true)
	body.global_position = range_scene.SPAWN
	body.reset_physics_interpolation()
	var target: Vector3 = range_scene.SPAWN + Vector3(2.0, 1.25, -25.0)
	var d: Vector3 = (target - body.eye_position()).normalized()
	var aim := Vector2(atan2(-d.x, -d.z), asin(d.y))
	range_scene.controller.yaw = aim.x
	range_scene.controller.pitch = aim.y
	for phase in [["hip", 0], ["ads", InputCommand.Flag.ADS]]:
		for i in 14:
			await get_tree().physics_frame
			var c := InputCommand.new()
			c.tick = 1000 + i
			c.yaw = aim.x
			c.pitch = aim.y
			c.buttons = phase[1] | (InputCommand.Flag.FIRE if i >= 8 else 0)
			body.apply_command(c, 1.0 / 30.0)
			range_scene.controller.yaw = aim.x
			range_scene.controller.pitch = aim.y
		await _frames(2)
		_save(out.path_join("%s_shoot_%s.png" % [view, phase[0]]))
		for i in 30:   # let go, recover, reload
			await get_tree().physics_frame
			var c := InputCommand.new()
			c.yaw = aim.x
			c.pitch = aim.y
			body.apply_command(c, 1.0 / 30.0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _save(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("saved ", path)


## Bot Practice: let the match run for a few seconds (the human seat stands still), then capture.
func _practice(out: String, view: String) -> void:
	var practice: Node = load("res://game/scenes/practice/bot_practice.tscn").instantiate()
	add_child(practice)
	practice.controller.yaw = 0.25
	practice.controller.pitch = -0.08
	for i in 210:
		await get_tree().physics_frame
	_save(out.path_join(view + "_practice.png"))


## LAST CALL: the view at insertion, then an overhead shot of the whole district.
func _last_call(out: String, view: String) -> void:
	var lc: Node = load("res://game/modes/last_call/last_call.tscn").instantiate()
	lc.match_seed = 11
	add_child(lc)
	lc.controller.yaw = lc.player.rotation.y
	for i in 12:
		await get_tree().physics_frame
	_save(out.path_join(view + "_lastcall.png"))
	lc._layer.visible = false
	for we in lc.find_children("*", "WorldEnvironment", true, false):   # daylight, for a readable layout shot
		var env: Environment = we.environment
		env.ambient_light_energy = 5.0
		env.fog_enabled = false
		env.background_color = Color("2a3140")
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 640.0
	cam.far = 2000.0
	cam.position = Vector3(0, 500, 0)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	lc.add_child(cam)
	cam.current = true
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 20, 0)
	sun.light_energy = 1.2
	lc.add_child(sun)
	await _frames(3)
	_save(out.path_join("lastcall_map.png"))


## The match map's Docks at night from three fixed spots (realism pass: before/after shots from the same place).
func _docks(out: String) -> void:
	var lc: Node = load("res://game/modes/last_call/last_call.tscn").instantiate()
	lc.match_seed = 11
	add_child(lc)
	await _frames(10)
	lc._layer.visible = false
	var c := HarbourMap.sector_center("docks")
	var pier := Vector3(c.x + 30, 0, HarbourMap.WATER_Z + 15)
	var cam := Camera3D.new()
	cam.far = 600.0
	cam.fov = 70.0
	lc.add_child(cam)
	cam.current = true
	for shot in [["docks_street", c + Vector3(8, 1.7, 6), c + Vector3(-45, 4, -40)],
			["docks_yard", c + Vector3(-20, 1.7, 52), c + Vector3(0, 0.8, 28)],
			["docks_pier", pier + Vector3(0, 1.7, -22), pier + Vector3(0, 1.0, 20)],
			["docks_warehouse", c + Vector3(-33, 1.7, -14), c + Vector3(-47, 2.0, -31)]]:
		cam.global_position = shot[1]
		cam.look_at(shot[2])
		await _frames(8)
		_save(out.path_join(str(shot[0]) + ".png"))


## The Containers yard and the Fish Market from fixed spots (realism pass beside the Docks, D-1136).
func _harbour(out: String) -> void:
	var lc: Node = load("res://game/modes/last_call/last_call.tscn").instantiate()
	lc.match_seed = 11
	add_child(lc)
	await _frames(10)
	lc._layer.visible = false
	var yard := HarbourMap.sector_center("containers")
	var fish := HarbourMap.sector_center("fish_market")
	var cam := Camera3D.new()
	cam.far = 600.0
	cam.fov = 70.0
	lc.add_child(cam)
	cam.current = true
	for shot in [["yard_crane", yard + Vector3(30, 1.7, -60), yard + Vector3(40, 3.0, -80)],
			["yard_quay", yard + Vector3(0, 1.7, 55), yard + Vector3(30, 0.8, 68)],
			["fish_south", fish + Vector3(-12, 1.7, 14), fish + Vector3(-24, 1.0, 3.6)],
			["fish_inside", fish + Vector3(-30, 1.7, -4), fish + Vector3(10, 1.0, -12)],
			["warehouses", HarbourMap.sector_center("warehouses") + Vector3(-30, 1.7, -14), HarbourMap.sector_center("warehouses") + Vector3(-45, 2.0, -31)],
			["apartments", HarbourMap.sector_center("apartments") + Vector3(8, 1.7, -24), HarbourMap.sector_center("apartments") + Vector3(0, 3.0, -45)],
			["metro", HarbourMap.sector_center("metro") + Vector3(18, 1.7, -14), HarbourMap.sector_center("metro") + Vector3(0, 3.0, -45)],
			["market", HarbourMap.sector_center("market") + Vector3(-12, 1.7, 44), HarbourMap.sector_center("market") + Vector3(14, 1.0, 26)],
			["nightclub", HarbourMap.sector_center("nightclub") + Vector3(32, 1.7, -46), HarbourMap.sector_center("nightclub") + Vector3(0, 2.0, -31)],
			["rooftops", HarbourMap.sector_center("rooftops") + Vector3(24, 1.7, -36), HarbourMap.sector_center("rooftops") + Vector3(0, 4.0, -10)],
			["boats", Vector3(219.5, 0.4, 290.5), Vector3(224.5, -1.2, 284.0)], ["boats_east", Vector3(241.0, 0.6, 292.0), Vector3(235.8, -1.0, 285.5)]]:   # SYS-D3: the boats at the pier
		cam.global_position = shot[1]
		cam.look_at(shot[2])
		await _frames(8)
		_save(out.path_join(str(shot[0]) + ".png"))


## Social screens (Stage 2) with a fake server: profile + privacy, then the first-time username picker.
func _social(out: String) -> void:
	var card := PlayerCard.new()
	card.api = load("res://tests/unit/test_player_card.gd").FakeApi.new()
	card.user_id = "11111111-1111-1111-1111-111111111111"
	add_child(card)
	await _frames(8)
	_save(out.path_join("social_card.png"))
	card.free()
	var chat_api = load("res://tests/unit/test_chat_screen.gd").FakeApi.new()
	chat_api.msgs.append({"id": "m3", "from_me": false, "text": "send 500 on gpay pls, urgent", "at": 2600, "warning": "scam"})
	var chat := ChatScreen.new()
	chat.api = chat_api
	chat.other_id = "11111111-1111-1111-1111-111111111111"
	chat.other_name = "nova"
	add_child(chat)
	await _frames(8)
	_save(out.path_join("social_chat.png"))
	chat.free()
	var gate := AgeGate.new()
	gate.api = load("res://tests/unit/test_onboarding_screens.gd").FakeApi.new()
	add_child(gate)
	gate.pick(5, 4, "1995")
	await _frames(4)
	_save(out.path_join("social_age.png"))
	gate.free()
	var consent := ConsentScreen.new()
	add_child(consent)
	await _frames(4)
	_save(out.path_join("social_consent.png"))
	consent.free()
	var creator := AvatarCreator.new()
	creator.api = load("res://tests/unit/test_avatar.gd").FakeApi.new()
	add_child(creator)
	creator.set_recipe(AvatarRecipe.presets()[2])
	await _frames(8)
	_save(out.path_join("social_avatar.png"))
	creator.free()
	var fake = load("res://tests/unit/test_social_screens.gd").FakeApi.new()
	var s := ProfileScreen.new()
	s.api = fake
	add_child(s)
	await _frames(8)
	_save(out.path_join("social_profile.png"))
	s.free()
	var p := UsernamePicker.new()
	p.api = fake
	p.first_time = true
	add_child(p)
	await _frames(2)
	p.type_name("moth_99")
	await p.check_now()
	await _frames(4)
	_save(out.path_join("social_picker.png"))
	p.free()
	var people_api = load("res://tests/unit/test_people_screens.gd").FakeApi.new()
	var c := ConnectionsScreen.new()
	c.api = people_api
	add_child(c)
	await _frames(4)
	await c.show_tab(ConnectionsScreen.Tab.RECENT)
	await _frames(4)
	_save(out.path_join("social_people.png"))
	c.open_dialog("22222222-2222-2222-2222-222222222222", "moth", "lc-1", false)
	await _frames(4)
	_save(out.path_join("social_report.png"))
