extends Node3D
## The heist, played (DR-055, D-1089): a target built from its layout at night, you and two bot crew mates, guards on
## their rounds, cameras blinking, the alarm, the police and the getaway car. Opened from the heist targets board.
## Offline it is a practice run on a practice layout (nothing is paid). Booked on a game server (heist_play, D-1091)
## the crew plays together on the city's layout and the take is paid from the server's report.

const RigScene := preload("res://game/camera/camera_rig.tscn")

## Set by the board before opening the scene.
static var target_next := ""          ## template id ("bank_vault", …); "" = any
static var seed_next := 0
static var plan_next := "quiet"       ## what the bot crew mates try: quiet | smart | loud
## Set by the board when a game server was booked and the connection is open: the city pays for the take.
static var online_next := false
var online := false
var client: HeistClientMatch
var _waiting: Label

var game: HeistMatch
var rules: HeistRules
var player: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var objective: Label
var detail: Label
var intel_label: Label
var hint: Label
var seen_bar: ProgressBar
var banner: Label
var _banner_t := 0.0
var _layer: CanvasLayer
var squad_voice: SquadVoice             ## FUT-009
var _weather: Weather
var practice := true
var hack_button: Button               ## DR-057: shown at a locked door's panel
var deck: HackScreen                  ## the hacker's deck while plugged in


## A practice layout of the asked target (the seed picks among its practice seeds).
static func practice_layout(target: String, seed_value: int) -> HeistLayout:
	return HeistLayout.practice_for(target, seed_value)


func _ready() -> void:
	if online_next:
		online_next = false
		online = true
		practice = false
		_start_online()
		return
	var seed_value := seed_next if seed_next > 0 else randi() % 1000000 + 1
	seed_next = 0
	var h := practice_layout(target_next, seed_value)
	game = HeistMatch.new()
	game.plan = plan_next
	add_child(game)
	if h == null or not game.setup(h, seed_value):
		push_error("HEIST: no practice layout")
		return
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
	controller.yaw = _face_in()
	add_child(controller)
	_build_ui()
	rules.announced.connect(_on_announced)
	rules.match_ended.connect(_on_ended)
	_weather = SceneFx.install(self, rig, player, game.bodies).weather
	_on_announced(UiKit.t("%s. Stay out of sight.") % target_name(h.template), "stage")
	LiveOps.track("heist_start", {"practice": practice, "target": h.template, "plan": plan_next})


# ---------------------------------------------------------------- online: the game server runs it (D-1091)

func _start_online() -> void:
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = HeistClientMatch.new()
	add_child(client)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = UiKit.label(UiKit.t("Waiting for your crew…"), 30, UiKit.TEXT)
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer.add_child(_waiting)
	client.rejected.connect(func(text: String) -> void: _waiting.text = text)
	client.lobby.connect(func(players: int, needed: int, starts_in: float) -> void:
		_waiting.text = UiKit.t("Waiting for your crew… %d of %d here (starts in %d s)") % [players, needed, int(starts_in)])
	client.joined.connect(_on_online_joined.bind(layer))
	client.announced.connect(func(text: String, kind: String) -> void:
		if hud:
			_on_announced(text, kind))
	client.results.connect(func(res: Dictionary) -> void:
		if rules:
			_on_ended(res))


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	rules = client.heist
	player = client.me
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # HeistClientMatch predicts and sends the commands
	controller.rig = rig
	controller.yaw = _face_in()
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	if client.squad_voice:   # FUT-009: squad voice with my crew (when switched on)
		squad_voice = SquadVoice.attach(self, _layer, client, func() -> Array: return client.bodies)
	_weather = SceneFx.install(self, rig, player, client.bodies).weather
	_on_announced(UiKit.t("%s. Stay out of sight.") % target_name(rules.layout.template), "stage")
	LiveOps.track("heist_start", {"practice": false, "target": rules.layout.template, "plan": "crew"})


func _building() -> HeistBuilding:
	return client.building if online else game.building


