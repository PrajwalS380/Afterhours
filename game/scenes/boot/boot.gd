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
var _username := ""
var _page: Control                   ## a social page open over the menu (profile, connections…)
var api = SocialApi.new()


func _ready() -> void:
	EventBus.back_requested.connect(_on_back)
	if NetService.is_server_mode():
		# Same project, two roles (OPS-004): the server build skips all UI.
		get_tree().change_scene_to_file.call_deferred("res://game/server/server_main.tscn")
		return
	_build_ui()
	EventBus.backend_status_changed.connect(_on_status_changed)
	EventBus.net_status_changed.connect(_on_status_changed)
	EventBus.net_latency_changed.connect(func(_ms: int) -> void: _refresh_status())
	_refresh_status()
	print("AFTERHOURS boot: ", build_summary())
	_sign_in_and_load.call_deferred()


static func build_summary() -> String:
	return "v%s · build %d · %s" % [BuildInfo.VERSION, BuildInfo.BUILD_NUMBER, BuildInfo.COMMIT]


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = COLOR_BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	box.add_child(_make_label("AFTERHOURS", 72, COLOR_NEON))
	box.add_child(_make_label("The city wakes up at night.", 26, COLOR_TEXT))
	box.add_child(_make_label("Dev build  " + build_summary(), 18, COLOR_MUTED))
	box.add_child(_make_label("Built: %s · Channel: %s" % [BuildInfo.BUILT_AT, BuildInfo.CHANNEL], 16, COLOR_MUTED))
	box.add_child(_make_label("Device: %s · %s" % [OS.get_model_name(), OS.get_name()], 16, COLOR_MUTED))
	_status_label = _make_label("", 18, COLOR_STATUS)
	box.add_child(_status_label)

	# Buttons in a 2-column grid so everything fits a landscape phone screen (720 px high).
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	var last_call := _menu_button(grid, "LAST CALL  (vs bots)", 32, func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn"))
	last_call.add_theme_color_override("font_color", COLOR_NEON)
	_menu_button(grid, "LAST CALL online (dev server)", 24, _on_online_pressed)
	_menu_button(grid, "Training Range", 28, func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/training/training_range.tscn"))
	_menu_button(grid, "Bot Practice", 28, func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/practice/bot_practice.tscn"))
	_menu_button(grid, "G1 tests: look test + art corner", 20, func() -> void:
		get_tree().change_scene_to_file.call_deferred("res://game/scenes/look_test/look_test.tscn"))
	_connect_button = _menu_button(grid, "Connect to dev server", 22, _on_connect_pressed)

	_error_label = _make_label("", 16, COLOR_NEON)
	box.add_child(_error_label)

	# Top-right: who I am → my profile (PRO-001). Social pages open over the menu.
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left = -740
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
	_people_button.text = "People"
	_people_button.custom_minimum_size = Vector2(150, 60)
	_people_button.add_theme_font_size_override("font_size", 20)
	_people_button.disabled = true
	_people_button.pressed.connect(_open_people)
	top.add_child(_people_button)
	var look_button := Button.new()
	look_button.text = "Look"
	look_button.custom_minimum_size = Vector2(120, 60)
	look_button.add_theme_font_size_override("font_size", 20)
	look_button.pressed.connect(_open_avatar_creator)
	top.add_child(look_button)
	top.add_child(_me_button)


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
	_error_label.text = "Press back again to exit"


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
	if int(st.data.get("blocked_until", 0)) > 0:
		_show_adults_only()
		return
	if not st.data.get("adult", false):
		var gate := AgeGate.new()
		gate.api = api
		_show_page(gate)
		gate.passed.connect(func() -> void:
			_close_page()
			_sign_in_and_load())
		gate.blocked.connect(func(_until: int) -> void: _show_adults_only())
		return
	if not st.data.get("consent_ok", false):
		var consent := ConsentScreen.new()
		consent.api = api
		consent.versions = st.data.get("versions", {})
		_show_page(consent)
		consent.accepted.connect(func() -> void:
			_close_page()
			_sign_in_and_load())
		return
	var r: Dictionary = await api.profile_get()
	if not r.ok:
		_set_me("Offline")
		return
	# The look follows the account: a new phone gets it from the profile (AVA-010).
	var server_look := str(r.data.get("avatar_id", ""))
	if server_look.begins_with("v") and str(Settings.get_value("profile", "avatar")) == "":
		Settings.set_value("profile", "avatar", server_look)
	if not r.data.get("has_username", false):
		_open_username_picker()
	elif server_look == "" and str(Settings.get_value("profile", "avatar")) == "":
		_set_me(str(r.data.username))
		_open_avatar_creator(true)   # onboarding: quick avatar right after the name (ACC-007)
	else:
		_set_me(str(r.data.username))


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
	_me_button.text = name if _username != "" else "Offline · profile needs the server"
	_me_button.disabled = _username == ""
	_people_button.disabled = _username == ""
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
	creator.saved.connect(func(_code: String) -> void: _close_page())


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
	_page = null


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
	_connect_button.disabled = true
	_error_label.text = ""
	var problem: String = await DevConnect.run()
	_error_label.text = problem
	_connect_button.disabled = false
	_connect_button.text = "Reconnect"


## Online LAST CALL (Step 1.7): sign in, get the game server from Nakama, connect, then open the match.
func _on_online_pressed() -> void:
	_error_label.text = ""
	NetService.player_name = _username if _username != "" else "Player-" + BackendService.get_device_id().right(4)
	var problem: String = await DevConnect.run()
	if not problem.is_empty():
		_error_label.text = problem
		return
	var LastCallScene := load("res://game/modes/last_call/last_call.gd")
	LastCallScene.online_next = true
	get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn")


func _on_status_changed(_status: int, _message: String) -> void:
	_refresh_status()


func _refresh_status() -> void:
	_status_label.text = "Backend: %s — %s\nGame server: %s — %s" % [
		BackendService.status_name(), BackendService.status_message,
		NetService.status_name(), NetService.status_message,
	]
	if NetService.latency_ms >= 0:
		_status_label.text += " · ping %d ms" % NetService.latency_ms
