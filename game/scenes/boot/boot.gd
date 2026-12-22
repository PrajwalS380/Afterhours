extends Control
## First screen of the game.
## Stage 0: proves the APK installs and runs, and shows exactly which build is on the phone.

const BuildInfo := preload("res://game/core/build_info.gd")
const DevConnect := preload("res://game/core/dev_connect.gd")

const COLOR_BG := Color("0b0d14")
const COLOR_NEON := Color("ff3d7f")
const COLOR_TEXT := Color("c8cde0")
const COLOR_MUTED := Color("7f8aa8")
const COLOR_STATUS := Color("3de0ff")

var _status_label: Label
var _connect_button: Button
var _error_label: Label
var _last_back_ms := -10000
var _me_button: Button
var _people_button: Button
var _phone_button: Button
var _party_button: Button
var _store_button: Button
var _alerts_button: Button
var _alerts_timer: Timer
var _level := 0
var _username := ""
var _page: Control                   ## a social page open over the menu (profile, connections…)
var api = SocialApi.new()
var _side: VBoxContainer             ## top-left under the logo: event banner (B-25) and challenges (B-22)


func _ready() -> void:
	EventBus.back_requested.connect(_on_back)
	if NetService.is_server_mode():
		# Same project, two roles (OPS-004): the server build skips all UI.
		get_tree().change_scene_to_file.call_deferred("res://game/server/server_main.tscn")
		return
	print("AFTERHOURS boot: ", build_summary())
	# First launch "3:17" (DR-001/003): the intro opens before anything else, once per app start (its short version
	# on later launches). Only when the lobby is the running scene, so tests that build the lobby stay in it.
	if get_tree().current_scene == self and not IntroScene.shown_this_run:
		IntroScene.shown_this_run = true
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/intro/intro.tscn")
		return
	_build_ui()
	EventBus.backend_status_changed.connect(_on_status_changed)
	EventBus.net_status_changed.connect(_on_status_changed)
	EventBus.net_latency_changed.connect(func(_ms: int) -> void: _refresh_status())
	_refresh_status()
	print("AFTERHOURS boot: ", build_summary())
	if not bool(Settings.get_value("profile", "intro_seen")):   # ACC-007: intro first, then sign-in and the age check
		var intro := IntroScreen.new()
		add_child(intro)
		intro.done.connect(func() -> void:
			intro.queue_free()
			_sign_in_and_load())
		return
	_sign_in_and_load.call_deferred()


static func build_summary() -> String:
	return "v%s · build %d · %s" % [BuildInfo.VERSION, BuildInfo.BUILD_NUMBER, BuildInfo.COMMIT]


## Modes for the Play button (HUB-002): id, name, details. Player counts and wait times come from the server later.
const MODES := [
	["online", "LAST CALL · Online", "Duos with real players · 12 players · extract before 4:00 AM"],
	["ranked", "LAST CALL · Ranked", "Level 10+ · real players only, no bots · rank points · leaving costs more"],   # MM-011
	["bots", "LAST CALL · vs bots", "The full match against bots — no server needed"],
	["night_shift", "Night Shift · Online", "Short rounds, a new partner each round · privately pick who you'd play with again"],   # FUT-001
	["clue_hunt", "Clue Hunt · Online", "Duos race for one case's 5 clues · get out with them to decode"],
	["case_files", "Case Files", "Short cases against bots: find the clues, then work out who did it"],
	["clue_hunt_bots", "Clue Hunt · vs bots", "Race bot duos for the case's 5 clues and get out with them"],
	["job", "The Glass Towers Job · Online", "Your party is the crew (up to 4) · crew bots fill empty seats"],
	["job_bots", "The Glass Towers Job · vs bots", "Your crew of four: approach, breach, hold the vault, escape"],
	["last_train_bots", "LAST TRAIN · vs bots", "Three duos on a moving train · get off at a station with the strongbox"],   # FUT-006
	["territory_bots", "TERRITORY ZERO · vs bots", "6v6 capture-and-hold in a container yard · respawn in waves"],   # FUT-007
	["practice", "Bot Practice", "Short fights against bots to warm up"],
	["training", "Training Range", "Try weapons, movement and controls"],
	["contracts", "Solo Contracts", "This week's three challenges · offline, for stars only"],
]

var _mode := "bots"
var _play_button: Button
var _mode_label: Label
var backdrop                         ## RoyalBackdrop (D-1556), HideoutRoom (DR-010, My room) or, with the classic menu on, LobbyBackdrop
var hideout: HideoutRoom             ## null outside My room
var royal: RoyalBackdrop             ## D-1556: the Royal Terrace, the lobby unless the classic menu or My room is on
static var in_room := false          ## My room is open (the hideout, DR-010)
var _brand: Control
var _info: Control
var _play_box: Control
var _top: Control


## The lobby (HUB-001): a rooftop at night with your avatar, a big Play button with the chosen mode,
## people and profile top-right, and developer tools under "More".
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = COLOR_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if classic_menu():
		backdrop = LobbyBackdrop.new()
	elif not in_room:
		royal = RoyalBackdrop.new()
		backdrop = royal
	else:
		hideout = HideoutRoom.new()
		hideout.object_tapped.connect(_on_hideout_object)
		hideout.life_picked.connect(_on_life_picked)
		backdrop = hideout
	add_child(backdrop)

	var brand := VBoxContainer.new()
	brand.position = Vector2(32, 20)
	add_child(brand)
	_brand = brand
	var logo := UiKit.glow_label("AFTERHOURS", 54)   # D-1318: white letters with a neon glow
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	logo.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.add_child(logo)
	var tag := _make_label("The city wakes up at night.", 20, COLOR_TEXT)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tag.autowrap_mode = TextServer.AUTOWRAP_OFF
	brand.add_child(tag)
	_side = VBoxContainer.new()
	_side.position = Vector2(32, 118)
	_side.custom_minimum_size = Vector2(440, 0)
	_side.add_theme_constant_override("separation", 8)
	add_child(_side)

	# Bottom-right: PLAY + mode.
	var play_box := VBoxContainer.new()
	play_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	play_box.offset_left = -440
	play_box.offset_top = -230
	play_box.offset_right = -32
	play_box.offset_bottom = -28
	play_box.alignment = BoxContainer.ALIGNMENT_END
	play_box.add_theme_constant_override("separation", 8)
	add_child(play_box)
	_play_box = play_box
	_play_button = Button.new()
	_play_button.text = UiKit.t("PLAY")
	_play_button.custom_minimum_size = Vector2(0, 104)
	_play_button.add_theme_font_size_override("font_size", 44)
	_play_button.add_theme_color_override("font_color", COLOR_NEON)
	_play_button.pressed.connect(play)
	play_box.add_child(_play_button)
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	play_box.add_child(mode_row)
	_mode_label = _make_label("", 19, COLOR_TEXT)
	_mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mode_row.add_child(_mode_label)
	var change := Button.new()
	change.text = UiKit.t("Mode")
	change.custom_minimum_size = Vector2(120, 56)
	change.add_theme_font_size_override("font_size", 20)
	change.pressed.connect(open_mode_select)
	mode_row.add_child(change)

	# Bottom-left: status, messages, More (dev tools).
	var info := VBoxContainer.new()
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	info.offset_left = 32
	info.offset_top = -170
	info.offset_right = 620
	info.offset_bottom = -28
	info.alignment = BoxContainer.ALIGNMENT_END
	add_child(info)
	_info = info
	_error_label = _make_label("", 17, COLOR_NEON)
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(_error_label)
	_status_label = _make_label("", 15, COLOR_MUTED)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info.add_child(_status_label)
	var more := Button.new()
	more.text = UiKit.t("More")
	more.custom_minimum_size = Vector2(130, 52)
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.add_theme_font_size_override("font_size", 18)
	more.pressed.connect(open_more)
	info.add_child(more)
	_mode = str(Settings.get_value("profile", "mode"))
	_show_mode()
	if not bool(Settings.get_value("profile", "tutorial_done")):
		_build_tutorial_card()
	elif wants_online_prompt():
		_build_online_prompt()

	# Top-right: who I am → my profile (PRO-001). Social pages open over the menu.
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left = -1100
	top.offset_top = 16
	top.offset_right = -20
	top.alignment = BoxContainer.ALIGNMENT_END
	add_child(top)
	_me_button = Button.new()
	_me_button.text = "…"
	_me_button.custom_minimum_size = Vector2(200, 60)
	_me_button.add_theme_font_size_override("font_size", 20)
	_me_button.add_theme_color_override("font_color", COLOR_NEON)
	_me_button.pressed.connect(_open_profile)
	_people_button = Button.new()
	_people_button.text = UiKit.t("People")
	_people_button.custom_minimum_size = Vector2(150, 60)
	_people_button.add_theme_font_size_override("font_size", 20)
	_people_button.disabled = true
	_people_button.pressed.connect(_open_people)
	_alerts_button = Button.new()
	_alerts_button.text = UiKit.t("Alerts")
	_alerts_button.custom_minimum_size = Vector2(130, 60)
	_alerts_button.add_theme_font_size_override("font_size", 20)
	_alerts_button.disabled = true
	_alerts_button.pressed.connect(_open_alerts)
	_store_button = Button.new()
	_store_button.text = UiKit.t("Store")
	_store_button.custom_minimum_size = Vector2(150, 60)
	_store_button.add_theme_font_size_override("font_size", 20)
	_store_button.add_theme_color_override("font_color", UiKit.WARN)
	_store_button.disabled = true
	_store_button.pressed.connect(open_store)
	top.add_child(_store_button)
	top.add_child(_alerts_button)
	_party_button = Button.new()
	_party_button.text = UiKit.t("Party")
	_party_button.custom_minimum_size = Vector2(130, 60)
	_party_button.add_theme_font_size_override("font_size", 20)
	_party_button.disabled = true
	_party_button.pressed.connect(open_party)
	top.add_child(_party_button)
	top.add_child(_people_button)
	_phone_button = Button.new()   # PHN-001: the in-game phone
	_phone_button.text = PhoneKit.app_name()
	_phone_button.custom_minimum_size = Vector2(130, 60)
	_phone_button.add_theme_font_size_override("font_size", 20)
	_phone_button.add_theme_color_override("font_color", UiKit.CYAN)
	_phone_button.disabled = true
	_phone_button.pressed.connect(open_phone)
	top.add_child(_phone_button)
	var look_button := Button.new()
	look_button.text = UiKit.t("Look")
	look_button.custom_minimum_size = Vector2(120, 60)
	look_button.add_theme_font_size_override("font_size", 20)
	look_button.pressed.connect(_open_avatar_creator)
	top.add_child(look_button)
	var emote_button := Button.new()   # AVA-009: emotes on my rooftop avatar
	emote_button.text = UiKit.t("Emote")
	emote_button.custom_minimum_size = Vector2(120, 60)
	emote_button.add_theme_font_size_override("font_size", 20)
	emote_button.pressed.connect(toggle_emotes)
	top.add_child(emote_button)
	top.add_child(_me_button)
	_top = top
	# DR-049: the city clock, top centre, once the player has a World.
	night_clock = NightClockWidget.new()
	night_clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	night_clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	night_clock.offset_top = 92 if not hideout else 18
	add_child(night_clock)
	night_clock.first_sync.connect(_on_night_first_sync)
	night_clock.clock.dawn.connect(func(_n: int) -> void: show_night_report.call_deferred())
	night_clock.clock.phase_changed.connect(func(id: String) -> void:
		if id == "dusk":   # a new night starts while the menu is open
			play_radio_briefing.call_deferred())
	if hideout:   # the room is the menu: the flat buttons only come back with the classic menu (AC2)
		play_box.visible = false
		top.visible = false
		more.visible = false
		var out := UiKit.button("Terrace", 20, leave_room)      # back to the royal lobby
		out.name = "Terrace"
		RoyalUi.dress(out, 20)
		out.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		out.offset_left = -190
		out.offset_right = -24
		out.offset_top = 20
		out.offset_bottom = 78
		add_child(out)
		_show_tip.call_deferred()
	if royal:
		_dress_royal(more, change, look_button, emote_button)


