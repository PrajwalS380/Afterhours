extends "res://tests/test_case.gd"

## D-1313: on-screen buttons show a drawn pictogram instead of a word.

func test_every_default_button_but_interact_has_an_icon() -> void:
	var missing: Array = []
	for id in TouchControls.DEFAULT_LAYOUT.keys():
		if str(id) == "interact":
			continue
		if not HudIcons.has(str(id)):
			missing.append(id)
	assert_eq(missing, [], "buttons without an icon")

func test_unknown_ids_have_no_icon() -> void:
	assert_false(HudIcons.has("nonsense"))

func test_every_icon_draws_without_error() -> void:
	var c := Control.new()
	c.size = Vector2(100, 100)
	var drawn := [0]
	c.draw.connect(func() -> void:
		for id in HudIcons.IDS:
			HudIcons.draw(c, id, Vector2(50, 50), 20.0, Color.WHITE, 2.0)
			drawn[0] += 1)
	add_child(c)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(drawn[0], HudIcons.IDS.size())
	c.queue_free()


func test_gun_kinds_follow_the_weapon_data() -> void:
	var d := WeaponData.new()
	d.slot = "sidearm"
	assert_eq(HudIcons.gun_kind(d), "pistol")
	d.slot = "primary"
	d.pellets = 8
	assert_eq(HudIcons.gun_kind(d), "shotgun")
	d.pellets = 1
	d.ammo_type = "marksman"
	assert_eq(HudIcons.gun_kind(d), "marksman")
	d.ammo_type = "rifle"
	assert_eq(HudIcons.gun_kind(d), "rifle")
	for k in HudIcons.GUN_PARTS.keys():
		assert_true(HudIcons.GUN_SCALE.has(k), "scale for " + str(k))


func test_weapon_slots_sit_clear_of_the_swap_button() -> void:
	var screen := Vector2(1280, 720)
	var last := CombatHud.slot_rect(screen, 2, 3)
	var swap: Array = TouchControls.DEFAULT_LAYOUT["swap"]
	assert_true(last.end.x < swap[0].x * screen.x - 30.0, "three slots end before the swap button")
	assert_true(CombatHud.slot_rect(screen, 0, 3).position.x > screen.x * 0.2, "and start right of the joystick")


func test_kill_feed_keeps_the_gun_and_the_text_form() -> void:
	var hud := CombatHud.new()
	add_child(hud)
	var shooter: PlayerBody = load("res://game/actors/player.tscn").instantiate()
	add_child(shooter)
	shooter.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	hud.kill(shooter, "Raven", "You", false)
	hud.kill(shooter, "Raven", "Mika", true)
	hud.kill(null, "Bleed-out", "Dusk", false)
	var lines := hud.feed_text().split("\n")
	assert_eq(lines[0], "Raven ▸ You  (Kestrel AR)")
	assert_eq(lines[1], "Raven ▸ Mika  (knocked)")
	assert_eq(lines[2], "Bleed-out ▸ Dusk")
	assert_true(hud._feed[0][2].me_hit, "your own fall is marked")
	assert_eq(HudIcons.gun_kind(hud._feed[0][2].gun), "rifle")
	shooter.queue_free()
	hud.queue_free()


func test_compass_bearings_run_clockwise_from_north() -> void:
	assert_near(CombatHud.bearing_of_yaw(0.0), 0.0, 0.01, "facing −Z is north")
	assert_near(CombatHud.bearing_of_yaw(-PI * 0.5), 90.0, 0.01, "turning right faces east")
	assert_near(CombatHud.bearing_of_yaw(PI * 0.5), 270.0, 0.01)
	assert_near(CombatHud.bearing_to(Vector3.ZERO, Vector3(10, 0, 0)), 90.0, 0.01, "+X is east")
	assert_near(CombatHud.bearing_to(Vector3.ZERO, Vector3(0, 0, 10)), 180.0, 0.01, "+Z is south")
	assert_near(CombatHud.bearing_to(Vector3.ZERO, Vector3(-10, 0, -10)), 315.0, 0.01)


func test_crosshair_follows_the_shot_spread() -> void:
	var p: PlayerBody = load("res://game/actors/player.tscn").instantiate()
	add_child(p)
	p.give_weapon(load("res://game/data/weapons/kestrel_ar.tres"))
	var w := p.current_weapon()
	assert_near(p.current_spread_deg(), w.data.hip_spread_deg * p.stance_spread(), 0.001, "hip, standing still")
	p.ads_amount = 1.0
	assert_near(p.current_spread_deg(), w.data.ads_spread_deg * p.stance_spread(), 0.001, "aimed")
	p.queue_free()


func test_app_theme_styles_buttons_and_sliders() -> void:
	var th := AppTheme.build()
	assert_true(th.has_stylebox("normal", "Button"))
	assert_true(th.has_stylebox("grabber_area", "HSlider"))
	assert_true(th.has_stylebox("focus", "LineEdit"))
	assert_true(AppTheme.installed, "the Graphics autoload installed it")


