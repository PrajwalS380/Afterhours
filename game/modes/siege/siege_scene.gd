extends Node3D
## The Siege of the Fort, played (DR-021 part 4, D-1108): you defend the Fort or attack it with your crew, everyone
## else a bot, at night under torchlight. Opened from the phone's Siege page after the planning view (side, crews,
## players and the shopping list). Offline it is practice: nothing is paid and the Fort's owner doesn't change.
## The HUD: the phase and its clock, what your side must do, the phase's progress (walls' health, courtyard and tower
## hold time), every team's colour and score (AC6: crews fight each other too), the tower holder banner, what holding
## USE does here (plant a charge, repair, rebuild, pull down a ladder) with its progress, and the respawn countdown.

const RigScene := preload("res://game/camera/camera_rig.tscn")

## Set by the planning page before opening the scene.
static var side_next := "attack"          ## "defend" | "attack"
static var crews_next := 4
static var players_next := 24
static var items_next := {}               ## {"defend": {kind: n}, "attack": [{kind: n} per crew]}
static var seed_next := 0
## Set by the Siege page when this week's siege server was booked and the connection is open (D-1110): the Fort's
## owner changes from the server's result.
static var online_next := false
var online := false
var client: SiegeClientMatch
var _waiting: Label

var game: SiegeMatch
var rules: SiegeRules
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var objective: Label
var detail: Label
var board: HFlowContainer
var hint: Label
var action_bar: ProgressBar
var banner: Label
var holder_banner: Label
var _banner_t := 0.0
var _layer: CanvasLayer
var squad_voice: SquadVoice             ## FUT-009
var _weather: Weather


func _ready() -> void:
	if online_next:
		online_next = false
		online = true
		_start_online()
		return
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	var shape := match_shape(players_next, crews_next)
	game = SiegeMatch.new()
	game.people = [0 if side_next == "defend" else int(shape.defenders)] as Array[int]
	add_child(game)
	var names: Array[String] = []
	if side_next == "attack":
		names.append(UiKit.t("Your crew"))
	game.setup(seed_value, shape.defenders, shape.crews, items_next, names)
	rules = game.rules
	player = game.bodies[game.people[0]]
	player.display_name = UiKit.t("You")
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	var to := FortLayout.TOWER - player.global_position
	controller.yaw = atan2(-to.x, -to.z)
	add_child(controller)
	_build_ui()
	rules.announced.connect(_on_announced)
	rules.match_ended.connect(_on_ended)
	rules.exploded.connect(_on_exploded)
	_weather = SceneFx.install(self, rig, player, game.bodies).weather
	LiveOps.track("siege_start", {"practice": true, "side": side_next, "crews": shape.crews.size(), "players": game.bodies.size()})


# ---------------------------------------------------------------- online: the game server runs it (D-1110)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = SiegeClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Waiting for the siege to start…"), 30, UiKit.TEXT)
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_waiting)
	client.rejected.connect(func(text: String) -> void: _waiting.text = text)
	client.lobby.connect(func(players: int, needed: int, starts_in: float) -> void:
		_waiting.text = UiKit.t("Waiting for the siege… %d of %d here (starts in %d s)") % [players, needed, int(starts_in)])
	client.joined.connect(_on_online_joined.bind(layer))
	client.announced.connect(func(text: String, kind: String) -> void:
		if hud:
			_on_announced(text, kind))
	client.exploded.connect(func(at: Vector3) -> void:
		if player:
			_on_exploded(at))
	client.results.connect(func(res: Dictionary) -> void:
		if rules:
			_on_ended(res))


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	rules = client.siege
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # SiegeClientMatch predicts and sends the commands
	controller.rig = rig
	var to := FortLayout.TOWER - player.global_position
	controller.yaw = atan2(-to.x, -to.z)
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	if client.squad_voice:   # FUT-009: squad voice with my crew (when switched on)
		squad_voice = SquadVoice.attach(self, _layer, client, func() -> Array: return client.bodies)
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	LiveOps.track("siege_start", {"practice": false, "side": "defend" if rules.is_defender(player) else "attack",
		"crews": rules.attack_crews.size(), "players": client.bodies.size()})


