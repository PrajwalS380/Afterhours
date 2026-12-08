extends Node3D
## Police, played (DR-058, D-1095, D-1097). Three modes from the phone's Police screen:
##   "academy" — the training night: taser, cuffs, booking and the hands-up rule, one action each (AC2)
##   "call"    — a practice robbery call on Glass Towers with a bot partner: chase, stop, cuff and book the suspect
##   "scene"   — work a crime scene: photograph and bag each item, gloves on, don't run over it (AC6, AC7). From the
##               radio it is the city's scene and the bagged items go to the case file; otherwise a practice scene.
## The HUD shows what to do now, the dispatch line (where the suspect is, how far to the van), the cuffing progress and
## a red banner for a violation. A CUFF button appears next to someone who can be cuffed. A result card ends it.

const RigScene := preload("res://game/camera/camera_rig.tscn")

static var mode_next := "academy"
## Set by the Police page before opening a city scene ("scene" mode); empty = a practice scene.
static var scene_items_next: Array = []
static var scene_token_next := ""
static var scene_world_next := ""
## Set by the Police page once a radio call's game server is connected (D-1099): the call is played there.
static var online_next := false
var online := false
var client: PoliceClientMatch
var _waiting: Label

var mode := "academy"
var academy: PoliceAcademy
var game: PoliceCallMatch
var crime: CrimeScene
var scene_token := ""
var scene_world := ""
var api = SocialApi.new()
var gloves_button: Button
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
	if online_next and mode == "call":
		online_next = false
		online = true
		_start_online()
		return
	online_next = false
	var bodies: Array
	var face := 0.0
	if mode == "scene":
		crime = CrimeScene.new()
		add_child(crime)
		scene_token = scene_token_next
		scene_world = scene_world_next
		var list: Array = scene_items_next
		scene_items_next = []
		scene_token_next = ""
		scene_world_next = ""
		crime.setup(CrimeScene.place(list, hash(scene_token)) if scene_token != "" and not list.is_empty() else CrimeScene.practice_items(randi() % 100000 + 1))
		player = crime.officer
		bodies = [player]
		face = CrimeScene.START_YAW
		var r := crime.rules
		r.photographed.connect(func(_id: String) -> void: _say(UiKit.t("Photo taken."), UiKit.OK))
		r.bagged.connect(func(_id: String, c: float) -> void:
			_say(UiKit.t("Bagged and tagged.") if c >= 0.99 else UiKit.t("Bagged, but it lost %d%% of its value.") % int(round((1.0 - c) * 100.0)), UiKit.OK if c >= 0.99 else UiKit.WARN))
		r.contaminated.connect(func(_id: String, why: String) -> void:
			if why == "trampled":
				_say(UiKit.t("You ran over evidence. Walk inside the tape."), UiKit.BAD))
		r.finished.connect(_finish_scene)
	elif mode == "call":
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
	if rules:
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
	if crime:
		controller.extra_interact = func() -> String:
			return UiKit.t("BAG") if not crime.rules.nearest(player.global_position, CrimeSceneRules.BAG_RANGE).is_empty() else ""
	else:
		controller.extra_interact = func() -> String: return UiKit.t("CUFF") if rules.suspect_in_reach(player) else ""
	add_child(controller)
	_build_ui()
	_weather = SceneFx.install(self, rig, player, bodies).weather
	if mode == "academy":
		_say(UiKit.t("Police academy: one lesson for each tool."), UiKit.TEXT)
	elif crime:
		_say(UiKit.t("Crime scene. Gloves on, photograph, then bag."), UiKit.TEXT)
	else:
		_say(UiKit.t("On patrol. Wait for the radio."), UiKit.TEXT)
	LiveOps.track("police_open", {"mode": mode})


