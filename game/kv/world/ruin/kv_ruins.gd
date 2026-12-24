class_name KvRuins
extends Node3D
## The shelters of the lane that can fail, each in the way that fits its house (K-29):
##   ruins.setup(lane)                        ## while the game loads
##   ruins.sign_("S3", 1)  … 2 … 3            ## the three signs; the first one also prepares the hole
##   ruins.fall("S3")                         ## it breaks and stays broken
##   ruins.look_from(eye)                     ## every picture

signal knock(how_hard: float, at: Vector3)          ## 0…1 and where in the lane: for the camera and the phone's buzz

## house → [kind, what that kind must know]
const OF := {
	"S1": ["tin", {"from": Vector3(-0.12, 3.006, 0.35), "along": Vector3(0, -0.1725, -5.75), "across": Vector3(5.55, 0, 0), "grid": Vector2i(2, 3), "hole": AABB(Vector3(-0.13, 2.9845, -5.40), Vector3(5.62, 0.06, 5.76)), "lean": Vector3(0, 0, -0.03), "hangs": 4}],
	"N1": ["tin", {"from": Vector3(0.35, 2.598, 0.02), "along": Vector3(0, -0.33, 1.08), "across": Vector3(3.5, 0, 0), "grid": Vector2i(1, 4), "hole": AABB(Vector3(0.34, 2.582, 0.015), Vector3(3.53, 0.05, 1.10)), "lean": Vector3(0, 0, 0.3056), "hangs": 0}],
	"S2": ["wall", {"side": 1.0}],
	"S5": ["wall", {"side": -1.0}],
	"S3": ["beam", {"first": 3.32, "beams": 7}],
	"N4": ["beam", {"first": 1.8, "beams": 6}],
	"N6": ["door", {"u0": 5.6, "u1": 6.55, "high": 2.1}],
	"S6": ["door", {"u0": 5.2, "u1": 6.2, "high": 2.1}],
	"S4": ["door", {"u0": 4.0, "u1": 5.0, "high": 2.1}],
	"N3": ["door", {"u0": 2.3, "u1": 3.3, "high": 2.1}],
	"N7": ["stove", {"spot": Vector3(4.7, 0, -2.72)}],
	"N5": ["stove", {"spot": Vector3(2.9, 0, -2.72)}],
}

var all := {}                             ## house → KvRuin
var _lane: KvLane


func setup(lane: KvLane) -> void:
	_lane = lane
	KvRuinSounds.make()
	for id: String in OF:
		if not lane.houses.has(id):
			continue
		var r := _made(OF[id][0])
		for k: String in OF[id][1]:
			r.set(k, OF[id][1][k])
		if r is KvRuinDoor:
			(r as KvRuinDoor).live = lane.doors.front(id)
		var stand := KvShelters.of(id)
		var h: KvHouse = lane.houses[id]
		var p: Vector3 = h.transform.affine_inverse() * (KvShelters.world(stand[5], lane.plan))
		r.setup(h, Vector3(p.x, maxf(p.y, 0.0), p.z))
		r.transform = h.transform
		r.name = id
		r.knock.connect(func(hard: float, at: Vector3) -> void: knock.emit(hard, r.transform * at))
		add_child(r)
		all[id] = r


static func _made(what: String) -> KvRuin:
	match what:
		"tin": return KvRuinTin.new()
		"wall": return KvRuinWall.new()
		"beam": return KvRuinBeam.new()
		"door": return KvRuinDoor.new()
	return KvRuinStove.new()


func sign_(id: String, n: int) -> void:
	if all.has(id):
		all[id].sign_(n)


func fall(id: String) -> void:
	if all.has(id):
		all[id].fall()
		if _lane.lights:
			_lane.lights.dim("house/" + id, 0.0, 0.35)      # its wires go too


func kind(id: String) -> String:
	return OF[id][0] if OF.has(id) else ""


func look_from(eye: Vector3) -> void:
	for r: KvRuin in all.values():
		if r is KvRuinStove:
			r.look_from(eye)


func _exit_tree() -> void:
	KvRuinSounds.finish()
