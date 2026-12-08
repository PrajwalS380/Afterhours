class_name NightNowCard
extends PanelContainer
## "What's happening now" (DR-049 AC8): when you arrive after 8:30 PM city time, a short card with the current phase
## and its multipliers, the midnight event (or how long until it), and your crew's plan for tonight if there is one.
## It goes away by itself after 10 seconds, or with a tap. Once per night per World.

signal closed

const SHOW_S := 10.0
const AFTER_CITY_MIN := 30   # 8:30 PM

var clock: NightClock
var plan_text := ""          # crew plan target, from crew_plan_get (DR-015); "" when none
var fake_ms := -1
var _left := SHOW_S


## Should the card show for this state? After 8:30 PM city time and not yet seen for this night.
static func should_show(c: NightClock, local_ms: int, world_id: String) -> bool:
	if not c.synced() or c.city_minutes(local_ms) < AFTER_CITY_MIN:
		return false
	var seen = Settings.get_value("profile", "night_now_seen")
	return not (seen is Dictionary and int((seen as Dictionary).get(world_id, -1)) == int(c.state.get("night", -1)))


static func mark_seen(c: NightClock, world_id: String) -> void:
	var seen = Settings.get_value("profile", "night_now_seen")
	var d: Dictionary = (seen as Dictionary).duplicate() if seen is Dictionary else {}
	d[world_id] = int(c.state.get("night", -1))
	Settings.set_value("profile", "night_now_seen", d)


## The lines on the card (tested without a screen).
static func lines(c: NightClock, local_ms: int, plan := "") -> Array[String]:
	var out: Array[String] = []
	out.append(c.headline(local_ms))
	var ph = c.state.get("phase")
	if ph is Dictionary:
		var m := NightClock.multipliers_text(ph)
		if m != "":
			out.append(m)
	var mid: Dictionary = c.state.get("midnight", {}) if c.state.get("midnight") is Dictionary else {}
	if mid.has("type"):
		out.append(UiKit.t("Tonight's big event: %s") % str(mid.type).replace("_", " ").capitalize())
	elif mid.has("at") and c.server_now(local_ms) < float(mid.at):
		out.append(UiKit.t("Midnight event in %d min") % maxi(1, ceili((float(mid.at) - c.server_now(local_ms)) / 60000.0)))
	if plan != "":
		out.append(UiKit.t("Your crew's plan: %s") % plan)
	return out


func _ready() -> void:
	name = "NightNow"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.08, 0.9)
	sb.border_color = UiKit.CYAN
	sb.border_width_left = 4
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	add_theme_stylebox_override("panel", sb)
	custom_minimum_size = Vector2(520, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	col.add_child(UiKit.label(UiKit.t("Happening now"), 16, UiKit.CYAN))
	var ls := lines(clock, _now_ms(), plan_text)
	for i in ls.size():
		var l := UiKit.label(ls[i], 24 if i == 0 else 19, UiKit.TEXT if i == 0 else UiKit.MUTED)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	LiveOps.track("night_now_card", {})


func _now_ms() -> int:
	return fake_ms if fake_ms >= 0 else Time.get_ticks_msec()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		close()


func _gui_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		close()
		accept_event()


func close() -> void:
	if is_queued_for_deletion():
		return
	closed.emit()
	queue_free()
