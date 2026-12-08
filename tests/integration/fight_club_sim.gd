extends Node
## A fight-club night played by bots only (DR-019 test plan: "bot fighters complete a 16-bracket"; D-1115).
## godot --headless --fixed-fps 30 --path . res://tests/integration/fight_club_sim.tscn -- --seed 11 [--size 16]
## [--fighters 16] [--max-s 2400]
## Passes when the bracket finished by itself with a champion, every bout was fought out (knockout or points, no
## forfeits or fouls among bots), the number of bouts matches the bracket, the purse paid is within the reward table
## and nobody was killed (fights knock out, never kill).

const Cmdline := preload("res://game/core/cmdline.gd")

var _m: FightClubMatch
var _max_s := 2400.0
var _done := false


func _ready() -> void:
	var args := Cmdline.current()
	var seed_value := int(args.get("seed", 11))
	var size := 16 if int(args.get("size", 16)) > 8 else 8
	var n := clampi(int(args.get("fighters", size)), 2, size)
	_max_s = float(args.get("max-s", 2400.0))
	print("FIGHT CLUB SIM seed=%d bracket=%d fighters=%d" % [seed_value, size, n])
	_m = FightClubMatch.new()
	_m.with_environment = false
	add_child(_m)
	_m.setup(seed_value, n, size)
	_m.bout_ended.connect(func(w: PlayerBody, l: PlayerBody, how: String) -> void:
		print("  %5ds  %-14s (seed %2d) beat %-14s (seed %2d) by %s" % [int(_m.time_s), w.display_name, _seed(w), l.display_name,
			_seed(l), how]))
	_m.ended.connect(_on_ended)
	_m.announced.connect(func(text: String, kind: String) -> void:
		if kind == "foul" or kind == "info" and text.contains("left"):
			print("  %5ds  %s" % [int(_m.time_s), text]))


func _seed(b: PlayerBody) -> int:
	return _m.bracket.seed_of(str(_m.id_of[b]))


func _physics_process(_dt: float) -> void:
	if _done or _m == null:
		return
	if _m.time_s > _max_s:
		_done = true
		print("FIGHT CLUB SIM FAIL: the bracket did not finish in %d s (state %s)" % [int(_max_s), _m.state])
		get_tree().quit(1)


func _on_ended(res: Dictionary) -> void:
	_done = true
	var problems: Array[String] = []
	if str(res.champion) == "":
		problems.append("no champion")
	if int(res.bouts) != _m.bracket.bouts_total():
		problems.append("bouts %d != %d" % [int(res.bouts), _m.bracket.bouts_total()])
	if int(res.forfeits) > 0 or int(res.fouls) > 0:
		problems.append("forfeits %d fouls %d" % [int(res.forfeits), int(res.fouls)])
	var paid := 0
	for r in res.fighters:
		paid += int(r.purse)
	if paid > int(res.purse):
		problems.append("paid %d of a %d purse" % [paid, int(res.purse)])
	for b in _m.fighters:
		if not b.is_alive():
			problems.append("%s died" % b.display_name)
	var melee := {"light": 0, "heavy": 0, "grapple": 0, "block": 0, "dodge": 0}
	for b in _m.fighters:
		for k in melee:
			melee[k] += int(b.melee.stats[k])
	print("FIGHT CLUB SIM RESULT champion=%s bouts=%d kos=%d decisions=%d time=%ds purse=%d paid=%d moves=%s" % [res.champion,
		res.bouts, res.kos, res.decisions, res.seconds, res.purse, paid, melee])
	var champ := _m.row_for(str(res.champion_id))
	print("  champion seed %d, titles %s" % [int(champ.get("seed", 0)), champ.get("titles", [])])
	if problems.is_empty():
		print("FIGHT CLUB SIM PASS")
		get_tree().quit(0)
	else:
		print("FIGHT CLUB SIM FAIL: " + ", ".join(problems))
		get_tree().quit(1)