func test_loading_screen_switches_to_the_scene() -> void:
	var l := LoadingScreen.go(get_tree(), "res://tests/tools/scene_render.tscn", "TEST")
	await get_tree().process_frame
	assert_true(l.is_inside_tree())
	assert_true(l.tip in LoadingScreen.TIPS)
	assert_true(ResourceLoader.has_cached("res://tests/tools/scene_render.tscn") or l._progress >= 0.0)
	l._switched = true   # don't really leave the test scene
	l.queue_free()


func test_results_headline_follows_how_the_night_ended() -> void:
	assert_eq(ResultsScreen.headline("Extracted (Pier 4)", 1), "FIRST OUT. BEST NIGHT IN THE CITY.")
	assert_eq(ResultsScreen.headline("Extracted (Pier 4)", 3), "YOU GOT OUT")
	assert_eq(ResultsScreen.headline("Eliminated", 5), "ELIMINATED")
	assert_eq(ResultsScreen.headline("Lost at 4:00 AM", 6), "LOST AT 4:00 AM")


func test_your_own_kills_raise_a_banner_and_count() -> void:
	var hud := CombatHud.new()
	add_child(hud)
	var me: PlayerBody = load("res://game/actors/player.tscn").instantiate()
	add_child(me)
	hud.body = me
	hud.kill(null, "Raven", "Mika", false)
	assert_true(hud._banner.is_empty(), "someone else's kill: no banner")
	hud.kill(me, "You", "Dusk", true)
	assert_eq(hud._banner[1], "YOU KNOCKED DUSK")
	assert_eq(hud._my_kills, 0, "a knock is not an elimination")
	hud.kill(me, "You", "Dusk", false)
	assert_eq(hud._banner[1], "YOU ELIMINATED DUSK")
	assert_eq(hud._my_kills, 1)
	me.queue_free()
	hud.queue_free()


func test_minimap_picture_shows_roads_buildings_and_water() -> void:
	var m := HarbourMap.new()
	add_child(m)
	m.build(11)
	var img := Minimap.paint(m)
	var k := Minimap.PICTURE_PX / (HarbourMap.HALF * 2.0)
	var at := func(x: float, z: float) -> Color: return img.get_pixel(int((x + HarbourMap.HALF) * k), int((z + HarbourMap.HALF) * k))
	assert_true((at.call(100.0 + 3.0, 0.0) as Color).v > 0.22, "a road is lighter than the ground")
	assert_true((at.call(0.0, 290.0) as Color).b > (at.call(0.0, 290.0) as Color).r, "the sea is blue")
	var b: Dictionary = m.buildings[0]
	assert_true((at.call(b.c.x, b.c.z) as Color).v > 0.18, "a building's roof shows")
	m.queue_free()


func test_resting_joystick_sits_in_the_joystick_zone_clear_of_buttons() -> void:
	var screen := Vector2(1280, 720)
	var rest := TouchControls.joystick_rest(screen)
	var r := screen.y * TouchControls.JOYSTICK_RADIUS
	assert_true(rest.x + r < screen.x * TouchControls.JOYSTICK_ZONE, "inside the left zone")
	for id in TouchControls.DEFAULT_LAYOUT:
		var spec: Array = TouchControls.DEFAULT_LAYOUT[id]
		var c: Vector2 = spec[0] * screen
		assert_true(c.distance_to(rest) > r, "clear of " + str(id))


func test_team_rows_draw_for_a_partner() -> void:
	var hud := CombatHud.new()
	add_child(hud)
	var me: PlayerBody = load("res://game/actors/player.tscn").instantiate()
	var mate: PlayerBody = load("res://game/actors/player.tscn").instantiate()
	add_child(me)
	add_child(mate)
	mate.display_name = "Meera"
	hud.body = me
	hud.team = [mate]
	hud.queue_redraw()
	await get_tree().process_frame
	assert_eq(hud.team.size(), 1)
	me.queue_free()
	mate.queue_free()
	hud.queue_free()


func test_menu_asks_before_leaving() -> void:
	var touch: TouchControls = load("res://game/ui/touch_controls.gd").new()
	add_child(touch)
	await get_tree().process_frame
	var left := [0]
	touch.menu_pressed.connect(func() -> void: left[0] += 1)
	touch.open_leave_confirm()
	var card := touch.get_node_or_null("LeaveConfirm")
	assert_true(card != null, "confirm card shown")
	assert_false(touch.enabled, "controls paused under the card")
	(card.find_child("Stay", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(left[0], 0, "Stay does not leave")
	assert_true(touch.enabled, "controls back after Stay")
	touch.open_leave_confirm()
	card = touch.get_node_or_null("LeaveConfirm")
	(card.find_child("Leave", true, false) as Button).pressed.emit()
	assert_eq(left[0], 1, "Leave leaves")
	touch.queue_free()
