extends Node3D
## LAST CALL — offline match against bots (Step 1.5; online play arrives with OPS-008).
## 6 duos (you + a partner bot, and five bot duos) insert at separate points of the Harbour District.
## Scavenge Cash and gear, avoid the power cuts, take a seat on an extraction before 4:00 AM.

const RigScene := preload("res://game/camera/camera_rig.tscn")
const QUICK_CHAT := LastCallConfig.QUICK_CHAT
const PING_TIME := 12.0

## Set before adding to the tree to play a specific match (tests, replays). 0 = random.
@export var match_seed := 0
@export var bot_difficulty_min := 0.3
@export var bot_difficulty_max := 0.5
## "last_call" or "clue_hunt" (SYS-M4). Set before adding to the tree; the menu sets mode_next.
@export var mode := "last_call"
static var mode_next := ""
## Case Files (SYS-M7): the cached case to play (CaseFileStore); set with mode_next = "case_file".
static var case_next: Dictionary = {}
var case_file: Dictionary = {}

## Set by the menu just before opening this scene for an online match (connection already open).
static var online_next := false
var keep_tuning := false   ## tests/integration/last_call_sim.gd --tuning (LC-014)
var online := false
var client: ClientMatch
var social_api = SocialApi.new()   ## tests pass a fake (SAF-002 mute)
var _mute_button: Button
var _report_button: Button
var _report_row: HBoxContainer         ## D-111: the report reasons, shown instead of the chat row
var chat_reported := false             ## I reported my partner this match (once per match)
var squad_voice: SquadVoice            ## FUT-009: in-match voice with my partner (when the server has it switched on)
const REPORT_REASONS := [["harassment", "Harassment"], ["sexual_content", "Sexual messages"], ["hate", "Hate"],
	["scam", "Scam or money"], ["underage", "May be under 18"], ["other", "Something else"]]
var _waiting: Label
var game: LastCallMatch
var map: HarbourMap
var rules: LastCallRules
var player: PlayerBody
var partner: PlayerBody
var bodies: Array[PlayerBody] = []
var brains: Array[BotBrain] = []
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var hud: CombatHud
var minimap: Minimap

var _layer: CanvasLayer
var _clock_label: Label
var _event_label: Label
var _clue_label: Label               ## Clue Hunt: what my duo carries
var _banner: Label
var _banner_timer := 0.0
var _dark: ColorRect
var _killer: PlayerBody              ## who eliminated me: spectated once my partner is out too (CBT-016)
var _leave_button: Button
var _settings: SettingsPanel
var _results: ResultsScreen
var _chat_row: HBoxContainer
var _pings: Array = []              ## {pos, until, node}
var partner_brain: BotBrain


func _ready() -> void:
	EventBus.back_requested.connect(_on_back)
	LiveOps.track("match_start", {"mode": "last_call" if online_next else ({"clue_hunt": "clue_hunt_bots", "case_file": "case_file"}
		.get(mode_next, "bot_practice"))})
	Settings.set_value("profile", "online_played" if online_next else "bot_match_done", true)   # ACC-007 first-match prompt
	if online_next:
		online_next = false
		online = true
		_start_online()
		return
	if match_seed == 0:
		match_seed = randi() % 1000000 + 1
	if mode_next != "":
		mode = mode_next
		mode_next = ""
	if mode == "case_file":
		case_file = case_next
		case_next = {}
		if not CaseFileStore.valid_case(case_file):
			mode = "clue_hunt"   # no case: play the stand-in clues instead of failing
	game = LastCallMatch.new()
	game.mode = mode
	if mode == "case_file":
		game.clue_drops = case_file.clues
	game.keep_tuning = keep_tuning
	game.bot_difficulty_min = bot_difficulty_min
	game.bot_difficulty_max = bot_difficulty_max
	add_child(game)
	game.setup(match_seed)
	map = game.map
	rules = game.rules
	bodies = game.bodies
	brains = game.brains
	player = game.seat_body(0)
	player.set_avatar(str(Settings.get_value("profile", "avatar")), true)   # my look (AVA-002)
	partner = game.seat_body(1)
	partner_brain = game.brain_of.get(partner)
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y
	add_child(controller)
	rules.announced.connect(_on_announced)
	rules.rescued.connect(func(who: PlayerBody, _by: PlayerBody) -> void:
		if who == player:
			rig.target = player
			controller.body = player)
	rules.match_ended.connect(_on_match_ended)
	_build_ui()
	SceneFx.install(self, rig, player, bodies)


