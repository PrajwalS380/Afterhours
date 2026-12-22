class_name RooftopDate
extends Node3D
## Date Night: a private date spot for two — the rooftop (DATE-002, D-1060) or another spot (DATE-006, D-1063). Only the two people on the date get here
## (the server checks every call). Walk, sit on the bench, wave / laugh / shrug, take turns with the conversation
## cards (DATE-004) and chat. **End date** (and End & block, End & report) is on screen at every moment (AC3).
## No weapons, no combat buttons. Each phone tells the server where it is a few times a second and gets the other
## person's spot back (no live socket yet); the other person is smoothed between updates. Opened from DatesScreen.

const PlayerScene := preload("res://game/actors/player.tscn")
const RigScene := preload("res://game/camera/camera_rig.tscn")
const BOOT := "res://game/scenes/boot/boot.tscn"
const HALF := Vector2(9.0, 7.0)          ## the walkable roof (matches the server's clamp)
const SEND_EVERY := 0.33                 ## s between position updates
const EMOTE_S := 2.5
const EMOTES := {"wave": "Wave", "laugh": "Laugh", "shrug": "Shrug"}
## Gentle paired emotes (DATE-007, D-1065): only while both have "Gentle interactions" on; never sexual.
const GENTLE := {"hold_hands": "Hold hands", "lean": "Lean on them", "high_five": "High five"}
const HOLD_REACH_M := 1.8                ## hands let go when you're further apart than this
const PHOTO_POSES := {"": "Natural", "peace": "Peace", "wave": "Wave", "laugh": "Laugh"}
const HIDE_BUTTONS := ["fire", "fire_left", "ads", "reload", "swap", "crouch", "prone", "bandage", "medkit",
	"adrenaline", "frag", "smoke", "flash", "interact", "ping", "chat"]

## Set by DatesScreen just before opening the scene: the date from date_list ({date_id, with: {…}}).
static var date_next := {}

var date := {}
var spot := "rooftop"                    ## which date spot (DATE-006): see DateSpots
var theme := ""                          ## ECO-008 (D-1187): the inviter's optional theme, "" = none
var api = SocialApi.new()
var room := {}
var send_every := SEND_EVERY             ## tests set 0 and call sync() themselves
var leave_to := BOOT                     ## tests set "" (stay in the scene)
var player: PlayerBody
var partner: PlayerBody
var rig: CameraRig
var controller: LocalInput
var touch: TouchControls
var seats: Array[Node3D] = []
var _layer: CanvasLayer
var _status: Label
var _end_bar: HBoxContainer
var _card_panel: PanelContainer
var _card_box: VBoxContainer
var challenges: DateChallengePanel      ## DATE-005
var _chat: ChatScreen
var _since_send := 0.0
var _emote_left := 0.0
var _partner_target := {}
var _busy := false
var _left := false
var photo_mode := false
var photo_filter := "none"
var _photo_bar: VBoxContainer
var _overlay: Control
var _asked_id := ""            ## the photo of theirs I was last asked about
var _result_id := ""           ## the result of mine I last showed
var voice: VoiceCall           ## DATE-002 voice (D-1199): only while I switched mine on
var voice_audio := true        ## tests switch the real socket and microphone off
var _voice_socket: NakamaSocket


func _ready() -> void:
	if date.is_empty():
		date = date_next
	date_next = {}
	spot = DateSpots.valid(str(date.get("spot", "rooftop")))
	DateSpots.build(self, spot)
	theme = DateThemes.valid(str(date.get("theme", "")))
	DateThemes.apply(self, spot, theme)   # ECO-008: both people see the same theme; looks only
	for n in find_children("*", "Node3D", true, false):
		if n.is_in_group(PlayerBody.SEAT_GROUP):
			seats.append(n)
	_spawn_people()
	_build_ui()
	Graphics.apply(self)
	await sync()


func who() -> String:
	return str(date.get("with", {}).get("username", "?"))


func date_id() -> String:
	return str(date.get("date_id", ""))


# ---------------------------------------------------------------- the people

func _spawn_people() -> void:
	player = PlayerScene.instantiate()
	var mine := str(Settings.get_value("profile", "avatar"))
	if mine != "":
		player.set_avatar(mine)
	player.display_name = "You"
	add_child(player)
	player.global_position = DateSpots.spawn(spot, 0)
	player.rotation.y = PI * 0.15
	partner = PlayerScene.instantiate()
	partner.puppet = true                 # moved only by the server's updates
	partner.display_name = who()
	var look := str(date.get("with", {}).get("avatar_id", ""))
	if look != "":
		partner.set_avatar(look)
	partner.visible = false               # until they arrive
	add_child(partner)
	partner.global_position = DateSpots.spawn(spot, 1)
	rig = RigScene.instantiate()
	rig.view = CameraRig.View.FPP if spot == "ferris_wheel" else CameraRig.View.TPP   # a cabin is too small for TPP
	add_child(rig)
	rig.target = player
	player.keep_out_of.append(partner)    # their personal space (HUB-004), until they let me close
	controller = LocalInput.new()
	controller.body = player
	controller.rig = rig
	controller.yaw = player.rotation.y
	add_child(controller)


func _process(dt: float) -> void:
	if _left or player == null:
		return
	# Keep me on the roof (the parapet is solid, this is only a safety net) and smooth the other person.
	if partner.visible and not _partner_target.is_empty():
		var to: Vector3 = _partner_target.pos
		var was := partner.global_position
		partner.global_position = was.lerp(to, 1.0 - exp(-8.0 * dt)) if was.distance_to(to) < 6.0 else to
		partner.rotation.y = lerp_angle(partner.rotation.y, float(_partner_target.yaw), 1.0 - exp(-8.0 * dt))
		partner.seated = _partner_target.pose == "sit"
		partner.emote = str(_partner_target.emote)
	for s in seats:   # one person per seat
		if partner.visible and partner.seated and s.global_position.distance_to(partner.global_position) < 0.3:
			s.set_meta("taken_by", true)
		elif s.has_meta("taken_by"):
			s.remove_meta("taken_by")
	_gentle_tick()
	if _emote_left > 0.0 and not photo_mode:
		_emote_left -= dt
		if _emote_left <= 0.0:
			player.emote = ""
	if send_every > 0.0:
		_since_send += dt
		if _since_send >= send_every and not _busy:
			_since_send = 0.0
			sync()
	_update_buttons()


## Tells the server where I am and takes the room back (partner's spot, card, turn, ended?).
func sync() -> void:
	if _busy or _left:
		return
	_busy = true
	var p := player.global_position
	var r: Dictionary = await api.date_room_move(date_id(), {"x": p.x, "z": p.z, "yaw": wrapf(player.rotation.y, -PI, PI),
		"pose": "sit" if player.seated else "stand", "emote": player.emote})
	_busy = false
	if not is_inside_tree():
		return
	if r.ok:
		apply_room(r.data)
	else:
		_status.text = str(r.error)