## D-1556: the royal lobby. Who I am top left, the name top right, one gold START, everything else in the bar below.
func _dress_royal(more: Button, change: Button, look_button: Button, emote_button: Button) -> void:
	for c in _brand.get_children():
		c.visible = false
	var fade := TextureRect.new()                  # the bar sits on a soft dark edge
	var g := Gradient.new()
	g.set_color(0, Color(0.04, 0.01, 0.04, 0.0))
	g.set_color(1, Color(0.04, 0.01, 0.04, 0.82))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2.ZERO
	gt.fill_to = Vector2(0, 1)
	fade.texture = gt
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fade.offset_top = -210
	add_child(fade)
	move_child(fade, royal.get_index() + 1)
	var over := fade.duplicate() as TextureRect    # and the name on another at the top
	over.flip_v = true
	over.modulate.a = 0.75
	over.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	over.offset_bottom = 130
	add_child(over)
	move_child(over, royal.get_index() + 1)
	var mark := RoyalWordmark.new()
	mark.letter_h = 34.0
	mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mark.offset_right = -28
	mark.offset_left = -28 - mark.width()
	mark.offset_top = 24
	add_child(mark)
	_top.remove_child(_me_button)
	add_child(_me_button)
	RoyalUi.dress(_me_button, 20)
	_me_button.position = Vector2(28, 20)
	_me_button.custom_minimum_size = Vector2(250, 62)
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		(_me_button.get_theme_stylebox(st) as StyleBoxFlat).content_margin_left = 58
	var crown := RoyalUi.Icon.new()
	crown.id = "hero"
	crown.position = Vector2(14, 14)
	crown.size = Vector2(32, 32)
	_me_button.add_child(crown)
	_side.position = Vector2(28, 98)
	_side.custom_minimum_size.x = 340
	var bar := HBoxContainer.new()
	bar.name = "Bar"
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bar.offset_left = 28
	bar.offset_top = -108
	bar.offset_bottom = -24
	bar.add_theme_constant_override("separation", 6)
	add_child(bar)
	_top.visible = false
	var hero := UiKit.button("Hero", 15, func() -> void: royal.switch_hero())
	hero.name = "Hero"
	var room := UiKit.button("My room", 15, enter_room)
	room.name = "MyRoom"
	var go := UiKit.button("Go out", 15, func() -> void: open_door())
	go.name = "GoOut"
	for it: Array in [[_store_button, "store"], [look_button, "look"], [hero, "hero"], [emote_button, "emote"], [_party_button, "party"],
			[_people_button, "people"], [_alerts_button, "alerts"], [_phone_button, "phone"], [room, "room"], [go, "go"], [more, "more"]]:
		var b: Button = it[0]
		if b.get_parent():
			b.get_parent().remove_child(b)
		b.size_flags_horizontal = Control.SIZE_FILL
		bar.add_child(b)
		RoyalUi.nav_item(b, it[1])
		b.custom_minimum_size.x = 74
	_play_button.text = UiKit.t("START")
	_play_button.custom_minimum_size.y = 96
	RoyalUi.dress_gold(_play_button, 46)
	_play_box.offset_left = -372
	_play_box.offset_top = -196
	_play_box.offset_bottom = -24
	_play_box.move_child(_play_button, 1)          # the mode sits above the button
	RoyalUi.dress(change, 18)
	_mode_label.add_theme_color_override("font_color", Color("fbeccb"))
	_mode_label.add_theme_color_override("font_outline_color", Color(0.05, 0.01, 0.04, 0.8))
	_mode_label.add_theme_constant_override("outline_size", 5)
	_info.offset_left = 28
	_info.offset_top = -200
	_info.offset_bottom = -114


func enter_room() -> void:
	in_room = true
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


func leave_room() -> void:
	in_room = false
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/boot/boot.tscn")


## Android back on the start menu: a second press within 2 s closes the app (no accidental exits).
func _on_back() -> void:
	if _page and is_instance_valid(_page):
		if (_page is UsernamePicker and (_page as UsernamePicker).first_time) or _page is AgeGate or _page is ConsentScreen \
				or (_page is AvatarCreator and (_page as AvatarCreator).first_time):
			return   # onboarding steps must be finished; back does nothing here
		if _page.name == "AdultsOnly":
			return
		_close_page()
		return
	var now := Time.get_ticks_msec()
	if now - _last_back_ms < 2000:
		get_tree().quit()
		return
	_last_back_ms = now
	_error_label.text = UiKit.t("Press back again to exit")


# ---------------------------------------------------------------- social entry (Stage 2)

