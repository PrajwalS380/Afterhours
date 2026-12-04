extends Node
## DR-058 test plan: police bots answer a robbery call and arrest a bot suspect.
## godot --headless --fixed-fps 30 --path . res://tests/integration/police_sim.tscn -- --seed 11 [--armed]
## Prints "POLICE SIM RESULT …" and "POLICE SIM PASS" when the suspect was booked at the station with no violations.

const Cmdline := preload("res://game/core/cmdline.gd")

var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	var m := PoliceCallMatch.new()
	m.with_environment = false
	m.suspect_armed = args.has("armed")
	add_child(m)
	m.setup(int(args.get("seed", 11)))
	m.call_out.connect(func(_p: Vector3, text: String) -> void: print("  %5.1f s  CALL %s" % [m.time, text]))
	m.rules.arrested.connect(func(o: PlayerBody, _s: PlayerBody) -> void: print("  %5.1f s  %s cuffed the suspect" % [m.time, o.display_name]))
	m.rules.violation.connect(func(o: PlayerBody, _s: PlayerBody, k: String) -> void: print("  %5.1f s  VIOLATION %s (%s)" % [m.time, o.display_name, k]))
	m.suspect.stunned.connect(func(_by: Node) -> void: print("  %5.1f s  suspect tased" % m.time))
	m.suspect.surrender_changed.connect(func(on: bool) -> void: print("  %5.1f s  suspect hands %s" % [m.time, "up" if on else "down"]))
	m.ended.connect(func(res: Dictionary) -> void:
		_done = true
		print("POLICE SIM RESULT reason=%s seconds=%.0f violations=%d" % [res.reason, res.seconds, res.violations])
		var ok: bool = res.reason == "booked" and res.violations == 0
		print("POLICE SIM %s" % ("PASS" if ok else "FAIL"))
		m.queue_free()
		get_tree().quit(0 if ok else 1))
	for i in int((PoliceCallMatch.MAX_TIME + 5.0) * 30.0):
		await get_tree().physics_frame
		if args.has("debug") and i % 150 == 0:
			print("    dbg t=%.0f stage=%s suspect=%s cops=%s" % [m.time, m.stage, m.suspect.global_position.snapped(Vector3.ONE),
				m.officers.map(func(o: PlayerBody) -> Vector3: return o.global_position.snapped(Vector3.ONE))])
		if _done:
			return
	print("POLICE SIM FAIL: never ended")
	get_tree().quit(1)