func apply_room(r: Dictionary) -> void:
	room = r
	_status.text = DatesScreen.room_status(room, who())
	var at: Variant = room.get("them_at")
	if at is Dictionary:
		var first := not partner.visible
		_partner_target = {"pos": Vector3(float(at.get("x", 0.0)), 0.0, float(at.get("z", 0.0))), "yaw": float(at.get("yaw", 0.0)),
			"pose": str(at.get("pose", "stand")), "emote": str(at.get("emote", ""))}
		partner.visible = true
		if first:
			partner.global_position = _partner_target.pos
	else:
		partner.visible = false
		_partner_target = {}
	if _card_panel and _card_panel.visible:
		_render_card()
	if challenges:
		challenges.show_room(room)
		if challenges.running() and not challenges.visible and not photo_mode:
			toggle_challenges(true)          # my partner started one: show it
	if not gentle_on() and GENTLE.has(player.emote):
		player.emote = ""                   # either of you switched off: it stops at once (AC2)
	var lc: Dictionary = room.get("let_close", {})
	player.keep_out_of.clear()
	if lc.get("them", false) != true:
		player.keep_out_of.append(partner)
	if _layer:
		_update_buttons()
		_photo_news()
	if str(room.get("state", "")) == "ended":
		_show_ended()


# ---------------------------------------------------------------- actions

func sit_or_stand() -> void:
	if player.seated:
		player.seated = false   # standing up is also what any stick push does
	else:
		controller.queue_action(InputCommand.Action.SIT)


func emote(id: String) -> void:
	if not EMOTES.has(id):
		return
	player.emote = id
	_emote_left = EMOTE_S


## Personal space (HUB-004): on by default; my date can't come within 1 m unless I let them.
func lets_close() -> bool:
	return room.get("let_close", {}).get("me", false) == true


func toggle_space() -> void:
	var r: Dictionary = await api.date_room_space(date_id(), not lets_close())
	if r.ok:
		apply_room(r.data)
	else:
		_status.text = str(r.error)


# ---------------------------------------------------------------- gentle interactions (DATE-007)

## My switch (the server never tells me theirs on its own: no pressure).
func gentle_mine() -> bool:
	return room.get("gentle", {}).get("me", false) == true


## Both switched on.
func gentle_on() -> bool:
	return room.get("gentle", {}).get("on", false) == true


func toggle_gentle() -> void:
	var r: Dictionary = await api.date_room_gentle(date_id(), not gentle_mine())
	if not is_inside_tree():
		return
	if r.ok:
		apply_room(r.data)
		if gentle_mine() and not gentle_on():
			_status.text = UiKit.t("Gentle interactions are on for you. They start only if %s switches them on too.") % who()
	else:
		_status.text = str(r.error)


func gentle_emote(id: String) -> void:
	if not GENTLE.has(id) or not gentle_on():
		return
	if id == "lean" and not player.seated:
		return
	if player.emote == id and id != "high_five":
		player.emote = ""                  # tap again to let go
		return
	player.emote = id
	_emote_left = EMOTE_S if id == "high_five" else 0.0
	_since_send = send_every               # tell the server now


## Keeps the paired poses pointing at each other, and lets go when it no longer makes sense.
func _gentle_tick() -> void:
	var rel := partner.global_position - player.global_position
	if player.human:
		player.human.reach_side = 1.0 if rel.dot(player.global_basis.x) >= 0.0 else -1.0
	if partner.human:
		partner.human.reach_side = 1.0 if (-rel).dot(partner.global_basis.x) >= 0.0 else -1.0
	if player.emote == "hold_hands" and (not partner.visible or Vector2(rel.x, rel.z).length() > HOLD_REACH_M):
		player.emote = ""
	if player.emote == "lean" and not player.seated:
		player.emote = ""


func near_free_seat() -> bool:
	for s in seats:
		var d := Vector2(s.global_position.x - player.global_position.x, s.global_position.z - player.global_position.z).length()
		if d < PlayerBody.SEAT_REACH and not s.has_meta("taken_by"):
			return true
	return false


## Ends the date now (DATE-003): no reason needed; report and block are optional, done in the same call.
func end_date(report := {}, block := false) -> void:
	var r: Dictionary = await api.date_end(date_id(), report, block)
	if not r.ok and str(room.get("state", "")) != "ended":
		_status.text = str(r.error)
		return
	leave()


## DATE-002 voice (D-1199): my own switch. We hear each other only when both switched it on (Reveal Level 2+).
func toggle_voice() -> void:
	var b := _layer.find_child("Voice", true, false) as Button if _layer else null
	if voice:
		_stop_voice()
		if b:
			b.text = UiKit.t("Voice: off")
		return
	if voice_audio:
		var r: Dictionary = await api.voice_join_date(date_id())
		if not r.ok:
			_status.text = str(r.error)
			return
		_voice_socket = NakamaSocket.new()
		add_child(_voice_socket)
		_voice_socket.open(BackendService.base_url, BackendService.session_token)
		_voice_socket.join(str(r.data.get("match_id", "")))
	voice = VoiceCall.new()
	voice.socket = _voice_socket
	add_child(voice)
	if voice_audio:
		voice.start_mic()
	if b:
		b.text = UiKit.t("Voice: on")
	_status.text = UiKit.t("Voice on. You'll hear each other when they switch theirs on too.")


func _stop_voice() -> void:
	if voice:
		voice.stop()
		voice.queue_free()
		voice = null
	if _voice_socket:
		_voice_socket.close()
		_voice_socket.queue_free()
		_voice_socket = null


func leave() -> void:
	_stop_voice()
	_left = true
	if is_inside_tree() and leave_to != "":
		get_tree().change_scene_to_file.call_deferred(leave_to)


# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	touch = TouchControls.new()
	_layer.add_child(touch)
	controller.connect_touch(touch)
	for id in HIDE_BUTTONS:
		touch.set_button_visible(id, false)
	touch.view_pressed.connect(func() -> void: rig.toggle_view())
	touch.confirm_menu = false   # the date has its own End date bar (D-1331)
	touch.menu_pressed.connect(func() -> void: _confirm_leave())
	# End date, always on screen (AC3): top centre, above everything else.
	_end_bar = HBoxContainer.new()
	_end_bar.name = "EndBar"
	_end_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_end_bar.position = Vector2(-300, 12)
	_end_bar.custom_minimum_size = Vector2(600, 0)
	_end_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_end_bar.add_theme_constant_override("separation", 8)
	var end := UiKit.button("End date", 20, func() -> void: await end_date())
	end.name = "EndDate"
	end.add_theme_color_override("font_color", UiKit.BAD)
	_end_bar.add_child(end)
	_end_bar.add_child(UiKit.button("End & block", 17, func() -> void: await end_date({}, true)))
	_end_bar.add_child(UiKit.button("End & report", 17, func() -> void: _show_report()))
	_layer.add_child(_end_bar)
	_status = UiKit.label("", 18, UiKit.CYAN)
	_status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_status.position = Vector2(-300, 78)
	_status.custom_minimum_size = Vector2(600, 0)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_layer.add_child(_status)
	if theme != "":   # just the name: no store link, never a nudge to buy (ECO-008 AC4)
		var tl := UiKit.label(UiKit.t("Theme: %s") % UiKit.t(DateThemes.label(theme)), 15, UiKit.MUTED)
		tl.name = "ThemeName"
		tl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		tl.position = Vector2(-300, 106)
		tl.custom_minimum_size = Vector2(600, 0)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_layer.add_child(tl)
	# Date actions: right side, clear of the move stick.
	var side := GridContainer.new()      # two compact columns under VIEW, clear of the jump button
	side.name = "DateActions"
	side.columns = 2
	side.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	side.position = Vector2(-330, 118)
	side.add_theme_constant_override("h_separation", 8)
	side.add_theme_constant_override("v_separation", 8)
	var sit := UiKit.button("Sit", 19, sit_or_stand)
	sit.name = "Sit"
	sit.custom_minimum_size = Vector2(156, 48)
	side.add_child(sit)
	for id in EMOTES:
		var e: String = id
		var b := UiKit.button(EMOTES[e], 17, func() -> void: emote(e))
		b.custom_minimum_size = Vector2(156, 48)
		side.add_child(b)
	var gentle := UiKit.button("Gentle: off", 15, func() -> void: await toggle_gentle())
	gentle.name = "Gentle"
	gentle.custom_minimum_size = Vector2(156, 48)
	side.add_child(gentle)
	var space := UiKit.button("Let them come close", 14, func() -> void: await toggle_space())
	space.name = "Space"
	space.custom_minimum_size = Vector2(156, 48)
	side.add_child(space)
	var photo := UiKit.button("Photo", 19, func() -> void: set_photo_mode(true))
	photo.custom_minimum_size = Vector2(156, 48)
	side.add_child(photo)
	var play := UiKit.button("Play", 19, func() -> void: toggle_challenges(not challenges.visible))
	play.name = "PlayChallenges"
	play.custom_minimum_size = Vector2(156, 48)
	side.add_child(play)
	var cards := UiKit.button("Cards", 19, func() -> void: toggle_cards())
	cards.custom_minimum_size = Vector2(156, 48)
	side.add_child(cards)
	var chat := UiKit.button("Chat", 19, func() -> void: open_chat())
	chat.custom_minimum_size = Vector2(156, 48)
	side.add_child(chat)
	var talk := UiKit.button("Voice: off", 17, func() -> void: await toggle_voice())
	talk.name = "Voice"
	talk.custom_minimum_size = Vector2(156, 48)
	side.add_child(talk)
	_layer.add_child(side)
	var row := HBoxContainer.new()        # DATE-007: shown only while both have Gentle on
	row.name = "GentleRow"
	row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	row.position = Vector2(-700, 410)
	row.add_theme_constant_override("separation", 8)
	for id in GENTLE:
		var gid: String = id
		var gb := UiKit.button(GENTLE[gid], 16, func() -> void: gentle_emote(gid))
		gb.name = gid
		gb.custom_minimum_size = Vector2(156, 48)
		row.add_child(gb)
	row.visible = false
	_layer.add_child(row)
	_card_panel = PanelContainer.new()
	_card_panel.name = "CardPanel"
	_card_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card_panel.position = Vector2(-330, -300)
	_card_panel.custom_minimum_size = Vector2(660, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.05, 0.85)
	sb.set_content_margin_all(16)
	sb.set_corner_radius_all(12)
	_card_panel.add_theme_stylebox_override("panel", sb)
	_card_box = VBoxContainer.new()
	_card_box.add_theme_constant_override("separation", 8)
	_card_panel.add_child(_card_box)
	_card_panel.visible = false
	_layer.add_child(_card_panel)
	challenges = DateChallengePanel.new()
	challenges.api = api
	challenges.date_id = date_id()
	challenges.who = who()
	challenges.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	challenges.position = Vector2(24, -250)
	challenges.custom_minimum_size = Vector2(640, 0)
	challenges.visible = false
	challenges.changed.connect(func(r: Dictionary) -> void: apply_room(r))
	_layer.add_child(challenges)
	_layer.move_child(_end_bar, -1)


func _update_buttons() -> void:
	var g := _layer.find_child("Gentle", true, false) as Button
	if g:
		g.text = UiKit.t("Gentle: on") if gentle_mine() else UiKit.t("Gentle: off")
	var row := _layer.find_child("GentleRow", true, false) as Control
	if row:
		row.visible = gentle_on() and not photo_mode
		var lean := row.find_child("lean", true, false) as Button
		if lean:
			lean.disabled = not player.seated
	var sit := _layer.find_child("Sit", true, false) as Button
	if sit:
		sit.text = UiKit.t("Stand up") if player.seated else UiKit.t("Sit")
		sit.disabled = not player.seated and not near_free_seat()
	var space := _layer.find_child("Space", true, false) as Button
	if space:
		space.text = UiKit.t("Keep my space") if lets_close() else UiKit.t("Let them come close")


## Duo challenges (DATE-005): the panel on the left; the cards step aside while it's open.
func toggle_challenges(on: bool) -> void:
	challenges.visible = on
	if on:
		_card_panel.visible = false
		challenges.render()
	_layer.move_child(_end_bar, -1)


func toggle_cards() -> void:
	_card_panel.visible = not _card_panel.visible
	if _card_panel.visible and challenges:
		challenges.visible = false
	if _card_panel.visible:
		_render_card()