# ---------------------------------------------------------------- online (Step 1.7)

func _start_online() -> void:
	_progress_before = {}
	_remember_progress()   # to show XP earned / level-up after the match
	BackendService.presence = "in_match"
	BackendService.send_presence()
	tree_exiting.connect(func() -> void:
		BackendService.presence = "online"
		BackendService.send_presence())
	client = ClientMatch.new()
	add_child(client)
	if social_api.signed_in():
		MuteList.refresh(social_api)   # SAF-002: mutes follow me into every match (not awaited: never delays joining)
	var layer := CanvasLayer.new()
	add_child(layer)
	_waiting = Label.new()
	_waiting.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_waiting.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting.add_theme_font_size_override("font_size", 30)
	_waiting.text = UiKit.t("Connecting to LAST CALL…")
	layer.add_child(_waiting)
	client.lobby.connect(func(players: int, needed: int, starts_in: float) -> void:
		_waiting.text = UiKit.t("%d / %d\nStarting in %d s") % [players, needed, ceili(starts_in)])
	client.rejected.connect(func(text: String) -> void: _waiting.text = text)
	client.joined.connect(_on_online_joined.bind(layer))
	client.announced.connect(_on_announced)
	client.results.connect(_on_match_ended)
	client.team_message.connect(_on_team_message)
	client.recap.connect(func(r: Dictionary) -> void: hud.show_recap(r))   # CBT-015
	client.rescued_seat.connect(func(seat: int) -> void:
		if seat == client.seat:
			rig.target = player)


func _on_online_joined(waiting_layer: CanvasLayer) -> void:
	waiting_layer.queue_free()
	map = client.map
	rules = client.rules
	bodies = client.bodies
	player = client.me
	partner = client.bodies[client.seat ^ 1]
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if Settings.get_value("controls", "camera_view") == "fpp" else CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.drive = false          # ClientMatch predicts and sends the commands
	controller.rig = rig
	add_child(controller)
	client.input_source = controller.build_command
	_build_ui()
	if client.squad_voice:
		start_squad_voice()
	client.hit_confirmed.connect(func(shot: Dictionary) -> void: hud._on_shot(shot))
	SceneFx.install(self, rig, player, bodies)


func _on_team_message(from: String, text: String, kind: String, pos: Vector3) -> void:
	if kind == "reported":   # D-111: only I see this
		hud.feed(UiKit.t("Report sent. Thank you."))
		return
	if kind == "refused":   # PHN-003: only I see this
		hud.feed(UiKit.t("Not sent: rude, contact details or money"))
		return
	if MuteList.hides(from, kind):
		return   # SAF-002: a muted player's chat is hidden; their pings still show (gameplay)
	if kind == "ping" and pos != Vector3.INF:
		_add_ping_marker(pos, false)
		hud.feed("%s pinged a spot" % from)
	else:
		hud.feed("%s: %s" % [from, text])


## Kept for tools/tests: the match's bot objective logic.
func _bot_objective(b: PlayerBody) -> Dictionary:
	return game.bot_objective(b) if game else {}


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	_dark = ColorRect.new()
	_dark.color = Color(0.0, 0.01, 0.04, 0.0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_dark)
	hud = CombatHud.new()
	_layer.add_child(hud)
	hud.attach(player, rig)
	hud.story(str({"clue_hunt": "clue_hunt", "case_file": "case_files"}.get(mode, "last_call")))
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	touch.view_pressed.connect(func() -> void:
		rig.toggle_view()
		Settings.set_value("controls", "camera_view", "fpp" if rig.view == CameraRig.View.FPP else "tpp"))
	touch.menu_pressed.connect(_to_menu)
	player.died.connect(func(by: Node) -> void:
		if by is PlayerBody and by != player:
			_killer = by
		if not online:   # online the game server sends the recap (it saw the hit)
			hud.show_recap(DeathRecap.of(player, by)))
	# Out of the match: leave whenever you like (the match and your result go on without you).
	_leave_button = Button.new()
	_leave_button.text = UiKit.t("Leave match")
	_leave_button.custom_minimum_size = Vector2(220, 64)
	_leave_button.add_theme_font_size_override("font_size", 22)
	_leave_button.anchor_left = 0.5
	_leave_button.anchor_right = 0.5
	_leave_button.anchor_top = 0.82
	_leave_button.anchor_bottom = 0.82
	_leave_button.offset_left = -110
	_leave_button.offset_right = 110
	_leave_button.visible = false
	_leave_button.pressed.connect(_to_menu)
	_layer.add_child(_leave_button)
	touch.button_pressed.connect(_on_touch_button)
	touch.set_button_visible("ping", true)
	touch.set_button_visible("chat", true)
	touch.set_button_visible("bag", true)   # CBT-014
	controller.extra_interact = _interact_label
	_build_chat_row()
	minimap = Minimap.new()
	minimap.rules = rules
	minimap.player = player
	minimap.map = map   # D-1324: the picture of the streets
	minimap.partner = partner
	minimap.position = Vector2(20, 112)
	_layer.add_child(minimap)
	_clock_label = _top_label(0.06, 30)
	_event_label = _top_label(0.17, 20)
	_banner = _top_label(0.29, 30)
	_clue_label = _top_label(0.22, 20)
	_clue_label.add_theme_color_override("font_color", Color("fff1c9"))
	for b in bodies:
		b.downed.connect(func(by: Node) -> void: hud.kill(by, _name(by), _name(b), true))
		b.died.connect(func(by: Node) -> void: hud.kill(by, _name(by) if by else "Bleed-out", _name(b), false))
	_start_rivals()
	_start_moments()


