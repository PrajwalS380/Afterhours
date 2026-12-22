class_name HubScene
extends Node3D
## The Night Market hub (HUB-003, D-1069): walk around between matches and see other players. Up to 30 people
## per instance (AC1). Emotes and fixed quick lines show over people's heads, in your language (AC2). "Hide from
## approaches" (AC3, kept in settings) means nobody can wave at you or open your card. Personal space is always on
## (AC4, HUB-004): you can't walk into anyone and they can't walk into you. Block and Report are one tap away on
## the person in front of you and in the People list; someone you block disappears for both of you at once.
## You move with the usual controls (PlayerBody.apply_command, T-19); the game server checks every position.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const BOOT := "res://game/scenes/boot/boot.tscn"
const DevConnect := preload("res://game/core/dev_connect.gd")
const SEND_EVERY := 0.1                  ## position 10 times a second
const NEAR_M := 3.5                      ## the person in front of you within this gets the prompt
const BUBBLE_S := 4.5
const HIDE_BUTTONS := ["fire", "fire_left", "ads", "reload", "swap", "prone", "bandage", "medkit", "frag", "smoke", "flash"]

var api = SocialApi.new()
var leave_to := BOOT                     ## tests set "" (stay)
var send_every := SEND_EVERY             ## tests set 0 and drive it themselves
var auto_connect := true                 ## tests set false (no network)
## How messages go to the server (tests replace these): event(Dictionary) and packet(peer, bytes).
var send_event: Callable = NetService.send_event_to_server
var send_packet: Callable = NetService.send_packet
var player: PlayerBody
var traffic: Traffic                     ## cars passing beyond the north arch (SYS-W11)
var train: Train                         ## the local train on the line above that street (SYS-W11)
var ride: TrainRide                      ## SYS-W11 (D-1185): the train ride while it plays
var station_clock: Callable              ## () → seconds; empty = the shared clock (tests set it)
var _station_card: PanelContainer
var _station_text: Label
var _station_btn: Button
var _station_left := 0.0
var drift: DriftLook                     ## the Drift, when it happens (SYS-C1)
var crowd: Crowd                         ## ambient shoppers (SYS-W11); null on servers and in headless tests
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var my_id := -1
var roster := {}                         ## id → {name, avatar, user_id, hidden}
var others := {}                         ## id → PlayerBody (puppets)
var targets := {}                        ## id → {pos, yaw, flags, emote, line}
var hidden := false                      ## AC3: hide from approaches
var near_id := -1                        ## the person the prompt is about
var sent := 0                            ## position packets sent (tests)
var snapshots := 0                       ## snapshots received (tests)
var _since_send := 0.0
var _layer: CanvasLayer
var _count: Label
var _toast: Label
var _toast_left := 0.0
var _prompt: HBoxContainer
var _prompt_name: Label
var _sheet: Control                      ## the open emote / line / people sheet
var _status: Label
var _left := false
var _rejoining := false


func _ready() -> void:
	HubDistrict.build(self)
	if DataMeter.low_data() and send_every == SEND_EVERY:
		send_every = SEND_EVERY * 2.0   # UX-008: half the position updates (others still see you walk smoothly)
	hidden = Settings.get_value("social", "hub_hidden") == true
	_spawn_me()
	_build_ui()
	if DisplayServer.get_name() != "headless":
		crowd = HubDistrict.add_crowd(self, func() -> Array: return _people_positions())
		traffic = HubDistrict.add_street(self)
		train = HubDistrict.add_train(self)
	Graphics.apply(self)
	var pl := PhaseLook.install(self)   # DR-049 AC3: the market's light follows the World's night clock
	if auto_connect:
		drift = DriftLook.install(self, pl, rig)   # SYS-C1: asks for the current step now and after reconnects
	NetService.event_received.connect(on_event)
	NetService.packet_received.connect(_on_packet)
	EventBus.net_status_changed.connect(_on_net_status)
	if auto_connect and NetService.status != NetService.Status.CONNECTED:
		await rejoin()


func _exit_tree() -> void:
	if NetService.event_received.is_connected(on_event):
		NetService.event_received.disconnect(on_event)
		NetService.packet_received.disconnect(_on_packet)
		EventBus.net_status_changed.disconnect(_on_net_status)