func _render_card() -> void:
	for c in _card_box.get_children():
		c.queue_free()
	var c: Dictionary = room.get("card", {})
	if c.is_empty():
		_card_box.add_child(UiKit.label("No cards right now.", 18, UiKit.MUTED))
		return
	_card_box.add_child(UiKit.label(str(DatesScreen.CARD_TYPES.get(str(c.get("type", "")), "Card")), 16, UiKit.CYAN))
	var text := UiKit.label(str(c.get("text", "")), 24, UiKit.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_box.add_child(text)
	var live := str(room.get("state", "")) == "live"
	if str(c.get("type", "")) == "this_or_that":
		var shown := DatesScreen.answers_text(room, who())
		if shown == "" and live:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var opts: Array = c.get("options", [])
			for i in opts.size():
				var choice := i
				row.add_child(UiKit.button(str(opts[i]), 19, func() -> void:
					var r: Dictionary = await api.date_room_answer(date_id(), choice)
					if r.ok:
						apply_room(r.data)))
			_card_box.add_child(row)
		elif shown != "":
			_card_box.add_child(UiKit.label(shown, 18, UiKit.OK))
	if live and str(room.get("turn", "")) == "me":
		_card_box.add_child(UiKit.button("Next card", 19, func() -> void:
			var r: Dictionary = await api.date_room_next(date_id())
			if r.ok:
				apply_room(r.data)))


# ---------------------------------------------------------------- photo mode (DATE-008)

## Photo mode: the date buttons step aside, the picture gets the filter, and you pick a pose and take the photo
## from where the camera is. The other person is asked whether to keep it; nothing is saved without their yes.
## End date stays on screen the whole time.
func set_photo_mode(on: bool) -> void:
	photo_mode = on
	var side := _layer.get_node_or_null("DateActions") as Control
	if side:
		side.visible = not on
	if on:
		_card_panel.visible = false
		challenges.visible = false
		_overlay = PhotoFilter.overlay(photo_filter)
		_layer.add_child(_overlay)
		_layer.move_child(_overlay, 0)
		_build_photo_bar()
	else:
		if _overlay:
			_overlay.queue_free()
			_overlay = null
		if _photo_bar:
			_photo_bar.queue_free()
			_photo_bar = null
		player.emote = ""
		photo_filter = "none"
	PhotoFilter.apply(_environment(), photo_filter if on else "none")
	_layer.move_child(_end_bar, -1)


func set_filter(id: String) -> void:
	photo_filter = PhotoFilter.valid(id)
	PhotoFilter.apply(_environment(), photo_filter)
	if _overlay:
		PhotoFilter.set_overlay(_overlay, photo_filter)


func set_pose(id: String) -> void:
	if PHOTO_POSES.has(id):
		player.emote = id
		_emote_left = 0.0


func take_photo() -> void:
	_since_send = 0.0
	await sync()                        # the server takes both people from their last update: send mine now
	var r: Dictionary = await api.date_room_photo(date_id(), photo_filter, PhotoView.cam_of(rig.camera))
	if not is_inside_tree():
		return
	if r.ok:
		apply_room(r.data)
		_status.text = UiKit.t("Photo taken. %s decides whether it's kept.") % who()
	else:
		_status.text = str(r.error)


func _build_photo_bar() -> void:
	_photo_bar = VBoxContainer.new()
	_photo_bar.name = "PhotoBar"
	_photo_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_photo_bar.position = Vector2(-380, -150)
	_photo_bar.custom_minimum_size = Vector2(760, 0)
	_photo_bar.add_theme_constant_override("separation", 8)
	var filters := HBoxContainer.new()
	filters.alignment = BoxContainer.ALIGNMENT_CENTER
	filters.add_theme_constant_override("separation", 6)
	for id in PhotoFilter.ORDER:
		var f: String = id
		filters.add_child(UiKit.button(PhotoFilter.LABELS[f], 16, func() -> void: set_filter(f)))
	_photo_bar.add_child(filters)
	var poses := HBoxContainer.new()
	poses.alignment = BoxContainer.ALIGNMENT_CENTER
	poses.add_theme_constant_override("separation", 6)
	for id in PHOTO_POSES:
		var pz: String = id
		poses.add_child(UiKit.button(PHOTO_POSES[pz], 16, func() -> void: set_pose(pz)))
	var take := UiKit.button("Take photo", 20, func() -> void: await take_photo())
	take.name = "TakePhoto"
	take.add_theme_color_override("font_color", UiKit.NEON)
	poses.add_child(take)
	poses.add_child(UiKit.button("Done", 18, func() -> void: set_photo_mode(false)))
	_photo_bar.add_child(poses)
	_layer.add_child(_photo_bar)


func _environment() -> Environment:
	for n in find_children("*", "WorldEnvironment", true, false):
		return (n as WorldEnvironment).environment
	return null


## Their photo waiting for my answer, or the answer to mine.
func _photo_news() -> void:
	var ph: Variant = room.get("photo")
	var ask := _layer.get_node_or_null("AskPhoto")
	if ph is Dictionary and str(ph.get("by", "")) == "them" and str(room.get("state", "")) != "ended":
		if ask == null and str(ph.get("id", "")) != _asked_id:
			_ask_photo(str(ph.id), str(ph.get("filter", "none")))
	elif ask:
		ask.queue_free()
	var res: Variant = room.get("photo_result")
	if res is Dictionary and str(res.get("id", "")) != _result_id:
		_result_id = str(res.id)
		_status.text = UiKit.t("Saved to your Memory Book.") if res.get("kept", false) == true else UiKit.t("Not saved.")


func _ask_photo(id: String, filter: String) -> void:
	_asked_id = id
	var box := PanelContainer.new()
	box.name = "AskPhoto"
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	box.position = Vector2(24, -90)
	box.custom_minimum_size = Vector2(420, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.035, 0.05, 0.9)
	sb.set_content_margin_all(14)
	sb.set_corner_radius_all(12)
	box.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	box.add_child(col)
	var q := UiKit.label(UiKit.t("%s took a photo of you both (%s). Keep it in your Memory Books?") % [who(),
		UiKit.t(PhotoFilter.LABELS[PhotoFilter.valid(filter)])], 18, UiKit.TEXT)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(q)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiKit.button("Keep", 19, func() -> void: await answer_photo(id, true)))
	row.add_child(UiKit.button("Don't keep", 19, func() -> void: await answer_photo(id, false)))
	col.add_child(row)
	_layer.add_child(box)
	_layer.move_child(_end_bar, -1)


func answer_photo(id: String, keep: bool) -> void:
	var ask := _layer.get_node_or_null("AskPhoto")
	if ask:
		ask.queue_free()
	var r: Dictionary = await api.date_room_photo_answer(date_id(), id, keep)
	if not is_inside_tree():
		return
	if r.ok:
		apply_room(r.data)
		_status.text = UiKit.t("Kept in your Memory Books.") if keep else UiKit.t("Not kept.")
	else:
		_status.text = str(r.error)


func open_chat() -> void:
	if _chat and is_instance_valid(_chat):
		return
	_chat = ChatScreen.new()
	_chat.other_id = str(date.get("with", {}).get("user_id", ""))
	_chat.other_name = who()
	_chat.closed.connect(func() -> void:
		_chat.queue_free()
		touch.enabled = true)
	touch.enabled = false
	touch.release_all()
	_layer.add_child(_chat)
	_layer.move_child(_end_bar, -1)       # End date stays on top of the chat too


func _show_report() -> void:
	var box := VBoxContainer.new()
	box.name = "ReportChoices"
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.position = Vector2(-260, -180)
	box.custom_minimum_size = Vector2(520, 0)
	box.add_child(UiKit.label("What happened? The date ends right away, and they won't be told who reported.", 19, UiKit.TEXT))
	for key in ReportDialog.LABELS:
		var k: String = key
		box.add_child(UiKit.button(ReportDialog.LABELS[k], 18, func() -> void: await end_date({"category": k}, false)))
	box.add_child(UiKit.button("Cancel", 18, func() -> void: box.queue_free()))
	_layer.add_child(box)
	_layer.move_child(_end_bar, -1)


func _confirm_leave() -> void:
	# Leaving the rooftop doesn't end the date: you can come back within 2 minutes (the server keeps the room).
	leave()


func _show_ended() -> void:
	_left = true
	for c in _end_bar.get_children():
		c.queue_free()
	var back := UiKit.button("Back", 20, func() -> void:
		_left = false
		leave())
	_end_bar.add_child(back)
	touch.enabled = false


