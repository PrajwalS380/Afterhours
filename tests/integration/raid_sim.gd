extends Node
## Bot sim of a raid on a business (DR-070 part 3, D-1126): every body is a bot, the owner too.
## Usage: godot --headless --fixed-fps 30 --path . res://tests/integration/raid_sim.tscn -- --seed 3 --kind police --business garage --fortify all
## Prints the result and exits 0 when the raid ended with a result (held or lost) before the time limit.

const Cmdline := preload("res://game/core/cmdline.gd")

var _shots := 0
var _hits := 0


func _ready() -> void:
	var args := Cmdline.current()
	var m := RaidMatch.new()
	m.with_environment = false
	m.player_is_bot = true
	m.kind = str(args.get("business", "garage"))
	m.raid_kind = str(args.get("kind", "police"))
	var f := str(args.get("fortify", "all"))
	m.fortify = ({"shutters": true, "cameras": true, "trap": true} if m.kind in BusinessVenue.SAFEHOUSES else {"shutters": true, "cameras": true, "hidden_room": true, "escape_exit": true, "safe": true}) if f == "all" else {}
	add_child(m)
	m.setup(int(args.get("seed", 3)))
	m.announced.connect(func(text: String, _k: String) -> void: print("[%5.1f] %s" % [m.t, text]))
	for b in m.bodies:
		b.shot_fired.connect(func(r: Dictionary) -> void:
			_shots += 1
			if r.damage > 0.0:
				_hits += 1)
	var limit := m.hold_s + 60.0
	while m.result == "" and m.t < limit:
		await get_tree().physics_frame
	print("RAID %s %s on a %s: %s after %.0f s · breached %s · evidence moved %s · damage %d · down att %d def %d · shots %d hits %d" % [
		"fortified" if f == "all" else "bare", m.raid_kind, m.kind, m.result if m.result != "" else "NO RESULT", m.t, m.breached,
		m.evidence_moved, int(m.results.get("damage", 0)), int(m.results.get("attackers_down", 0)), int(m.results.get("defenders_down", 0)), _shots, _hits])
	get_tree().quit(0 if m.result != "" and m.breached else 1)
