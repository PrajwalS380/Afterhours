extends Node3D
## A night contract, played (DR-051, D-1084): the objective panel says what to do now and how far along it is,
## a timer shows the time left against the board's stated minutes, and a result card ends it. Hold the use button
## to pick up, aim down sights to photograph. Opened from the contracts board.

const RigScene := preload("res://game/camera/camera_rig.tscn")

## Set by the board before opening the scene.
static var kind_next := "delivery"
static var seed_next := 0
static var contract_next := {}          ## the board's contract ({id, kind, pay, minutes, ...}) and its start token
## Set by the board when a game server was booked and the connection is open (DR-051 part 2, D-1085): the server
## runs the contract and reports it, so it pays. Otherwise the run is offline practice.
static var online_next := false
var online := false
var client: ContractClientMatch
var _waiting: Label

var game: ContractMatch
var rules: ContractRules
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
var contract := {}


func _ready() -> void:
	contract = contract_next
	contract_next = {}
	if online_next:
		online_next = false
		online = true
		_start_online()
		return
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	game = ContractMatch.new()
	add_child(game)
	game.setup(kind_next, seed_value)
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
	_on_announced(ContractConfig.title(rules.stage()), "stage")


# ---------------------------------------------------------------- online: the game server runs it (D-1085)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = ContractClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Getting the contract ready…"), 30, UiKit.TEXT)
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
	rules = client.contract
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # ContractClientMatch predicts and sends the commands
	controller.rig = rig
	controller.yaw = 0.0
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	_on_announced(ContractConfig.title(rules.stage()), "stage")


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
	objective.autowrap_mode = TextServer.AUTOWRAP_OFF
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.name = "Objective"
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
	objective.text = ContractConfig.title(rules.stage()) if rules.running else ""
	detail.text = status_line(rules)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The second HUD line: progress for this stage and the time left (also used by tests).
static func status_line(r: ContractRules) -> String:
	var parts: Array[String] = []
	var s := r.stage()
	match str(s.get("objective", "")):
		"take": parts.append(UiKit.t("Hold use: %d%%") % int(100.0 * r.progress / ContractConfig.TAKE_S))
		"deliver":
			if r.carrying == null and r.dropped_at != Vector3.INF:
				parts.append(UiKit.t("It's on the ground. Pick it up."))
		"defend": parts.append(UiKit.t("Hack %d%%") % int(100.0 * r.progress / float(s.seconds)))
		"photo": parts.append(UiKit.t("Photo %d%%") % int(100.0 * r.progress / float(s.seconds)))
		"tail":
			if r.spotted:
				parts.append(UiKit.t("Spotted! Catch the courier."))
			else:
				parts.append(UiKit.t("Tailing %d%%") % int(100.0 * r.progress / float(s.seconds)))
	var left := maxf(0.0, ContractConfig.max_seconds(r.kind) - r.time)
	parts.append(UiKit.t("%d:%02d left") % [int(left) / 60, int(left) % 60])
	return " · ".join(parts)


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.BAD if kind == "fail" else UiKit.TEXT)
	_banner_t = 4.0
	hud.feed(text)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	LiveOps.track("contract_end", {"kind": rules.kind, "ok": bool(res.get("ok", false))})
	var p := UiKit.page(ContractConfig.kind_name(rules.kind))
	p.root.name = "ContractResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in result_lines(res, contract, online):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## The result card (also used by tests). Offline runs are practice: pay comes only from runs on a game server (AC4).
static func result_lines(res: Dictionary, c: Dictionary, played_online := false) -> Array[String]:
	var out: Array[String] = []
	out.append(UiKit.t("Contract done.") if res.get("ok", false) else UiKit.t("Contract failed."))
	out.append(UiKit.t("Time: %d:%02d") % [int(res.get("seconds", 0)) / 60, int(res.get("seconds", 0)) % 60])
	if c.has("pay"):
		if played_online:
			if res.get("ok", false):
				out.append(UiKit.t("Pay %d goes to your account. The city server checks the run first.") % int(c.pay))
			else:
				out.append(UiKit.t("No pay this time. You can start it again from the board."))
		else:
			out.append(UiKit.t("Practice run: pay %d is only added when contracts run online.") % int(c.pay))
	return out