# ---------------------------------------------------------------- the rooftop (AC4)

## The roof, built in code: wet concrete after the rain, a parapet, the stair hut, a water tank on legs, AC units,
## plants, string lights over a bench for two facing the city, and the city itself all around. Seats are Node3Ds in
## the "seat" group (PlayerBody sits on them). Same geometry on every tier; Low gets fewer lights (Graphics).
static func build_world(root: Node3D) -> void:
	var real := DisplayServer.get_name() != "headless"
	var env := WorldEnvironment.new()
	env.environment = NightKit.environment("humid haze", Graphics.profile()) if real else Environment.new()
	root.add_child(env)
	env.environment.ambient_light_energy *= 1.5
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.7, 0.95)
	moon.light_energy = 0.42
	moon.rotation_degrees = Vector3(-38, 150, 0)
	moon.shadow_enabled = true
	root.add_child(moon)
	DateSpots.moon_in_sky(root, moon.transform.basis.z)
	var floor_mat: Material = NightKit.wet_road(0.7) if real else StandardMaterial3D.new()
	if floor_mat is ShaderMaterial:
		(floor_mat as ShaderMaterial).set_shader_parameter("base_color", Color(0.33, 0.325, 0.315))
	var concrete: Material = NightKit.concrete(Color(0.42, 0.41, 0.39)) if real else StandardMaterial3D.new()
	var wood := NightKit.paint(Color(0.36, 0.22, 0.13), 0.7)
	var metal := NightKit.paint(Color(0.3, 0.32, 0.33), 0.45, 0.6)
	_solid(root, Vector3(0, -0.2, 0), Vector3(HALF.x * 2 + 0.6, 0.4, HALF.y * 2 + 0.6), floor_mat)
	for side in [-1.0, 1.0]:   # parapet, 1.05 m: you can lean on it, not fall off
		_solid(root, Vector3(0, 0.525, side * (HALF.y + 0.15)), Vector3(HALF.x * 2 + 0.6, 1.05, 0.3), concrete)
		_solid(root, Vector3(side * (HALF.x + 0.15), 0.525, 0), Vector3(0.3, 1.05, HALF.y * 2 + 0.6), concrete)
	# Stair hut with a door and a bare bulb (the way you came up).
	_solid(root, Vector3(6.5, 1.3, 5.2), Vector3(3.6, 2.6, 2.8), concrete)
	_solid(root, Vector3(5.6, 1.0, 3.78), Vector3(1.0, 2.0, 0.06), NightKit.paint(Color(0.18, 0.2, 0.22), 0.6, 0.3))
	_light(root, Vector3(5.6, 2.35, 3.6), Color(1.0, 0.72, 0.45), 1.6, 5.0)
	# Water tank on legs and two AC units: the shapes every Indian rooftop has.
	for leg in [Vector3(-0.8, 0, -0.8), Vector3(0.8, 0, -0.8), Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, 0.8)]:
		_solid(root, Vector3(-6.8, 0.6, 4.8) + leg, Vector3(0.12, 1.2, 0.12), metal, not real)
	if real:   # D-1342: the black ribbed plastic tank on its angle-iron stand
		_look(root, "water_tank", Vector3(-6.8, 0.0, 4.8), 0.4, func(k: PartKit) -> void: water_tank(k))
	else:
		var tank := CylinderMesh.new()
		tank.top_radius = 1.05
		tank.bottom_radius = 1.05
		tank.height = 1.5
		NightKit.mesh(root, tank, NightKit.paint(Color(0.12, 0.13, 0.14), 0.5), Vector3(-6.8, 1.95, 4.8))
	for z in [-1.0, 0.4]:   # D-1341: on screens, real outdoor AC units (grille toward the roof); boxes for collision
		_solid(root, Vector3(-7.6, 0.45, z), Vector3(0.9, 0.9, 0.7), NightKit.paint(Color(0.75, 0.75, 0.72), 0.4), not real)
		if real:
			_look(root, "ac_unit", Vector3(-7.6, 0.0, z), PI * 0.5, func(k: PartKit) -> void: ac_unit(k))
	# Plants in pots along the front parapet.
	var leaf := NightKit.paint(Color(0.1, 0.22, 0.09), 0.8)
	var pot := NightKit.paint(Color(0.45, 0.22, 0.14), 0.8)
	for i in 4:
		var x: float = [-5.0, -3.2, 3.2, 5.0][i]
		_solid(root, Vector3(x, 0.25, -HALF.y + 0.45), Vector3(0.5, 0.5, 0.5), pot, not real)
		if real:   # D-1341: a terracotta pot with a leafy plant in it
			_look(root, "potted_plant_%d" % (i % 2), Vector3(x, 0.0, -HALF.y + 0.45), i * 1.3, func(k: PartKit) -> void: potted_plant(k, i % 2))
		else:
			var bush := SphereMesh.new()
			bush.radius = 0.42
			bush.height = 0.7
			NightKit.mesh(root, bush, leaf, Vector3(x, 0.78, -HALF.y + 0.45))
	# The bench for two, facing the city over the front parapet (−Z).
	# D-1340: on screens a real park bench (teak slats on cast-iron frames); the same boxes stay for collision.
	_solid(root, Vector3(0, 0.42, -3.85), Vector3(2.2, 0.08, 0.5), wood, not real)
	_solid(root, Vector3(0, 0.75, -3.6), Vector3(2.2, 0.5, 0.06), wood, not real)
	for x in [-1.0, 1.0]:
		_solid(root, Vector3(x, 0.19, -3.85), Vector3(0.08, 0.38, 0.46), metal, not real)
	if real:
		var bench := Node3D.new()
		bench.name = "Bench"
		bench.position = Vector3(0, 0, -3.85)
		root.add_child(bench)
		var k := PartKit.new()
		if not PartKit.cached("park_bench"):
			park_bench(k)
		k.commit(bench, "BenchLook", 120.0, "park_bench")
	for x in [-0.55, 0.55]:
		var seat := Node3D.new()
		seat.name = "Seat%d" % (0 if x < 0 else 1)
		seat.add_to_group(PlayerBody.SEAT_GROUP)
		root.add_child(seat)
		seat.position = Vector3(x, 0.0, -4.05)   # feet here, hips over the bench; facing −Z (the city)
	# String lights: two sagging strands of warm bulbs over the bench; three real lights carry the glow.
	var bulb := SphereMesh.new()
	bulb.radius = 0.032   # D-1341: 6 cm festoon bulbs at a warm 2 (as in the hub, D-1337): at 10 cm and 5 they bloomed into globes
	bulb.height = 0.07
	var bulb_mat := NightKit.glow_mat(Color(1.0, 0.78, 0.45), 2.0)
	for strand: Array in STRANDS:
		var a: Vector3 = strand[0]
		var b: Vector3 = strand[1]
		for i in 15:
			var t := (i + 0.5) / 15.0
			var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 0.55, 0)
			NightKit.mesh(root, bulb, bulb_mat, p)
	for p in [Vector3(-3.5, 2.0, -3.6), Vector3(1.8, 1.95, -2.6), Vector3(-1.5, 2.0, 1.4)]:
		_light(root, p, Color(1.0, 0.74, 0.42), 2.2, 7.0)
	# A low warm fill in front of the bench (a lantern on the parapet) so faces read at night.
	_solid(root, Vector3(0.0, 1.17, -HALF.y + 0.05), Vector3(0.18, 0.24, 0.18), NightKit.glow_mat(Color(1.0, 0.7, 0.38), 3.0), not real)
	_light(root, Vector3(0.0, 1.3, -HALF.y + 0.4), Color(1.0, 0.68, 0.38), 1.6, 5.0)
	if real:
		_terrace(root)
		_city(root)
	# The table on the rug: low, but you walk round it.
	_solid(root, Vector3(-4.4, 0.16, -3.2), Vector3(0.86, 0.32, 0.52), wood, not real)
	_solid(root, Vector3(8.3, 0.22, -3.6), Vector3(0.95, 0.44, 1.95), wood, not real)      # the cot