func _top_label(y: float, font_size: int) -> Label:
	var l := Label.new()
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.anchor_top = y
	l.anchor_bottom = y
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(l)
	return l


func _process(delta: float) -> void:
	if rules == null:
		return
	_clock_label.text = LastCallConfig.clock_text(rules.time)
	_event_label.text = _next_event_text()
	if rules is ClueHuntRules:
		var mine := player.carried_clues.size()
		var mate := partner.carried_clues.size() if partner else 0
		if online and client:   # phones don't simulate pickups: the server tells us (my duo only)
			mine = int(client.team_clues.get(client.seat, 0))
			mate = int(client.team_clues.get(client.seat ^ 1, 0))
		var twist := HideoutLife.twist(HideoutLife.life())   # DR-010 AC6: the life changes the wording, not the fight
		_clue_label.text = ("" if twist == "" else twist + "\n") + ClueHuntRules.hud_text(mine, mate, (rules as ClueHuntRules).revealed(player.team) if not online
			else rules.alerts.any(func(a: Dictionary) -> bool: return a.get("kind", "") == "clue" and int(a.get("holder", -1)) in [player.shooter_id, partner.shooter_id if partner else -1]))
	_banner_timer -= delta
	if _banner_timer <= 0.0:
		_banner.text = ""
	var dark := rules.is_dark(rig.target.global_position) if rig.target else false
	_dark.color.a = lerpf(_dark.color.a, 0.6 if dark else 0.0, clampf(delta * 3.0, 0.0, 1.0))
	if player.extracted:
		hud.center_message(UiKit.t("EXTRACTED — $%d carried out%s") % [player.inventory.cash, _spectating_text()])
	elif player.is_dead():
		hud.center_message(UiKit.t("ELIMINATED%s") % _spectating_text())
	elif dark and player.is_alive():
		hud.center_message("NO POWER · GET OUT")
	elif rules.extract_progress.has(player):
		hud.center_message(UiKit.t("Boarding… %.1f s") % (LastCallConfig.EXTRACT_HOLD - float(rules.extract_progress[player])))
	elif not rules.terminal_at(player).is_empty() and player.interact_held:
		var t: Dictionary = rules.terminal_at(player)
		hud.center_message(UiKit.t("Vault key… %.1f / %.0f s%s") % [t.progress, LastCallConfig.VAULT_HOLD,
			"" if t.progress > 0.0 else "\nYour partner must hold the other terminal"])
	elif rules.payphone_progress.has(player):
		hud.center_message(UiKit.t("Calling %s back… %.1f s") % [player.carried_tags[0].display_name if not player.carried_tags.is_empty() else "",
			LastCallConfig.PAYPHONE_HOLD - float(rules.payphone_progress[player])])
	else:
		hud.center_message("")
	if player.is_out():
		var watch := LastCallRules.spectate_target(player, partner, _killer, rig.target)
		if watch and watch != rig.target:
			rig.target = watch
	if _leave_button:
		_leave_button.visible = player.is_out() and _results == null
	var now := rules.time
	for pg in _pings.filter(func(p: Dictionary) -> bool: return p.until <= now):
		(pg.node as Node).queue_free()
	_pings = _pings.filter(func(p: Dictionary) -> bool: return p.until > now)
	minimap.pings = _pings
	var marks: Array = _pings.map(func(p: Dictionary) -> Array: return [p.pos, Color(1, 0.78, 0.35)])
	if partner and is_instance_valid(partner):
		marks.append([partner.global_position, Color("3de0ff")])
	hud.compass_marks = marks   # D-1316
	hud.team = [partner] if partner and is_instance_valid(partner) else []   # D-1329