## How many defenders and the attacking crews' sizes for a player count (a third defend, the rest split evenly).
static func match_shape(players: int, crews: int) -> Dictionary:
	var n_crews := clampi(crews, 1, SiegeConfig.MAX_ATTACK_CREWS)
	var total := clampi(players, n_crews + 1, SiegeConfig.MAX_PLAYERS)
	var n_def := maxi(1, total / 3)
	var sizes := []
	for c in n_crews:
		sizes.append(maxi(1, (total - n_def) / n_crews + (1 if c < (total - n_def) % n_crews else 0)))
	return {"defenders": n_def, "crews": sizes}


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(_leave)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.custom_minimum_size = Vector2(760, 0)
	box.position.y = 14
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)
	objective = _line(box, "Objective", 24, UiKit.WARN)
	detail = _line(box, "Detail", 19, UiKit.TEXT)
	holder_banner = _line(box, "TowerHolder", 22, UiKit.TEXT)
	# Every team, in its colour, with its score (AC6): crews fight each other as well as the Fort.
	var flow := HFlowContainer.new()
	flow.name = "Scores"
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 18)
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(flow)
	board = flow
	for t in rules.teams():
		var l := UiKit.label("", 17, SiegeMatch.team_color(t))
		l.name = "Team%d" % t
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		flow.add_child(l)
	hint = UiKit.label("", 21, UiKit.OK)
	hint.name = "Hint"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 190
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(hint)
	action_bar = ProgressBar.new()
	action_bar.name = "ActionBar"
	action_bar.show_percentage = false
	action_bar.custom_minimum_size = Vector2(300, 12)
	action_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	action_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	action_bar.position.y -= 160
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiKit.OK
	action_bar.add_theme_stylebox_override("fill", fill)
	_layer.add_child(action_bar)
	banner = UiKit.label("", 28, UiKit.TEXT)
	banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 200
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.add_child(banner)


func _line(box: VBoxContainer, node_name: String, size: int, color: Color) -> Label:
	var l := UiKit.label("", size, color)
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


func _process(dt: float) -> void:
	if rules == null:
		return
	objective.text = objective_line(rules, player) if rules.running else ""
	detail.text = progress_line(rules) if rules.running else ""
	holder_banner.text = holder_line(rules)
	if rules.tower_holder >= 0:
		holder_banner.add_theme_color_override("font_color", SiegeMatch.team_color(rules.tower_holder))
	for t in rules.teams():
		var l := board.get_node_or_null("Team%d" % t) as Label
		if l:
			l.text = "%s%s  %d" % ["▶ " if t == player.team else "", rules.team_name(t), int(round(float(rules.score.get(t, 0))))]
	hint.text = hint_line(rules, player) if rules.running else ""
	var a: Dictionary = rules.actions.get(player, {})
	action_bar.visible = not a.is_empty() and a.kind != "repair"
	if action_bar.visible:
		action_bar.max_value = float(a.need)
		action_bar.value = float(a.s)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The top line: the phase, its clock and what your side must do (also used by tests).
static func objective_line(r: SiegeRules, me: PlayerBody) -> String:
	var s := r.stage()
	if s.is_empty():
		return ""
	var left := maxf(0.0, float(s.get("max_s", 0.0)) - r.stage_time)
	var clock := "%d:%02d" % [int(left) / 60, int(left) % 60]
	var defend := r.is_defender(me)
	var what := ""
	match str(s.id):
		"walls": what = UiKit.t("Hold the walls: repair the gates, pull down ladders") if defend \
			else UiKit.t("Blow a gate or a weak wall, or climb a ladder onto the walls")
		"courtyard": what = UiKit.t("Hold the courtyard") if defend else UiKit.t("Take the courtyard: outnumber them there")
		"tower": what = UiKit.t("Keep everyone off the tower's top") if defend else UiKit.t("Hold the clock tower's top")
	return "%s · %s · %s" % [UiKit.t(str(s.get("title", ""))), clock, what]


## The phase's progress (also used by tests).
static func progress_line(r: SiegeRules) -> String:
	match r.stage_id():
		"walls":
			var parts: Array[String] = []
			for id in ["north_gate", "east_gate", "west_wall", "south_wall"]:
				if r.props.has(id):
					parts.append("%s %d%%" % [prop_name(id), int(100.0 * float(r.props[id].hp) / float(r.props[id].max_hp))])
			if r.foothold_s > 0.0:
				parts.append(UiKit.t("Foothold %d/%d s") % [int(r.foothold_s), int(SiegeConfig.WALLS_FOOTHOLD_S)])
			return " · ".join(parts)
		"courtyard":
			return UiKit.t("Courtyard taken: %d/%d s") % [int(r.courtyard_s), int(SiegeConfig.COURTYARD_HOLD_S)]
		"tower":
			var best := 0.0
			for t in r.tower_hold:
				best = maxf(best, float(r.tower_hold[t]))
			return UiKit.t("Longest tower hold: %d/%d s") % [int(best), int(SiegeConfig.TOWER_HOLD_S)]
	return ""


