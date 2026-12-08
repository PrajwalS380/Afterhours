extends "res://tests/test_case.gd"
## The night clock on screen (DR-049, D-1080): server-only time, city time and phase text, countdowns, multipliers
## equal to the server's phase table, a whole night at speed with the bell once, and the minimised clock.

const MIN := 60000
const START := 1_800_000_000_000   # server ms when the night began (8 PM city time)
const LEN := 120 * MIN             # a 2-hour night (D-201)
## Same table as NIGHT_PHASES_DEFAULT in server/src/world/night.ts (checked against the file below).
const PHASES := [
	{"id": "dusk", "from": 0, "price": 1, "police": 0.6, "reward": 1, "heat": 1},
	{"id": "night", "from": 120, "price": 1.1, "police": 0.8, "reward": 1.1, "heat": 1},
	{"id": "midnight", "from": 240, "price": 1.2, "police": 1, "reward": 1.3, "heat": 1.2},
	{"id": "late", "from": 300, "price": 1.1, "police": 0.9, "reward": 1.2, "heat": 1.1},
	{"id": "last_run", "from": 420, "price": 1.3, "police": 1.2, "reward": 1.5, "heat": 1.5},
]


## Answers night_state like the server does: nights of LEN back to back from START (D-201).
class FakeServer:
	var now := 0
	var calls := 0

	func night_state(_world: String) -> Dictionary:
		calls += 1
		var n: int = maxi(0, (now - START) / LEN)
		var s0: int = START + n * LEN
		var into: int = clampi(int(floor(float(now - s0) / LEN * 480.0)), 0, 479)
		var cur: Dictionary = PHASES[0]
		var nxt := {"id": "dawn", "at": s0 + LEN}
		for p in PHASES:
			if int(p.from) <= into:
				cur = p
			elif nxt.id == "dawn":
				nxt = {"id": p.id, "at": s0 + int(round(float(LEN) * int(p.from) / 480.0))}
		var ph := cur.duplicate()
		ph.erase("from")
		var m := (20 * 60 + into) % 1440
		return {"ok": true, "data": {"night": n, "prime": n == 0, "city_time": "%02d:%02d" % [m / 60, m % 60],
			"phase": ph, "starts_at": s0, "ends_at": s0 + LEN, "midnight": {"at": s0 + LEN / 2},
			"now": now, "next": nxt}}


func _state_at(server_ms: int) -> Dictionary:
	var s := FakeServer.new()
	s.now = server_ms
	return s.night_state("w").data


func test_city_text() -> void:
	assert_eq(NightClock.city_text(0), "8:00 PM")
	assert_eq(NightClock.city_text(222), "11:42 PM")
	assert_eq(NightClock.city_text(240), "12:00 AM")
	assert_eq(NightClock.city_text(420), "3:00 AM")
	assert_eq(NightClock.city_text(479), "3:59 AM")


func test_headline_and_countdown_from_server_time_only() -> void:
	# 11:42 PM city = 222 of 480 city minutes. The phone's own timer is unrelated to the server's clock.
	var server_ms := START + int(LEN * 222.0 / 480.0)
	var c := NightClock.new()
	c.apply_state(_state_at(server_ms), 5000, 5200)   # reply took 200 ms: the server's "now" was at local 5100
	assert_eq(c.headline(5100), "11:42 PM · Working night")
	# Midnight starts at 60 real min; we're 55.5 min in → 4.5 min → "5 min" (rounded up so it never says 0).
	assert_eq(c.countdown_text(5100), "Midnight event in 5 min")
	assert_eq(c.headline(5100 + 3 * MIN), "11:54 PM · Working night", "counts on by itself between replies")


func test_two_phones_agree_within_a_second() -> void:
	# AC1: two phones with different timers and different (symmetric) delays end up on the same city time.
	var a := NightClock.new()
	var b := NightClock.new()
	var server_ms := START + 40 * MIN
	a.apply_state(_state_at(server_ms), 1000, 1300)           # 300 ms round trip
	b.apply_state(_state_at(server_ms), 900_000, 900_040)     # 40 ms round trip, a very different timer
	var drift: float = absf(a.server_now(1150 + 20 * MIN) - b.server_now(900_020 + 20 * MIN))
	assert_true(drift <= 1000.0, "drift %d ms" % drift)