func _spectating_text() -> String:
	if rig.target == partner and rig.target != player:
		return "\nSpectating your partner"
	if rig.target and rig.target == _killer:
		return "\nSpectating %s" % _killer.display_name
	return ""


func _next_event_text() -> String:
	var parts := []
	for e in rules.extraction_status():
		if e.open:
			parts.append("%s OPEN %s · %d seats" % [e.name, _mmss(e.closes_in), e.seats])
			break
		if e.opens_in < 120.0:
			parts.append("%s in %s" % [e.name, _mmss(e.opens_in)])
			break
	var cut := rules.next_cut()
	if not cut.is_empty() and cut.seconds <= LastCallConfig.POWER_CUT_WARNING:
		parts.append("Power cut: %s %s" % [HarbourMap.SECTOR_NAMES[cut.sector], _mmss(cut.seconds)])
	return "   ·   ".join(parts)


func _mmss(seconds: float) -> String:
	var s := maxi(ceili(seconds), 0)
	return "%d:%02d" % [s / 60, s % 60]


const NEWS_ICONS := {"warning": "eye", "cut": "dark", "extract_open": "boat", "extract_close": "clock", "extracted": "boat"}


func _on_announced(text: String, kind: String) -> void:
	hud.feed(text, NEWS_ICONS.get(kind, ""))
	if kind in ["warning", "cut", "extract_open"]:
		_banner.text = text
		_banner.add_theme_color_override("font_color", Color("7dff9a") if kind == "extract_open" else Color("ffb03d"))
		_banner_timer = 4.0


func _on_match_ended(results: Dictionary) -> void:
	LiveOps.track("match_end", {"mode": "last_call" if online else "bot_practice",
		"extracted": is_instance_valid(player) and player.extracted})
	touch.enabled = false
	touch.release_all()
	controller.body = null
	_results = ResultsScreen.new()
	_results.show_people = online and BackendService.status == BackendService.Status.CONNECTED
	# SP-006: a match on the phone (vs bots, offline) gives nothing. A Case File's reward comes from the accusation
	# on the server (SP-005 caps), not from the match, so its screen keeps its own wording.
	_results.practice = not online and mode != "case_file"
	_layer.add_child(_results)
	if mode == "case_file":
		_save_case_clues(results)
	if rivals:
		results["rival_line"] = rivals.result_line(_rival_lost, _rivals_settled)
	for row: Dictionary in results.get("teams", []):   # L-526: this match against your last one
		for m: Dictionary in row.members:
			if m.name == "You":
				var record := OwnRecord.open(own_record_path)
				var kind := OwnRecord.kind_of(mode, online)
				_results.against_yourself = record.add(kind, m)
				var cases := [] if mode == "case_file" else CaseFileStore.new().entries()   # its own screen says so already
				results["open_thread"] = OpenThread.pick(cases, rivals, _rivals_settled + [_rival_lost], record.kinds[kind])
	if moment:
		moment.close()
		_results.show_moment = moment.has_clip()
		_results.moment_requested.connect(_watch_moment)
	_results.show_results(results, "You")
	if online:
		_show_match_progress()
	_results.people_requested.connect(func() -> void:
		var people := AfterMatchScreen.new()
		people.match_id = client.match_id()
		_layer.add_child(people)
		people.closed.connect(people.queue_free)
		people.party_formed.connect(_to_menu))
	_results.afterparty_requested.connect(func() -> void:
		var room := AfterpartyScreen.new()
		room.match_id = client.match_id()
		room.mode = mode if mode != "" else "last_call"
		_layer.add_child(room)
		room.closed.connect(room.queue_free)
		room.rematch_requested.connect(_to_menu))   # CON-003: the lobby queues the rematch at once
	_results.play_again.connect(func() -> void:
		if online:
			_to_menu()
		else:
			mode_next = mode   # same mode again (Clue Hunt stays Clue Hunt; a Case File replays the same case)
			if mode == "case_file":
				case_next = case_file
			get_tree().reload_current_scene.call_deferred())
	_results.back_to_menu.connect(_to_menu)


