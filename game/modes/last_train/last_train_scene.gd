extends Node3D
class_name LastTrainScene
## LAST TRAIN, played (FUT-006, D-1204): you and a bot partner against two bot duos on a moving local train.
## Board at Dock Gate, take the strongbox from the front coach once its cage opens, and get off with it at a station.
## Bridges and tunnels sweep the roof: crouch under a bridge, lie flat in a tunnel. Offline practice for now; the
## same match runs on a game server later (the rules are server-side ready: everything moving comes from the clock).

const RigScene := preload("res://game/camera/camera_rig.tscn")

static var seed_next := 0
static var online_next := false          ## a private room started a match on the game server (D-1207)

var game: LastTrainMatch
var rules: LastTrainRules
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var objective: Label
var detail: Label
var banner: Label
var _banner_t := 0.0
var _layer: CanvasLayer
var _weather: Weather
var _ended := false
var online := false
var client: LastTrainClientMatch
var squad_voice: SquadVoice             ## FUT-009
var _waiting: Label


func _ready() -> void:
	if online_next:
		online_next = false
		online = true
		_start_online()
		return
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	game = LastTrainMatch.new()
	add_child(game)
	game.setup(seed_value)
	rules = game.rules
	player = game.player
	var me := str(Settings.get_value("profile", "pending_name"))
	player.display_name = UiKit.t("You") if me == "" else me
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y
	add_child(controller)
	_build_ui()
	rules.announced.connect(_on_announced)
	rules.match_ended.connect(_on_ended)
	_weather = SceneFx.install(self, rig, player, game.bodies).weather
	LiveOps.track("last_train_start", {"practice": true})


# ---------------------------------------------------------------- online: the game server runs it (D-1207)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = LastTrainClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Waiting for the LAST TRAIN…"), 30, UiKit.TEXT)
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_waiting)
	client.rejected.connect(func(text: String) -> void: _waiting.text = text)
	client.lobby.connect(func(players: int, needed: int, starts_in: float) -> void:
		_waiting.text = UiKit.t("Waiting for players… %d of %d here (starts in %d s)") % [players, needed, int(starts_in)])
	client.joined.connect(_on_online_joined.bind(layer))
	client.announced.connect(func(text: String, kind: String) -> void:
		if hud:
			_on_announced(text, kind))
	client.results.connect(func(res: Dictionary) -> void:
		if rules and not _ended:
			_on_ended(res))


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	rules = client.train
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # LastTrainClientMatch predicts and sends the commands
	controller.rig = rig
	controller.yaw = -PI * 0.5
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	if client.squad_voice:   # FUT-009: squad voice with my partner (when switched on)
		squad_voice = SquadVoice.attach(self, _layer, client, func() -> Array: return client.bodies)
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	LiveOps.track("last_train_start", {"practice": false})


## The map: the offline match's, or the phone's copy online.
func map() -> LastTrainMap:
	return client.line_map if online else game.map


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
	objective = UiKit.label("", 24, UiKit.WARN)
	objective.name = "Objective"
	objective.autowrap_mode = TextServer.AUTOWRAP_OFF
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(objective)
	detail = UiKit.label("", 19, UiKit.TEXT)
	detail.name = "Detail"
	detail.autowrap_mode = TextServer.AUTOWRAP_OFF
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(detail)
	banner = UiKit.label("", 28, UiKit.TEXT)
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.offset_left = -430
	banner.offset_right = 430
	banner.offset_top = 196
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_layer.add_child(banner)


func _process(dt: float) -> void:
	if rules == null:
		return
	if _weather and rig:
		_weather.indoors = map().is_indoors(rig.global_position)
	_place_strongbox()
	objective.text = objective_line(rules, player) if rules.running else ""
	detail.text = status_line(rules)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The strongbox model: in its cage, on the floor where it dropped, or carried at the carrier's side.
func _place_strongbox() -> void:
	var node := map().case_node
	node.visible = rules.case_state in ["cage", "dropped", "carried"]
	if rules.case_state == "carried" and rules.case_carrier:
		var c := rules.case_carrier
		node.global_position = c.global_position + c.global_transform.basis.x * 0.32 + Vector3(0, 0.55, 0)
		node.rotation.y = c.rotation.y
	else:
		node.global_position = rules.case_pos


