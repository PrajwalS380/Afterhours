class_name RadioBriefing
extends PanelContainer
## The 8 PM radio briefing (DR-049 AC5, D-1083): Meera or Kabir on the radio for at most 15 seconds — weather, your
## Heat, open bounties, your crew's plan, when the midnight event is announced. Lines are built from fixed templates
## (so every line is translated) with tonight's data from `night_briefing`. Skippable with one tap; once per night.

signal finished

const LINE_S := 3.0
const MAX_LINES := 5          # 5 × 3 s = 15 s (AC5)

var brief: Dictionary = {}
var plan_text := ""
var _lines: Array[String] = []
var _i := -1
var _left := 0.0
var _text: Label
var _dot: ColorRect
var _t := 0.0


static func narrator_name(id: String) -> String:
	return "Kabir" if id == "kabir" else "Meera"


static func weather_phrase(w: String) -> String:
	match w:
		"clear": return UiKit.t("clear skies")
		"humid haze": return UiKit.t("heavy, humid air")
		"drizzle": return UiKit.t("a light drizzle")
		"heavy rain": return UiKit.t("heavy rain, so the roads will be slick")
		"monsoon storm": return UiKit.t("a monsoon storm rolling in")
	return UiKit.t("steady rain")


## The briefing's lines, in order (at most 5).
static func lines(b: Dictionary, plan := "") -> Array[String]:
	var out: Array[String] = []
	if str(b.get("narrator", "meera")) == "kabir":
		out.append(UiKit.t("Kabir on the late frequency. It's 8 PM and the lights are coming on."))
	else:
		out.append(UiKit.t("Evening. Meera here. It's 8 PM and the city is waking up."))
	var weather := UiKit.t("Tonight: %s.") % weather_phrase(str(b.get("weather", "")))
	if bool(b.get("prime", false)):
		weather += " " + UiKit.t("And it's Prime Night, so the streets will be busy.")
	out.append(weather)
	var heat := int(b.get("my_heat", 0))
	if bool(b.get("bounty_on_you", false)):
		out.append(UiKit.t("Careful: there's a price on your head tonight."))
	elif heat > 0:
		out.append(UiKit.t("Police have you at %d stars. Keep your head down.") % heat)
	else:
		out.append(UiKit.t("Police aren't looking for you. Keep it that way."))
	var open := int(b.get("bounties_open", 0))
	if open == 1:
		out.append(UiKit.t("One bounty is open across the city."))
	elif open > 1:
		out.append(UiKit.t("%d bounties are open across the city.") % open)
	if plan != "":
		out.append(UiKit.t("Your crew's plan: %s.") % plan)
	else:
		out.append(UiKit.t("The midnight event gets announced at 11:58. Stay close to the radio."))
	if out.size() > MAX_LINES:
		out.resize(MAX_LINES)
	return out


func _ready() -> void:
	name = "RadioBriefing"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.92)
	sb.border_color = UiKit.WARN
	sb.border_width_top = 2
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(16)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(560, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	_dot = ColorRect.new()
	_dot.color = UiKit.BAD
	_dot.custom_minimum_size = Vector2(10, 10)
	_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_dot)
	var who := UiKit.label(UiKit.t("ON AIR · %s · Night radio") % narrator_name(str(brief.get("narrator", ""))), 16, UiKit.WARN)
	who.name = "Who"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	var skip := UiKit.button("Skip", 16, func() -> void: stop())
	skip.name = "Skip"
	skip.custom_minimum_size = Vector2(90, 40)
	head.add_child(skip)
	_text = UiKit.label("", 22, UiKit.TEXT)
	_text.name = "Line"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(528, 60)
	col.add_child(_text)
	_lines = lines(brief, plan_text)
	var crackle := AudioStreamPlayer.new()
	crackle.stream = SoundBank.radio_crackle
	crackle.volume_db = -12.0
	add_child(crackle)
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		crackle.play()
	_next_line()
	LiveOps.track("night_briefing", {"action": "start"})


func line_count() -> int:
	return _lines.size()


func current_line() -> String:
	return _text.text if _text else ""


func _next_line() -> void:
	_i += 1
	if _i >= _lines.size():
		_end("done")
		return
	_text.text = _lines[_i]
	_left = LINE_S


func _process(delta: float) -> void:
	_t += delta
	if _dot:
		_dot.modulate.a = 0.4 + 0.6 * absf(sin(_t * 3.0))   # the on-air light
	_left -= delta
	if _left <= 0.0 and _i < _lines.size():
		_next_line()


func stop() -> void:
	_end("skip")


func _end(how: String) -> void:
	if is_queued_for_deletion():
		return
	if how == "skip":
		LiveOps.track("night_briefing", {"action": "skip"})
	finished.emit()
	queue_free()