## Case Files: the clues my duo got out with go to the phone's cache, then to Nakama when online (SYS-M7 AC6).
func _save_case_clues(results: Dictionary) -> void:
	var mine := []
	for e in results.get("clue_events", []):
		if int(e.get("team", -1)) == player.team:
			mine.append(str(e.clue_id))
	results["case_file_found"] = mine.size()
	var store := CaseFileStore.new()
	store.add_secured(str(case_file.case_id), mine)
	if BackendService.status == BackendService.Status.CONNECTED:
		store.sync(str(case_file.case_id), SocialApi.new())


var moment: BestMoment = null         ## L-522: only in matches against bots on this phone


func _start_moments() -> void:
	if online:
		return
	moment = BestMoment.new()
	add_child(moment)
	moment.watch(player, bodies)
	moment.finished.connect(func() -> void: _layer.visible = true)


func _watch_moment() -> void:
	_layer.visible = false
	moment.play()


var rivals: Rivals = null            ## D-1570: only in matches against bots on this phone
var own_record_path := OwnRecord.PATH
var _rival_lost := ""
var _rivals_settled: Array = []


## Bots who beat you are remembered; tonight's rival is announced as the match starts.
func _start_rivals() -> void:
	if online or DisplayServer.get_name() == "headless" and rivals == null:
		return
	if rivals == null:
		rivals = Rivals.open()
	rivals.start_match()
	var here := rivals.in_match(bodies.map(func(b: PlayerBody) -> String: return b.display_name))
	if here != "":
		hud.feed(rivals.briefing(here))
		hud.toast(rivals.briefing(here), 5.0)
	player.died.connect(func(by: Node) -> void:
		var recap := DeathRecap.of(player, by)
		var place: String = HarbourMap.SECTOR_NAMES.get(HarbourMap.sector_at(player.global_position), "")
		if rivals.lost_to(str(recap.killer), place, str(recap.weapon)):
			_rival_lost = Rivals.bot_name(str(recap.killer)))
	for b in bodies:
		if b == player:
			continue
		b.died.connect(func(by: Node) -> void:
			var from: Variant = b.last_hit.get("from")   # finished by you, or bled out after you knocked them down
			if (by == player or (by == null and is_instance_valid(from) and from == player)) and rivals.beat(b.display_name):
				_rivals_settled.append(Rivals.bot_name(b.display_name))
				hud.toast(UiKit.t("Score settled with %s.") % Rivals.bot_name(b.display_name), 4.0))


var _progress_before := {}


func _remember_progress() -> void:
	var r: Dictionary = await SocialApi.new().progress_get()
	if r.ok:
		_progress_before = r.data


## After an online match: wait for the server to count it, then show the XP earned and any level-up.
func _show_match_progress() -> void:
	if _progress_before.is_empty():
		return
	var api := SocialApi.new()
	for attempt in 8:
		await get_tree().create_timer(2.0).timeout
		if not is_inside_tree() or _results == null:
			return
		var r: Dictionary = await api.progress_get()
		if r.ok and int(r.data.get("matches", 0)) > int(_progress_before.get("matches", 0)):
			_results.show_progress(ResultsScreen.progress_text(_progress_before, r.data))
			return


func _name(n: Node) -> String:
	return (n as PlayerBody).display_name if n is PlayerBody else "?"


func _to_menu() -> void:
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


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


# ---------------------------------------------------------------- team interaction (LC-005, LC-009, LC-013)

func _on_touch_button(id: String) -> void:
	if id == "settings":
		_open_settings()
	elif id == "ping":
		_ping_at_crosshair()
	elif id == "chat":
		_chat_row.visible = not _chat_row.visible
		_update_mute_button()
	elif id == "bag":
		open_inventory()


## CBT-014: the inventory over the match (the match keeps running). Drops go out with the next command.
func open_inventory() -> InventoryPanel:
	var panel := InventoryPanel.new()
	panel.body = player
	panel.drop_requested.connect(func(item_id: String) -> void: controller.request_drop(item_id))
	panel.closed.connect(func() -> void:
		panel.queue_free()
		touch.enabled = true)
	touch.enabled = false
	_layer.add_child(panel)
	return panel


