extends "res://tests/integration/last_call_sim.gd"
## Full Clue Hunt match with all 12 seats played by bots (SYS-M4 AC3).
## godot --headless --fixed-fps 30 --path . res://tests/integration/clue_hunt_sim.tscn -- --seed 11 --allow-wipe
## Prints "CH SIM SECURED n" and "CH SIM STOLEN n". CI runs seeds 11 and 7 and needs, across both, at least one
## clue secured and at least one clue that changed hands by a down.


func _init() -> void:
	mode = "clue_hunt"
