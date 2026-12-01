extends Node3D
## LAST CALL — offline match against bots (Step 1.5; online play arrives with OPS-008).
## 6 duos (you + a partner bot, and five bot duos) insert at separate points of the Harbour District.
## Scavenge Cash and gear, avoid the power cuts, take a seat on an extraction before 4:00 AM.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const BOT_NAMES := ["Raven", "Kite", "Nova", "Echo", "Vandal", "Moth", "Juno", "Rook", "Sable", "Ash", "Wren"]
const TEAM_COLORS := [Color("3de0ff"), Color("ff3d4f"), Color("ff9f1c"), Color("b16cff"), Color("7dff9a"), Color("ffe14d")]
const LOOT_FILL := 0.75             ## share of floor loot spots that get an item

## Set before adding to the tree to play a specific match (tests, replays). 0 = random.
@export var match_seed := 0
@export var bot_difficulty_min := 0.3
@export var bot_difficulty_max := 0.5

var map: HarbourMap
var rules: LastCallRules
var player: PlayerBody
var partner: PlayerBody
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var minimap: Minimap

var _layer: CanvasLayer
var _clock_label: Label
var _event_label: Label
var _banner: Label
var _banner_timer := 0.0
var _dark: ColorRect
var _settings: SettingsPanel
var _results: ResultsScreen
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if match_seed == 0:
		match_seed = randi() % 1000000 + 1
	_rng.seed = match_seed
	map = HarbourMap.new()
	add_child(map)
	map.build(2026)   # the district layout is fixed; the match seed varies loot, insertions and cuts
	map.palette.night_environment()
	_spawn_teams()
	_spawn_loot()
	rules = LastCallRules.new()
	add_child(rules)
	rules.announced.connect(_on_announced)
	rules.match_ended.connect(_on_match_ended)
	rules.start(match_seed, bodies, map)
	_build_ui()


# ---------------------------------------------------------------- setup (LC-003, LC-004)

func _spawn_teams() -> void:
	var insertions := HarbourMap.INSERTIONS.duplicate()
	for i in range(insertions.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp: Vector3 = insertions[i]
		insertions[i] = insertions[j]
		insertions[j] = tmp
	var n := 0
	for team in LastCallConfig.TEAMS:
		for seat in LastCallConfig.TEAM_SIZE:
			var is_player := team == 0 and seat == 0
			var body_name := "You" if is_player else ("%s (%sbot)" % [BOT_NAMES[n % BOT_NAMES.size()], "partner " if team == 0 else ""])
			if not is_player:
				n += 1
			var b := _spawn_body(body_name, team, insertions[team] + Vector3(seat * 2.0 - 1.0, 0, 0))
			if is_player:
				player = b
			elif team == 0:
				partner = b
				_add_brain(b, 0.55).leader = player
			else:
				var brain := _add_brain(b, _rng.randf_range(bot_difficulty_min, bot_difficulty_max))
				if seat == 1:
					brain.leader = bodies[bodies.size() - 2]   # bot duos stick together
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y
	add_child(controller)


func _spawn_body(body_name: String, team: int, at: Vector3) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	b.shooter_id = bodies.size() + 1
	add_child(b)
	b.global_position = at
	b.rotation.y = atan2(at.x, at.z)   # face roughly towards the centre
	b.reset_physics_interpolation()
	b.set_visor_color(TEAM_COLORS[team])
	b.give_weapon(load(LastCallConfig.START_WEAPON))
	b.inventory.vest_level = LastCallConfig.START_VEST
	for t in LastCallConfig.START_AMMO:
		b.inventory.add_ammo(t, LastCallConfig.START_AMMO[t])
	for m in LastCallConfig.START_MEDS:
		b.inventory.add_med(m, LastCallConfig.START_MEDS[m])
	bodies.append(b)
	return b


func _add_brain(b: PlayerBody, difficulty: float) -> BotBrain:
	b.inventory.infinite_ammo = true   # bots can't plan ammo yet (noted in D-38)
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.use_navigation = true
	brain.loot_hunting = true
	brain.waypoints.assign(map.loot_points.map(func(p: Dictionary) -> Vector3: return p.pos).filter(func(v: Vector3) -> bool: return v.y < 1.0))
	brain.objective_provider = _bot_objective
	brain.view_range = LastCallConfig.BOT_VIEW_RANGE
	brain.fov_deg = LastCallConfig.BOT_FOV_DEG
	brain.reaction_bonus = LastCallConfig.BOT_REACTION_BONUS
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919 + match_seed)
	brains.append(brain)
	return brain


func _spawn_loot() -> void:
	for spot in map.loot_points:
		match str(spot.kind):
			"register":
				LootItem.spawn(self, LastCallConfig.REGISTER_CASH, spot.pos, _rng.randi_range(300, 700))
			"safe":
				LootItem.spawn(self, LastCallConfig.SAFE_CASH, spot.pos, LastCallConfig.SAFE_CASH_AMOUNT)
			_:
				if _rng.randf() < LOOT_FILL:
					LootItem.spawn(self, _weighted(LastCallConfig.LOOT_TABLES[spot.tier]), spot.pos)


func _weighted(table: Dictionary) -> String:
	var total := 0
	for k in table:
		total += int(table[k])
	var roll := _rng.randi_range(1, total)
	for k in table:
		roll -= int(table[k])
		if roll <= 0:
			return k
	return table.keys()[0]


