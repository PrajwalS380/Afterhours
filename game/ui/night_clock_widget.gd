class_name NightClockWidget
extends PanelContainer
## The city clock card (DR-049 AC2): "11:42 PM · Working night", the next phase with a countdown and the phase's
## multipliers. Tap to shrink it to a tiny clock (remembered). Asks the server every 60 s (180 s in low-data mode)
## and again at each phase change; between replies the clock counts on its own from the server time.
## At midnight the clock-tower bell rings once (AC4; in the city it plays from the tower, here as a far toll).

signal minimised_changed(minimised: bool)
## The first server answer since this widget started (the "what's happening now" card and a missed report).
signal first_sync

## Something with night_state(world_id) -> {ok, data} (SocialApi or a test double).
var api: Object
var world_id := ""
var clock := NightClock.new()
## Tests drive time with this instead of the real timer (ms, like Time.get_ticks_msec()).
var fake_ms := -1

var _line: Label
var _next: Label
var _mult: Label
var _bell: AudioStreamPlayer
var _poll_left := 0.0
var _busy := false
var _shown_second := -1


func _ready() -> void:
	name = "NightClock"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.08, 0.72)
	sb.border_color = Color(UiKit.CYAN, 0.35)
	sb.set_border_width_all(0)
	sb.border_width_left = 3
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	sb.content_margin_left = 14
	add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_line = _label(22, UiKit.TEXT)
	_line.name = "Headline"
	col.add_child(_line)
	_next = _label(17, UiKit.CYAN)
	_next.name = "Next"
	col.add_child(_next)
	_mult = _label(16, UiKit.WARN)
	_mult.name = "Multipliers"
	col.add_child(_mult)
	_bell = AudioStreamPlayer.new()
	_bell.stream = SoundBank.clock_bell
	_bell.volume_db = -8.0
	add_child(_bell)
	clock.phase_changed.connect(func(_id: String) -> void: _shown_second = -1)
	clock.midnight_reached.connect(func(_n: int) -> void:
		_bell.play()
		LiveOps.track("night_bell", {}))
	visible = false
	_apply_minimised()
	refresh()


func minimised() -> bool:
	return bool(Settings.get_value("hud", "night_clock_min"))


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed):
		toggle_minimised()
		accept_event()


func toggle_minimised() -> void:
	Settings.set_value("hud", "night_clock_min", not minimised())
	LiveOps.track("night_clock_min", {"on": minimised()})   # telemetry: HUD clock minimised rate
	_apply_minimised()
	minimised_changed.emit(minimised())


func _apply_minimised() -> void:
	if _next == null:
		return
	_next.visible = not minimised()
	_mult.visible = not minimised() and _mult.text != ""
	_shown_second = -1


func _now_ms() -> int:
	return fake_ms if fake_ms >= 0 else Time.get_ticks_msec()


## Asks the server for the night's state now.
func refresh() -> void:
	if _busy or api == null or world_id == "" or not api.has_method("night_state"):
		return
	_busy = true
	var sent := _now_ms()
	var r: Dictionary = await api.night_state(world_id)
	_busy = false
	if not is_instance_valid(self):
		return
	_poll_left = 180.0 if DataMeter.low_data() else 60.0
	if r.get("ok", false) and r.get("data") is Dictionary:
		var first := not clock.synced()
		clock.apply_state(r.data, sent, _now_ms())
		if fake_ms < 0:
			NightClock.current = clock
		visible = true
		if first:
			first_sync.emit()
		_show()


func _process(delta: float) -> void:
	_poll_left -= delta
	if _poll_left <= 0.0 and not _busy:
		refresh()
	if not clock.synced():
		return
	if clock.tick(_now_ms()):
		refresh()
	_show()


func _show() -> void:
	var sec := int(clock.server_now(_now_ms()) / 1000.0)
	if sec == _shown_second:
		return
	_shown_second = sec
	var t := NightClock.city_text(clock.city_minutes(_now_ms()))
	_line.text = t if minimised() else clock.headline(_now_ms())
	_next.text = clock.countdown_text(_now_ms())
	var ph = clock.state.get("phase")
	# The multipliers belong to the phase the server last confirmed; while a new one is being fetched, hide them.
	_mult.text = NightClock.multipliers_text(ph) if ph is Dictionary and str(ph.get("id", "")) == clock.phase_id else ""
	_mult.visible = not minimised() and _mult.text != ""


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