## The top line: what to do now (also used by tests).
static func objective_line(r: LastTrainRules, me: PlayerBody) -> String:
	var st := r.state()
	if me.is_dead():
		return UiKit.t("You're off the train. Your partner can call you back from a station payphone.")
	var nx: Dictionary = st.get("next", {})
	if LastTrainRules.on_roof(me.global_position) and not nx.is_empty() and nx.kind in ["bridge", "tunnel"] and float(nx.in_s) < LastTrainConfig.WARN_S:
		return UiKit.t("Bridge in %d s: crouch!") % ceili(float(nx.in_s)) if nx.kind == "bridge" else UiKit.t("Tunnel in %d s: lie flat!") % ceili(float(nx.in_s))
	if int(st.index) == 0:
		return UiKit.t("Get on the train before the doors close!")
	if r.case_progress(me) > 0.0:
		return UiKit.t("Opening the cage… %d%%") % int(100.0 * r.case_progress(me))
	if r.case_carrier == me:
		if st.kind == "station":
			return UiKit.t("Step off onto the platform with the strongbox!")
		return UiKit.t("You have the strongbox. Get off at the next station.")
	if r.case_state == "carried" and r.case_carrier and r.case_carrier.team == me.team:
		return UiKit.t("Cover your partner to the next station.")
	if r.case_state == "carried":
		return UiKit.t("Stop %s: they have the strongbox.") % r.case_carrier.display_name
	if r.case_state == "cage" and r.time < LastTrainConfig.CAGE_OPENS_S:
		return UiKit.t("The strongbox's cage opens in %d s. Front coach.") % ceili(LastTrainConfig.CAGE_OPENS_S - r.time)
	if r.case_state == "lost":
		return UiKit.t("The strongbox went off the train. It will be back in its cage soon.")
	if st.kind == "station" and r._fallen_mate(me) != null:
		return UiKit.t("Call your partner back: hold use at the payphone on the platform.")
	return UiKit.t("Take the strongbox: hold use at it for %d s.") % int(LastTrainConfig.CASE_HOLD_S)


## The second line: where the train is going and who has the strongbox (also used by tests).
static func status_line(r: LastTrainRules) -> String:
	var st := r.state()
	var parts: Array[String] = []
	if st.kind == "station":
		parts.append(UiKit.t("At %s · doors close in %d s") % [st.station, ceili(float(st.left))])
	else:
		var nx: Dictionary = st.get("next", {})
		var stop_in := 0.0
		var stop := ""
		for j in range(int(st.index) + 1, LastTrainConfig.SCHEDULE.size()):
			if str(LastTrainConfig.SCHEDULE[j][0]) == "station":
				stop = str(LastTrainConfig.SCHEDULE[j][2])
				stop_in = r.line.start_of(j) - r.time
				break
		if stop != "":
			parts.append(UiKit.t("Next stop %s in %d:%02d") % [stop, int(stop_in) / 60, int(stop_in) % 60])
		if st.kind == "tunnel":
			parts.append(UiKit.t("In a tunnel"))
		elif not nx.is_empty() and nx.kind == "tunnel" and float(nx.in_s) < 20.0:
			parts.append(UiKit.t("Tunnel soon"))
	match r.case_state:
		"cage": parts.append(UiKit.t("Strongbox: in its cage"))
		"dropped": parts.append(UiKit.t("Strongbox: dropped"))
		"lost": parts.append(UiKit.t("Strongbox: off the train"))
		"carried": parts.append(UiKit.t("Strongbox: %s") % r.case_carrier.display_name if r.case_carrier else "")
	return " · ".join(parts)


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.BAD if kind == "fail" else UiKit.TEXT)
	_banner_t = 4.0
	hud.feed(text)


func _on_ended(res: Dictionary) -> void:
	_ended = true
	controller.body = null
	LiveOps.track("last_train_end", {"reason": str(res.get("reason", "")), "won": int(res.get("winner_team", -1)) == player.team,
		"falls": int(res.get("falls", 0))})
	var p := UiKit.page(UiKit.t("LAST TRAIN"))
	p.root.name = "LastTrainResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in result_lines(res, player.team, online):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## The result card (also used by tests).
static func result_lines(res: Dictionary, my_team: int, online_result := false) -> Array[String]:
	var out: Array[String] = []
	var winner := int(res.get("winner_team", -1))
	match str(res.get("reason", "")):
		"strongbox":
			out.append(UiKit.t("Your duo got off with the strongbox. You win!") if winner == my_team
				else UiKit.t("%s got off with the strongbox.") % LastTrainConfig.TEAM_NAMES[winner])
		"last_stop": out.append(UiKit.t("End of the line. Nobody got the strongbox off the train."))
		"nobody": out.append(UiKit.t("Nobody is left on the train."))
		_: out.append(UiKit.t("You left LAST TRAIN."))
	var survived: Dictionary = res.get("survived", {})
	out.append(UiKit.t("Your duo: %d of 2 made it") % int(survived.get(my_team, 0)))
	out.append(UiKit.t("Falls from the train: %d") % int(res.get("falls", 0)))
	out.append(UiKit.t("Private room: no rank change, room XP only.") if online_result else UiKit.t("Practice: nothing is earned offline."))
	return out