func _spawn_me() -> void:
	player = PlayerScene.instantiate()
	var mine := str(Settings.get_value("profile", "avatar"))
	if mine != "":
		player.set_avatar(mine)
	player.display_name = "You"
	add_child(player)
	player.global_position = HubServer.spawn_point(0)
	player.rotation.y = 0.0
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.TPP
	add_child(rig)
	rig.target = player
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y
	add_child(controller)


# ---------------------------------------------------------------- network

## Finds a hub instance and connects (also after "hub_moving" or a dropped connection).
func rejoin() -> void:
	if _rejoining or _left:
		return
	_rejoining = true
	_set_status("Finding the Night Market…")
	NetService.disconnect_from_server()
	for attempt in 6:
		var r: Dictionary = await api.hub_find()
		if not is_inside_tree() or _left:
			return
		if r.ok:
			var problem: String = await DevConnect.join(r.data)
			if problem == "":
				_rejoining = false
				_set_status("")
				return
			_set_status(problem)
		else:
			_set_status(str(r.error))
		await get_tree().create_timer(3.0 + attempt * 2.0).timeout
	_rejoining = false
	_set_status("Couldn't reach the Night Market. Try again in a moment.")


func on_event(_peer: int, ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"hub_join":
			my_id = int(ev.get("you", -1))
			if ev.get("pos") is Vector3:
				player.global_position = ev.pos
				player.reset_physics_interpolation()
			if hidden:
				send_event.call({"type": "hub_hidden", "on": true})
		"hub_roster":
			apply_roster(ev.get("people", []))
		"hub_waved":
			var from := int(ev.get("from", -1))
			if roster.has(from):
				toast(UiKit.t("%s waved at you") % str(roster[from].name))
		"hub_moving":
			toast(UiKit.t("Moving you to a fresh Night Market…"))
			await rejoin()
		"full":
			toast(UiKit.t("This Night Market is full. Finding you another…"))
			await get_tree().create_timer(2.0).timeout
			await rejoin()


func _on_packet(_peer: int, data: PackedByteArray) -> void:
	if data.is_empty() or data[0] != HubProtocol.SNAP:
		return
	var snap := HubProtocol.decode_snap(data)
	if not snap.is_empty():
		apply_snapshot(snap)


func _on_net_status(_status: int, _message: String) -> void:
	if _left or _rejoining:
		return
	if NetService.status in [NetService.Status.NOT_CONFIGURED, NetService.Status.FAILED] and my_id >= 0:
		my_id = -1
		_set_status("Lost the connection. Reconnecting…")
		await rejoin()
		if drift and is_inside_tree():
			drift.poll_now()   # SYS-C1 AC2: back on the current Drift step at once


## Who I may see. Anyone missing from the roster (left, or blocked either way) is removed at once.
func apply_roster(people: Array) -> void:
	var next := {}
	for p in people:
		if typeof(p) == TYPE_DICTIONARY:
			next[int(p.get("id", -1))] = {"name": str(p.get("name", "?")), "avatar": str(p.get("avatar", "")),
				"user_id": str(p.get("user_id", "")), "hidden": p.get("hidden", false) == true}
	roster = next
	for id in others.keys():
		if not roster.has(id) or id == my_id:
			_remove(id)
	for id in roster:
		if id != my_id and not others.has(id):
			_add(id)
		elif others.has(id):
			(others[id] as PlayerBody).display_name = roster[id].name
	_count.text = UiKit.t("%d here") % maxi(roster.size(), 1)
	if _sheet and _sheet.name == "PeopleSheet":
		open_people()


func apply_snapshot(snap: Dictionary) -> void:
	snapshots += 1
	for p in snap.get("people", []):
		var id := int(p.id)
		if id == my_id:
			_reconcile(p.pos)
		elif others.has(id):
			targets[id] = p


## The server is the judge of where I am: if it moved me (personal space, bounds), follow it.
func _reconcile(server_pos: Vector3) -> void:
	var off := server_pos - player.global_position
	if Vector2(off.x, off.z).length() > 1.2:
		player.global_position = server_pos


func _add(id: int) -> void:
	var b: PlayerBody = PlayerScene.instantiate()
	b.puppet = true
	b.display_name = str(roster[id].name)
	if str(roster[id].avatar) != "":
		b.set_avatar(str(roster[id].avatar))
	add_child(b)
	b.global_position = Vector3(0, -50, 0)   # hidden until the first snapshot places them
	b.visible = false
	others[id] = b
	player.keep_out_of.append(b)            # AC4: their personal space (HUB-004)


func _remove(id: int) -> void:
	var b: PlayerBody = others[id]
	others.erase(id)
	targets.erase(id)
	player.keep_out_of.erase(b)
	remove_child(b)
	b.queue_free()
	if near_id == id:
		near_id = -1


# ---------------------------------------------------------------- every frame

func _process(dt: float) -> void:
	if _left or player == null:
		return
	_end_held_emote()
	for id in targets:
		var t: Dictionary = targets[id]
		var b: PlayerBody = others.get(id)
		if b == null:
			continue
		var to: Vector3 = t.pos
		if not b.visible or b.global_position.distance_to(to) > 6.0:
			b.global_position = to
			b.visible = true
		else:
			b.global_position = b.global_position.lerp(to, 1.0 - exp(-10.0 * dt))
		b.rotation.y = lerp_angle(b.rotation.y, float(t.yaw), 1.0 - exp(-10.0 * dt))
		b.seated = int(t.flags) & HubProtocol.FLAG_SIT != 0
		b.emote = str(t.emote)
		_bubble(b, int(t.line))
	if send_every > 0.0:
		_since_send += dt
		if _since_send >= send_every:
			_since_send = 0.0
			send_position()
	_update_prompt()
	_station_left -= dt
	if _station_left <= 0.0:
		_station_left = 0.5
		update_station()
	if _toast_left > 0.0:
		_toast_left -= dt
		_toast.visible = _toast_left > 0.0


func send_position() -> void:
	if my_id < 0:
		return   # not in yet
	var flags := 0
	if player.seated:
		flags |= HubProtocol.FLAG_SIT
	if player.stance == PlayerBody.Stance.CROUCH:
		flags |= HubProtocol.FLAG_CROUCH
	if player.is_sprinting:
		flags |= HubProtocol.FLAG_SPRINT
	send_packet.call(1, HubProtocol.encode_pos(player.global_position, player.rotation.y, flags))
	sent += 1


## A quick line over someone's head, in my language (the server only sends which line).
func _bubble(b: PlayerBody, line: int) -> void:
	var label: Label3D = b.get_node_or_null("Bubble")
	if line <= 0:
		if label:
			label.visible = false
		return
	if label == null:
		label = Label3D.new()
		label.name = "Bubble"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 44
		label.pixel_size = 0.0045
		label.outline_size = 10
		label.modulate = Color(1, 1, 1)
		label.outline_modulate = Color(0.05, 0.05, 0.1, 0.9)
		label.position = Vector3(0, 2.25, 0)
		label.no_depth_test = false
		label.fixed_size = false
		b.add_child(label)
	label.text = UiKit.t(HubProtocol.LINES[line])
	label.visible = true


## The closest person roughly in front of me, for the Wave / Card / Block / Report prompt.
func nearest() -> int:
	var best := -1
	var best_d := NEAR_M
	var fwd := -player.global_transform.basis.z
	for id in others:
		var b: PlayerBody = others[id]
		if not b.visible:
			continue
		var d := b.global_position - player.global_position
		var dist := Vector2(d.x, d.z).length()
		if dist < best_d and (dist < 1.6 or Vector2(d.x, d.z).normalized().dot(Vector2(fwd.x, fwd.z).normalized()) > 0.3):
			best = id
			best_d = dist
	return best


func _update_prompt() -> void:
	var id := nearest()
	if id == near_id:
		return
	near_id = id
	_render_prompt()


# ---------------------------------------------------------------- the station (SYS-W11, D-1185)

## Near the north arch: when the next train opens its doors at Sodium Bay, and boarding while they are open.
func update_station() -> void:
	if _station_card == null or player == null:
		return
	var near := player.global_position.z < -HubDistrict.HALF.y + 5.0 and ride == null
	_station_card.visible = near
	if not near:
		return
	var now := float(station_clock.call()) if station_clock.is_valid() else Train.clock_now()
	var p := Train.stopping(now, Vector2(-150.0, 150.0), HubDistrict.STATION_X)
	if not p.is_empty() and p.get("doors_open", false):
		_station_text.text = UiKit.t("Sodium Bay · Line 1 is at the platform. Doors close in %d s.") % ceili(float(p.leaves_in) - Train.DOOR_MARGIN)
		_station_btn.disabled = false
	else:
		var wait := Train.next_doors_in(now, Vector2(-150.0, 150.0), HubDistrict.STATION_X)
		_station_text.text = UiKit.t("Sodium Bay · next train in %s") % ("%d:%02d" % [int(wait) / 60, int(wait) % 60])
		_station_btn.disabled = true


## Gets on the train (only while its doors are open at the platform) and plays the ride.
func board_train() -> void:
	if ride != null or _station_btn.disabled:
		return
	ride = TrainRide.new()
	ride.name = "TrainRide"
	ride.finished.connect(_off_train)
	touch.visible = false
	_station_card.visible = false
	_layer.add_child(ride)


func _off_train() -> void:
	if ride != null:
		ride.queue_free()
		ride = null
	touch.visible = true
	# Down the station stair and back under the north arch.
	player.global_position = HubDistrict.clamp_walkable(Vector3(0.0, player.global_position.y, -HubDistrict.HALF.y + 1.5))
	_toast.text = UiKit.t("Back at the Night Market.")
	_toast_left = 2.5
	_toast.visible = true


# ---------------------------------------------------------------- actions

var _emote_at := Vector3.ZERO


## Sitting and sleeping last until I walk off.
func _end_held_emote() -> void:
	if player.emote in HubServer.HELD and player.global_position.distance_to(_emote_at) > 0.25:
		player.emote = ""


func emote(id: String) -> void:
	player.emote = id
	_emote_at = player.global_position
	if not id in HubServer.HELD:
		get_tree().create_timer(HubServer.EMOTE_S).timeout.connect(func() -> void:
			if is_instance_valid(player) and player.emote == id:
				player.emote = "")
	send_event.call({"type": "hub_emote", "emote": id})
	close_sheet()


func say(line: int) -> void:
	_bubble(player, line)
	get_tree().create_timer(BUBBLE_S).timeout.connect(func() -> void:
		if is_instance_valid(player):
			_bubble(player, 0))
	send_event.call({"type": "hub_say", "line": line})
	close_sheet()


func wave_at(id: int) -> void:
	if not roster.has(id) or roster[id].hidden:
		return
	send_event.call({"type": "hub_wave", "to": id})
	player.emote = "wave"
	get_tree().create_timer(HubServer.EMOTE_S).timeout.connect(func() -> void:
		if is_instance_valid(player) and player.emote == "wave":
			player.emote = "")
	toast(UiKit.t("You waved at %s") % str(roster[id].name))


## AC3: while on, nobody can wave at me or open my card from the hub. Remembered for next time.
func set_hidden(on: bool) -> void:
	hidden = on
	Settings.set_value("social", "hub_hidden", on)
	send_event.call({"type": "hub_hidden", "on": on})
	toast(UiKit.t("Hidden from approaches") if on else UiKit.t("People can wave at you again"))


func sit_or_stand() -> void:
	if player.seated:
		player.seated = false
	else:
		controller.queue_action(InputCommand.Action.SIT)


## Block / report: the ReportDialog (never told to them). After a block, the server hides you from each other.
func open_safety(id: int, block_only: bool) -> ReportDialog:
	if not roster.has(id) or str(roster[id].user_id) == "":
		toast(UiKit.t("Can't do that for this person right now."))
		return null
	close_sheet()
	var d := ReportDialog.new()
	d.api = api
	d.target_id = str(roster[id].user_id)
	d.target_name = str(roster[id].name)
	d.block_only = block_only
	_layer.add_child(d)
	d.closed.connect(d.queue_free)
	d.done.connect(func(blocked: bool) -> void:
		d.queue_free()
		if blocked:
			send_event.call({"type": "hub_blocks_changed"})
			if others.has(id):
				_remove(id)          # gone for me now; the server confirms for both
			toast(UiKit.t("Blocked. You won't see each other."))
		else:
			toast(UiKit.t("Thanks — our team will review your report.")))
	return d


func open_card(id: int) -> PlayerCard:
	if not roster.has(id) or roster[id].hidden or str(roster[id].user_id) == "":
		return null
	close_sheet()
	var c := PlayerCard.new()
	c.api = api
	c.user_id = str(roster[id].user_id)
	_layer.add_child(c)
	c.closed.connect(c.queue_free)
	return c


func leave() -> void:
	_left = true
	NetService.disconnect_from_server()
	if leave_to != "":
		get_tree().change_scene_to_file.call_deferred(leave_to)


func toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	_toast_left = 3.0


func _set_status(text: String) -> void:
	if _status:
		_status.text = UiKit.t(text) if text != "" else ""


# ---------------------------------------------------------------- on screen

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	for id in HIDE_BUTTONS:
		touch.set_button_visible(id, false)
	touch.view_pressed.connect(func() -> void: rig.toggle_view())
	touch.menu_pressed.connect(leave)
	var top := HBoxContainer.new()
	top.name = "HubBar"
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.position = Vector2(-330, 10)
	top.custom_minimum_size = Vector2(660, 0)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 10)
	_layer.add_child(top)
	var title := UiKit.label("Night Market", 24, UiKit.NEON)
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(title)
	_count = UiKit.label("1 here", 18, UiKit.MUTED)
	_count.name = "Count"
	_count.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_count.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(_count)
	var leave_b := UiKit.button("Leave", 18, leave)
	leave_b.custom_minimum_size = Vector2(110, 48)
	top.add_child(leave_b)
	_status = UiKit.label("", 17, UiKit.CYAN)
	_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_status.position = Vector2(-320, 66)
	_status.custom_minimum_size = Vector2(640, 0)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(_status)
	# Social actions: right side, clear of the move stick, under VIEW.
	var side := GridContainer.new()
	side.name = "HubActions"
	side.columns = 2
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	side.position = Vector2(-330, 118)
	side.add_theme_constant_override("h_separation", 8)
	side.add_theme_constant_override("v_separation", 8)
	_layer.add_child(side)
	for spec in [["Emote", open_emotes], ["Say", open_lines], ["People", open_people], ["Sit", sit_or_stand]]:
		var b := UiKit.button(spec[0], 18, spec[1])
		b.name = "Hub" + str(spec[0])
		b.custom_minimum_size = Vector2(150, 52)
		side.add_child(b)
	var hide := UiKit.button("Hide from approaches", 16)
	hide.name = "HideToggle"
	hide.toggle_mode = true
	hide.button_pressed = hidden
	hide.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hide.position = Vector2(-330, 238)
	hide.custom_minimum_size = Vector2(308, 46)
	hide.toggled.connect(set_hidden)
	_layer.add_child(hide)
	# The person in front of me.
	_prompt = HBoxContainer.new()
	_prompt.name = "Prompt"
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.position = Vector2(-300, -150)
	_prompt.custom_minimum_size = Vector2(600, 0)
	_prompt.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.add_theme_constant_override("separation", 8)
	_prompt.visible = false
	_layer.add_child(_prompt)
	# SYS-W11 (D-1185): Sodium Bay station, above the north arch.
	_station_card = UiKit.card()
	_station_card.name = "StationCard"
	_station_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_station_card.position = Vector2(-280, -250)
	_station_card.custom_minimum_size = Vector2(560, 0)
	_station_card.visible = false
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	_station_card.add_child(srow)
	_station_text = UiKit.label("", 18, UiKit.TEXT)
	_station_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(_station_text)
	_station_btn = UiKit.button("Board the train", 18, board_train)
	_station_btn.name = "BoardTrain"
	_station_btn.custom_minimum_size = Vector2(190, 52)
	srow.add_child(_station_btn)
	_layer.add_child(_station_card)
	_toast = UiKit.label("", 20, UiKit.OK)
	_toast.name = "Toast"
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_toast.position = Vector2(-300, -160)
	_toast.custom_minimum_size = Vector2(600, 0)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.visible = false
	_layer.add_child(_toast)


