extends Node3D
## The Last Run, played (DR-051 AC5–AC8, D-1086): caches glowing in the streets, a courier van to stop, police on
## patrol and the siren counting down. Opened from the contracts board at 3:00. Offline it is practice (no pay); on a
## game server the city pays for caches and the courier.

const RigScene := preload("res://game/camera/camera_rig.tscn")

## Set by the board before opening the scene.
static var caches_next: Array = []     ## the night's caches ({id, spot, pay}); empty = practice caches from the seed
static var key_next := true
static var seconds_next := 0.0         ## real seconds to the siren; 0 = the full 17 city minutes
static var seed_next := 0
static var police_next := 1.2
## Set by the board when a game server was booked and the connection is open: the city pays for what you do.
static var online_next := false
var online := false
var client: LastRunClientMatch
var _waiting: Label

var game: LastRunMatch
var rules: LastRunRules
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
var practice := true


func _ready() -> void:
	if online_next:
		online_next = false
		online = true
		practice = false
		caches_next = []
		_start_online()
		return
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	var list := caches_next
	caches_next = []
	practice = list.is_empty()
	if practice:
		list = LastRunConfig.practice_caches(seed_value)
	var seconds := seconds_next if seconds_next > 0.0 else LastRunConfig.RUN_S
	seconds_next = 0.0
	game = LastRunMatch.new()
	game.police_mult = police_next
	add_child(game)
	game.setup(list, key_next or practice, seconds, seed_value)
	key_next = true
	rules = game.rules
	player = game.player
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = 0.0
	add_child(controller)
	_build_ui()
	rules.announced.connect(_on_announced)
	rules.match_ended.connect(_on_ended)
	_weather = SceneFx.install(self, rig, player, game.bodies).weather
	_on_announced(UiKit.t("Last Run. Caches are out."), "stage")
	LiveOps.track("last_run_start", {"practice": practice})


# ---------------------------------------------------------------- online: the game server runs it (D-1086)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = LastRunClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Getting the Last Run ready…"), 30, UiKit.TEXT)
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_waiting)
	client.rejected.connect(func(text: String) -> void: _waiting.text = text)
	client.joined.connect(_on_online_joined.bind(layer))
	client.announced.connect(func(text: String, kind: String) -> void:
		if hud:
			_on_announced(text, kind))
	client.results.connect(func(res: Dictionary) -> void:
		if rules:
			_on_ended(res))


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	rules = client.run
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # LastRunClientMatch predicts and sends the commands
	controller.rig = rig
	controller.yaw = 0.0
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	_on_announced(UiKit.t("Last Run. Caches are out."), "stage")
	LiveOps.track("last_run_start", {"practice": false})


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
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 110
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.add_child(banner)


func _process(dt: float) -> void:
	if rules == null:
		return
	if _weather and rig:
		_weather.indoors = (client.glass if online else game.map).is_indoors(rig.global_position)
	objective.text = objective_line(rules) if rules.running else ""
	detail.text = status_line(rules)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The top line: what to do now (also used by tests).
static func objective_line(r: LastRunRules) -> String:
	if r.hold > 0.0:
		return UiKit.t("Opening the cache… %d%%") % int(100.0 * r.hold / LastRunConfig.HOLD_S)
	if r.have_key and r.caches_left() > 0:
		return UiKit.t("Find a cache and hold use for 10 seconds")
	if r.van and r.van.state in ["waiting", "driving", "leaving"]:
		return UiKit.t("Stop the courier van")
	return UiKit.t("Survive until the siren")


## The second line: siren countdown, caches, key, the van (also used by tests).
static func status_line(r: LastRunRules) -> String:
	var parts: Array[String] = []
	var left := maxf(0.0, r.run_s - r.time)
	parts.append(UiKit.t("Siren in %d:%02d") % [int(left) / 60, int(left) % 60])
	parts.append(UiKit.t("Caches %d left") % r.caches_left())
	parts.append(UiKit.t("Key: yes") if r.have_key else UiKit.t("Key: none"))
	if r.van:
		match r.van.state:
			"waiting": parts.append(UiKit.t("Van: loading"))
			"driving": parts.append(UiKit.t("Van: on the move"))
			"leaving": parts.append(UiKit.t("Van: heading for the exit!"))
			"stopped": parts.append(UiKit.t("Van: stopped"))
			"escaped": parts.append(UiKit.t("Van: got away"))
	return " · ".join(parts)


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.BAD if kind == "fail" else UiKit.TEXT)
	_banner_t = 4.0
	hud.feed(text)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	LiveOps.track("last_run_end", {"reason": str(res.get("reason", "")), "caches": int(res.get("caches", 0)),
		"courier": bool(res.get("courier_stopped", false))})
	var p := UiKit.page(UiKit.t("The Last Run"))
	p.root.name = "LastRunResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in result_lines(res, practice):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## The result card (also used by tests).
static func result_lines(res: Dictionary, was_practice: bool) -> Array[String]:
	var out: Array[String] = []
	match str(res.get("reason", "")):
		"siren": out.append(UiKit.t("The siren went. You made it through the Last Run."))
		"down": out.append(UiKit.t("You went down before the siren."))
		_: out.append(UiKit.t("You left the Last Run."))
	out.append(UiKit.t("Caches opened: %d") % int(res.get("caches", 0)))
	out.append(UiKit.t("Courier van: stopped") if res.get("courier_stopped", false) else UiKit.t("Courier van: not stopped"))
	if was_practice:
		out.append(UiKit.t("Practice run: nothing is paid. The real Last Run pays at 3:00 on the city server."))
	else:
		if int(res.get("paid", 0)) > 0:
			out.append(UiKit.t("Caches paid: %d") % int(res.paid))
		if res.get("courier_stopped", false):
			out.append(UiKit.t("The courier's %d is paid once the city server checks the run.") % LastRunConfig.VAN_CASH)
	return out
