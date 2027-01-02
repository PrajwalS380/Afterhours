extends Node
## What each thing costs the first time it is made, in ms (LB-10): these are the hitches of a night.
##   godot --headless --path . res://tests/tools/first_cost.tscn

func _ready() -> void:
	var all := {}
	var took := func(what: String, f: Callable) -> void:
		var t := Time.get_ticks_usec()
		var n: Variant = f.call()
		all[what] = (Time.get_ticks_usec() - t) / 1000.0
		if n is Node:
			n.free()
	for k: String in KvArms.LONG:
		took.call("arm " + k, KvArms.make.bind(k))
	for k: String in KvSupplies.KINDS:
		took.call("supply " + k, KvSupplies.make.bind(k))
	for k: String in ["creak", "off", "land"]:
		took.call("crate sound " + k, KvCrates.sound.bind(k))
	for k: String in KvClothes.KEEPS:
		if k != "":
			for how: String in ["folded", "hung"]:
				took.call("coat %s %s" % [k, how], KvPieceShapes.thing.bind(k, how))
	for who: String in KvSurvivor.BODIES:
		for n in 2:                                # the second time: what a joining player costs
			took.call("body %s, %s time" % [who, ["first", "second"][n]], func() -> Node:
				var b := KvBody.new()
				b.who = who
				add_child(b)
				return b)
	KvTownFloors.spots("crates")                   # a night does this while it is built
	for k in KvTowns.KINDS.size():
		took.call("windows of street %d" % k, KvTownFloors.windows.bind(k))
	var b_ := KvBody.new()                         # and on somebody: what one picks up and puts on in the night
	b_.who = "sohan"
	add_child(b_)
	for n in 2:
		var time: String = ["first", "second"][n]
		for k: String in KvArms.LONG:
			took.call("hold %s, %s time" % [k, time], b_.hold.bind(k))
		for k: String in KvClothes.KEEPS:
			if k != "":
				took.call("wear %s, %s time" % [k, time], b_.wear.bind(KvWardrobe.laden(k)))
				took.call("sling revolver over %s, %s time" % [k, time], b_.sling.bind(0, "revolver"))
	var names := all.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return all[a] > all[b])
	for k: String in names.slice(0, 90):
		print("FIRST %6.1f ms  %s" % [all[k], k])
	get_tree().quit()
