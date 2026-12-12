class_name WeatherApp
extends VBoxContainer
## The phone's Weather app (SYS-C4 flow 2, D-1169): the weather now in the city and the long forecast — the next
## two in-game nights, hour by hour, from the server (`weather_forecast` kind "long"). Forecasts are right about
## 80 % of the time and the app says so. Each hour is a small card: the city hour, a drawn pictogram, the name.
## Needs a World (Settings profile/world_id); without one it says why there is nothing to show.

signal back

const REGION := "coast"

var api: Object
var world_id := ""
var slots: Array = []                    ## the forecast shown (tests read it)
var _list: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	add_child(top)
	var home := UiKit.button(UiKit.t("‹ Phone"), 18, func() -> void: back.emit())
	PhoneKit._glass_button(home)
	top.add_child(home)
	var now := UiKit.label(now_text(Weather.shared), 22, UiKit.TEXT)
	now.name = "Now"
	top.add_child(now)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	add_child(_list)
	await load_forecast()


static func now_text(d: Dictionary) -> String:
	var n := NightClockWidget.weather_name(str(d.get("type", "")))
	return UiKit.t("Kalapur coast · now: %s") % n if n != "" else UiKit.t("Kalapur coast")


func load_forecast() -> void:
	for c in _list.get_children():
		c.queue_free()
	if world_id == "" or api == null or not api.has_method("weather_forecast"):
		_list.add_child(UiKit.label(UiKit.t("Choose a World to see its weather."), 18, UiKit.MUTED))
		return
	var r: Dictionary = await api.weather_forecast(world_id, REGION, "long")
	if not is_inside_tree():
		return
	if not r.get("ok", false) or not (r.get("data") is Dictionary):
		_list.add_child(UiKit.label(UiKit.t("The forecast isn't available right now."), 18, UiKit.MUTED))
		return
	slots = r.data.get("slots", [])
	var night_now := int(NightClock.current.state.get("night", -1)) if NightClock.current and NightClock.current.synced() else -1
	if night_now < 0 and not slots.is_empty():
		night_now = int(slots[0].slot) / 8       # no clock yet: the next hour is almost always tonight
	var row: HBoxContainer = null
	var shown_night := -999
	for s in slots:
		var n := int(s.slot) / 8
		if n != shown_night:
			shown_night = n
			_list.add_child(UiKit.label(night_title(n, night_now), 17, UiKit.CYAN))
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			_list.add_child(row)
		row.add_child(_hour_card(int(s.slot) % 8, str(s.type)))
	_list.add_child(UiKit.label(UiKit.t("Forecasts are right about %d%% of the time.") % int(r.data.get("accuracy", 80)), 15, UiKit.MUTED))


static func night_title(n: int, now: int) -> String:
	if n == now:
		return UiKit.t("Tonight")
	if n == now + 1:
		return UiKit.t("Next night")
	return UiKit.t("Later")


## "8 PM" … "3 AM" for hour 0 … 7 of a city night.
static func hour_text(h: int) -> String:
	var clock := (20 + h) % 24
	return "%d %s" % [12 if clock % 12 == 0 else clock % 12, "AM" if clock < 12 else "PM"]


func _hour_card(h: int, type: String) -> Control:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.06)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(6)
	card.add_theme_stylebox_override("panel", sb)
	card.custom_minimum_size = Vector2(90, 0)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	col.add_child(_small(hour_text(h), 14, UiKit.MUTED))
	var g := Glyph.new()
	g.type = type
	g.custom_minimum_size = Vector2(44, 36)
	col.add_child(g)
	col.add_child(_small(NightClockWidget.weather_name(type), 13, UiKit.TEXT))
	return card


static func _small(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(78, 0)
	l.clip_text = true
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A weather pictogram drawn from shapes: a night moon, clouds, rain, snow, fog bands, wind and sand streaks.
class Glyph extends Control:
	var type := ""

	func _draw() -> void:
		var c := size * 0.5
		var cloud := Color(0.78, 0.82, 0.9)
		match type:
			"clear":                                         # a crescent moon (it's always night here)
				draw_circle(c, 11.0, Color(0.98, 0.93, 0.72))
				draw_circle(c + Vector2(5, -4), 9.5, Color(0.1, 0.11, 0.15))
			"fog":
				for i in 3:
					draw_line(c + Vector2(-16, -7 + i * 7), c + Vector2(16, -7 + i * 7), Color(0.75, 0.78, 0.82, 0.8), 3.0)
			"wind", "sandstorm":
				var col := Color(0.85, 0.66, 0.38) if type == "sandstorm" else Color(0.8, 0.86, 0.95)
				for i in 3:
					var y := -8.0 + i * 8.0
					var pts := PackedVector2Array()
					for k in 9:
						pts.append(c + Vector2(-16 + k * 4.0, y + sin(k * 0.9 + i) * 2.0))
					draw_polyline(pts, col, 2.5)
			_:
				_cloud(c + Vector2(0, -5), cloud if type != "whiteout" else Color(0.95, 0.96, 1.0))
				if type in ["rain", "heavy_rain"]:
					var drops := 3 if type == "rain" else 5
					for i in drops:
						var x := -10.0 + i * (20.0 / maxf(1.0, drops - 1))
						draw_line(c + Vector2(x, 6), c + Vector2(x - 2, 13), Color(0.45, 0.7, 1.0), 2.0)
					if type == "heavy_rain":                    # a lightning bolt
						draw_colored_polygon(PackedVector2Array([c + Vector2(2, 3), c + Vector2(-3, 11), c + Vector2(1, 11),
							c + Vector2(-2, 17), c + Vector2(5, 8), c + Vector2(1, 8)]), Color(1.0, 0.85, 0.3))
				elif type in ["snow", "whiteout"]:
					for i in 4:
						draw_circle(c + Vector2(-9 + i * 6, 9 + (i % 2) * 4), 1.8, Color.WHITE)

	func _cloud(at: Vector2, col: Color) -> void:
		draw_circle(at + Vector2(-7, 2), 6.0, col)
		draw_circle(at + Vector2(1, -2), 8.0, col)
		draw_circle(at + Vector2(9, 2), 5.5, col)
		draw_rect(Rect2(at + Vector2(-13, 2), Vector2(27, 6)), col)
