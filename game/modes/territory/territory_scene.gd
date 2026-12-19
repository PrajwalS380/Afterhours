extends Node3D
class_name TerritoryScene
## TERRITORY ZERO, played (FUT-007, D-1205): you and five bots (Harbour Six) against six bots (Signal Six) in
## Pier Zero. Offline practice for now; private rooms on the game server come with the online version.

const RigScene := preload("res://game/camera/camera_rig.tscn")
const C := preload("res://game/modes/territory/territory_config.gd")

static var seed_next := 0
static var online_next := false          ## the private room started a match on the game server (D-1206)

var game: TerritoryMatch
var rules: TerritoryRules
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var score_label: Label
var point_labels := {}
var objective: Label
var banner: Label
var _banner_t := 0.0
var _layer: CanvasLayer
var _weather: Weather
var online := false
var client: TerritoryClientMatch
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
	game = TerritoryMatch.new()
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
	LiveOps.track("territory_start", {"practice": true})


# ---------------------------------------------------------------- online: the game server runs it (D-1206)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = TerritoryClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Waiting for TERRITORY ZERO to start…"), 30, UiKit.TEXT)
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
		if rules:
			_on_ended(res))


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	rules = client.territory
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # TerritoryClientMatch predicts and sends the commands
	controller.rig = rig
	controller.yaw = 0.0 if player.team == 0 else PI
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	if client.squad_voice:   # FUT-009: squad voice with my team (when switched on)
		squad_voice = SquadVoice.attach(self, _layer, client, func() -> Array: return client.bodies)
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	LiveOps.track("territory_start", {"practice": false})


