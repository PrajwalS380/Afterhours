extends Node3D
## Bot Practice (Step 1.3): you + an AI partner against two bot duos in a container-yard greybox.
## Practises fighting, getting downed and reviving (CBT-004/005) before the full LAST CALL map.
## Everyone respawns after a short wait. Bots are clearly bots and never reach social features.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const WEAPONS := ["res://game/data/weapons/kestrel_ar.tres", "res://game/data/weapons/vesper9.tres"]
const BOT_NAMES := ["Raven", "Kite", "Nova", "Echo", "Vandal", "Moth", "Juno", "Rook", "Sable", "Ash"]
const TEAM_SPAWNS := [Vector3(0, 0, 28), Vector3(-24, 0, -26), Vector3(24, 0, -24)]
const TEAM_COLORS := [Color("3de0ff"), Color("ff3d4f"), Color("ff9f1c")]
const RESPAWN_PLAYER := 4.0
const RESPAWN_BOT := 6.0
const HALF := 34.0                ## yard half-size (m)

@export var bot_difficulty := 0.45

var player: PlayerBody
var partner: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var brains: Array[BotBrain] = []
var kills := 0
var deaths := 0
var waypoints: Array[Vector3] = []

var _respawns: Array = []         ## [seconds left, body]
var _score_label: Label
var _settings: SettingsPanel
var _layer: CanvasLayer
var _next_shooter_id := 1


func _ready() -> void:
	EventBus.back_requested.connect(_on_back)
	var g := Greybox.new(self)
	g.night_environment()
	_build_yard(g)
	_spawn_teams()
	_spawn_loot()
	_build_ui()
	var all: Array = get_tree().get_nodes_in_group("players")
	SceneFx.install(self, rig, player, all)


func _physics_process(delta: float) -> void:
	for r in _respawns:
		r[0] -= delta
	var due := _respawns.filter(func(r: Array) -> bool: return r[0] <= 0.0)
	_respawns = _respawns.filter(func(r: Array) -> bool: return r[0] > 0.0)
	for r in due:
		var body: PlayerBody = r[1]
		body.respawn(_spawn_point(body.team))
		_starting_gear(body)
	if player.is_dead():
		var left := _respawn_left(player)
		hud.center_message(UiKit.t("ELIMINATED — back in %d") % ceili(left) if left > 0.0 else "")
	else:
		hud.center_message("")
	_score_label.text = UiKit.t("Eliminations %d   ·   Deaths %d") % [kills, deaths]


# ---------------------------------------------------------------- level

func _build_yard(g: Greybox) -> void:
	g.box("floor", Vector3(0, -0.5, 0), Vector3(HALF * 2 + 2, 1, HALF * 2 + 2), "floor")
	for i in 4:
		var side := Vector3.FORWARD.rotated(Vector3.UP, i * PI * 0.5)
		var size := Vector3(HALF * 2 + 2, 5, 1) if absf(side.z) > 0.5 else Vector3(1, 5, HALF * 2 + 2)
		g.box("wall", side * (HALF + 0.5) + Vector3(0, 2.5, 0), size, "wall")
	# Shipping containers (6 × 2.6 × 2.4 m): rows with gaps, some stacked, some turned.
	var colors := ["container_red", "container_blue", "container_green"]
	var k := 0
	for row in [-18, -6, 6, 18]:
		for col in [-24, -12, 0, 12, 24]:
			if (row + col) % 4 == 0 and absi(col) == 12:
				continue   # leave some lanes open
			var turned := (k % 3 == 1)
			var pos := Vector3(col + (k % 2) * 1.5, 1.3, row)
			var size := Vector3(2.4, 2.6, 6.0) if turned else Vector3(6.0, 2.6, 2.4)
			g.box("container", pos, size, colors[k % 3])
			if k % 5 == 0:
				g.box("container_top", pos + Vector3(0, 2.6, 0), size, colors[(k + 1) % 3])
			k += 1
	# Low concrete blocks to crouch behind.
	for p in [Vector3(-6, 0.45, 26), Vector3(6, 0.45, 26), Vector3(0, 0.45, 12), Vector3(-18, 0.45, 0),
			Vector3(18, 0.45, 0), Vector3(0, 0.45, -12), Vector3(-10, 0.45, -28), Vector3(10, 0.45, -28)]:
		g.box("block", p, Vector3(2.4, 0.9, 0.6), "wall")
	g.light(Vector3(-12, 5, 0), Color("ff3d7f"), 3.0, 14.0)
	g.light(Vector3(12, 5, -12), Color("3de0ff"), 3.0, 14.0)
	g.light(Vector3(0, 5, 20), Color("ffd27a"), 2.5, 14.0)
	# Patrol points: open spots between the container rows.
	for z in [-26, -12, 0, 12, 26]:
		for x in [-28, -18, -6, 6, 18, 28]:
			waypoints.append(Vector3(x, 0, z))


# ---------------------------------------------------------------- teams

