extends "res://tests/test_case.gd"
## SYS-C4 flow 2 (D-1169): the phone's Weather app shows the server's long forecast.


class Api:
	var asked := []

	func weather_forecast(world: String, region: String, kind: String) -> Dictionary:
		asked.append([world, region, kind])
		var slots := []
		for i in 16:
			slots.append({"slot": 19 + i, "type": ["heavy_rain", "rain", "fog", "clear"][i % 4]})
		return {"ok": true, "data": {"kind": kind, "accuracy": 80, "slots": slots}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_hour_names_and_nights() -> void:
	assert_eq(WeatherApp.hour_text(0), "8 PM")
	assert_eq(WeatherApp.hour_text(4), "12 AM")
	assert_eq(WeatherApp.hour_text(7), "3 AM")
	assert_eq(WeatherApp.night_title(2, 2), "Tonight")
	assert_eq(WeatherApp.night_title(3, 2), "Next night")


func test_long_forecast_hour_by_hour() -> void:
	var api := Api.new()
	var w := WeatherApp.new()
	w.api = api
	w.world_id = "w1"
	add_child(w)
	await get_tree().process_frame
	assert_eq(api.asked, [["w1", "coast", "long"]])
	assert_eq(w.slots.size(), 16)
	var texts := _labels(w)
	assert_true(texts.has("Forecasts are right about 80% of the time."))
	assert_true(texts.has("Heavy rain") and texts.has("Fog") and texts.has("Clear"))
	assert_true(texts.has("11 PM"), "slot 19 = night 2, hour 3")
	assert_eq(w.find_children("*", "Control", true, false).filter(func(c): return c is WeatherApp.Glyph).size(), 16)
	w.queue_free()


func test_no_world_no_forecast() -> void:
	var w := WeatherApp.new()
	w.api = Api.new()
	add_child(w)
	await get_tree().process_frame
	assert_true(_labels(w).has("Choose a World to see its weather."))
	w.queue_free()


func test_phone_has_the_weather_app() -> void:
	assert_true(PhoneShell.apps().any(func(a: Array) -> bool: return a[0] == "weather"))
	assert_eq(PhoneShell.GLYPH_OF["weather"], "cloud")