## The map: the offline match's, or the phone's copy online.
func map() -> TerritoryMap:
	return client.pier if online else game.map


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
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.offset_left = -480   # a little left of the middle: the med button sits top right of centre
	box.offset_right = 280
	box.offset_top = 12
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)
	score_label = UiKit.label("", 22, UiKit.TEXT)
	score_label.name = "Score"
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(score_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	for id in TerritoryMatch.IDS:
		var l := UiKit.label(id, 27, C.NEUTRAL)
		l.name = "Point" + id
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.custom_minimum_size = Vector2(96, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(l)
		point_labels[id] = l
	objective = UiKit.label("", 21, UiKit.WARN)
	objective.name = "Objective"
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(objective)
	banner = UiKit.label("", 26, UiKit.TEXT)
	banner.anchor_left = 0.5
	banner.anchor_right = 0.5
	banner.offset_left = -430
	banner.offset_right = 430
	banner.offset_top = 200
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_layer.add_child(banner)


func _process(dt: float) -> void:
	if rules == null:
		return
	if _weather and rig:
		_weather.indoors = map().is_indoors(rig.global_position)
	score_label.text = score_line(rules)
	for id in point_labels:
		var o := int(rules.points[id].owner)
		var l: Label = point_labels[id]
		l.text = point_tag(rules, id, player.team)
		l.add_theme_color_override("font_color", C.NEUTRAL if o < 0 else C.TEAM_COLORS[o])
	objective.text = objective_line(rules, player) if rules.running else ""
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


## "Harbour Six 34 · 6:12 · 21 Signal Six" (also used by tests).
static func score_line(r: TerritoryRules) -> String:
	var left := maxf(0.0, r.duration - r.time)
	return "%s %d  ·  %d:%02d  ·  %d %s" % [UiKit.t(C.TEAM_NAMES[0]), int(r.score[0]), int(left) / 60, int(left) % 60,
		int(r.score[1]), UiKit.t(C.TEAM_NAMES[1])]


## A point's tag on the HUD: its letter, with ⚔ when contested and the capture % while it's turning.
static func point_tag(r: TerritoryRules, id: String, my_team: int) -> String:
	var pt: Dictionary = r.points[id]
	if pt.contested:
		return "%s ⚔" % id
	var mine := r.capture_of(id, my_team)
	var theirs := r.capture_of(id, 1 - my_team)
	var o := int(pt.owner)
	if o != my_team and mine > 0.0 and mine < 1.0:
		return "%s %d%%" % [id, roundi(mine * 100.0)]
	if o != 1 - my_team and theirs > 0.0 and theirs < 1.0:
		return "%s −%d%%" % [id, roundi(theirs * 100.0)]
	return id


## What to do now (also used by tests).
static func objective_line(r: TerritoryRules, me: PlayerBody) -> String:
	if me.is_dead():
		return UiKit.t("Back in the next wave: %d s") % ceili(r.wave_in() + (0.0 if float(r.out_for.get(me, 0.0)) + r.wave_in() >= C.MIN_OUT_S else C.WAVE_S))
	if me.is_downed():
		return UiKit.t("You're down. A teammate can pick you up.")
	if me.shield_left > 0.0:
		return UiKit.t("Spawn protection: %d s (firing ends it)") % ceili(me.shield_left)
	if C.spawn_zone(1 - me.team).has_point(me.global_position):
		return UiKit.t("You're in their spawn: get out!")
	for id in r.points:
		if C.on_point(id, me.global_position):
			var pt: Dictionary = r.points[id]
			if pt.contested:
				return UiKit.t("%s is contested: clear it!") % UiKit.t(C.POINT_NAMES[id])
			if int(pt.owner) == me.team:
				return UiKit.t("Holding %s.") % UiKit.t(C.POINT_NAMES[id])
			return UiKit.t("Taking %s… %d%%") % [UiKit.t(C.POINT_NAMES[id]), roundi(100.0 * r.capture_of(id, me.team))]
	var held := r.held_by(me.team)
	if held == 3:
		return UiKit.t("You hold every point. Defend them!")
	if r.held_by(1 - me.team) > held:
		return UiKit.t("They hold more points. Take one back!")
	return UiKit.t("Take and hold the points: stand in the ring.")


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.BAD if kind == "fail" else UiKit.TEXT)
	_banner_t = 3.5
	hud.feed(text)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	LiveOps.track("territory_end", {"won": int(res.get("winner_team", -1)) == player.team, "reason": str(res.get("reason", "")),
		"captures": int((res.get("captures", [0, 0]) as Array)[player.team])})
	var p := UiKit.page(UiKit.t("TERRITORY ZERO"))
	p.root.name = "TerritoryResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	var i := (client.seat if online else game.bodies.find(player))
	var k: Array = res.get("kills", []) if res.get("kills") is Array else []
	var d: Array = res.get("deaths", []) if res.get("deaths") is Array else []
	for line in result_lines(res, player.team, int(k[i]) if i >= 0 and i < k.size() else 0, int(d[i]) if i >= 0 and i < d.size() else 0, online):
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## The result card (also used by tests).
static func result_lines(res: Dictionary, my_team: int, kills: int, deaths: int, online_result := false) -> Array[String]:
	var out: Array[String] = []
	var w := int(res.get("winner_team", -1))
	var sc: Array = res.get("score", [0, 0])
	if w == my_team:
		out.append(UiKit.t("Your team wins, %d to %d.") % [int(sc[my_team]), int(sc[1 - my_team])])
	elif w >= 0:
		out.append(UiKit.t("%s win, %d to %d.") % [UiKit.t(C.TEAM_NAMES[w]), int(sc[w]), int(sc[my_team])])
	else:
		out.append(UiKit.t("A draw, %d each.") % int(sc[0]))
	out.append(UiKit.t("Points taken by your team: %d") % int((res.get("captures", [0, 0]) as Array)[my_team]))
	out.append(UiKit.t("You: %d out, %d times out") % [kills, deaths])
	if str(res.get("best", "")) != "":
		out.append(UiKit.t("Most players out: %s (%d)") % [res.best, int(res.get("best_kills", 0))])
	out.append(UiKit.t("Practice: nothing is earned offline.") if not online_result else UiKit.t("Private room: no rank change, room XP only."))
	return out