## Label for the Interact button when standing at a vault terminal or a payphone (with a tag).
func _interact_label() -> String:
	if rules == null:
		return ""
	if not rules.terminal_at(player).is_empty():
		return "VAULT\nKEY"
	if not player.carried_tags.is_empty() and not rules.payphone_used.has(player.team):
		for p in map.payphones:
			if player.global_position.distance_to(p) <= LastCallConfig.PAYPHONE_RANGE:
				return "CALL\n" + player.carried_tags[0].display_name.get_slice(" ", 0)
	return ""


## Marks what the crosshair points at, for your partner (and the minimap).
func _ping_at_crosshair() -> void:
	var cam := rig.camera
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * 300.0
	var q := PhysicsRayQueryParameters3D.create(from, to, ShotResolver.WORLD_MASK | ShotResolver.HITBOX_MASK, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var pos: Vector3 = hit.position if not hit.is_empty() else to
	var enemy := not hit.is_empty() and hit.collider is Hitbox and (hit.collider as Hitbox).target is PlayerBody \
		and ((hit.collider as Hitbox).target as PlayerBody).team != player.team
	_add_ping_marker(pos, enemy)
	hud.feed("You pinged %s" % ("an enemy" if enemy else "a spot"))
	if online:
		NetService.send_event_to_server({"type": "ping", "pos": pos, "enemy": enemy})
		return
	if partner_brain and not partner.is_out():
		if not enemy:
			partner_brain.order_move(pos)
		_partner_says("On it!")


func _add_ping_marker(pos: Vector3, enemy: bool) -> void:
	var marker := Label3D.new()
	marker.text = UiKit.t("▼ ENEMY") if enemy else "▼ PING"
	marker.modulate = ColourMode.get_color("enemy") if enemy else ColourMode.get_color("ally")
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.font_size = 64
	marker.pixel_size = 0.01
	add_child(marker)
	marker.global_position = pos + Vector3(0, 1.2, 0)
	_pings.append({"pos": pos, "until": rules.time + PING_TIME, "node": marker})


func _build_chat_row() -> void:
	_chat_row = HBoxContainer.new()
	_chat_row.anchor_left = 0.5
	_chat_row.anchor_right = 0.5
	_chat_row.anchor_top = 0.40
	_chat_row.anchor_bottom = 0.40
	_chat_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_chat_row.add_theme_constant_override("separation", 10)
	for phrase in QUICK_CHAT:
		var b := Button.new()
		b.text = phrase
		b.custom_minimum_size = Vector2(170, 64)
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void: _quick_chat(phrase))
		_chat_row.add_child(b)
	if online and client and client.team_chat:   # PHN-003: free team chat when the owner has switched it on
		var say := LineEdit.new()
		say.name = "TeamSay"
		say.max_length = ServerMatch.TEAM_TEXT_MAX
		say.placeholder_text = UiKit.t("Message your partner")
		say.custom_minimum_size = Vector2(320, 64)
		say.add_theme_font_size_override("font_size", 20)
		say.text_submitted.connect(func(t: String) -> void: send_team_text(say, t))
		_chat_row.add_child(say)
	if online:   # SAF-002: per-player mute in the match (only a human partner can chat to you)
		_mute_button = Button.new()
		_mute_button.custom_minimum_size = Vector2(170, 64)
		_mute_button.add_theme_font_size_override("font_size", 20)
		_mute_button.pressed.connect(func() -> void: await toggle_partner_mute())
		_chat_row.add_child(_mute_button)
		_update_mute_button()
	if online and client and (client.team_chat or client.squad_voice):   # D-111 / FUT-009 AC4: chat or voice → a report button
		_report_button = Button.new()
		_report_button.name = "ReportChat"
		_report_button.custom_minimum_size = Vector2(170, 64)
		_report_button.add_theme_font_size_override("font_size", 20)
		_report_button.pressed.connect(open_chat_report)
		_chat_row.add_child(_report_button)
		_build_report_row()
		_update_mute_button()
	_chat_row.visible = false
	_layer.add_child(_chat_row)


## PHN-003: free text to my partner; the game server checks it (D-111) before it goes anywhere.
func send_team_text(field: LineEdit, text: String) -> void:
	var t := text.strip_edges()
	if t == "":
		return
	NetService.send_event_to_server({"type": "say", "text": t.left(ServerMatch.TEAM_TEXT_MAX)})
	hud.feed(UiKit.t("You: %s") % t.left(ServerMatch.TEAM_TEXT_MAX))
	field.text = ""
	_chat_row.visible = false