## Facing the street door the crew goes in by.
func _face_in() -> float:
	var e := _building().getaway_entry
	if e < 0:
		return 0.0
	var to := _building().room_center(e) - player.global_position
	return atan2(-to.x, -to.z)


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
	# The crew's scouting (D-1092, online): where the logged guards are and go next, the vault and its card.
	intel_label = UiKit.label("", 16, UiKit.MUTED)
	intel_label.name = "Intel"
	intel_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	intel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(intel_label)
	# The "being seen" meter: fills while a guard or a live camera has you, the alarm goes when it is full.
	seen_bar = ProgressBar.new()
	seen_bar.name = "SeenBar"
	seen_bar.max_value = HeistConfig.SPOT_S
	seen_bar.show_percentage = false
	seen_bar.custom_minimum_size = Vector2(260, 10)
	seen_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiKit.BAD
	seen_bar.add_theme_stylebox_override("fill", fill)
	box.add_child(seen_bar)
	hint = UiKit.label("", 21, UiKit.OK)
	hint.name = "Hint"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y -= 190
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(hint)
	hack_button = UiKit.button(UiKit.t("HACK"), 26, _on_hack_pressed)
	hack_button.name = "HackButton"
	hack_button.custom_minimum_size = Vector2(180, 72)
	hack_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hack_button.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hack_button.position.y -= 290
	hack_button.visible = false
	_layer.add_child(hack_button)
	if online:
		client.hack_view_changed.connect(_show_hack_view)
		client.hack_hint.connect(func(h: Dictionary) -> void:
			if deck:
				deck.show_hint(h))
	banner = UiKit.label("", 28, UiKit.TEXT)
	banner.autowrap_mode = TextServer.AUTOWRAP_OFF
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	banner.position.y = 130
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_layer.add_child(banner)


func _process(dt: float) -> void:
	if rules == null:
		return
	if _weather and rig:
		_weather.indoors = _building().is_indoors(rig.global_position)
	objective.text = objective_line(rules, player) if rules.running else ""
	detail.text = status_line(rules, player)
	intel_label.text = intel_line(rules.layout, client.intel, rules.time) if online and rules.running else ""
	seen_bar.visible = not rules.alarm and rules.running
	seen_bar.value = rules.spotted
	hint.text = hint_line(rules, player) if rules.running else ""
	var hk := rules.hack_target(player) if rules.running and deck == null else {}
	hack_button.visible = not hk.is_empty() and not hk.has("need_rank")
	if deck and not online:
		_show_hack_view(rules.hack_view(player))
	_banner_t -= dt
	if _banner_t <= 0.0:
		banner.text = ""


# ---------------------------------------------------------------- hacking a door panel (DR-057, D-1102)

func _on_hack_pressed() -> void:
	if online:
		client.send_hack("start")
		return
	if rules.start_hack(player) != "":
		_show_hack_view(rules.hack_view(player))


## Opens, feeds or closes the deck. An empty view means the hacker is no longer on a panel.
func _show_hack_view(v: Dictionary) -> void:
	if v.is_empty() or v.get("done", false) or v.get("alarm", false):
		if deck and not deck.has_meta("closing"):
			if not v.is_empty():
				deck.show_view(v)   # let the banner show for a moment
			deck.set_meta("closing", true)
			var d := deck
			get_tree().create_timer(1.2 if not v.is_empty() else 0.0).timeout.connect(func() -> void:
				if deck == d:
					deck = null
				d.queue_free())
		return
	if deck == null:
		deck = HackScreen.new()
		deck.name = "Deck"
		_layer.add_child(deck)
		deck.set_anchors_preset(Control.PRESET_FULL_RECT)
		deck.anchor_left = 0.36   # the left of the screen still shows the room: the hacker is exposed
		deck.offset_left = 0
		deck.move_requested.connect(func(m: Dictionary) -> void:
			if online:
				client.send_hack("move", m)
			else:
				rules.hack_move(player, m))
		deck.hint_requested.connect(func() -> void:
			if online:
				client.send_hack("hint")
			else:
				deck.show_hint(rules.hack_hint(player)))
		deck.closed.connect(func() -> void:
			if online:
				client.send_hack("stop")
			else:
				rules.stop_hack(player)
			_show_hack_view({}))
	if not deck.has_meta("closing"):
		deck.show_view(v)