func _render_prompt() -> void:
	for c in _prompt.get_children():
		_prompt.remove_child(c)
		c.queue_free()
	_prompt.visible = near_id >= 0 and roster.has(near_id)
	if not _prompt.visible:
		return
	var who: Dictionary = roster[near_id]
	var id := near_id
	var card := UiKit.card()
	_prompt.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	_prompt_name = UiKit.label(str(who.name), 20, UiKit.TEXT)
	_prompt_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_prompt_name.custom_minimum_size.x = 120
	row.add_child(_prompt_name)
	if not who.hidden:   # AC3: hidden people can't be approached (safety buttons stay)
		row.add_child(_small("Wave", func() -> void: wave_at(id), "PromptWave"))
		row.add_child(_small("Card", func() -> void: open_card(id), "PromptCard"))
	row.add_child(_small("Block", func() -> void: open_safety(id, true), "PromptBlock"))
	row.add_child(_small("Report", func() -> void: open_safety(id, false), "PromptReport"))


func _small(text: String, on: Callable, node_name: String) -> Button:
	var b := UiKit.button(text, 17, on)
	b.name = node_name
	b.custom_minimum_size = Vector2(96, 48)
	return b


func _sheet_box(sheet_name: String, title: String) -> VBoxContainer:
	close_sheet()
	var panel := UiKit.card()
	panel.name = sheet_name
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	panel.position = Vector2(-560, -250)
	panel.custom_minimum_size = Vector2(540, 0)
	_layer.add_child(panel)
	_sheet = panel
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(UiKit.section(title))
	var x := UiKit.button("Close", 16, close_sheet)
	x.custom_minimum_size = Vector2(90, 44)
	head.add_child(x)
	return col