func _build_report_row() -> void:
	_report_row = HBoxContainer.new()
	_report_row.name = "ReportReasons"
	_report_row.anchor_left = 0.5
	_report_row.anchor_right = 0.5
	_report_row.anchor_top = 0.40
	_report_row.anchor_bottom = 0.40
	_report_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_report_row.add_theme_constant_override("separation", 8)
	for r in REPORT_REASONS:
		var b := Button.new()
		b.name = "Reason_" + str(r[0])
		b.text = UiKit.t(str(r[1]))
		b.custom_minimum_size = Vector2(150, 64)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(func() -> void: send_chat_report(str(r[0])))
		_report_row.add_child(b)
	var cancel := Button.new()
	cancel.text = UiKit.t("Cancel")
	cancel.custom_minimum_size = Vector2(120, 64)
	cancel.add_theme_font_size_override("font_size", 18)
	cancel.pressed.connect(func() -> void: _report_row.visible = false)
	_report_row.add_child(cancel)
	_report_row.visible = false
	_layer.add_child(_report_row)


## D-111: pick a reason for reporting my partner's chat.
func open_chat_report() -> void:
	_chat_row.visible = false
	if _report_row and not chat_reported:
		_report_row.visible = true


## D-111: the game server attaches what my partner sent me and who we both are; I only send the reason.
func send_chat_report(category: String) -> void:
	if chat_reported:
		return
	chat_reported = true
	_report_row.visible = false
	NetService.send_event_to_server({"type": "report_chat", "category": category})
	_update_mute_button()


## FUT-009: squad voice — the mic button (hold to talk, or open mic in Settings) and who is speaking.
func start_squad_voice(test_mode := false) -> void:
	if squad_voice == null:
		squad_voice = SquadVoice.attach(self, _layer, client, func() -> Array: return bodies, test_mode)


func _partner_name() -> String:
	return partner.display_name if partner != null else ""


func _update_mute_button() -> void:
	if _mute_button:
		var n := _partner_name()
		_mute_button.text = (UiKit.t("Unmute %s") if MuteList.has_name(n) else UiKit.t("Mute %s")) % n
		_mute_button.visible = n != ""
	if _report_button:
		_report_button.text = UiKit.t("Report %s") % _partner_name()
		_report_button.visible = _partner_name() != "" and not chat_reported


## SAF-002: hides the partner's quick chat at once; kept for later matches when the server confirms.
## They are never told. Their pings still show.
func toggle_partner_mute() -> void:
	var n := _partner_name()
	if n == "":
		return
	var on := not MuteList.has_name(n)
	_chat_row.visible = false
	hud.feed(UiKit.t("Muted %s. They aren't told.") % n if on else UiKit.t("Unmuted %s.") % n)
	await MuteList.set_muted_name(social_api, n, on)
	_update_mute_button()


## Quick chat (LC-013). Team-only; your partner bot answers and acts on "Go extract!".
func _quick_chat(phrase: String) -> void:
	_chat_row.visible = false
	hud.feed("You: %s" % phrase)
	if online:
		if phrase == "Enemy here!":
			_ping_at_crosshair()
		else:
			NetService.send_event_to_server({"type": "chat", "text": phrase})
		return
	if partner == null or partner.is_out() or partner_brain == null:
		return
	match phrase:
		"Go extract!":
			var best := Vector3.INF
			for e in rules.extraction_status():
				if e.seats > 0 and (e.open or e.opens_in < 60.0) and player.global_position.distance_to(e.pos) < player.global_position.distance_to(best):
					best = e.pos
			if best != Vector3.INF:
				partner_brain.order_move(best, 90.0)
				_partner_says("Heading to extraction!")
			else:
				_partner_says("Nothing open yet.")
		"Enemy here!":
			_ping_at_crosshair()
		"Need meds":
			_partner_says("Hold on, coming to you." if partner.inventory.med_count("bandage") > 0 else "I'm out of meds.")
			partner_brain.order_move(player.global_position, 15.0)
		_:
			_partner_says("Copy.")


func _partner_says(text: String) -> void:
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if hud:
			hud.feed("%s: %s" % [partner.display_name.get_slice(" ", 0), text]))
