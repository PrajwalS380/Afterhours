extends Node
## A whole match of a room by computer players alone (S-31): who fells whom, does it come to an end, does anybody stand still?
##   godot --headless --fixed-fps 30 --path . res://tests/integration/kv_match_sim.tscn -- --mode kv_deathmatch --seed 3 --most 400

var night: KvSurviveNight
var _s := 0.0
var _most := 420.0
var _was := {}
var _still := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var arg := func(k: String, d: String) -> String: return a[a.find(k) + 1] if a.has(k) else d
	_most = float(arg.call("--most", "420"))
	seed(int(arg.call("--seed", "3")))
	KvMatch.wanted = {"mode": arg.call("--mode", "kv_deathmatch"), "level": int(arg.call("--level", "1")), "team_size": int(arg.call("--team", "1")), "rules": {"length": float(arg.call("--length", "1"))}, "seats": [{"id": "x", "name": "", "team": 0}]}
	night = KvSurviveNight.new()
	night.seed_ = int(arg.call("--seed", "3")) + 1
	add_child(night)
	night.room.m.ended.connect(func(t: String) -> void: print("ENDED at %.0f s: %s" % [night.room.m.t, t]))
	print("MATCH %s, %d people" % [night.room.m.mode, night.rules.people.size()])


func _physics_process(dt: float) -> void:
	_s += dt
	for id: String in night.others:
		var o: KvSurvivor = night.others[id]
		if night.rules.people[id].state != "up":
			_still[id] = 0.0
			continue
		if o.at().distance_to(_was.get(id, Vector3.INF)) > 1.0:
			_was[id] = o.at()
			_still[id] = 0.0
		_still[id] = float(_still.get(id, 0.0)) + dt
		if _still[id] > 14.0:
			print("STILL %s at (%.1f, %.1f) wants %s, aims %s, gun %s" % [id, o.at().x, o.at().z, o.want, o.aims_at, o.fists.arm])
			_still[id] = 0.0
	if _s > _most or night.room.tally.shows_table():
		print("AFTER %.0f s" % _s)
		var k := night.room.m
		print("POINTS ", k.points if k.mode != "kv_ladder" else k.rungs)
		for r: Dictionary in k.table():
			print("%s %s downs %d falls %d hurt %d rung %d" % [r.who, r.team, r.downs, r.falls, r.hurt, r.rung])
		get_tree().quit()