## A room's name from the layout ("teller_hall" → "Teller hall").
static func room_name(h: HeistLayout, r: int) -> String:
	return h.rooms[r].replace("_", " ").capitalize() if r >= 0 and r < h.rooms.size() else "?"


## The scouting the crew brought (also used by tests): the vault and its card, then each logged guard's room now,
## his next room and how soon he moves.
static func intel_line(h: HeistLayout, intel: Dictionary, time: float) -> String:
	var lines: Array[String] = []
	var top: Array[String] = []
	if intel.get("blueprints", false):
		top.append(UiKit.t("Vault: %s") % room_name(h, h.vault_room))
	if (intel.get("keycards", []) as Array).has("vault") and h.keycard_vault >= 0:
		top.append(UiKit.t("Vault card: %s") % room_name(h, h.keycard_vault))
	if (intel.get("keycards", []) as Array).has("staff") and h.keycard_staff >= 0:
		top.append(UiKit.t("Staff card: %s") % room_name(h, h.keycard_staff))
	if not top.is_empty():
		lines.append(" · ".join(top))
	var rounds: Dictionary = intel.get("guards", {})
	var keys := rounds.keys()
	keys.sort()
	var step := int(time / HeistLayout.STEP_S)
	var left := int(ceil(HeistLayout.STEP_S - fmod(time, HeistLayout.STEP_S)))
	var gl: Array[String] = []
	for g in keys:
		var steps: Array = rounds[g]
		var now_r := int(steps[posmod(step, steps.size())])
		var next_r := int(steps[posmod(step + 1, steps.size())])
		if now_r == next_r:
			gl.append(UiKit.t("Guard %d: %s") % [int(g) + 1, room_name(h, now_r)])
		else:
			gl.append(UiKit.t("Guard %d: %s → %s in %d s") % [int(g) + 1, room_name(h, now_r), room_name(h, next_r), left])
	if not gl.is_empty():
		lines.append(" · ".join(gl))
	return "\n".join(lines)


static func target_name(id: String) -> String:
	match id:
		"bank_vault": return UiKit.t("The bank vault")
		"syndicate_warehouse": return UiKit.t("The Syndicate warehouse")
		"jewellery_exchange": return UiKit.t("The jewellery exchange")
		"cargo_ship": return UiKit.t("The cargo ship")
		"museum": return UiKit.t("The museum")
	return id.replace("_", " ").capitalize()


static func twist_name(id: String) -> String:
	match id:
		"extra_patrol": return UiKit.t("an extra guard")
		"camera_upgrade": return UiKit.t("a camera that never switches off")
		"sealed_exit": return UiKit.t("a sealed exit")
		"inside_person": return UiKit.t("an inside person")
		"power_flicker": return UiKit.t("flickering power")
		"reinforced_vault": return UiKit.t("a second lock on the vault")
	return id.replace("_", " ")


static func plan_name(id: String) -> String:
	match id:
		"smart": return UiKit.t("Smart: in uniform")
		"loud": return UiKit.t("Loud: force it")
	return UiKit.t("Quiet: never seen")


## The top line: what to do now (also used by tests).
static func objective_line(r: HeistRules, me: PlayerBody) -> String:
	if r.progress.has(me):
		var p: Dictionary = r.progress[me]
		return UiKit.t("Working… %d%%") % int(100.0 * p.s / maxf(0.01, float(p.need)))
	if r.carrying.has(me):
		return UiKit.t("Get the bag to the getaway car")
	if r.secured > 0:
		return UiKit.t("Back to the car: everyone out")
	if not r.building.is_open("vault"):
		if r.keys.vault:
			return UiKit.t("Take the vault card to the vault door")
		return UiKit.t("Find the vault keycard, hack its panel, or crack the vault door (loud)")
	return UiKit.t("Fill a bag at the safe")


