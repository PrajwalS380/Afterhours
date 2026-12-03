extends Node3D
## The Glass Towers job against bots (DR-016 Stage A, D-1050): you and three crew bots (only if the plan allows bots,
## AC11), guards, AI police and a rival crew at the escape. The objective panel says what the crew needs now: the
## stage, the hack / charge / drill progress, the alarm and police timer, bags carried and secured. Hold INTERACT
## (the use button) at the door panel, the door, the drill and the bags.

const RigScene := preload("res://game/camera/camera_rig.tscn")

## Set by the menu or tonight's plan before opening the scene.
static var approach_next := "quiet"
static var seed_next := 0

var game: JobMatch
var rules: JobRules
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
var _end_panel: Control
var _weather: Weather


func _ready() -> void:
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	LiveOps.track("match_start", {"mode": "job_bots", "approach": approach_next})
	game = JobMatch.new()
	game.approach = approach_next
	add_child(game)
	game.setup(seed_value)
	rules = game.rules
	player = game.crew[0]
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = 0.0                  # face the bank (north, −Z)
	add_child(controller)
	_build_ui()
	rules.announced.connect(_on_announced)
	rules.match_ended.connect(_on_ended)
	_weather = SceneFx.install(self, rig, player, game.bodies).weather


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.menu_pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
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
		_weather.indoors = game.map.is_indoors(rig.global_position)   # no rain under the bank's roof
	objective.text = UiKit.t(str(rules.stage().get("title", "")))
	detail.text = status_line(rules, player)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## The second HUD line: what's happening in this stage (also used by tests).
static func status_line(r: JobRules, me: PlayerBody) -> String:
	var parts: Array[String] = []
	match r.stage_id():
		"breach":
			if r.charge.fuse >= 0.0:
				parts.append(UiKit.t("Charge: %d s") % ceili(r.charge.fuse))
			else:
				parts.append(UiKit.t("Hack %d%%") % int(100.0 * r.hack.progress / JobConfig.PUZZLE_S))
				if r.hack.paused > 0.0:
					parts.append(UiKit.t("interrupted"))
		"vault":
			parts.append(UiKit.t("Drill %d%% · %s") % [int(100.0 * r.drill.progress / JobConfig.DRILL_S),
				UiKit.t("running") if r.drill.running else UiKit.t("STOPPED")])
		"escape":
			parts.append(UiKit.t("Bags: %d carried · %d secured · %d in the vault") % [int(r.carried.get(me, 0)), r.secured, r.bags_in_vault])
	match r.alarm:
		"silent": parts.append(UiKit.t("Alarm silent"))
		_:
			if r.time < r.police_due:
				parts.append(UiKit.t("Police in %d s") % ceili(r.police_due - r.time))
			else:
				parts.append(UiKit.t("Police on scene"))
	return " · ".join(parts)


func _on_announced(text: String, kind: String) -> void:
	banner.text = UiKit.t(text)
	banner.add_theme_color_override("font_color", UiKit.BAD if kind in ["alarm", "police", "rivals"] else UiKit.TEXT)
	_banner_t = 4.0
	hud.feed(UiKit.t(text))


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	var p := UiKit.page("The Glass Towers job")
	_end_panel = p.root
	_end_panel.name = "JobResults"
	_layer.add_child(_end_panel)
	(p.back as Button).pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn"))
	for line in result_lines(res):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


## The result card (also used by tests): outcome, bags, dirty cash and each member's part (AC9).
static func result_lines(res: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.append(UiKit.t("Clean getaway.") if res.get("success", false) else UiKit.t("The job went wrong."))
	out.append(UiKit.t("Bags secured: %d · taken by rivals: %d") % [int(res.get("bags_secured", 0)), int(res.get("bags_hijacked", 0))])
	out.append(UiKit.t("Dirty cash for the crew: %d (in-game money; it needs laundering later)") % int(res.get("dirty_cash", 0)))
	for p in res.get("players", []):
		out.append(UiKit.t("%s · %s · bags %d · revives %d · hack %d s · vault defence %d") % [str(p.name), str(p.role),
			int(p.bags), int(p.revives), int(p.puzzle_s), int(p.vault_defence)])
	return out
