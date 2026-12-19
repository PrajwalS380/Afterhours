extends "res://tests/test_case.gd"
## SYS-C1 (D-1172): the Drift on the client — the current step from one drift_state read (AC2), calm with reduced
## motion, the offline Drift memory (AC4).


class Api:
	var reads := 0
	var reply := {}

	func drift_state(_world: String) -> Dictionary:
		reads += 1
		return {"ok": true, "data": reply}

	func drift_recap(_world: String) -> Dictionary:
		return {"ok": true, "data": {"status": "done", "i_was_there": false, "collapsed": ["docks"],
			"steps": [{"id": "warning", "kind": "warning"}, {"id": "collapse_docks", "kind": "collapse", "district": "docks"}]}}


func test_script_matches_the_server() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/world/drift.ts")
	if ts == "":
		return   # exported builds have no server source
	for s in DriftLook.SCRIPT:
		var kind_part := "kind: \"%s\"" % s[2]
		assert_true(ts.contains("{ id: \"%s\", at: %d, %s" % [s[0], s[1], kind_part]), s[0])
	assert_true(ts.contains("DRIFT_SCRIPT_VERSION = 1"))


func test_every_step_has_a_look_and_a_caption() -> void:
	for s in DriftLook.SCRIPT:
		var l := DriftLook.look(s[2], 5.0)
		assert_true(str(l.caption) != "", s[2])
		assert_true(float(l.shake) >= 0.0 and float(l.shake) <= 1.0)
	assert_true(float(DriftLook.look("quake", 1.0).shake) > 0.8, "the big quake shakes hard at first")
	assert_true(float(DriftLook.look("quake", 60.0).shake) < 0.5, "then settles to a roll")
	assert_true(float(DriftLook.look("collapse", 3.0).dust) > 0.9)
	assert_eq(float(DriftLook.look("warning", 3.0).shake), 0.0)


func test_no_fast_flashing_and_reduced_motion() -> void:
	# The warning light changes slowly: never more than a small step between frames 1/30 s apart.
	var prev := float(DriftLook.look("warning", 0.0).siren)
	var t := 0.0
	while t < 8.0:
		t += 1.0 / 30.0
		var s := float(DriftLook.look("warning", t).siren)
		assert_true(absf(s - prev) < 0.05)
		prev = s
	for kind in ["tremor", "quake", "collapse", "range"]:
		var l := DriftLook.look(kind, 0.5, true)
		assert_eq(float(l.shake), 0.0, kind)
	assert_eq(float(DriftLook.look("warning", 1.0, true).siren), float(DriftLook.look("warning", 3.0, true).siren))


func test_reconnect_jumps_to_the_current_step() -> void:
	var api := Api.new()
	api.reply = {"status": "running", "step": 6, "step_id": "collapse_docks", "kind": "collapse",
		"step_at": 1_000_000, "next_at": 1_030_000, "collapsed": ["docks"], "server_time": 1_010_000}
	var d := DriftLook.new()
	d.api = api
	d.world_id = "w1"
	d.auto_poll = false
	add_child(d)
	await d.poll_now()
	assert_eq(api.reads, 1, "one read is enough")
	assert_true(d.is_live())
	assert_eq(str(d.current.caption), DriftLook.caption("collapse"))
	assert_true(float(d.current.dust) > 0.9)
	# 10 s into the step on the server clock, whatever the local clock says.
	var since_l := DriftLook.look("collapse", 10.0)
	assert_near(float(d.current.shake), float(since_l.shake), 0.02)
	d.free()


func test_nothing_shown_without_a_drift() -> void:
	var d := DriftLook.new()
	d.auto_poll = false
	add_child(d)
	d.set_state({"status": "scheduled", "step": -1, "server_time": 5000}, Time.get_ticks_msec())
	assert_false(d.is_live())
	assert_true(d.current.is_empty())
	d.free()


func test_shake_reaches_the_camera() -> void:
	var rig: CameraRig = preload("res://game/camera/camera_rig.tscn").instantiate()
	add_child(rig)
	var d := DriftLook.install(self, null, rig)
	d.auto_poll = false
	d.reduced = false
	d.set_state({"status": "running", "step": 4, "kind": "quake", "step_at": 1000, "server_time": 2000}, Time.get_ticks_msec())
	assert_true(rig.shake > 0.5)
	d.reduced = true
	d.set_state({"status": "running", "step": 4, "kind": "quake", "step_at": 1000, "server_time": 2000}, Time.get_ticks_msec())
	assert_eq(rig.shake, 0.0)
	d.free()
	rig.free()


func test_drift_memory_replays_offline() -> void:
	assert_eq(DriftMemory.who_line({"i_was_there": true}), "You were there.")
	assert_eq(DriftMemory.who_line({}), "The Drift, as Kalapur saw it.")
	assert_eq(DriftMemory.who_line({"i_was_there": false, "steps": []}), "You missed it. This is how it went.")
	var m: DriftMemory = preload("res://game/scenes/drift/drift_memory.tscn").instantiate()
	m.api = Api.new()
	m.world_id = "w1"
	m.leave_to = ""
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(m.recap.get("status", ""), "done")
	assert_eq(str(m.drift.current.get("caption", "")), DriftLook.caption("warning"))
	m.drift._replay_t = DriftLook.REPLAY_STEP_S + 1.0
	await get_tree().process_frame
	assert_eq(str(m.drift.current.get("caption", "")), DriftLook.caption("collapse"))
	assert_true(PhoneShell.apps().any(func(a: Array) -> bool: return a[0] == "drift"))
	m.free()


func test_sound_follows_the_shaking_and_is_quieter_with_reduced_motion() -> void:
	var silent := DriftLook.sound_levels({})
	assert_eq(silent, {"rumble": -80.0, "siren": -80.0}, "no Drift, no sound")
	var warn := DriftLook.sound_levels(DriftLook.look("warning", 1.0))
	assert_eq(warn.rumble, -80.0, "the warning has no rumble")
	assert_true(float(warn.siren) > -80.0, "but the siren wails")
	var quake := DriftLook.sound_levels(DriftLook.look("quake", 0.5))
	var calm := DriftLook.sound_levels(DriftLook.look("quake", 0.5, true), true)
	assert_true(float(quake.rumble) > -10.0, "the big quake is loud")
	assert_true(float(calm.rumble) < float(quake.rumble) - 5.0, "reduced motion: quieter")
	var bank: Dictionary = SoundBank.drift_sounds()
	for k in ["rumble", "siren", "rubble"]:
		assert_true(bank[k] is AudioStreamWAV and (bank[k] as AudioStreamWAV).data.size() > 20000, k)
	assert_eq((bank.siren as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_true(SoundBank.drift_sounds() == bank, "made once")
