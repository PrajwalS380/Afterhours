extends Node3D
## Police, played (DR-058, D-1095). Two modes from the phone's Police screen:
##   "academy" — the training night: taser, cuffs, booking and the hands-up rule, one action each (AC2)
##   "call"    — a practice robbery call on Glass Towers with a bot partner: chase, stop, cuff and book the suspect
## The HUD shows what to do now, the dispatch line (where the suspect is, how far to the van), the cuffing progress and
## a red banner for a violation. A CUFF button appears next to someone who can be cuffed. A result card ends it.

const RigScene := preload("res://game/camera/camera_rig.tscn")

static var mode_next := "academy"

var mode := "academy"
var academy: PoliceAcademy
var game: PoliceCallMatch
var rules: PoliceRules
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
var _done := false


func _ready() -> void:
	mode = mode_next
	mode_next = "academy"
	var bodies: Array
	var face := 0.0
	if mode == "call":
		game = PoliceCallMatch.new()
		game.officers_are_bots = false
		add_child(game)
		game.setup(randi() % 1000000 + 1)
		rules = game.rules
		player = game.officers[0]
		bodies = game.bodies
		game.call_out.connect(func(_p: Vector3, text: String) -> void: _say(UiKit.t("DISPATCH: %s") % text, UiKit.WARN))
		game.ended.connect(_on_call_ended)
		rules.arrested.connect(func(o: PlayerBody, _s: PlayerBody) -> void:
			_say(UiKit.t("You cuffed the suspect.") if o == player else UiKit.t("Your partner cuffed the suspect."), UiKit.OK))
	else:
		academy = PoliceAcademy.new()
		add_child(academy)
		academy.setup()
		rules = academy.rules
		player = academy.recruit
		bodies = academy.bodies
		academy.lesson_changed.connect(func(id: String) -> void:
			if id != "done":
				_say(PoliceAcademy.lesson_count(id), UiKit.OK))
		academy.mistake.connect(func(text: String) -> void: _say(text, UiKit.BAD))
		academy.passed.connect(_on_academy_passed)
	rules.violation.connect(func(o: PlayerBody, _s: PlayerBody, _k: String) -> void:
		if o == player and mode == "call":
			_say(UiKit.t("VIOLATION: you fired at someone who had given up. It is on your record."), UiKit.BAD))
	rules.badge_removed.connect(func(o: PlayerBody) -> void:
		if o == player:
			_say(UiKit.t("Your badge has been taken."), UiKit.BAD))
	player.set_avatar(str(Settings.get_value("profile", "avatar")))
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = face
	controller.extra_interact = func() -> String: return UiKit.t("CUFF") if rules.suspect_in_reach(player) else ""
	add_child(controller)
	_build_ui()
	_weather = SceneFx.install(self, rig, player, bodies).weather
	if mode == "academy":
		_say(UiKit.t("Police academy: one lesson for each tool."), UiKit.TEXT)
	else:
		_say(UiKit.t("On patrol. Wait for the radio."), UiKit.TEXT)
	LiveOps.track("police_open", {"mode": mode})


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
	banner.name = "Banner"
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 110
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.add_child(banner)


func _process(dt: float) -> void:
	if objective == null or _done:
		return
	if _weather and rig:
		_weather.indoors = (game.map if game else academy.map).is_indoors(rig.global_position)
	if game:
		objective.text = call_objective(game, player)
		detail.text = call_detail(game, player)
	else:
		objective.text = PoliceAcademy.lesson_text(academy.lesson)
		detail.text = academy_detail(academy)
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


func _say(text: String, color: Color) -> void:
	if banner == null or text == "":
		return
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	_banner_t = 4.0
	hud.feed(text)


## The call's objective line (also used by tests).
static func call_objective(g: PoliceCallMatch, me: PlayerBody) -> String:
	if g.call.is_empty():
		return UiKit.t("On patrol")
	if g.suspect.cuffed:
		return UiKit.t("Walk the suspect to the van") if g.suspect.escort == me else UiKit.t("Your partner is taking the suspect to the van")
	if g.suspect.can_be_cuffed():
		return UiKit.t("Cuff the suspect: hold USE next to them")
	return UiKit.t("Stop the suspect: taser or make them give up")