func test_multipliers_match_the_server_table() -> void:
	# AC6: the numbers shown are exactly the server's. First check our copy of the table is the server's table.
	var f := FileAccess.open("res://server/src/world/night.ts", FileAccess.READ)
	assert_true(f != null, "server phase table readable")
	var src := f.get_as_text()
	var re := RegEx.create_from_string('\\{ id: "(\\w+)", from: "(\\d\\d):(\\d\\d)", price: ([\\d.]+), police: ([\\d.]+), reward: ([\\d.]+), heat: ([\\d.]+) \\}')
	var found := re.search_all(src.substr(src.find("NIGHT_PHASES_DEFAULT = ["), 800))
	assert_eq(found.size(), PHASES.size())
	for i in found.size():
		var m := found[i]
		var p: Dictionary = PHASES[i]
		assert_eq(m.get_string(1), p.id)
		var from := (int(m.get_string(2)) * 60 + int(m.get_string(3)) - 20 * 60 + 1440) % 1440
		assert_eq(from, int(p.from))
		for k in ["price", "police", "reward", "heat"]:
			assert_eq(float(m.get_string({"price": 4, "police": 5, "reward": 6, "heat": 7}[k])), float(p[k]), "%s %s" % [p.id, k])
	assert_eq(NightClock.multipliers_text(PHASES[4]), "×1.5 rewards · ×1.5 Heat · ×1.2 police")
	assert_eq(NightClock.multipliers_text(PHASES[2]), "×1.3 rewards · ×1.2 Heat")
	assert_eq(NightClock.multipliers_text(PHASES[0]), "×0.6 police")
	assert_eq(NightClock.multipliers_text({"reward": 1, "heat": 1, "police": 1}), "", "nothing changes → nothing shown")


func test_phase_names() -> void:
	assert_eq(NightClock.phase_name("late"), "Peak hours")
	assert_eq(NightClock.phase_name("last_run"), "The Last Run")
	assert_eq(NightClock.phase_name("night"), "Working night")


func test_a_whole_night_at_speed() -> void:
	# Headless ×60: one tick per 10 server seconds through the 2-hour night; each phase change asks the server again.
	var srv := FakeServer.new()
	var c := NightClock.new()
	var phases: Array[String] = []
	var bells := [0]
	var dawns := [0]
	c.phase_changed.connect(func(id: String) -> void: phases.append(id))
	c.midnight_reached.connect(func(_n: int) -> void: bells[0] += 1)
	c.dawn.connect(func(_n: int) -> void: dawns[0] += 1)
	srv.now = START
	c.apply_state(srv.night_state("w").data, 0, 0)
	var local := 0
	while srv.now <= START + LEN + 30000:
		local += 10000
		srv.now += 10000
		if c.tick(local):
			c.apply_state(srv.night_state("w").data, local, local)
		var ph: Dictionary = c.state.phase
		if c.phase_id == str(ph.id):
			assert_eq(NightClock.multipliers_text(ph), NightClock.multipliers_text(_phase(ph.id)))
	assert_eq(phases, ["dusk", "night", "midnight", "late", "last_run", "dawn", "dusk"] as Array[String],
		"dawn, then the next night starts at once")
	assert_eq(bells[0], 1, "the bell rings once")
	assert_eq(dawns[0], 1)
	assert_true(srv.calls <= 10, "asks the server only at the changes (%d)" % srv.calls)


func test_joining_after_midnight_does_not_ring() -> void:
	var c := NightClock.new()
	var bells := [0]
	c.midnight_reached.connect(func(_n: int) -> void: bells[0] += 1)
	c.apply_state(_state_at(START + 70 * MIN), 0, 0)
	c.tick(1000)
	assert_eq(bells[0], 0, "a late joiner doesn't hear a bell that already rang")


func test_widget_minimise_is_remembered() -> void:
	var old: bool = Settings.get_value("hud", "night_clock_min")
	Settings.set_value("hud", "night_clock_min", false)
	var srv := FakeServer.new()
	srv.now = START + int(LEN * 222.0 / 480.0)
	var w := NightClockWidget.new()
	w.api = srv
	w.world_id = "w"
	w.fake_ms = 1000
	add_child(w)
	await get_tree().process_frame
	assert_true(w.visible, "shown once the server answered")
	var head := w.find_child("Headline", true, false) as Label
	var nxt := w.find_child("Next", true, false) as Label
	var mult := w.find_child("Multipliers", true, false) as Label
	assert_eq(head.text, "11:42 PM · Working night")
	assert_eq(nxt.text, "Midnight event in 5 min")
	assert_eq(mult.text, "×1.1 rewards · ×0.8 police")
	w.toggle_minimised()
	w.fake_ms = 3000
	w._process(0.0)
	assert_true(bool(Settings.get_value("hud", "night_clock_min")))
	assert_false(nxt.visible)
	assert_false(mult.visible)
	assert_eq(head.text, "11:42 PM", "a tiny clock")
	w.queue_free()
	Settings.set_value("hud", "night_clock_min", old)


func test_no_world_no_clock() -> void:
	var w := NightClockWidget.new()
	w.api = FakeServer.new()
	add_child(w)
	await get_tree().process_frame
	assert_false(w.visible)
	w.queue_free()


func _phase(id: String) -> Dictionary:
	for p in PHASES:
		if p.id == id:
			return p
	return {}
