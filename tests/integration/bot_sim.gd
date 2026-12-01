extends Node
## Headless simulation of Bot Practice with every seat played by a bot (OPS-011 groundwork).
## Usage: godot --headless --fixed-fps 30 --path . res://tests/integration/bot_sim.tscn -- --seconds 180
## Prints a summary and exits 0 if the match "lived": bots found each other, fought, got downed,
## eliminated and respawned, with no script errors (CI checks the log separately).

const Cmdline := preload("res://game/core/cmdline.gd")

var _stats := {"downed": 0, "died": 0, "revived": 0, "shots": 0, "hits": 0, "wall": 0, "air": 0, "ads": 0}
var _dist := {"<15": 0, "15-35": 0, "35-60": 0, ">60": 0}


func _ready() -> void:
	var seconds := float(Cmdline.current().get("seconds", 180))
	var practice: Node = load("res://game/scenes/practice/bot_practice.tscn").instantiate()
	add_child(practice)
	# Hand the human seat to a bot too.
	practice.controller.body = null
	var brain := BotBrain.new()
	brain.difficulty = 0.5
	brain.waypoints = practice.waypoints
	practice.add_child(brain)
	brain.setup(practice.player, 424242)
	for n in get_tree().get_nodes_in_group("players"):
		var p := n as PlayerBody
		p.downed.connect(func(_by: Node) -> void: _stats.downed += 1)
		p.died.connect(func(_by: Node) -> void: _stats.died += 1)
		p.revived.connect(func(_by: Node) -> void: _stats.revived += 1)
		p.shot_fired.connect(func(r: Dictionary) -> void:
			_stats.shots += 1
			if p.ads_amount > 0.5:
				_stats.ads += 1
			if r.damage > 0.0:
				_stats.hits += 1
			elif r.hit and r.zone == "":
				_stats.wall += 1
			elif not r.hit:
				_stats.air += 1
			var d: float = r.distance
			var key := "<15" if d < 15 else ("15-35" if d < 35 else ("35-60" if d < 60 else ">60"))
			_dist[key] += 1)
	for i in int(seconds * 30.0):
		await get_tree().physics_frame
	var accuracy: float = 100.0 * _stats.hits / maxf(_stats.shots, 1.0)
	print("BOT SIM %.0f s: %d shots, %d hits (%.0f%% accuracy), %d downed, %d revived, %d eliminated" % [
		seconds, _stats.shots, _stats.hits, accuracy, _stats.downed, _stats.revived, _stats.died])
	print("BOT SIM detail: wall %d, air %d, aimed(ADS) %d, impact distance %s" % [_stats.wall, _stats.air, _stats.ads, _dist])
	var lived: bool = _stats.hits > 0 and _stats.died > 0 and accuracy < 80.0
	print("BOT SIM %s" % ("PASS" if lived else "FAIL"))
	get_tree().quit(0 if lived else 1)