## Signs in when a server is configured, then walks a new player through onboarding in the order of
## ACC-007: age (ACC-004) → terms & consent (ACC-005) → username (ACC-006). Each step only shows if needed.
func _sign_in_and_load() -> void:
	if not BackendService.is_configured():
		_set_me("Offline")
		return
	if BackendService.status != BackendService.Status.CONNECTED and not await BackendService.sign_in_dev():
		_set_me("Offline")
		return
	var st: Dictionary = await api.account_status()
	if not st.ok:
		_set_me("Offline")
		return
	# Enter the Night (DR-004): age at the door, papers at the table, and for a new player the mirror, the wall and
	# the jacket, all as scenes. A returning player whose papers changed sees only the table with those papers.
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	var blocked := int(st.data.get("blocked_until", 0))
	if blocked > 0 or OnboardingFlow.locked_until() > now_ms:
		if blocked > 0:
			OnboardingFlow.save_lock(blocked)
		EnterNight.start(get_tree(), {"blocked_until": maxi(blocked, OnboardingFlow.locked_until())})
		return
	var adult := bool(st.data.get("adult", false))
	if not adult or not st.data.get("consent_ok", false):
		var need: Array = OnboardingFlow.PAPERS.duplicate()
		if adult:
			var cs: Dictionary = await api.consent_status()
			if cs.ok:
				need = cs.data.get("need", need)
		# A player who never passed the door has no name or look yet: one walk through every scene.
		EnterNight.start(get_tree(), {"adult": adult, "need": need, "versions": st.data.get("versions", {}),
			"has_name": adult, "has_look": adult})
		return
	# Closed beta (B-26): after age and consent, a new tester enters an invite code while the playtest is closed.
	if api.has_method("beta_status"):
		var beta: Dictionary = await api.beta_status()
		if beta.ok and beta.data.get("gate_on", false) and not beta.data.get("redeemed", false):
			var code := InviteCodeScreen.new()
			code.api = api
			code.mode = "redeem"
			_show_page(code)
			code.redeemed.connect(func() -> void:
				_close_page()
				_sign_in_and_load())
			code.closed.connect(_close_page)
			return
	LiveOps.apply_status(st.data)
	Settings.sync_language_to_server()   # the server answers in the same language as the app (B-30)
	TutorialProgress.sync_to_account(api)   # ACC-003: a first night played as a guest moves to the account
	LiveOps.track("app_open")
	LiveOps.fetch_config()
	_measure_ping()
	var r: Dictionary = await api.profile_get()
	if not r.ok:
		_set_me("Offline")
		return
	# The look follows the account: a new phone gets it from the profile (AVA-010).
	var server_look := str(r.data.get("avatar_id", ""))
	if server_look.begins_with("v") and str(Settings.get_value("profile", "avatar")) == "":
		Settings.set_value("profile", "avatar", server_look)
		backdrop.show_avatar(server_look)
	var has_look := server_look != "" or str(Settings.get_value("profile", "avatar")) != ""
	if not r.data.get("has_username", false) or not has_look:
		EnterNight.start(get_tree(), {"adult": true, "need": [], "has_name": r.data.get("has_username", false),
			"has_look": has_look})       # the mirror and/or the wall, then the jacket (DR-004)
	else:
		_set_me(str(r.data.username))
		if TutorialProgress.in_progress():   # the first night was cut short: carry on at the last checkpoint
			get_tree().change_scene_to_file.call_deferred(TutorialProgress.next_scene())


## Under 18: the whole app stays closed (it's an 18+ product), with a clear, kind message.
func _show_adults_only() -> void:
	var p := UiKit.page("Adults only")
	(p.back as Button).visible = false
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label("AFTERHOURS is only for people aged 18 and over.", 28, UiKit.TEXT))
	body.add_child(UiKit.label("Thanks for being honest. You can't use the app with this account.", 20, UiKit.MUTED))
	p.root.name = "AdultsOnly"
	_show_page(p.root)
	_set_me("Offline")


func _set_me(name: String) -> void:
	_username = "" if name == "Offline" else name
	_me_button.text = (name + (" · Lv %d" % _level if _level > 0 else "")) if _username != "" else "Offline · profile needs the server"
	_me_button.disabled = _username == ""
	_people_button.disabled = _username == ""
	_phone_button.disabled = _username == ""
	_alerts_button.disabled = _username == ""
	_party_button.disabled = _username == ""
	_store_button.disabled = _username == ""
	if _username != "" and NightShiftScreen.open_on_menu:   # FUT-001: back between Night Shift rounds
		open_night_shift()
	elif _username != "" and PartyScreen.open_on_menu:   # "Play again" just formed a party
		PartyScreen.open_on_menu = false
		open_party()
	if _username != "" and AfterpartyScreen.requeue_mode != "":   # CON-003: an agreed rematch queues straight away
		var m := AfterpartyScreen.requeue_mode
		AfterpartyScreen.requeue_mode = ""
		_on_online_pressed(false, m)
	if _username != "":
		_start_alerts()
		refresh_party()
		_load_level()
		_load_coins()
		_load_challenges()
		_load_event()
		start_night_clock()


## Coin counter on the Store button (ECO-001).
func _load_coins() -> void:
	var r: Dictionary = await api.wallet_get()
	if r.ok:
		_show_coins(int(r.data.get("balance", 0)))


func _show_coins(coins: int) -> void:
	if is_instance_valid(_store_button):
		_store_button.text = (UiKit.t("Store") + "\n%d" % coins) if royal else UiKit.t("Store · %d") % coins


func open_store() -> StoreScreen:
	var screen := StoreScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(_close_page)
	screen.balance_changed.connect(_show_coins)
	return screen


## Today's challenges (PRG-003, Agent B's B-22): a small card with up to 3 daily goals; tap for all of them.
var challenges_card: PanelContainer


func _load_challenges() -> void:
	if not api.has_method("challenges_get"):   # test fakes of older lobby tests
		return
	var r: Dictionary = await api.challenges_get()
	if not r.ok or not is_inside_tree():
		return
	if is_instance_valid(challenges_card):
		challenges_card.queue_free()
	challenges_card = UiKit.card()
	var col := VBoxContainer.new()
	challenges_card.add_child(col)
	col.add_child(UiKit.label("Today's challenges", 18, UiKit.NEON))
	for l in ChallengesScreen.summary_lines(r.data):
		col.add_child(UiKit.label(l, 16, UiKit.TEXT))
	col.add_child(UiKit.button("All challenges", 18, open_challenges))
	_side.add_child(challenges_card)


func open_challenges() -> ChallengesScreen:
	var screen := ChallengesScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(func() -> void:
		_close_page()
		_load_challenges())
	screen.balance_changed.connect(_show_coins)
	return screen


## Event banner (LIVE-005, Agent B's B-25): a running event, else the newest news post (HUB-006); tap for the board.
var event_banner: Button


func _load_event() -> void:
	if not api.has_method("events_get"):
		return
	var r: Dictionary = await api.events_get()
	if not r.ok or not is_inside_tree():
		return
	var text := EventsScreen.lobby_banner(r.data, int(Time.get_unix_time_from_system() * 1000.0))
	if is_instance_valid(event_banner):
		event_banner.queue_free()
	if text == "":
		return
	event_banner = UiKit.button(text, 19, open_events)
	event_banner.add_theme_color_override("font_color", UiKit.CYAN)
	_side.add_child(event_banner)
	_side.move_child(event_banner, 0)


func open_events() -> EventsScreen:
	var screen := EventsScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(_close_page)
	screen.balance_changed.connect(_show_coins)
	return screen


## My level next to my name (PRG-001, Agent B's B-8).
func _load_level() -> void:
	var r: Dictionary = await api.progress_get()
	if r.ok and int(r.data.get("level", 0)) != _level:
		_level = int(r.data.get("level", 0))
		_me_button.text = _username + " · Lv %d" % _level


## Unread count on the Alerts button, checked now and every minute (HUB-005).
func _start_alerts() -> void:
	if _alerts_timer == null:
		_alerts_timer = Timer.new()
		_alerts_timer.wait_time = 60.0
		add_child(_alerts_timer)
		_alerts_timer.timeout.connect(refresh_alerts)
		_alerts_timer.start()
	refresh_alerts()


## DR-049: the night clock shows only when signed in with a World chosen; it hides itself until the server answers.
var night_clock: NightClockWidget


func start_night_clock() -> void:
	if night_clock == null:
		return
	var w = Settings.get_value("profile", "world_id")
	night_clock.api = api
	night_clock.world_id = str(w) if w != null and _username != "" else ""
	if night_clock.world_id == "":
		night_clock.visible = false
		return
	night_clock.refresh()


## AC8 / AC7 on arrival: the "happening now" card after 8:30 PM, and the last finished night's report if not seen yet.
func _on_night_first_sync() -> void:
	var c := night_clock.clock
	await show_night_report()
	if await play_radio_briefing():
		return
	if not NightNowCard.should_show(c, Time.get_ticks_msec(), night_clock.world_id) or is_instance_valid(_page):
		return
	NightNowCard.mark_seen(c, night_clock.world_id)
	var plan := ""
	if api.has_method("crew_plan_get"):
		var r: Dictionary = await api.crew_plan_get()
		var p = r.data.get("plan") if r.ok and r.data is Dictionary else null
		if p is Dictionary:
			plan = str(p.get("target", ""))
	if not is_instance_valid(night_clock) or is_instance_valid(_page):
		return
	var card := NightNowCard.new()
	card.clock = c
	card.plan_text = plan
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.offset_top = night_clock.offset_top + 130
	add_child(card)


