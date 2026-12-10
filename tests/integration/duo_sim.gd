extends Node
## Bot sim of the last stand (DR-076 part 3, D-1134): both partners are bots.
## Usage: godot --headless --fixed-fps 30 --path . res://tests/integration/duo_sim.tscn -- --seed 3 --safehouse basement
## Prints the result and exits 0 when the stand ended with a result and at least one wave was fought.

const Cmdline := preload("res://game/core/cmdline.gd")
const C := preload("res://game/business/business_config.gd")


func _ready() -> void:
	var args := Cmdline.current()
	var m := LastStandMatch.new()
	m.with_environment = false
	m.player_is_bot = true
	m.kind = str(args.get("safehouse", "basement"))
	add_child(m)
	m.setup(int(args.get("seed", 3)))
	m.announced.connect(func(text: String, _k: String) -> void: print("[%5.1f] %s" % [m.t, text]))
	while m.result == "" and m.t < C.LAST_STAND_CAP_S + 5.0:
		await get_tree().physics_frame
	for a in m.attackers:
		if m._up(a):
			print("  up: ", a.display_name, " at ", a.global_position)
	print("DUO last stand in a %s: %s after %.0f s · waves held %d of %d · you up %s · partner up %s" % [
		m.kind, m.result if m.result != "" else "NO RESULT", m.t, m.cleared, m.waves_total(), m.results.get("you_up"), m.results.get("partner_up")])
	get_tree().quit(0 if m.result != "" and m.wave >= 1 else 1)