func close_sheet() -> void:
	if _sheet and is_instance_valid(_sheet):
		_layer.remove_child(_sheet)
		_sheet.queue_free()
	_sheet = null


func open_emotes() -> void:
	var col := _sheet_box("EmoteSheet", "Emotes")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	var names := {"wave": "Wave", "laugh": "Laugh", "clap": "Clap", "shrug": "Shrug", "peace": "Peace", "fire": "Hype",
		"salute": "Salute", "toast": "Cheers", "thanks": "Thanks", "sit": "Sit", "sleep": "Sleep"}
	for e in HubProtocol.EMOTES:
		if e == "":
			continue
		var id: String = e
		var b := UiKit.button(names.get(id, id), 18, func() -> void: emote(id))
		b.custom_minimum_size = Vector2(160, 52)
		grid.add_child(b)


func open_lines() -> void:
	var col := _sheet_box("LineSheet", "Say")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	for i in range(1, HubProtocol.LINES.size()):
		var line := i
		var b := UiKit.button(HubProtocol.LINES[i], 17, func() -> void: say(line))
		b.custom_minimum_size = Vector2(250, 48)
		grid.add_child(b)
	col.add_child(UiKit.label("Only these lines can be shown over your head. For anything else, message a connection.", 15, UiKit.MUTED))


