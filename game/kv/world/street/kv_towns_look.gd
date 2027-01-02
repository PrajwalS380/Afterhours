class_name KvTownsLook
extends Node3D
## All streets of the big island as one sees them (K-55), each where KvTowns says.
##   var look := KvTownsLook.new(); add_child(look); look.setup(lane.lights)
##   look.night(rain, lane.lights.power("line/city"))      # when it changes, or each picture: the same again costs nothing
##   look.look_from(eye, Graphics.tier)                     # each picture

var streets: Array[KvStreet] = []        ## in the order of KvTowns.all()


func _init() -> void:
	name = "Streets"
	for t: Dictionary in KvTowns.all():
		var s := KvStreet.new(false, t.kind)
		s.name = t.id
		s.transform = t.at
		s.own_eye = false
		streets.append(s)
		add_child(s)
	night(0.0)


## Lamps that were or will be shot out go dark here.
func setup(lamps: KvLamps) -> void:
	lamps.shot_out.connect(func(id: String, _at: Vector3) -> void: _dark(id))
	for id in lamps.gone():
		_dark(id)


func _dark(id: String) -> void:
	if id.begins_with("street/"):
		var p := id.split("/")
		for s in streets:
			if s.name == p[1]:
				s.lamp(int(p[3]), 0.0)


## A new night: all lamps are whole.
func mend() -> void:
	for s in streets:
		for i in s.lamps.size():
			s.lamp(i, 1.0)


func night(rain: float, power := 1.0) -> void:
	for s in streets:
		s.night(rain, power)


func look_from(eye: Vector3, tier := 1) -> void:
	var seen := KvSeen.from(eye, KvSeen.level)
	for s in streets:
		s.visible = KvSeen.has(seen, "town " + s.name)       # not from the lane, between its houses
		if s.visible:
			s.look_from(eye, tier)