## Twenty years of a Kalapur terrace, and what somebody laid out for tonight (D-1600). Against the walls, but the rug.
static func _terrace(root: Node3D) -> void:
	_look(root, "date_hut", Vector3(6.5, 0, 5.2), 0.0, DateParts.stair_hut)
	_look(root, "date_lantern", Vector3(0, 1.115, -HALF.y - 0.12), 0.5, DateParts.lantern)
	_look(root, "date_dish", Vector3(7.6, 2.72, 5.7), 2.6, DateParts.dish)
	_look(root, "date_solar", Vector3(-7.9, 0, 2.35), PI * 0.5, DateParts.solar_heater)
	_look(root, "date_washing", Vector3(-1.4, 0, 6.2), 0.0, func(k: PartKit) -> void: DateParts.washing_line(k, 6.4))
	_look(root, "hideout_cot", Vector3(8.3, 0, -3.6), 0.0, func(k: PartKit) -> void: HideoutRoom.cot(k))
	for s: float in [-1.0, 1.0]:
		_look(root, "date_coping_x", Vector3(0, 0, s * (HALF.y + 0.15)), 0.0, func(k: PartKit) -> void: DateParts.coping(k, HALF.x * 2 + 0.6, 3))
		_look(root, "date_coping_z", Vector3(s * (HALF.x + 0.15), 0, 0), PI * 0.5, func(k: PartKit) -> void: DateParts.coping(k, HALF.y * 2 + 0.6, 5))
	for at: Vector3 in [Vector3(-HALF.x + 0.2, 0, -HALF.y + 0.25), Vector3(-HALF.x + 0.2, 0, -1.75), Vector3(HALF.x - 0.8, 0, -1.0)]:
		_look(root, "date_pole", at, at.x, func(k: PartKit) -> void: DateParts.pole(k, 2.75))
	_look(root, "date_strands", Vector3.ZERO, 0.0, func(k: PartKit) -> void:
		for s: Array in STRANDS:
			DateParts.strand(k, s[0], s[1], 0.55, 15))
	_look(root, "date_rug_set", Vector3(-4.4, 0, -3.2), 0.0, func(k: PartKit) -> void:
		DateParts.rug(k, Vector2(2.7, 2.0), Color(0.05, 0.13, 0.19))
		DateParts.low_table(k)
		DateParts.cushion(k, Vector3(-0.75, 0.015, 0.1), 0.2, Color(0.45, 0.28, 0.05))
		DateParts.cushion(k, Vector3(0.78, 0.015, -0.05), -0.15, Color(0.09, 0.26, 0.2))
		DateParts.cushion(k, Vector3(0.1, 0.015, 0.68), 0.1, Color(0.3, 0.12, 0.28))
		for i in 5:
			DateParts.diya(k, Vector3(-1.2 + i * 0.6, 0.015, -0.9)))


const STRANDS := [[Vector3(-HALF.x + 0.2, 2.6, -HALF.y + 0.25), Vector3(HALF.x - 0.8, 2.6, -1.0)],
	[Vector3(-HALF.x + 0.2, 2.6, -1.75), Vector3(4.6, 2.6, 3.8)]]


## D-1341: a PartKit look placed at `at`, turned by `yaw`, built once per `key`.
static func _look(root: Node3D, key: String, at: Vector3, yaw: float, build: Callable) -> void:
	var n := Node3D.new()
	n.name = key.to_pascal_case()
	n.position = at
	n.rotation.y = yaw
	root.add_child(n)
	var k := PartKit.new()
	if not PartKit.cached(key):
		build.call(k)
	k.commit(n, "Look", 120.0, key)


## D-1342: a rooftop water tank as every Indian roof has one: black rotomoulded plastic with horizontal ribs, a domed
## top with a screw lid, an inlet pipe and an overflow, a dusty sheen, on a welded angle-iron stand (four legs, a
## frame and cross braces) with a plywood deck.
static func water_tank(k: PartKit) -> void:
	var steel := Color(0.2, 0.19, 0.18)
	var black := Color(0.06, 0.065, 0.07)
	for sx: float in [-0.8, 0.8]:
		for sz: float in [-0.8, 0.8]:
			k.box("metal_dark", steel, Vector3(sx, 0.6, sz), Vector3(0.06, 1.2, 0.06))
			k.box("metal_dark", steel.darkened(0.2), Vector3(sx, 0.005, sz), Vector3(0.14, 0.01, 0.14))   # foot plate
	for y: float in [0.35, 1.17]:
		for s: float in [-0.8, 0.8]:
			k.box("metal_dark", steel, Vector3(s, y, 0), Vector3(0.05, 0.05, 1.66))
			k.box("metal_dark", steel, Vector3(0, y, s), Vector3(1.66, 0.05, 0.05))
	for s: float in [-0.8, 0.8]:   # cross braces on two sides
		k.box("metal_dark", steel, Vector3(s, 0.76, 0), Vector3(0.03, 0.03, 1.9), Basis(Vector3.RIGHT, 0.45))
		k.box("metal_dark", steel, Vector3(0, 0.76, s), Vector3(1.9, 0.03, 0.03), Basis(Vector3.FORWARD, 0.45))
	k.box("raw", Color(0.3, 0.25, 0.18), Vector3(0, 1.21, 0), Vector3(1.7, 0.03, 1.7))   # deck
	var prof := PackedVector2Array([Vector2(0.0, 1.22), Vector2(0.98, 1.22)])
	for i in 6:   # ribbed wall
		var y0 := 1.24 + i * 0.22
		prof.append(Vector2(1.0, y0))
		prof.append(Vector2(1.04, y0 + 0.04))
		prof.append(Vector2(1.04, y0 + 0.16))
		prof.append(Vector2(1.0, y0 + 0.2))
	prof.append_array(PackedVector2Array([Vector2(0.98, 2.58), Vector2(0.8, 2.7), Vector2(0.45, 2.77), Vector2(0.28, 2.79), Vector2(0.0, 2.79)]))
	k.lathe("polymer", black, Vector3.ZERO, Vector3.UP, prof, 28)
	k.lathe("polymer", black.lightened(0.05), Vector3(0, 2.79, 0), Vector3.UP, PackedVector2Array([Vector2(0.0, 0.07), Vector2(0.24, 0.07),
		Vector2(0.27, 0.05), Vector2(0.27, 0.0)]), 20)   # screw lid
	for i in 12:   # the lid's grip ribs
		var a := TAU * i / 12.0
		k.box("polymer", black, Vector3(cos(a) * 0.272, 2.82, sin(a) * 0.272), Vector3(0.012, 0.05, 0.03), Basis(Vector3.UP, -a))
	k.tube("polymer", Color(0.85, 0.85, 0.82), PackedVector3Array([Vector3(0.55, 2.74, 0.0), Vector3(0.65, 2.95, 0.0),
		Vector3(1.3, 2.95, 0.0), Vector3(1.3, 0.0, 0.0)]), 0.025, 8)   # PVC inlet down to the roof
	k.tube("polymer", Color(0.85, 0.85, 0.82), PackedVector3Array([Vector3(0, 2.4, -1.03), Vector3(0, 2.4, -1.2), Vector3(0, 2.25, -1.25)]), 0.02, 8)   # overflow