## AC5: the 8 PM radio briefing, in the first half hour of the night, once per night per World. True when it played.
func play_radio_briefing() -> bool:
	if night_clock == null or night_clock.world_id == "" or not api.has_method("night_briefing"):
		return false
	var c := night_clock.clock
	var world := night_clock.world_id
	var heard = Settings.get_value("profile", "night_brief_heard")
	var d: Dictionary = (heard as Dictionary).duplicate() if heard is Dictionary else {}
	if not c.synced() or c.city_minutes(Time.get_ticks_msec()) >= 30.0 or int(d.get(world, -1)) == int(c.state.get("night", -1)) \
			or is_instance_valid(_page) or get_node_or_null("RadioBriefing") != null:
		return false
	d[world] = int(c.state.get("night", -1))
	Settings.set_value("profile", "night_brief_heard", d)
	var r: Dictionary = await api.night_briefing(world)
	if not r.ok or not r.data is Dictionary or not is_instance_valid(self):
		return false
	var plan := ""
	if api.has_method("crew_plan_get"):
		var pr: Dictionary = await api.crew_plan_get()
		var p = pr.data.get("plan") if pr.ok and pr.data is Dictionary else null
		if p is Dictionary:
			plan = str(p.get("target", ""))
	var radio := RadioBriefing.new()
	radio.brief = r.data
	radio.plan_text = plan
	radio.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	radio.grow_horizontal = Control.GROW_DIRECTION_BOTH
	radio.grow_vertical = Control.GROW_DIRECTION_BEGIN
	radio.offset_bottom = -30
	add_child(radio)
	return true


## AC7: the report of the night that just ended (at dawn, or at the next login). Nights with nothing of yours in them
## are only marked seen.
func show_night_report() -> void:
	if night_clock == null or night_clock.world_id == "" or not api.has_method("night_report") or not night_clock.clock.synced():
		return
	var world := night_clock.world_id
	var last := int(night_clock.clock.state.get("night", 0)) - 1
	var seen = Settings.get_value("profile", "night_report_seen")
	var d: Dictionary = (seen as Dictionary).duplicate() if seen is Dictionary else {}
	if last < 0 or int(d.get(world, -1)) >= last:
		return
	var r: Dictionary = await api.night_report(world, last)
	if not r.ok or not r.data is Dictionary:
		return
	d[world] = last
	Settings.set_value("profile", "night_report_seen", d)
	if not NightReportCard.has_content(r.data) or not is_instance_valid(self):
		return
	var card := NightReportCard.new()
	card.report = r.data
	add_child(card)


## HUB-001: party members stand next to you in the lobby. Checked on sign-in, after closing a page and every 20 s
## (60 s in low-data mode) while the menu is open.
var _party_timer: Timer


func refresh_party() -> void:
	if _party_timer == null:
		_party_timer = Timer.new()
		_party_timer.name = "PartyTimer"
		add_child(_party_timer)
		_party_timer.timeout.connect(refresh_party)
	_party_timer.start(60.0 if DataMeter.low_data() else 20.0)
	if backdrop == null or not backdrop.has_method("show_party"):
		return
	if _username == "":
		backdrop.show_party([], "")
		return
	if not api.has_method("party_get"):   # test doubles without parties
		return
	var r: Dictionary = await api.party_get()
	if not is_instance_valid(backdrop):
		return
	var party = r.data.get("party") if r.ok and typeof(r.data) == TYPE_DICTIONARY else null
	backdrop.show_party(party.get("members", []) if typeof(party) == TYPE_DICTIONARY else [], _username)


func refresh_alerts() -> void:
	if _username == "":
		return
	var r: Dictionary = await api.notifications_list()
	if r.ok:
		var unread := int(r.data.get("unread", 0))
		_alerts_button.text = UiKit.t("Alerts (%d)") % unread if unread > 0 else "Alerts"
		_alerts_button.add_theme_color_override("font_color", COLOR_NEON if unread > 0 else COLOR_TEXT)


func _open_alerts() -> void:
	var screen := NotificationsScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(func() -> void:
		_close_page()
		refresh_alerts())
	screen.open_requested.connect(func(kind: String, it: Dictionary) -> void:
		if kind == "night_shift_mutual":   # FUT-001: their card, where the normal Connect rules apply
			var card := PlayerCard.new()
			card.api = api
			card.user_id = str(it.get("from", {}).get("user_id", ""))
			_show_page(card)
			card.closed.connect(func() -> void:
				_close_page()
				refresh_alerts())
			return
		var people := ConnectionsScreen.new()
		people.api = api
		people.tab = ConnectionsScreen.Tab.REQUESTS if kind == "connection_request" else ConnectionsScreen.Tab.CHATS
		_show_page(people)
		people.closed.connect(func() -> void:
			_close_page()
			refresh_alerts())
		if kind in ["date_invite", "date_accepted"]:
			await get_tree().process_frame
			people.open_dates()
		if kind == "message" or kind == "connection_accepted":
			var who: Dictionary = it.get("from", {})
			await get_tree().process_frame
			people.open_chat(str(who.get("user_id", "")), str(who.get("username", ""))))
	if _username != "":
		NetService.player_name = _username


func _open_username_picker() -> void:
	var picker := UsernamePicker.new()
	picker.api = api
	picker.first_time = true
	_show_page(picker)
	picker.saved.connect(func(_name: String) -> void:
		_close_page()
		_sign_in_and_load())


func _open_avatar_creator(first_time := false) -> void:
	var creator := AvatarCreator.new()
	creator.api = api
	creator.first_time = first_time
	_show_page(creator)
	creator.closed.connect(_close_page)
	creator.saved.connect(func(code: String) -> void:
		_close_page()
		backdrop.show_avatar(code))


func _open_profile() -> void:
	var screen := ProfileScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(func() -> void:
		_close_page()
		_sign_in_and_load())
	screen.account_deleted.connect(func() -> void:
		_close_page()
		_set_me("Offline"))