# ---------------------------------------------------------------- online: the game server runs the call (D-1099)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = PoliceClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Answering the call…"), 30, UiKit.TEXT)
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_waiting)
	client.rejected.connect(func(text: String) -> void: _waiting.text = text)
	client.joined.connect(_on_online_joined.bind(layer))
	client.announced.connect(func(text: String, kind: String) -> void:
		if hud:
			_say(text, UiKit.BAD if kind == "fail" else (UiKit.WARN if kind == "dispatch" else UiKit.OK)))
	client.results.connect(func(res: Dictionary) -> void:
		if hud and not _done:
			_on_call_ended(res))


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # PoliceClientMatch predicts and sends the commands
	controller.rig = rig
	controller.yaw = 0.0
	controller.extra_interact = func() -> String:
		var s := client.suspect
		return UiKit.t("CUFF") if s and s.can_be_cuffed() and s.global_position.distance_to(player.global_position) <= PoliceRules.CUFF_RANGE else ""
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	_say(UiKit.t("On the radio call. Find the suspect."), UiKit.TEXT)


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
	if crime:
		var side := VBoxContainer.new()
		side.position = Vector2(24, 112)   # under MENU / SET, clear of the fire and aim buttons
		side.add_theme_constant_override("separation", 10)
		_layer.add_child(side)
		gloves_button = UiKit.button(gloves_text(false), 18, func() -> void:
			crime.rules.set_gloves(not crime.rules.gloves)
			gloves_button.text = gloves_text(crime.rules.gloves))
		gloves_button.name = "Gloves"
		gloves_button.custom_minimum_size = Vector2(220, 60)
		side.add_child(gloves_button)
		var leave := UiKit.button(UiKit.t("Leave the scene"), 16, _finish_scene)
		leave.name = "LeaveScene"
		leave.custom_minimum_size = Vector2(220, 52)
		side.add_child(leave)


func _process(dt: float) -> void:
	if objective == null or _done:
		return
	if _weather and rig:
		var m: GlassTowersMap = client.glass if client else (game.map if game else (crime.map if crime else academy.map))
		_weather.indoors = m.is_indoors(rig.global_position)
	if client:
		objective.text = call_objective(client, player)
		detail.text = call_detail(client, player)
	elif crime:
		objective.text = scene_objective(crime.rules)
		detail.text = scene_detail(crime.rules)
	elif game:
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


static func gloves_text(on: bool) -> String:
	return UiKit.t("GLOVES: ON") if on else UiKit.t("GLOVES: OFF")


## The crime scene's objective line (also used by tests).
static func scene_objective(r: CrimeSceneRules) -> String:
	return UiKit.t("Photograph and bag the evidence: %d of %d") % [r.bagged_count(), r.items.size()]


## The crime scene's detail line: gloves, the action in progress, the nearest item (also used by tests).
static func scene_detail(r: CrimeSceneRules) -> String:
	var parts: Array[String] = []
	if not r.gloves:
		parts.append(UiKit.t("Put your gloves on"))
	if not r.progress.is_empty():
		var it := r.item(str(r.progress.id))
		var need := CrimeSceneRules.PHOTO_S if r.progress.kind == "photo" else float(CrimeSceneRules.BAG_S.get(it.get("type", ""), 2.0))
		var pct := int(100.0 * float(r.progress.s) / need)
		parts.append((UiKit.t("Photo %d%%") if r.progress.kind == "photo" else UiKit.t("Bagging %d%%")) % pct)
	elif r.officer:
		var near := r.nearest(r.officer.global_position, 30.0)
		if not near.is_empty():
			parts.append(UiKit.t("Next: %s, %d m") % [evidence_name(str(near.type)), int(CrimeSceneRules._flat(r.officer.global_position, near.pos))]
				+ ("" if near.photo else " · " + UiKit.t("aim to photograph it")))
	return " · ".join(parts)


static func evidence_name(kind: String) -> String:
	match kind:
		"casing": return UiKit.t("a bullet casing")
		"print": return UiKit.t("a fingerprint")
		"camera": return UiKit.t("a camera with footage")
		"dropped_item": return UiKit.t("dropped gear")
	return UiKit.t("an item")