## D-1341: an outdoor AC unit standing on two rubber blocks: an off-white steel case, the fan behind a round grille
## of rings and spokes on the front (+Z), louvred fins down one side, the refrigerant pipes in foam lagging out of
## the other side with a service-valve cover, a maker's badge, screws.
static func ac_unit(k: PartKit) -> void:
	var case := Color(0.78, 0.78, 0.74)
	var dark := Color(0.05, 0.05, 0.055)
	k.box("rubber", Color(0.06, 0.06, 0.06), Vector3(-0.3, 0.03, 0.0), Vector3(0.12, 0.06, 0.6))
	k.box("rubber", Color(0.06, 0.06, 0.06), Vector3(0.3, 0.03, 0.0), Vector3(0.12, 0.06, 0.6))
	k.box("paint", case, Vector3(0, 0.47, 0), Vector3(0.88, 0.82, 0.62))
	k.box("paint", case.darkened(0.08), Vector3(0, 0.885, 0), Vector3(0.9, 0.02, 0.64))   # lid lip
	var c := Vector3(-0.08, 0.47, 0.312)
	k.cyl("polymer", dark, c - Vector3(0, 0, 0.004), c, 0.27, -1.0, 28)                    # the dark fan hole
	k.cyl("polymer", Color(0.2, 0.2, 0.21), c - Vector3(0, 0, 0.06), c - Vector3(0, 0, 0.05), 0.06, -1.0, 12)   # hub
	for i in 3:   # fan blades behind the grille
		var a := TAU * i / 3.0 + 0.3
		k.box("polymer", Color(0.16, 0.16, 0.17), c - Vector3(0, 0, 0.055) + Vector3(cos(a), sin(a), 0) * 0.15,
			Vector3(0.2, 0.09, 0.01), Basis(Vector3.FORWARD, a) * Basis(Vector3.RIGHT, 0.4))
	for r: float in [0.07, 0.13, 0.19, 0.25]:   # grille rings
		var ring := PackedVector3Array()
		for j in 25:
			var a := TAU * j / 24.0
			ring.append(c + Vector3(cos(a) * r, sin(a) * r, 0.01))
		k.tube("metal_dark", Color(0.12, 0.12, 0.12), ring, 0.0035, 5, false)
	for j in 4:   # grille spokes
		var a := TAU * j / 4.0 + PI * 0.25
		k.tube("metal_dark", Color(0.12, 0.12, 0.12), PackedVector3Array([c + Vector3(0, 0, 0.012), c + Vector3(cos(a), sin(a), 0) * 0.27 + Vector3(0, 0, 0.012)]), 0.004, 5)
	for j in 12:   # louvres down the right of the front
		k.box("paint", case.darkened(0.25), Vector3(0.33, 0.18 + j * 0.052, 0.312), Vector3(0.14, 0.012, 0.012), Basis(Vector3.RIGHT, 0.5))
	k.box("metal_bright", Color(0.7, 0.7, 0.72), Vector3(-0.32, 0.8, 0.312), Vector3(0.1, 0.025, 0.004))   # badge
	for p: Vector3 in [Vector3(-0.42, 0.85, 0.31), Vector3(0.42, 0.85, 0.31), Vector3(-0.42, 0.1, 0.31), Vector3(0.42, 0.1, 0.31)]:
		k.bolt(p, Vector3.BACK, 0.006)
	# the pipes out of the right side: copper in black foam, under a valve cover, bending down and away
	k.box("paint", case.darkened(0.1), Vector3(0.45, 0.3, -0.12), Vector3(0.03, 0.2, 0.22))
	for d: float in [-0.05, 0.05]:
		k.tube("rubber", Color(0.04, 0.04, 0.04), PackedVector3Array([Vector3(0.46, 0.3 + d, -0.12), Vector3(0.6, 0.3 + d, -0.12),
			Vector3(0.66, 0.2 + d, -0.16), Vector3(0.68, 0.04, -0.25)]), 0.022, 8)