## The second line: alarm or quiet, the police clock, keys, cameras, bags (also used by tests).
static func status_line(r: HeistRules, me: PlayerBody) -> String:
	var parts: Array[String] = []
	if not r.alarm:
		parts.append(UiKit.t("Quiet"))
	elif r.police_came:
		parts.append(UiKit.t("POLICE ARE HERE"))
	else:
		var left := r.police_left()
		parts.append(UiKit.t("ALARM · police in %d:%02d") % [int(left) / 60, int(left) % 60])
	parts.append(UiKit.t("Vault card: yes") if r.keys.vault else UiKit.t("Vault card: no"))
	if not r.layout.cameras.is_empty():
		parts.append(UiKit.t("Cameras: looped") if r.cams_off else UiKit.t("Cameras: live"))
	if r.disguised.has(me):
		parts.append(UiKit.t("Uniform on"))
	parts.append(UiKit.t("Bags in the car: %d") % r.secured)
	return " · ".join(parts)


## What holding USE does right here, if anything (also used by tests).
static func hint_line(r: HeistRules, me: PlayerBody) -> String:
	if not me.is_alive():
		return ""
	var t := r.use_target(me, r.building.room_at(me.global_position))
	if t.is_empty() or t.get("insider", false):
		return ""
	var line := UiKit.t("Hold USE: %s") % str(t.text)
	var hk := r.hack_target(me)
	if hk.has("need_rank"):
		line += " · " + UiKit.t("this panel needs hacker rank %d") % int(hk.need_rank)
	elif not hk.is_empty():
		line += " · " + UiKit.t("or tap HACK (quiet)")
	return line


func _on_announced(text: String, kind: String) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", UiKit.BAD if kind in ["alarm", "police", "fail"] else (UiKit.WARN if kind == "twist" else UiKit.TEXT))
	_banner_t = 4.0
	hud.feed(text)


func _on_ended(res: Dictionary) -> void:
	controller.body = null
	LiveOps.track("heist_end", {"reason": str(res.get("reason", "")), "path": str(res.get("path", "")), "bags": int(res.get("bags", 0)),
		"twists": (res.get("twists", []) as Array).size()})
	var p := UiKit.page(target_name(str(res.get("target", ""))))
	p.root.name = "HeistResults"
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
		"escaped": out.append(UiKit.t("Clean getaway.") if res.get("ok", false) else UiKit.t("You got out with nothing."))
		"down": out.append(UiKit.t("The crew went down."))
		"time": out.append(UiKit.t("Too slow: the job fell apart."))
		_: out.append(UiKit.t("You walked away from the job."))
	out.append(UiKit.t("Bags in the car: %d of %d") % [int(res.get("bags", 0)), int(res.get("bags_total", 0))])
	match str(res.get("path", "")):
		"quiet": out.append(UiKit.t("Ghost: no alarm, never seen.") if res.get("ok", false) else UiKit.t("No alarm."))
		"smart": out.append(UiKit.t("Smart job: in and out in uniform."))
		_: out.append(UiKit.t("Loud job: %s") % str(res.get("alarm_why", "")))
	var tw: Array = res.get("twists", [])
	if not tw.is_empty():
		out.append(UiKit.t("Surprises: %s") % ", ".join(tw.map(func(t) -> String: return twist_name(str(t)))))
	var s := int(res.get("seconds", 0))
	out.append(UiKit.t("Time: %d:%02d") % [s / 60, s % 60])
	if int(res.get("hacks", 0)) > 0:
		out.append(UiKit.t("Panels hacked: %d") % int(res.get("hacks", 0)))
	var ev := int(res.get("evidence", 0))
	if ev == 0 and res.get("ok", false):
		out.append(UiKit.t("Smooth: no evidence left behind."))
	elif ev > 0:
		out.append(UiKit.t("Evidence left for the police: %d") % ev)
	if was_practice:
		out.append(UiKit.t("Practice run: nothing is paid. Real heists are played on the city server with your crew."))
	elif res.get("ok", false):
		out.append(UiKit.t("The city pays your crew's take. Check your crew's bank."))
	return out