func _spawn_teams() -> void:
	player = _spawn_body("You", 0)
	player.set_avatar(str(Settings.get_value("profile", "avatar")), true)   # my look (AVA-002)
	player.add_to_group("local_player")
	partner = _spawn_body(BOT_NAMES[0] + " (partner bot)", 0)
	_add_brain(partner, 0.55).leader = player
	_add_nameplate(partner, "Partner")
	var n := 1
	for team in [1, 2]:
		for i in 2:
			var b := _spawn_body("%s (bot)" % BOT_NAMES[n], team)
			_add_brain(b, bot_difficulty)
			n += 1

	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	add_child(controller)
	controller.yaw = 0.0


func _spawn_body(body_name: String, team: int) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = body_name
	b.team = team
	b.shooter_id = _next_shooter_id
	_next_shooter_id += 1
	add_child(b)
	b.position = _spawn_point(team)
	b.reset_physics_interpolation()
	b.set_visor_color(ColourMode.team(team))
	for path in WEAPONS:
		b.give_weapon(load(path))
	_starting_gear(b)
	b.downed.connect(func(by: Node) -> void: _on_downed(b, by))
	b.died.connect(func(by: Node) -> void: _on_died(b, by))
	b.revived.connect(func(by: Node) -> void: hud.feed("%s revived %s" % [_name(by), _name(b)]))
	return b


## Everyone starts light: two guns, a little ammo, three bandages. The rest is loot.
func _starting_gear(b: PlayerBody) -> void:
	b.inventory = Inventory.new()
	for w in b.weapons:
		w.inventory = b.inventory
	b.inventory.add_ammo("rifle", 90)
	b.inventory.add_ammo("9mm", 45)
	b.inventory.add_med("bandage", 3)
	b.inventory.infinite_ammo = b != player   # bots don't run dry (they can't plan ammo yet)


func _spawn_loot() -> void:
	# Loot around the yard (respawns 45 s after being taken).
	var table := ["ammo_rifle", "ammo_9mm", "ammo_rifle", "bandage", "medkit", "vest_1", "vest_2",
		"helmet_1", "helmet_2", "adrenaline", "mamba", "longshot", "breaker", "ammo_marksman", "ammo_shell",
		"cash_small", "cash_bundle", "vest_3"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for i in table.size():
		var p: Vector3 = waypoints[(i * 7) % waypoints.size()] + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-1.5, 1.5))
		LootItem.spawn(self, table[i], p, -1, 45.0)


func _add_brain(b: PlayerBody, difficulty: float) -> BotBrain:
	var brain := BotBrain.new()
	brain.difficulty = difficulty
	brain.waypoints = waypoints
	add_child(brain)
	brain.setup(b, b.shooter_id * 7919)
	brains.append(brain)
	return brain


func _add_nameplate(b: PlayerBody, text: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.position = Vector3(0, 2.15, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 48
	l.pixel_size = 0.006
	l.modulate = ColourMode.team(0)
	l.no_depth_test = true
	b.add_child(l)


func _spawn_point(team: int) -> Vector3:
	var base: Vector3 = TEAM_SPAWNS[team]
	return base + Vector3(randf_range(-3, 3), 0, randf_range(-2, 2))


func _on_downed(victim: PlayerBody, by: Node) -> void:
	hud.feed("%s ▸ %s  (knocked)" % [_name(by), _name(victim)])


func _on_died(victim: PlayerBody, by: Node) -> void:
	hud.feed("%s ▸ %s%s" % [_name(by) if by else "Bleed-out", _name(victim), _weapon_suffix(by)])
	if by == player and victim.team != player.team:
		kills += 1
	if victim == player:
		deaths += 1
		hud.show_recap(DeathRecap.of(player, by))   # CBT-015
	_respawns.append([RESPAWN_PLAYER if victim.team == 0 else RESPAWN_BOT, victim])


func _respawn_left(body: PlayerBody) -> float:
	for r in _respawns:
		if r[1] == body:
			return r[0]
	return 0.0


func _name(n: Node) -> String:
	if n == player:
		return "You"
	return (n as PlayerBody).display_name if n is PlayerBody else "?"


func _weapon_suffix(by: Node) -> String:
	if by is PlayerBody and (by as PlayerBody).current_weapon():
		return "  (%s)" % (by as PlayerBody).current_weapon().data.display_name
	return ""


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.view_pressed.connect(func() -> void:
		rig.toggle_view()
		Settings.set_value("controls", "camera_view", "fpp" if rig.view == CameraRig.View.FPP else "tpp"))
	touch.menu_pressed.connect(func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
	touch.button_pressed.connect(func(id: String) -> void:
		if id == "settings":
			_open_settings())
	_score_label = Label.new()
	_score_label.anchor_left = 0.5
	_score_label.anchor_right = 0.5
	_score_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_score_label.position.y = 14
	_score_label.add_theme_font_size_override("font_size", 22)
	_layer.add_child(_score_label)


## Android back / edge swipe: open the settings panel instead of quitting; back again closes it.
func _on_back() -> void:
	if _settings == null:
		_open_settings()
	elif _settings.visible:
		_settings.closed.emit()


func _open_settings() -> void:
	if _settings:
		return
	touch.enabled = false
	touch.release_all()
	_settings = SettingsPanel.new()
	_settings.touch = touch
	_layer.add_child(_settings)
	_settings.closed.connect(func() -> void:
		_settings.queue_free()
		_settings = null
		touch.enabled = true)
