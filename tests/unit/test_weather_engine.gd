extends "res://tests/test_case.gd"
## SYS-C4 on the phone (D-1167): server weather → the look, blended over 30 s from the server's change time.

const MIN := 60000
const START := 1_800_000_000_000
const LEN := 120 * MIN


class FakeServer:
	var now := 0
	var wx := {}

	func night_state(_world: String) -> Dictionary:
		return {"ok": true, "data": {"night": 0, "phase": {"id": "night"}, "starts_at": START, "ends_at": START + LEN,
			"now": now, "next": {"id": "dawn", "at": START + LEN}}}

	func weather_now(_world: String, region: String) -> Dictionary:
		return {"ok": region == "coast", "data": wx}


func test_blend_follows_server_time() -> void:
	var d := {"type": "heavy_rain", "changes_at": 1000.0, "next_type": "fog"}
	assert_eq(Weather.blend_at(500.0, d), {"from": "heavy_rain", "to": "heavy_rain", "t": 1.0})
	var mid := Weather.blend_at(1000.0 + Weather.BLEND_MS * 0.5, d)
	assert_eq(mid.to, "fog")
	assert_true(is_equal_approx(float(mid.t), 0.5))
	assert_eq(float(Weather.blend_at(1000.0 + Weather.BLEND_MS * 3.0, d).t), 1.0)
	assert_true(Weather.blend_at(0.0, {}).is_empty())


func test_looks_blend_smoothly() -> void:
	var a := Weather.look_of({"from": "heavy_rain", "to": "fog", "t": 0.0})
	var h := Weather.look_of({"from": "heavy_rain", "to": "fog", "t": 0.5})
	var z := Weather.look_of({"from": "heavy_rain", "to": "fog", "t": 1.0})
	assert_true(is_equal_approx(float(a.fog_m), 350.0))
	assert_true(is_equal_approx(float(z.fog_m), 110.0))
	assert_true(float(h.fog_m) < 350.0 and float(h.fog_m) > 110.0)
	assert_true(float(h.rain) > 0.0 and float(h.rain) < 1.0, "the rain eases off")
	assert_true(bool(a.lightning))
	assert_false(bool(z.lightning), "lightning only in heavy rain")
	for t in Weather.LOOKS:
		assert_true(Weather.LOOKS[t].has("fog_m"), t)


func test_every_server_type_has_a_look() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/world/weather.ts")
	var line := ""
	for l in ts.split("\n"):
		if l.begins_with("const WEATHER_TYPES"):
			line = l
	assert_true(line != "", "found the server's weather types")
	for t in Weather.LOOKS:
		assert_true(line.contains("\"%s\"" % t), t)
	assert_eq(line.count("\""), Weather.LOOKS.size() * 2, "no server type without a look")


func test_weather_node_draws_the_look() -> void:
	var env := Environment.new()
	env.fog_density = 0.01
	var w := Weather.new()
	w.environment = env
	w.follow_world = false
	w.auto_lightning = false
	add_child(w)
	await get_tree().process_frame
	w.show_look(Weather.look_of({"from": "snow", "to": "snow", "t": 1.0}))
	assert_true(w._snow != null and w._snow.emitting, "snow falls")
	assert_false(w._rain.emitting)
	assert_true(env.fog_density > 0.01, "thicker fog than the scene's heavy rain")
	w.show_look(Weather.look_of({"from": "sandstorm", "to": "sandstorm", "t": 1.0}))
	assert_true(w._dust != null and w._dust.emitting, "sand blows")
	assert_false(w._snow.emitting)
	assert_true(env.fog_light_color.r > env.fog_light_color.b, "a sandy fog")
	w.show_look(Weather.look_of({"from": "heavy_rain", "to": "heavy_rain", "t": 1.0}))
	assert_true(is_equal_approx(env.fog_density, 0.01), "heavy rain is the scene's own look")
	assert_true(w._rain.emitting)
	var m := (w._rain.draw_pass_1 as QuadMesh).material as ShaderMaterial
	assert_true(m != null and m.shader.resource_path.ends_with("rain_streak.gdshader"), "soft streaks, faded at the lens (D-1230)")
	w.queue_free()


func test_unknown_type_is_ignored() -> void:
	var old := Weather.shared
	Weather.shared = {}
	Weather.apply_shared({"type": "lava"})
	assert_true(Weather.shared.is_empty())
	Weather.shared = old


func test_card_shows_the_weather_and_the_change() -> void:
	var old := Weather.shared
	var old_min: bool = Settings.get_value("hud", "night_clock_min")
	Settings.set_value("hud", "night_clock_min", false)
	var srv := FakeServer.new()
	srv.now = START + LEN / 4                        # 10:00 PM
	srv.wx = {"type": "heavy_rain", "changes_at": START + LEN * 3 / 8, "next_type": "fog"}   # 11:00 PM
	var w := NightClockWidget.new()
	w.api = srv
	w.world_id = "w"
	w.fake_ms = 1000
	add_child(w)
	await get_tree().process_frame
	await get_tree().process_frame
	var wx := w.find_child("Weather", true, false) as Label
	assert_eq(wx.text, "Heavy rain · Fog from 11:00 PM")
	assert_eq(Weather.shared.type, "heavy_rain")
	w.fake_ms = 1000 + LEN / 8 + 31000               # past the change and its blend
	w._shown_second = -1
	w._show()
	assert_eq(wx.text, "Fog")
	w.queue_free()
	Weather.shared = old
	Settings.set_value("hud", "night_clock_min", old_min)