## The dispatch line: where the suspect is from you, or how far the van is, and the time (also used by tests).
static func call_detail(g: PoliceCallMatch, me: PlayerBody) -> String:
	var parts: Array[String] = []
	if g.call.is_empty():
		parts.append(UiKit.t("Radio is quiet"))
	elif g.suspect.cuffed and g.suspect.escort == me:
		parts.append(UiKit.t("Van: %d m %s") % [int(_flat(me.global_position, PoliceCallMatch.STATION)), compass(me.global_position, PoliceCallMatch.STATION)])
	else:
		parts.append(UiKit.t("Suspect: %d m %s") % [int(_flat(me.global_position, g.suspect.global_position)), compass(me.global_position, g.suspect.global_position)])
		if g.suspect.surrendered:
			parts.append(UiKit.t("hands up"))
		elif g.suspect.stun_left > 0.0:
			parts.append(UiKit.t("stunned %d s") % ceili(g.suspect.stun_left))
	var p: Dictionary = g.rules.progress.get(me, {})
	if not p.is_empty():
		parts.append(UiKit.t("Cuffing %d%%") % int(100.0 * float(p.s) / PoliceRules.CUFF_S))
	var left := maxf(0.0, PoliceCallMatch.MAX_TIME - g.time)
	parts.append(UiKit.t("%d:%02d left") % [int(left) / 60, int(left) % 60])
	return " · ".join(parts)


## The academy's detail line: the lesson count, the cuffing progress, the van distance (also used by tests).
static func academy_detail(a: PoliceAcademy) -> String:
	var parts: Array[String] = []
	var n := PoliceAcademy.lesson_count(a.lesson)
	if n != "":
		parts.append(n)
	var p: Dictionary = a.rules.progress.get(a.recruit, {})
	if not p.is_empty():
		parts.append(UiKit.t("Cuffing %d%%") % int(100.0 * float(p.s) / PoliceRules.CUFF_S))
	if a.lesson == "book":
		parts.append(UiKit.t("Van: %d m %s") % [int(_flat(a.recruit.global_position, PoliceAcademy.STATION)), compass(a.recruit.global_position, PoliceAcademy.STATION)])
	return " · ".join(parts)


## "north", "south-east"… from `from` towards `to` (north = -Z, like the maps).
static func compass(from: Vector3, to: Vector3) -> String:
	var d := Vector2(to.x - from.x, to.z - from.z)
	if d.length() < 1.0:
		return UiKit.t("here")
	var names := [UiKit.t("north"), UiKit.t("north-east"), UiKit.t("east"), UiKit.t("south-east"),
		UiKit.t("south"), UiKit.t("south-west"), UiKit.t("west"), UiKit.t("north-west")]
	var deg := fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0)
	return names[int(round(deg / 45.0)) % 8]


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _on_academy_passed() -> void:
	Settings.set_value("profile", "police_academy", true)
	var w = Settings.get_value("profile", "world_id")
	if w != null and str(w) != "":
		SocialApi.new().police_academy_pass(str(w))   # the city's flag for duty (AC2); the Police page retries if this fails
	LiveOps.track("police_academy", {"mistakes": academy.mistakes, "seconds": int(academy.time)})
	_show_results(UiKit.t("Police academy"), academy_result_lines(academy.mistakes, academy.time))


func _on_call_ended(res: Dictionary) -> void:
	LiveOps.track("police_call_end", {"reason": str(res.get("reason", "")), "violations": int(res.get("violations", 0))})
	_show_results(UiKit.t("Robbery call"), call_result_lines(res))


func _show_results(title: String, lines: Array[String]) -> void:
	_done = true
	controller.body = null
	objective.text = ""
	detail.text = ""
	var p := UiKit.page(title)
	p.root.name = "PoliceResults"
	_layer.add_child(p.root)
	(p.back as Button).pressed.connect(_leave)
	for line in lines:
		p.body.add_child(UiKit.label(line, 21, UiKit.TEXT))


## The academy's result card (also used by tests).
static func academy_result_lines(mistakes: int, seconds: float) -> Array[String]:
	var out: Array[String] = [UiKit.t("Academy passed. You can answer calls now.")]
	out.append(UiKit.t("Time: %d:%02d") % [int(seconds) / 60, int(seconds) % 60])
	out.append(UiKit.t("Clean: no mistakes.") if mistakes == 0 else UiKit.t("Mistakes: %d. On duty, each one is a violation on your record.") % mistakes)
	return out


## The call's result card (also used by tests). Practice calls pay nothing; duty and pay come with dispatch.
static func call_result_lines(res: Dictionary) -> Array[String]:
	var out: Array[String] = []
	match str(res.get("reason", "")):
		"booked": out.append(UiKit.t("Suspect booked. Good work, officer."))
		"escaped": out.append(UiKit.t("The suspect got away."))
		_: out.append(UiKit.t("The call ran out of time."))
	var s := int(res.get("seconds", 0))
	out.append(UiKit.t("Time: %d:%02d") % [s / 60, s % 60])
	var v := int(res.get("violations", 0))
	out.append(UiKit.t("By the book: no violations.") if v == 0 else UiKit.t("Violations on your record: %d") % v)
	out.append(UiKit.t("Practice call: duty, real calls and pay come with the dispatch radio."))
	return out


func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