## Where the match wants a bot to go: an open extraction it can still reach, or out of the dark.
func _bot_objective(b: PlayerBody) -> Dictionary:
	if rules == null:
		return {}
	var best := {}
	var best_d := INF
	for e in rules.extraction_status():
		if e.seats <= 0:
			continue
		var d: float = b.global_position.distance_to(e.pos)
		var travel := d / 5.0
		var usable: bool = (e.open and travel + LastCallConfig.EXTRACT_HOLD < e.closes_in) or (not e.open and e.opens_in < 45.0 and travel < e.opens_in + 60.0)
		if usable and d < best_d and (rules.time > 420.0 or d < 120.0):
			best_d = d
			best = {"pos": e.pos}
	if not best.is_empty():
		return best
	var sector := HarbourMap.sector_at(b.global_position)
	var warn := rules.next_cut()
	var doomed := func(id: String) -> bool:
		return rules.cut_sectors.has(id) or (not warn.is_empty() and warn.sector == id and warn.seconds < LastCallConfig.POWER_CUT_WARNING)
	if doomed.call(sector):
		# Run for the nearest sector that still has power and isn't next.
		var safest := Vector3.ZERO
		var nearest := INF
		for id in HarbourMap.RISK:
			if doomed.call(id):
				continue
			var centre := HarbourMap.sector_center(id)
			var d := b.global_position.distance_to(centre)
			if d < nearest:
				nearest = d
				safest = centre
		return {"pos": safest}
	return {}


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	_dark = ColorRect.new()
	_dark.color = Color(0.0, 0.01, 0.04, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_dark)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.view_pressed.connect(func() -> void:
		rig.toggle_view()
		Settings.set_value("controls", "camera_view", "fpp" if rig.view == CameraRig.View.FPP else "tpp"))
	touch.menu_pressed.connect(_to_menu)
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "settings":
			_open_settings())
	minimap = Minimap.new()
	minimap.rules = rules
	minimap.player = player
	minimap.partner = partner
	minimap.position = Vector2(20, 112)
	_layer.add_child(minimap)
	_clock_label = _top_label(0.06, 30)
	_event_label = _top_label(0.115, 20)
	_banner = _top_label(0.26, 30)
	for b in bodies:
		b.downed.connect(func(by: Node) -> void: hud.feed("%s ▸ %s  (knocked)" % [_name(by), _name(b)]))
		b.died.connect(func(by: Node) -> void: hud.feed("%s ▸ %s" % [_name(by) if by else "Bleed-out", _name(b)]))


func _top_label(y: float, font_size: int) -> Label:
	var l := Label.new()
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.anchor_top = y
	l.anchor_bottom = y
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _process(delta: float) -> void:
	if rules == null:
		return
	_clock_label.text = LastCallConfig.clock_text(rules.time)
	_event_label.text = _next_event_text()
	_banner_timer -= delta
	if _banner_timer <= 0.0:
		_banner.text = ""
	var dark := rules.is_dark(rig.target.global_position) if rig.target else false
	_dark.color.a = lerpf(_dark.color.a, 0.6 if dark else 0.0, clampf(delta * 3.0, 0.0, 1.0))
	if player.extracted:
		hud.center_message("EXTRACTED — $%d carried out%s" % [player.inventory.cash, "\nSpectating your partner" if rig.target == partner else ""])
	elif player.is_dead():
		hud.center_message("ELIMINATED%s" % ("\nSpectating your partner" if rig.target == partner else ""))
	elif dark and player.is_alive():
		hud.center_message("NO POWER — get out of this sector")
	elif rules.extract_progress.has(player):
		hud.center_message("Boarding… %.1f s" % (LastCallConfig.EXTRACT_HOLD - float(rules.extract_progress[player])))
	else:
		hud.center_message("")
	if player.is_out() and rig.target == player and partner and not partner.is_out():
		rig.target = partner   # spectate partner (LAST CALL rules)


func _next_event_text() -> String:
	var parts := []
	for e in rules.extraction_status():
		if e.open:
			parts.append("%s OPEN %s · %d seats" % [e.name, _mmss(e.closes_in), e.seats])
			break
		if e.opens_in < 120.0:
			parts.append("%s in %s" % [e.name, _mmss(e.opens_in)])
			break
	var cut := rules.next_cut()
	if not cut.is_empty() and cut.seconds <= LastCallConfig.POWER_CUT_WARNING:
		parts.append("Power cut: %s %s" % [HarbourMap.SECTOR_NAMES[cut.sector], _mmss(cut.seconds)])
	return "   ·   ".join(parts)


func _mmss(seconds: float) -> String:
	var s := maxi(ceili(seconds), 0)
	return "%d:%02d" % [s / 60, s % 60]


func _on_announced(text: String, kind: String) -> void:
	hud.feed(text)
	if kind in ["warning", "cut", "extract_open"]:
		_banner.text = text
		_banner.add_theme_color_override("font_color", Color("7dff9a") if kind == "extract_open" else Color("ffb03d"))
		_banner_timer = 4.0


func _on_match_ended(results: Dictionary) -> void:
	touch.enabled = false
	touch.release_all()
	controller.body = null
	_results = ResultsScreen.new()
	_layer.add_child(_results)
	_results.show_results(results, "You")
	_results.play_again.connect(func() -> void: get_tree().reload_current_scene.call_deferred())
	_results.back_to_menu.connect(_to_menu)


func _name(n: Node) -> String:
	return (n as PlayerBody).display_name if n is PlayerBody else "?"


func _to_menu() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


func _open_settings() -> void:
	if _settings:
		return
	touch.enabled = false
	touch.release_all()
	_settings = SettingsPanel.new()
	_layer.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings.queue_free()
		_settings = null
		touch.enabled = true)
