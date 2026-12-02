extends "res://tests/integration/last_call_sim.gd"
## A Case File (SYS-M7 AC7) played by bots only: Clue Hunt rules, 12 minutes, the case's own clues.
## godot --headless --fixed-fps 30 --path . res://tests/integration/case_file_sim.tscn -- --seed 11 --allow-wipe
## Prints "CH SIM SECURED n". CI runs seeds 11 and 7 and needs a clue secured across both.


func _init() -> void:
	mode = "case_file"
	sim_case = {"case_id": "sim_case", "template_id": "pier4_breakin", "issued_at": 1, "replay": false, "sig": "test",
		"sheet": {"title": "Pier 4 Break-in", "story": "", "slots": []},
		"clues": [{"clueId": "c1", "kind": "document", "spawnTag": "office_desk", "text": "t"},
			{"clueId": "c2", "kind": "phone", "spawnTag": "street_bench", "text": "t"},
			{"clueId": "c3", "kind": "key", "spawnTag": "locker", "text": "t"},
			{"clueId": "c4", "kind": "footage", "spawnTag": "camera_box", "text": "t"},
			{"clueId": "h1", "kind": "witness", "spawnTag": "tea_stall", "text": "t"}]}