## Night Shift (FUT-001): the screen polls for the session; each round it hands us the match to join.
func open_night_shift() -> NightShiftScreen:
	var screen := NightShiftScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(_close_page)
	screen.join.connect(func(m: Dictionary) -> void:
		NetService.player_name = _username
		var problem: String = await DevConnect.join(m)
		if not problem.is_empty():
			_error_label.text = problem
			return
		var LastCallScene := load("res://game/modes/last_call/last_call.gd")
		LastCallScene.online_next = true
		get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn"))
	return screen


## Party + ready check (MM-004). When everyone is ready, every member's app starts matchmaking.
func open_party() -> PartyScreen:
	var screen := PartyScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(_close_page)
	screen.private_room.connect(func() -> void: open_private_room())
	screen.start.connect(func() -> void:
		_close_page()
		if _mode == "job":
			open_job_approach(true, true)   # the leader's pick travels in the hello; the server uses the first crew member's
		else:
			await _on_online_pressed(true, _mode if _mode in ["clue_hunt", "ranked"] else "last_call"))
	return screen


## PHN-001: the six-app phone shell (the lobby's "phone" page is open_phone below).
func open_phone_shell() -> PhoneShell:
	var phone := PhoneShell.new()
	phone.api = api
	_show_page(phone)
	phone.closed.connect(_close_page)
	phone.case_play_requested.connect(_play_case)
	return phone
## AVA-009: a row of solo emotes above the Play button; tap one to play it, tap Emote again to hide the row.
var emote_bar: HBoxContainer


func toggle_emotes() -> HBoxContainer:
	if is_instance_valid(emote_bar):
		emote_bar.queue_free()
		emote_bar = null
		return null
	emote_bar = HBoxContainer.new()
	emote_bar.add_theme_constant_override("separation", 8)
	emote_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	emote_bar.offset_top = -230 if not royal else -250
	emote_bar.offset_bottom = -170 if not royal else -190
	emote_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	for e in Emotes.solo():
		var id: String = e
		if royal and not HeroFigure.EMOTE_S.has(id):
			continue                    # nobody lies down on the terrace
		emote_bar.add_child(UiKit.button(Emotes.label(id), 20, func() -> void: backdrop.play_emote(id)))
	add_child(emote_bar)
	return emote_bar


func _open_people() -> void:
	var screen := ConnectionsScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(_close_page)


func _show_page(page: Control) -> void:
	_close_page()
	_page = page
	add_child(page)


func _close_page() -> void:
	if _page and is_instance_valid(_page):
		_page.queue_free()
		refresh_party()   # the party may have changed on that page
	_page = null


# ---------------------------------------------------------------- first-time tutorial (ACC-007)

var tutorial_card: PanelContainer


func _build_tutorial_card() -> void:
	tutorial_card = UiKit.card()
	tutorial_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	tutorial_card.offset_left = 32
	tutorial_card.offset_right = 470
	tutorial_card.offset_top = -40
	tutorial_card.offset_bottom = 110
	var col := VBoxContainer.new()
	tutorial_card.add_child(col)
	col.add_child(UiKit.label("New here? A 2-minute tutorial teaches moving, vaulting and shooting.", 19, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiKit.button("Start tutorial", 20, start_tutorial))
	row.add_child(UiKit.button("Skip", 20, skip_tutorial))
	add_child(tutorial_card)


func start_tutorial() -> void:
	load("res://game/scenes/training/training_range.gd").tutorial_next = true
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/training/training_range.tscn")


## ACC-007 step 3: after the tutorial and a bot match, invite the player to their first online match (once).
static func wants_online_prompt() -> bool:
	return bool(Settings.get_value("profile", "tutorial_done")) and bool(Settings.get_value("profile", "bot_match_done")) \
		and not bool(Settings.get_value("profile", "online_played")) and not bool(Settings.get_value("profile", "online_prompt_off"))


var online_prompt: PanelContainer


func _build_online_prompt() -> void:
	online_prompt = UiKit.card()
	online_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	online_prompt.offset_left = 32
	online_prompt.offset_right = 470
	online_prompt.offset_top = -40
	online_prompt.offset_bottom = 110
	var col := VBoxContainer.new()
	online_prompt.add_child(col)
	col.add_child(UiKit.label("Ready for real players? Your first online LAST CALL is one tap away.", 19, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiKit.button("Play online", 20, play_first_online))
	row.add_child(UiKit.button("Later", 20, dismiss_online_prompt))
	add_child(online_prompt)


func play_first_online() -> void:
	_mode = "online"
	Settings.set_value("profile", "mode", "online")
	dismiss_online_prompt()
	_show_mode()
	play()


func dismiss_online_prompt() -> void:
	Settings.set_value("profile", "online_prompt_off", true)
	if online_prompt:
		online_prompt.queue_free()
		online_prompt = null


func skip_tutorial() -> void:
	Settings.set_value("profile", "tutorial_done", true)
	if tutorial_card:
		tutorial_card.queue_free()
		tutorial_card = null


# ---------------------------------------------------------------- play & modes (HUB-002)

func play() -> void:
	match _mode:
		"online": _on_online_pressed()
		"clue_hunt": _on_online_pressed(false, "clue_hunt")
		"ranked": _on_online_pressed(false, "ranked")
		"night_shift": open_night_shift()
		"practice": LoadingScreen.go(get_tree(), "res://game/scenes/practice/bot_practice.tscn", UiKit.t("BOT PRACTICE"), UiKit.t("Docks yard"))
		"training": LoadingScreen.go(get_tree(), "res://game/scenes/training/training_range.tscn", UiKit.t("TRAINING RANGE"), UiKit.t("Docks yard"))
		"case_files": open_case_files()
		"job_bots": open_job_approach()
		"job": open_job_approach(true)
		"contracts": open_contracts()
		"territory_bots": LoadingScreen.go(get_tree(), "res://game/modes/territory/territory.tscn", UiKit.t("TERRITORY"), UiKit.t("Against bots"))
		"last_train_bots": LoadingScreen.go(get_tree(), "res://game/modes/last_train/last_train.tscn", UiKit.t("LAST TRAIN"), UiKit.t("Against bots"))
		"clue_hunt_bots":
			load("res://game/modes/last_call/last_call.gd").mode_next = "clue_hunt"
			LoadingScreen.go(get_tree(), "res://game/modes/last_call/last_call.tscn", UiKit.t("CLUE HUNT"), UiKit.t("Harbour · against bots"))
		_: LoadingScreen.go(get_tree(), "res://game/modes/last_call/last_call.tscn", UiKit.t("LAST CALL"), UiKit.t("Harbour · 1:00–4:00 AM"))


## Case Files (SYS-M7): pick or continue a case, then play it against bots.
func open_case_files() -> CaseFilesScreen:
	var cf := CaseFilesScreen.new()
	add_child(cf)
	cf.closed.connect(cf.queue_free)
	cf.play_requested.connect(_play_case)
	return cf


## Starts a Case Files match (from the Case Files screen or the phone's Evidence app).
func _play_case(c: Dictionary) -> void:
	var LastCallScene := load("res://game/modes/last_call/last_call.gd")
	LastCallScene.mode_next = "case_file"
	LastCallScene.case_next = c
	get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn")


## The heist (DR-016): pick the approach, then go (AC2). Quiet: fewer guards, the alarm is the threat. Loud: charges,
## faster, the police come sooner.
func open_job_approach(online := false, from_party := false) -> Control:
	var p := UiKit.page("How do you go in?")
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label("The Glass Towers bank vault. Four bags of cash, a drill, guards, and the police on their way.", 20, UiKit.TEXT))
	for a in [["quiet", "Quiet night entry", "Fewer guards. Hack the door panel. The alarm is the threat."],
			["loud", "Loud entry", "Blow the door with a charge. Faster, but the police come sooner."]]:
		var id: String = a[0]
		var b := UiKit.button("%s\n%s" % [UiKit.t(a[1]), UiKit.t(a[2])], 20, func() -> void:
			_close_page()
			if online:
				NetService.match_approach = id
				await _on_online_pressed(from_party, "job")
				return
			load("res://game/modes/job/job_scene.gd").approach_next = id
			get_tree().change_scene_to_file.call_deferred("res://game/modes/job/job.tscn"))
		b.name = "Approach_" + id
		b.custom_minimum_size = Vector2(0, 100)
		body.add_child(b)
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	return p.root


## Solo Contracts (SP-004): this week's three, with this phone's best stars. Start opens the run.
func open_contracts() -> Control:
	var p := UiKit.page("Solo Contracts")
	var week := SoloContracts.current_week()
	p.body.add_child(UiKit.label("New contracts every Monday. Offline, just for stars: nothing is earned.", 18, UiKit.MUTED))
	for row in SoloContracts.menu(week):
		p.body.add_child(UiKit.section(str(row.title)))
		p.body.add_child(UiKit.label(str(row.goal), 18, UiKit.TEXT))
		p.body.add_child(UiKit.label(UiKit.t("Best: %s") % SoloContracts.stars_text(int(row.best)), 18, UiKit.NEON))
		var kind: String = row.kind
		p.body.add_child(UiKit.button("Start", 22, func() -> void: start_contract(kind)))
	p.back.pressed.connect(_close_page)
	_show_page(p.root)
	return p.root


func start_contract(kind: String) -> void:
	ContractRun.next_kind = kind
	ContractRun.next_week = -1
	get_tree().change_scene_to_file.call_deferred("res://game/modes/contracts/contract_run.tscn")


func set_mode(id: String) -> void:
	_mode = id
	Settings.set_value("profile", "mode", id)
	_show_mode()


## Modes that ship switched off: they only appear once the owner turns on the flag `mode_<id>` (HUB-002 AC4).
const MODES_OFF_BY_DEFAULT: Array = []


## HUB-002 AC4: the modes to show, from remote config, without a new app release. A flag `mode_<id>` = false hides a
## mode (true shows one that ships off); a value `mode_order` = ["clue_hunt", "online", …] puts those first.
## LAST CALL vs bots always stays, so there is always something to play. Pure: tests pass the config in.
static func visible_modes(modes: Array, flags: Dictionary, values: Dictionary) -> Array:
	var out := []
	for m in modes:
		var id: String = m[0]
		var key := "mode_" + id
		var on: bool = bool(flags[key]) if flags.has(key) else not MODES_OFF_BY_DEFAULT.has(id)
		if on or id == "bots":
			out.append(m)
	var order: Array = values.get("mode_order", []) if values.get("mode_order") is Array else []
	if not order.is_empty():
		var rank := func(m: Array) -> int:
			var i := order.find(m[0])
			return i if i >= 0 else order.size() + modes.find(m)
		out.sort_custom(func(a: Array, b: Array) -> bool: return rank.call(a) < rank.call(b))
	return out


func _modes() -> Array:
	return visible_modes(MODES, LiveOps.config.get("flags", {}), LiveOps.config.get("values", {}))


func _show_mode() -> void:
	for m in _modes():
		if m[0] == _mode:
			_mode_label.text = m[1]
			return
	_mode = "bots"   # the remembered mode was switched off: fall back to the one that always stays
	for m in MODES:
		if m[0] == "bots":
			_mode_label.text = m[1]


## Online modes → the server's queue name (HUB-002 stats).
const QUEUE_OF := {"online": "last_call", "clue_hunt": "clue_hunt"}


## "12 playing · 3 searching · usually about 20 s"
static func stats_line(st: Dictionary) -> String:
	var wait := int(st.get("wait_s", 0))
	var wait_text := UiKit.t("usually under 10 s") if wait < 10 else (UiKit.t("usually about %d s") % (roundi(wait / 5.0) * 5) if wait < 90 \
		else UiKit.t("usually about %d min") % roundi(wait / 60.0))
	return UiKit.t("%d playing · %d searching") % [int(st.get("playing", 0)), int(st.get("searching", 0))] + " · " + wait_text


var mode_cards := {}                  ## mode id → its button on the open "Choose a mode" page


## SP-006: with no backend, say what still works and that offline play earns nothing ("" when signed in).
static func offline_note(status: int) -> String:
	if status == BackendService.Status.CONNECTED:
		return ""
	return UiKit.t("You're offline. Training Range, Bot Practice and the vs-bots matches still work, but nothing offline earns XP, coins or achievements.")


func open_mode_select() -> Control:
	var p := UiKit.page("Choose a mode")
	mode_cards.clear()
	var note := offline_note(BackendService.status)
	if note != "":
		var l := UiKit.label(note, 18, UiKit.WARN)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(p.body as VBoxContainer).add_child(l)
	var grid := GridContainer.new()   # D-1321: two columns of mode tiles
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(p.body as VBoxContainer).add_child(grid)
	for m in _modes():
		var card := UiKit.button("%s\n%s" % [m[1], m[2]], 20)
		_style_mode_card(card, str(m[0]))
		card.toggle_mode = true
		card.button_pressed = m[0] == _mode
		var id: String = m[0]
		card.pressed.connect(func() -> void:
			set_mode(id)
			_close_page())
		grid.add_child(card)
		mode_cards[id] = card
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	if api.has_method("mm_stats") and api.signed_in():
		load_mode_stats()   # not awaited: the page opens at once, the numbers follow
	return p.root


## D-1321: a mode tile: text on the left, a stripe in the mode's colour (online pink, against bots cyan, solo
## amber), a small ONLINE / OFFLINE tag, and the chosen one outlined.
func _style_mode_card(card: Button, id: String) -> void:
	var online := id in ["online", "ranked", "night_shift", "clue_hunt", "job"]
	var solo := id in ["training", "contracts", "case_files"]
	var col := UiKit.NEON if online else (UiKit.WARN if solo else UiKit.CYAN)
	card.custom_minimum_size = Vector2(0, 118)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		var on := st in ["pressed", "hover_pressed"]
		box.bg_color = Color(col, 0.16) if on else (Color(0.11, 0.13, 0.19, 0.95) if st == "hover" else Color(0.07, 0.085, 0.13, 0.9))
		if st == "disabled":
			box.bg_color = Color(0.05, 0.06, 0.09, 0.6)
		box.border_width_left = 6
		box.border_color = Color(col, 0.35 if st == "disabled" else 1.0)
		if on:
			box.set_border_width_all(2)
			box.border_width_left = 6
		box.set_corner_radius_all(4)
		box.content_margin_left = 22
		box.content_margin_right = 96
		box.content_margin_top = 12
		box.content_margin_bottom = 12
		card.add_theme_stylebox_override(st, box)
	card.add_theme_color_override("font_pressed_color", Color.WHITE)
	card.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
	var tag := Label.new()
	tag.text = UiKit.t("ONLINE") if online else UiKit.t("OFFLINE")
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", col)
	tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tag.offset_left = -90
	tag.offset_right = -12
	tag.offset_top = 10
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(tag)


## HUB-002 AC2: player counts and typical wait on the online modes. No server → greyed with the reason.
func load_mode_stats() -> void:
	var r: Dictionary = await api.mm_stats()
	if not r.ok:
		return
	var modes: Dictionary = r.data.get("modes", {})
	for m in MODES:
		var id: String = m[0]
		if not QUEUE_OF.has(id) or not mode_cards.has(id) or not is_instance_valid(mode_cards[id]):
			continue
		var card: Button = mode_cards[id]
		if not r.data.get("servers_up", true):
			card.text = "%s\n%s" % [UiKit.t(m[1]), UiKit.t("No game server online right now — try a mode vs bots")]
			card.disabled = true
		elif modes.has(QUEUE_OF[id]):
			card.text = "%s\n%s\n%s" % [UiKit.t(m[1]), UiKit.t(m[2]), stats_line(modes[QUEUE_OF[id]])]
			card.custom_minimum_size.y = 120


## Developer and test tools, out of the way of players.
func open_more() -> Control:
	var p := UiKit.page("More")
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label("Dev build  " + build_summary(), 18, UiKit.MUTED))
	body.add_child(UiKit.label(UiKit.t("Built: %s · Channel: %s · Device: %s · %s") % [BuildInfo.BUILT_AT, BuildInfo.CHANNEL,
		OS.get_model_name(), OS.get_name()], 16, UiKit.MUTED))
	body.add_child(UiKit.button("G1 tests: look test + art corner", 20, func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/look_test/look_test.tscn")))
	if _username != "":
		var id_row := HBoxContainer.new()
		id_row.add_child(UiKit.label("Your player id: " + BackendService.user_id, 16, UiKit.MUTED))
		id_row.add_child(UiKit.button("Copy", 16, func() -> void: DisplayServer.clipboard_set(BackendService.user_id)))
		body.add_child(id_row)
		body.add_child(UiKit.button("My invite codes", 20, func() -> void:   # B-26: invite friends to the playtest
			var c := InviteCodeScreen.new()
			c.api = api
			c.mode = "mine"
			add_child(c)
			c.closed.connect(c.queue_free)))
		body.add_child(UiKit.button("Moderator tools (team only)", 20, func() -> void:
			var m := ModToolsScreen.new()
			m.api = api
			add_child(m)
			m.closed.connect(m.queue_free)))
		body.add_child(UiKit.button("Retention (team only)", 20, func() -> void:   # LIVE-002
			var rs := RetentionScreen.new()
			rs.api = api
			add_child(rs)
			rs.closed.connect(rs.queue_free)))
	_connect_button = UiKit.button("Connect to dev server", 20, _on_connect_pressed)
	body.add_child(_connect_button)
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	return p.root


func _menu_button(parent: Control, text: String, font_size: int, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(440, 84)   # big enough for a thumb
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_connect_pressed() -> void:
	if not is_instance_valid(_connect_button):
		return
	_connect_button.disabled = true
	_error_label.text = ""
	var problem: String = await DevConnect.run()
	_error_label.text = problem
	_connect_button.disabled = false
	_connect_button.text = UiKit.t("Reconnect")


## The Night Market hub (HUB-003): find an instance, connect, then walk in.
func open_hub() -> void:
	_close_page()
	_error_label.text = UiKit.t("Finding the Night Market…")
	NetService.player_name = _username if _username != "" else "Player-" + BackendService.get_device_id().right(4)
	var r: Dictionary = await api.hub_find()
	if not r.ok:
		_error_label.text = str(r.error)
		return
	var problem: String = await DevConnect.join(r.data)
	if not problem.is_empty():
		_error_label.text = problem
		return
	get_tree().change_scene_to_file.call_deferred("res://game/scenes/hub/hub.tscn")


## Private room (MM-007): when the owner starts, everyone's app joins the room's match.
func open_private_room() -> PrivateRoomScreen:
	var screen := PrivateRoomScreen.new()
	screen.api = api
	_show_page(screen)
	screen.closed.connect(_close_page)
	screen.start.connect(func(info: Dictionary) -> void:
		_close_page()
		_error_label.text = UiKit.t("Joining your room's match…")
		NetService.player_name = _username if _username != "" else "Player-" + BackendService.get_device_id().right(4)
		var problem: String = await DevConnect.join(info)
		if not problem.is_empty():
			_error_label.text = problem
			return
		if str(info.get("mode", "")) == "territory":   # FUT-007 (D-1206): a TERRITORY ZERO room
			load("res://game/modes/territory/territory_scene.gd").online_next = true
			get_tree().change_scene_to_file.call_deferred("res://game/modes/territory/territory.tscn")
			return
		if str(info.get("mode", "")) == "last_train":   # FUT-006 (D-1207): a LAST TRAIN room
			load("res://game/modes/last_train/last_train_scene.gd").online_next = true
			get_tree().change_scene_to_file.call_deferred("res://game/modes/last_train/last_train.tscn")
			return
		var LastCallScene := load("res://game/modes/last_call/last_call.gd")
		LastCallScene.online_next = true
		get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn"))
	return screen


## Online LAST CALL (Step 1.7): sign in, get the game server from Nakama, connect, then open the match.
func _on_online_pressed(from_party := false, mode := "last_call") -> void:
	_error_label.text = ""
	NetService.player_name = _username if _username != "" else "Player-" + BackendService.get_device_id().right(4)
	var on_status := func(text: String) -> void:
		if is_instance_valid(_error_label):
			_error_label.text = text
	var problem: String = await DevConnect.run(on_status, mode)
	if not problem.is_empty():
		_error_label.text = problem
		return
	if from_party:
		await api.party_ready(false)   # next match needs a fresh ready check
	if mode == "job":
		load("res://game/modes/job/job_scene.gd").online_next = true
		get_tree().change_scene_to_file.call_deferred("res://game/modes/job/job.tscn")
		return
	var LastCallScene := load("res://game/modes/last_call/last_call.gd")
	LastCallScene.online_next = true
	get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn")


func _on_status_changed(_status: int, _message: String) -> void:
	_refresh_status()


## MM-006 AC4: measure the ping to each region in the background and show it.
func _measure_ping() -> void:
	await RegionPing.refresh()
	if is_inside_tree():
		_refresh_status()


func _refresh_status() -> void:
	# D-1346: players see only the ping (MM-006 AC4); the backend / game-server lines are for testing and show with
	# SET → "Show performance".
	if not bool(Settings.get_value("graphics", "show_performance")):
		if NetService.latency_ms >= 0:
			_status_label.text = UiKit.t("Ping %d ms") % NetService.latency_ms
		else:
			_status_label.text = RegionPing.label()
		return
	_status_label.text = UiKit.t("Backend: %s — %s\nGame server: %s — %s") % [
		BackendService.status_name(), BackendService.status_message,
		NetService.status_name(), NetService.status_message,
	]
	if NetService.latency_ms >= 0:
		_status_label.text += " · ping %d ms" % NetService.latency_ms
	elif RegionPing.label() != "":
		_status_label.text += " · " + RegionPing.label()   # MM-006 AC4: the ping before a match


# ---------------------------------------------------------------- the hideout (DR-010): the room is the menu

static func classic_menu() -> bool:
	return bool(Settings.get_value("accessibility", "classic_menu"))


## Every object opens an existing screen; inside, the feature is on the first row (≤ 2 taps, AC1).
func _on_hideout_object(id: String) -> void:
	match id:
		"phone": open_phone()
		"wardrobe": _open_avatar_creator()
		"window": open_window()
		"stash": open_store()
		"calendar": open_events()
		"door": open_door()


## The phone on the bed: messages, people, crew, the Memory Book, the evidence board, settings.
func open_phone() -> Control:
	var p := PhoneKit.frame(PhoneKit.app_name())   # the realistic handset (PHN-001 AC3, D-1139)
	var body: VBoxContainer = p.body
	var online := _username != ""
	_add_role_call(body, online)
	_add_crew_offers(body, online)
	var rows := [
		["Alerts", _open_alerts, true], ["People", _open_people, true], ["Party", open_party, true],
		["Crew", func() -> void: _open_screen(CrewScreen.new()), true],
		["Memory Book", open_memory_book, false],
		["Notes", func() -> void: _open_screen(NotesApp.new()), false],   # DR-064: a notepad (and the Insider's drafts)
		["Evidence board", func() -> void:
			var e := EvidenceBoardScreen.new()
			e.case_id = str(Settings.get_value("profile", "last_case"))
			_open_screen(e), true],
		["Match history", func() -> void: _open_screen(MatchHistoryScreen.new()), true],
		["Contracts", func() -> void: _open_screen(ContractsScreen.new()), true],   # DR-051
		["Heists", func() -> void: _open_screen(HeistTargetsScreen.new()), false],   # DR-055 (practice works offline)
		["Police", func() -> void: _open_screen(PoliceScreen.new()), false],   # DR-058 (academy and practice calls offline)
		["Hacking", func() -> void: _open_screen(HackPracticeScreen.new()), false],   # DR-057 (practice deck offline)
		["Siege", func() -> void: _open_screen(SiegePlanningScreen.new()), false],   # DR-021 (practice siege offline)
		["Wars", func() -> void: _open_screen(WarsScreen.new()), true],   # DR-052/053: my crew's wars and HQ sieges
		["Fight club", func() -> void: _open_screen(FightClubScreen.new()), false],   # DR-019 (practice night offline)
		["Prison", func() -> void: _open_screen(PrisonScreen.new()), false],   # DR-061 (practice stay offline)
		["Business", func() -> void:
			var b := BusinessScreen.new()
			b.my_name = _username
			_open_screen(b), false],   # DR-070 (practice shifts offline)
		["Safehouse", func() -> void: _open_screen(SafehouseScreen.new()), false],   # DR-076 (practice raids offline)
		["Night Pass", func() -> void: _open_screen(NightPassScreen.new()), true],   # PRG-005
		["Profile", _open_profile, true],
		["Store", open_store, true],
		["Settings", open_settings, false],
		["More", open_more, false],
	]
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 12)
	body.add_child(grid)
	for r in rows:
		var b := PhoneKit.icon_for(r[0])
		b.name = "Phone_" + str(r[0]).replace(" ", "")
		b.disabled = bool(r[2]) and not online
		var call_it: Callable = r[1]
		b.pressed.connect(func() -> void: call_it.call())
		grid.add_child(b)
	if not online:
		body.add_child(UiKit.label("No signal: messages, people and crews need the server.", 18, UiKit.MUTED))
	body.add_child(UiKit.button("Ask Meera for a tip", 20, func() -> void:
		_close_page()
		_show_tip(true)))
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	return p.root


## Tonight's plan at the top of the phone (DR-015 AC4): "I'm in" / "Can't tonight" are the second tap. Offline: the
## last copy, read-only (AC10). Nothing is shown when there's no plan.
func _add_role_call(body: VBoxContainer, online: bool) -> void:
	var cached := PlanningTableScreen.cached_plan()
	var card := RoleCallCard.new(cached, true)
	card.read_only = not online
	card.cached_at = PlanningTableScreen.cached_at()
	card.visible = not cached.is_empty() and str(cached.get("status", "")) == "pinned"
	card.render()
	body.add_child(card)
	card.answered.connect(func(what: String, sid: String) -> void:
		var r: Dictionary = await api.crew_plan_answer(what, sid)
		if r.ok and is_instance_valid(card):
			PlanningTableScreen.save_cache(r.data.get("plan", {}))
			card.set_plan(r.data.get("plan", {})))
	card.start_job.connect(_start_planned_job)
	if not online:
		return
	var r: Dictionary = await api.crew_plan_get()
	if not is_instance_valid(card):
		return
	var plan: Dictionary = r.data.get("plan") if r.ok and r.data.get("plan") is Dictionary else {}
	if r.ok:
		PlanningTableScreen.save_cache(plan)
	elif r.get("error", "") != "":
		plan = cached                     # not in a crew or no signal: keep what we had
	card.visible = not plan.is_empty() and str(plan.get("status", "")) == "pinned"
	card.set_plan(plan)


## Crew offers on the hideout phone (DR-014): one button to the crew page while offers wait. Hidden when none.
func _add_crew_offers(body: VBoxContainer, online: bool) -> void:
	var b := UiKit.button("", 21, func() -> void: _open_screen(CrewScreen.new()))
	b.name = "Phone_CrewOffers"
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_color_override("font_color", UiKit.WARN)
	b.visible = false
	body.add_child(b)
	if not online:
		return
	var r: Dictionary = await api.crew_offers_list()
	if not is_instance_valid(b) or not r.ok:
		return
	var n := (r.data.get("offers", []) as Array).size()
	b.text = UiKit.t("1 crew offer waiting") if n == 1 else UiKit.t("%d crew offers waiting") % n
	b.visible = n > 0


## The plan's start (AC6): pick the plan's mode and open the party, where the ready check launches the crew.
func _start_planned_job(target: String) -> void:
	set_mode({"last_call": "online", "job": "job"}.get(target, "clue_hunt"))
	for c in get_children():
		if c is PlanningTableScreen:
			c.queue_free()
	open_party()


func _open_screen(screen: Control) -> void:
	screen.set("api", api)
	_show_page(screen)
	screen.connect("closed", _close_page)


func open_settings() -> void:
	var s := SettingsPanel.new()
	_show_page(s)
	s.closed.connect(_close_page)


## My own Memory Book (DR-010 AC5): the first night once it's done, then the people I've met.
func open_memory_book() -> Control:
	var p := UiKit.page("Memory Book")
	var body: VBoxContainer = p.body
	for m in MemoryMoments.all():   # moments I chose to keep (DR-061: walking out of prison)
		var mc := UiKit.card()
		var mcol := VBoxContainer.new()
		mc.add_child(mcol)
		mcol.add_child(UiKit.label(str(m.title), 22, UiKit.TEXT))
		mcol.add_child(UiKit.label(str(m.get("text", "")), 18, UiKit.MUTED))
		body.add_child(mc)
	if TutorialProgress.has("dawn"):
		var card := UiKit.card()
		var col := VBoxContainer.new()
		card.add_child(col)
		col.add_child(UiKit.label("The night it started", 24, UiKit.TEXT))
		col.add_child(UiKit.label("3:17 AM. A ledger, a container, a boat at dawn. Meera was there.", 18, UiKit.MUTED))
		body.add_child(card)
	elif MemoryMoments.all().is_empty():
		body.add_child(UiKit.label("Nothing yet. Nights you live through end up here.", 19, UiKit.MUTED))
	body.add_child(UiKit.label("Memories with other people live on their cards in People.", 18, UiKit.MUTED))
	var people := UiKit.button("People", 20, func() -> void: _open_people())
	people.disabled = _username == ""
	body.add_child(people)
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	return p.root


## The window: is the city awake (Stage A fixed session), my life, and tonight's Clue Hunt results.
func open_window() -> Control:
	var p := UiKit.page("Tonight")
	var body: VBoxContainer = p.body
	var now := Time.get_time_dict_from_system()
	var ses := HideoutLife.session(int(now.hour), int(now.minute))
	body.add_child(UiKit.label(ses.text, 24, UiKit.OK if ses.open else UiKit.MUTED))
	var life := HideoutLife.life()
	if life != "":
		var i := HideoutLife.info(life)
		body.add_child(UiKit.label(UiKit.t("Your life: %s · %s") % [i.name, i.twist], 19, UiKit.TEXT))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	body.add_child(list)
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	if _username == "":
		list.add_child(UiKit.label("Out there tonight: sign in to see the city's results.", 18, UiKit.MUTED))
		return p.root
	var r: Dictionary = await api.match_history()
	if not is_instance_valid(list):
		return p.root
	var hunts: Array = []
	if r.get("ok", false):
		for m in (r.get("data", {}) as Dictionary).get("matches", []):
			if str(m.get("mode", "")) == "clue_hunt":
				hunts.append(m)
	if hunts.is_empty():
		list.add_child(UiKit.label("No Clue Hunts for you yet tonight.", 18, UiKit.MUTED))
	for m in hunts.slice(0, 5):
		list.add_child(UiKit.label(MatchHistoryScreen.summary(m), 18, UiKit.TEXT))
	return p.root


## The door: no life yet → the lane and the three job-givers (AC4); otherwise, go out on a job.
func open_door() -> Control:
	if HideoutLife.life() == "" and hideout:
		hideout.show_lane()
		return null
	var p := UiKit.page("Go out")
	var body: VBoxContainer = p.body
	var life := HideoutLife.life()
	if life != "":
		body.add_child(UiKit.label(UiKit.t("Tonight's job (%s): %s") % [HideoutLife.info(life).name, HideoutLife.twist(life)], 20, UiKit.TEXT))
	var hq := UiKit.button("Crew HQ · the garage in the Chawl Lanes", 21, func() -> void: await open_crew_hq())
	hq.name = "Go_crew_hq"
	hq.custom_minimum_size = Vector2(0, 80)
	hq.disabled = _username == ""
	body.add_child(hq)
	var hub_b := UiKit.button("Night Market · walk around and meet people between matches", 21, func() -> void: await open_hub())
	hub_b.name = "Go_hub"
	hub_b.custom_minimum_size = Vector2(0, 80)
	hub_b.disabled = _username == ""
	body.add_child(hub_b)
	var pr := UiKit.button("Private room · play with your group using a code", 21, func() -> void: open_private_room())
	pr.name = "Go_private_room"
	pr.custom_minimum_size = Vector2(0, 80)
	pr.disabled = _username == ""
	body.add_child(pr)
	for m in MODES:
		var id: String = m[0]
		var b := UiKit.button("%s\n%s" % [m[1], m[2]], 20)
		b.name = "Go_" + id
		b.custom_minimum_size = Vector2(0, 92)
		b.pressed.connect(func() -> void:
			set_mode(id)
			_close_page()
			play())
		body.add_child(b)
	if hideout:
		body.add_child(UiKit.button("Change my life", 19, func() -> void:
			_close_page()
			hideout.show_lane()))
	(p.back as Button).pressed.connect(_close_page)
	_show_page(p.root)
	return p.root


## A life was picked in the lane: the first job is a Clue Hunt (online when signed in, else against bots).
func _on_life_picked(_id: String) -> void:
	hideout.show_room()
	var mode := first_job_mode(_username != "")
	if mode != "":
		Settings.set_value("profile", "first_job_done", true)
		set_mode(mode)
		play()


## The first job after picking a life (AC4): a Clue Hunt, online when signed in. "" once it's been done.
static func first_job_mode(signed_in: bool) -> String:
	if bool(Settings.get_value("profile", "first_job_done")):
		return ""
	return "clue_hunt" if signed_in else "clue_hunt_bots"


## Meera texts a tip on the phone (AC9): at most one per session in week 1, tapering, none after 2 weeks unless asked.
func _show_tip(asked := false) -> void:
	if hideout == null:
		return
	var text := HideoutLife.next_tip(int(Time.get_unix_time_from_system()), HideoutLife.this_session(), asked)
	hideout.show_tip(text)


# ---------------------------------------------------------------- crew HQ (DR-013, Stage A): the crew's garage is its menu

var crew_hq: CrewHQ


## Door → Crew HQ (2 taps from the hideout, AC1). No crew yet: the crew page, to found or join one.
func open_crew_hq() -> Control:
	var r: Dictionary = await api.crew_get()
	var crew = r.data.get("crew") if r.ok and typeof(r.data) == TYPE_DICTIONARY else null
	if not crew is Dictionary:
		_open_screen(CrewScreen.new())
		return null
	# DR-018: each HQ upgrade bought from the crew bank raises the HQ a level (only once the crew plays in a World).
	var world := str(Settings.get_value("profile", "world_id") if Settings.get_value("profile", "world_id") != null else "")
	if world != "":
		var b: Dictionary = await api.crew_bank_get(world)
		if b.ok:
			crew["hq_level"] = CrewBankScreen.hq_level(b.data.get("upgrades", []))
	return show_crew_hq(crew)


func show_crew_hq(crew: Dictionary) -> Control:
	var root := Control.new()
	root.name = "CrewHQPage"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crew_hq = CrewHQ.new()
	crew_hq.crew_name = str(crew.get("name", ""))
	crew_hq.emblem = maxi(int(str(crew.get("emblem", "emblem_1")).trim_prefix("emblem_")) - 1, 0)
	crew_hq.level = clampi(int(crew.get("hq_level", 1)), 1, 4)   # bought with the crew bank (DR-018)
	crew_hq.object_tapped.connect(_on_hq_station)
	root.add_child(crew_hq)
	var bar := HBoxContainer.new()
	bar.position = Vector2(24, 16)
	bar.add_theme_constant_override("separation", 16)
	root.add_child(bar)
	var back := UiKit.button("‹ Back", 22, _close_page)
	back.custom_minimum_size = Vector2(150, 60)
	bar.add_child(back)
	var title := UiKit.label(UiKit.t("%s · %s · %d members") % [crew_hq.crew_name, crew_hq.level_name(),
		(crew.get("members", []) as Array).size()], 26, UiKit.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 6)
	bar.add_child(title)
	_show_page(root)
	return root


## A station's screen opens over the HQ; closing it goes back to the HQ.
func _on_hq_station(id: String) -> void:
	var screen: Control
	match id:
		"planning":
			var t := PlanningTableScreen.new()
			t.start_job.connect(_start_planned_job)
			screen = t
		"evidence":
			var e := EvidenceBoardScreen.new()
			e.case_id = str(Settings.get_value("profile", "last_case"))
			screen = e
		"workbench":
			get_tree().change_scene_to_file.call_deferred("res://game/scenes/training/training_range.tscn")
			return
		"armoury": screen = CrewBankScreen.new()        # the lockers hold the crew bank (DR-018)
		"trophies":
			screen = _hq_info("Trophy shelf", [tr("Trophies are earned on jobs: solved cases, heists and wars. Nothing is bought."),
				tr("Members choose which of their Memory Book highlights to show here.")])
	if screen == null:
		return
	screen.set("api", api)
	add_child(screen)
	screen.connect("closed", screen.queue_free)


func _hq_info(title: String, lines: Array) -> Control:
	var p := UiKit.page(title)
	var wrap := InfoPage.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(p.root)
	for line in lines:
		(p.body as VBoxContainer).add_child(UiKit.label(str(line), 20, UiKit.TEXT))
	(p.back as Button).pressed.connect(func() -> void: wrap.closed.emit())
	return wrap


## A plain page that says when it's closed (for _on_hq_station).
class InfoPage extends Control:
	signal closed
	var api