func open_people() -> void:
	var col := _sheet_box("PeopleSheet", "People here")
	var ids := others.keys()
	ids.sort_custom(func(a: int, b: int) -> bool:
		return player.global_position.distance_to(others[a].global_position) < player.global_position.distance_to(others[b].global_position))
	if ids.is_empty():
		col.add_child(UiKit.label("Nobody else is here yet.", 18, UiKit.MUTED))
	for id in ids.slice(0, 10):
		var pid: int = id
		var who: Dictionary = roster[pid]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		col.add_child(row)
		var name_l := UiKit.label(str(who.name) + (UiKit.t(" · hidden") if who.hidden else ""), 18, UiKit.TEXT)
		name_l.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(name_l)
		if not who.hidden:
			row.add_child(_small("Wave", func() -> void: wave_at(pid), "Wave"))
		row.add_child(_small("Block", func() -> void: open_safety(pid, true), "Block"))
		row.add_child(_small("Report", func() -> void: open_safety(pid, false), "Report"))


## Where the real people are, so the ambient crowd steps around them (SYS-W11).
func _people_positions() -> Array:
	var out := []
	if player:
		out.append(player.global_position)
	for id in others:
		var o: PlayerBody = others[id]
		if is_instance_valid(o) and o.visible:
			out.append(o.global_position)
	return out
