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


func _ready() -> void:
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

	var last_call := Button.new()
	last_call.text = "LAST CALL  (vs bots)"
	last_call.custom_minimum_size = Vector2(460, 104)
	last_call.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	last_call.add_theme_font_size_override("font_size", 38)
	last_call.add_theme_color_override("font_color", COLOR_NEON)
	last_call.pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/modes/last_call/last_call.tscn"))
	box.add_child(last_call)

	var online := Button.new()
	online.text = "LAST CALL online (dev server)"
	online.custom_minimum_size = Vector2(460, 80)
	online.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	online.add_theme_font_size_override("font_size", 26)
	online.pressed.connect(_on_online_pressed)
	box.add_child(online)

	var training := Button.new()
	training.text = "Training Range"
	training.custom_minimum_size = Vector2(420, 96)
	training.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	training.add_theme_font_size_override("font_size", 34)
	training.pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/training/training_range.tscn"))
	box.add_child(training)

	var practice := Button.new()
	practice.text = "Bot Practice"
	practice.custom_minimum_size = Vector2(420, 96)
	practice.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	practice.add_theme_font_size_override("font_size", 34)
	practice.pressed.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://game/scenes/practice/bot_practice.tscn"))
	box.add_child(practice)

	_connect_button = Button.new()
	_connect_button.text = "Connect to dev server"
	_connect_button.custom_minimum_size = Vector2(360, 72)   # big enough for a thumb
	_connect_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_connect_button.add_theme_font_size_override("font_size", 24)
	_connect_button.pressed.connect(_on_connect_pressed)
	box.add_child(_connect_button)

	_error_label = _make_label("", 16, COLOR_NEON)
	box.add_child(_error_label)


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
	NetService.player_name = "Player-" + BackendService.get_device_id().right(4)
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