## D-1341: a terracotta pot (rim, a darker band of damp at the foot, dark soil) with a leafy plant: arching
## lance-shaped leaves round a few stems. `kind` 0 is a broad-leaf plant, 1 a spiky one.
static func potted_plant(k: PartKit, kind: int) -> void:
	var clay := Color(0.5, 0.25, 0.15)
	k.lathe("raw", clay, Vector3.ZERO, Vector3.UP, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0),
		Vector2(0.22, 0.38), Vector2(0.25, 0.39), Vector2(0.255, 0.45), Vector2(0.225, 0.455), Vector2(0.21, 0.43)]), 20)
	k.lathe("raw", clay.darkened(0.35), Vector3(0, 0.002, 0), Vector3.UP, PackedVector2Array([Vector2(0.172, 0.0), Vector2(0.185, 0.06)]), 20, 0.0, false)
	k.cyl("raw", Color(0.07, 0.05, 0.035), Vector3(0, 0.40, 0), Vector3(0, 0.415, 0), 0.212, -1.0, 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + kind
	var leaves := 16 if kind == 0 else 24
	for i in leaves:
		var a := TAU * i / leaves + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var base := Vector3(0, 0.41, 0) + out * rng.randf_range(0.0, 0.06)
		var rise := rng.randf_range(0.25, 0.6) if kind == 0 else rng.randf_range(0.45, 0.85)
		var reach := rng.randf_range(0.2, 0.38) if kind == 0 else rng.randf_range(0.1, 0.22)
		var tip := base + out * reach + Vector3(0, rise, 0)
		var mid := base.lerp(tip, 0.5) + Vector3(0, rise * 0.25, 0) - out * 0.03
		var col := Color(0.12, 0.26, 0.09).lerp(Color(0.2, 0.32, 0.1), rng.randf()).darkened(rng.randf_range(0.0, 0.3))
		k.tube("polymer", col.darkened(0.3), PackedVector3Array([base, mid]), 0.005, 4, false)   # stem
		var w := (rng.randf_range(0.045, 0.07) if kind == 0 else 0.018)
		var dir := (tip - mid).normalized()
		var side := dir.cross(Vector3.UP).normalized()
		if side.length() < 0.5:
			side = Vector3.RIGHT
		var length := mid.distance_to(tip) + (0.1 if kind == 0 else 0.0)
		var basis := Basis(side, dir, side.cross(dir).normalized())
		k.blob("plastic_gloss", col, mid.lerp(tip, 0.45), Vector3(w, length * 0.55, 0.006), basis, 0.6)   # the leaf


## D-1340: a park bench for two, built part by part: five teak seat slats and three back slats, weathered and each a
## slightly different shade, screwed to three cast-iron frames (front leg, curved rear leg running up into the back,
## seat rail, armrests at the ends), with coach bolts and rubber feet. Local frame: seat centre at the origin's
## x/z, the sitter facing −Z, the back toward +Z.
static func park_bench(k: PartKit) -> void:
	var iron := Color(0.07, 0.075, 0.08)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	for i in 5:   # seat slats, top at 0.46
		var z := -0.2 + i * 0.096
		var col := Color(0.4, 0.25, 0.14).darkened(rng.randf_range(0.0, 0.25))
		k.box("wood", col, Vector3(0, 0.447, z), Vector3(2.12, 0.026, 0.082))
	for i in 3:   # back slats, leaning back
		var h := 0.6 + i * 0.12
		var z := 0.24 + (h - 0.6) * 0.22
		var col := Color(0.4, 0.25, 0.14).darkened(rng.randf_range(0.0, 0.25))
		k.box("wood", col, Vector3(0, h, z), Vector3(2.12, 0.085, 0.024), Basis(Vector3.RIGHT, -0.22))
	for x: float in [-0.98, 0.0, 0.98]:
		var end := absf(x) > 0.5
		k.tube("metal_dark", iron, PackedVector3Array([Vector3(x, 0.0, -0.19), Vector3(x, 0.2, -0.2), Vector3(x, 0.43, -0.21)]), 0.022, 8)    # front leg
		k.tube("metal_dark", iron, PackedVector3Array([Vector3(x, 0.0, 0.26), Vector3(x, 0.25, 0.22), Vector3(x, 0.43, 0.2),
			Vector3(x, 0.62, 0.25), Vector3(x, 0.86, 0.3)]), 0.022, 8)                                                                    # rear leg into the back
		k.box("metal_dark", iron, Vector3(x, 0.423, 0.0), Vector3(0.035, 0.028, 0.46))                                                   # seat rail
		for f: float in [-0.19, 0.26]:
			k.cyl("rubber", Color(0.04, 0.04, 0.04), Vector3(x, 0.0, f), Vector3(x, 0.012, f), 0.03, -1.0, 8)                           # foot
		for i in 5:
			k.bolt(Vector3(x, 0.461, -0.2 + i * 0.096), Vector3.UP, 0.007)
		if end:   # armrest: a post up from the seat rail, the rest running back to the frame
			k.tube("metal_dark", iron, PackedVector3Array([Vector3(x, 0.43, -0.17), Vector3(x, 0.6, -0.19), Vector3(x, 0.66, -0.12),
				Vector3(x, 0.66, 0.12), Vector3(x, 0.66, 0.24)]), 0.018, 8)
			k.box("wood", Color(0.36, 0.22, 0.12), Vector3(x, 0.685, 0.03), Vector3(0.06, 0.022, 0.36))                               # wooden arm pad


static func _solid(root: Node3D, pos: Vector3, size: Vector3, mat: Material, show := true) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	if show:
		var box := BoxMesh.new()
		box.size = size
		NightKit.mesh(body, box, mat, Vector3.ZERO)
	root.add_child(body)


static func _light(root: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.position = pos
	root.add_child(l)


## Kalapur at midnight: tower blocks with lit windows all around and below, a few taller than this roof, red lights
## on the tallest, and one neon sign across the road. Screens only (no collision), seeded so it never changes.
static func _city(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2402
	var mats := [NightKit.brick(Color("4a4f5a"), 0.45), NightKit.brick(Color("5a3328"), 0.35), NightKit.brick(Color("3f4652"), 0.55)]
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("brick_size", Vector2(0.7, 0.35))
		m.set_shader_parameter("lit_energy", 2.4)
		m.set_shader_parameter("origin", Vector3(0, -45, 0))
	var red := NightKit.glow_mat(Color(1.0, 0.1, 0.08), 8.0)
	for i in 46:
		var a := TAU * i / 46.0 + rng.randf_range(-0.05, 0.05)
		var dist := rng.randf_range(40.0, 190.0)
		var size := Vector3(rng.randf_range(14, 30), rng.randf_range(30, 95), rng.randf_range(14, 26))
		var base := -45.0                    # this roof is ~45 m up
		var pos := Vector3(cos(a) * dist, base + size.y * 0.5, sin(a) * dist)
		if pos.z < -20.0 and pos.z > -75.0 and absf(pos.x + 14.0 * pos.z / -46.0) < 32.0:
			continue                         # nothing in front of the sign's building, or through it (D-1600)
		var box := BoxMesh.new()
		box.size = size
		var mi := NightKit.mesh(root, box, mats[i % mats.size()], pos, Vector3(0, a, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if base + size.y > 8.0:
			var beacon := SphereMesh.new()
			beacon.radius = 0.4
			beacon.height = 0.8
			NightKit.mesh(root, beacon, red, pos + Vector3(0, size.y * 0.5 + 0.4, 0))
	# Across the road, a little lower: an old office block with the tea company's board on its roof (letters hung in the
	# air here, half hidden by a tower).
	var block := BoxMesh.new()
	block.size = Vector3(34, 44, 18)
	NightKit.mesh(root, block, mats[1], Vector3(-14, base_y(44.0, -1.5), -56)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look(root, "date_roof_sign", Vector3(-14, -1.5, -48.5), 0.0, func(k: PartKit) -> void: DateParts.roof_sign(k, 19.0))
	var streets := QuadMesh.new()
	streets.size = Vector2(760, 760)
	streets.orientation = PlaneMesh.FACE_Y
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://game/art/shaders/streets_below.gdshader")
	NightKit.mesh(root, streets, sm, Vector3(0, -44.9, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sign := Label3D.new()
	sign.text = "CHAI · 24 HRS"
	sign.font_size = 220
	sign.pixel_size = 0.0128
	sign.modulate = Color(1.5, 0.95, 0.5)
	sign.outline_size = 0
	sign.position = Vector3(-14, 1.85, -48.4)
	root.add_child(sign)


## The middle height of a building `h` tall whose roof is at `top`.
static func base_y(h: float, top: float) -> float:
	return top - h * 0.5