## The call's objective line (also used by tests).
static func call_objective(g, me: PlayerBody) -> String:
	if g.call.is_empty():
		return UiKit.t("On patrol")
	if g.suspect.cuffed:
		return UiKit.t("Walk the suspect to the van") if g.suspect.escort == me else UiKit.t("Your partner is taking the suspect to the van")
	if g.suspect.can_be_cuffed():
		return UiKit.t("Cuff the suspect: hold USE next to them")
	return UiKit.t("Stop the suspect: taser or make them give up")


## The dispatch line: where the suspect is from you, or how far the van is, and the time (also used by tests).
static func call_detail(g, me: PlayerBody) -> String:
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
	var p: Dictionary = g.police.progress.get(me, {})
	if not p.is_empty():
		parts.append(UiKit.t("Cuffing %d%%") % int(100.0 * float(p.s) / PoliceRules.CUFF_S))
	var left := maxf(0.0, PoliceCallMatch.MAX_TIME - float(g.time))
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
	_show_results(UiKit.t("Robbery call"), call_result_lines(res, online))


func _finish_scene() -> void:
	if _done:
		return
	_done = true   # one report, even if "Leave the scene" and the last bag land together
	var r := crime.rules
	var report := r.report()
	LiveOps.track("crime_scene_end", {"bagged": report.size(), "items": r.items.size(), "online": scene_token != ""})
	var sent := {}
	if scene_token != "" and not report.is_empty():
		var res: Dictionary = await api.crime_scene_bag(scene_world, scene_token, report)
		if not is_inside_tree():
			return
		sent = res.data if res.ok and res.data is Dictionary else {"error": str(res.get("error", ""))}
	_done = false
	_show_results(UiKit.t("Crime scene"), scene_result_lines(r, scene_token != "", sent))


## The scene's result card (also used by tests).
static func scene_result_lines(r: CrimeSceneRules, online: bool, sent: Dictionary) -> Array[String]:
	var out: Array[String] = [UiKit.t("Evidence bagged: %d of %d") % [r.bagged_count(), r.items.size()]]
	var bagged := r.items.filter(func(it: Dictionary) -> bool: return it.bagged)
	if not bagged.is_empty():
		var total := 0.0
		for it in bagged:
			total += CrimeSceneRules.care(it)
		out.append(UiKit.t("Handled with care: %d%%") % int(round(100.0 * total / bagged.size())))
	var counts := {"no_gloves": 0, "no_photo": 0, "trampled": 0}
	for it in r.items:
		for why in it.marks:
			counts[why] = int(counts.get(why, 0)) + 1
	if counts.no_gloves > 0:
		out.append(UiKit.t("Bagged without gloves: %d") % counts.no_gloves)
	if counts.no_photo > 0:
		out.append(UiKit.t("Bagged without a photo: %d") % counts.no_photo)
	if counts.trampled > 0:
		out.append(UiKit.t("Run over before bagging: %d") % counts.trampled)
	if not online:
		out.append(UiKit.t("Practice scene: nothing goes to a case file."))
	elif sent.has("error"):
		out.append(UiKit.t("The case file couldn't be updated: %s") % str(sent.error))
	else:
		out.append(UiKit.t("Sent to the case file: %d items.") % int(sent.get("filed", 0)))
	return out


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
static func call_result_lines(res: Dictionary, played_online := false) -> Array[String]:
	var out: Array[String] = []
	match str(res.get("reason", "")):
		"booked": out.append(UiKit.t("Suspect booked. Good work, officer."))
		"escaped": out.append(UiKit.t("The suspect got away."))
		_: out.append(UiKit.t("The call ran out of time."))
	var s := int(res.get("seconds", 0))
	out.append(UiKit.t("Time: %d:%02d") % [s / 60, s % 60])
	var v := int(res.get("violations", 0))
	out.append(UiKit.t("By the book: no violations.") if v == 0 else UiKit.t("Violations on your record: %d") % v)
	if played_online:
		out.append(UiKit.t("The city counts your patrol once the server reports it. Violations go on your record."))
	else:
		out.append(UiKit.t("Practice call: answer calls from the dispatch radio to earn patrol XP."))
	return out


func _leave() -> void:
	if online:
		NetService.disconnect_from_server()
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")