## Who holds the tower right now (AC6), else "".
static func holder_line(r: SiegeRules) -> String:
	if r.stage_id() != "tower" or r.tower_holder < 0 or not r.running:
		return ""
	return UiKit.t("%s hold the tower: %d s") % [r.team_name(r.tower_holder), int(float(r.tower_hold.get(r.tower_holder, 0.0)))]


static func prop_name(id: String) -> String:
	match id:
		"north_gate": return UiKit.t("North gate")
		"east_gate": return UiKit.t("East gate")
		"west_wall": return UiKit.t("West wall")
		"south_wall": return UiKit.t("South wall")
	return id.replace("_", " ").capitalize()


## What holding USE does here, or the respawn countdown (also used by tests).
static func hint_line(r: SiegeRules, me: PlayerBody) -> String:
	if not me.is_alive() and not me.is_downed():
		return UiKit.t("Back in %d s") % int(ceil(maxf(0.0, SiegeConfig.RESPAWN_S - float(r.dead_for.get(me, 0.0)))))
	if me.shield_left > 0.0:
		return UiKit.t("Spawn protection (firing ends it)")
	var t := r.use_target(me)
	if t.is_empty():
		return ""
	match str(t.kind):
		"plant": return UiKit.t("Hold USE: plant a breach charge (%d left)") % int(r.charges_left.get(me.team, 0))
		"repair": return UiKit.t("Hold USE: repair")
		"rebuild": return UiKit.t("Hold USE: put it back up")
		"pull": return UiKit.t("Hold USE: pull the ladder down")
	return ""


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.BAD if kind == "alarm" else (UiKit.WARN if kind == "stage" else UiKit.TEXT))
	_banner_t = 4.0
	hud.feed(text)


## A breach charge goes off: a flash, a kick of dust and a buzz when you are close.
func _on_exploded(at: Vector3) -> void:
	if player.global_position.distance_to(at) < 25.0:
		Haptics.buzz(180, 0.9)
	if DisplayServer.get_name() == "headless":
		return
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.45)
	l.light_energy = 8.0
	l.omni_range = 18.0
	add_child(l)
	l.global_position = at + Vector3(0, 2, 0)
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 24 if Settings.reduced_motion() else 60
	p.lifetime = 2.5
	p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0)
	p.spread = 70.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -3.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.55, 0.48, 0.4, 0.55)
	q.material = m
	p.mesh = q
	add_child(p)
	p.global_position = at + Vector3(0, 1, 0)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	LiveOps.track("siege_end", {"practice": not online, "defended": bool(res.get("defended", false)), "phase": str(res.get("phase", "")),
		"seconds": int(res.get("seconds", 0))})
	var p := UiKit.page(UiKit.t("Siege of the Fort"))
	p.root.name = "SiegeResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in result_lines(res, player.team, rules):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## The result card (also used by tests).
static func result_lines(res: Dictionary, my_team: int, r: SiegeRules) -> Array[String]:
	var out: Array[String] = []
	var won := int(res.get("winner_team", -1)) == my_team
	out.append((UiKit.t("You won: %s.") if won else UiKit.t("%s won.")) % str(res.get("winner", "")))
	out.append(UiKit.t("The Fort held.") if res.get("defended", false) else UiKit.t("The Fort fell."))
	match str(res.get("phase", "")):
		"walls": out.append(UiKit.t("It ended at the walls."))
		"courtyard": out.append(UiKit.t("It ended in the courtyard."))
		_: out.append(UiKit.t("It ended at the clock tower."))
	var sc: Dictionary = res.get("score", {})
	var teams := sc.keys()
	teams.sort_custom(func(a, b) -> bool: return int(sc[a]) > int(sc[b]))
	for t in teams:
		out.append(UiKit.t("%s: %d points, %d kills") % [r.team_name(int(t)), int(sc[t]), int((res.get("kills", {}) as Dictionary).get(t, 0))])
	var s := int(res.get("seconds", 0))
	out.append(UiKit.t("Time: %d:%02d") % [s / 60, s % 60])
	out.append(UiKit.t("Kills near a spawn and kills of bots score nothing."))
	out.append(UiKit.t("Practice siege: nothing is paid and the Fort's owner doesn't change. The weekly siege is played on the city server."))
	return out
