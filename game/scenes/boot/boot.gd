extends Control
## First screen of the game.
## Stage 0: proves the APK installs and runs, and shows exactly which build is on the phone.

const BuildInfo := preload("res://game/core/build_info.gd")

const COLOR_BG := Color("0b0d14")
const COLOR_NEON := Color("ff3d7f")
const COLOR_TEXT := Color("c8cde0")
const COLOR_MUTED := Color("7f8aa8")
const COLOR_STATUS := Color("3de0ff")

var _status_label: Label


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


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_status_changed(_status: int, _message: String) -> void:
	_refresh_status()


func _refresh_status() -> void:
	_status_label.text = "Backend: %s — %s\nGame server: %s — %s" % [
		BackendService.status_name(), BackendService.status_message,
		NetService.status_name(), NetService.status_message,
	]
	if NetService.latency_ms >= 0:
		_status_label.text += " · ping %d ms" % NetService.latency_ms
