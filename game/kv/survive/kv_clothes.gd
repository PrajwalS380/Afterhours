class_name KvClothes
extends Node3D
## Clothes as things (chapter 58, S-02): they hang on hooks and lines, you put them on, others wear them, you can take
## them off somebody who gave up. `KEEPS` is what a piece keeps out, as KvNeeds.coat reads it.

const KEEPS := {
	"": {"rain": 0.0, "wind": 0.05, "warm": 0.05},
	"cotton": {"rain": 0.25, "wind": 0.30, "warm": 0.25},
	"oilskin": {"rain": 0.92, "wind": 0.75, "warm": 0.35},
	"wool": {"rain": 0.55, "wind": 0.65, "warm": 0.80},
	"ferry": {"rain": 0.75, "wind": 0.65, "warm": 0.45},                # K-32: none keeps out more than oilskin, none is warmer than wool
	"padded": {"rain": 0.35, "wind": 0.60, "warm": 0.75},
	"vest": {"rain": 0.25, "wind": 0.35, "warm": 0.55},
	"porter": {"rain": 0.15, "wind": 0.15, "warm": 0.25},
	"apron": {"rain": 0.25, "wind": 0.25, "warm": 0.15},
	"poncho": {"rain": 0.88, "wind": 0.45, "warm": 0.25},
	"cape": {"rain": 0.90, "wind": 0.70, "warm": 0.35},
	"tarp": {"rain": 0.85, "wind": 0.65, "warm": 0.25},
	"shawl": {"rain": 0.35, "wind": 0.35, "warm": 0.75},
}
## What may hang in the place of another: about as good, so a night stays as hard as it was.
const LIKE := {"cotton": ["cotton", "vest", "porter", "apron", "shawl", "cotton"], "oilskin": ["oilskin", "cape", "poncho", "tarp", "ferry"], "wool": ["wool", "padded"]}
## [kind, metres uphill, from the middle, metres above the floor]. Most hang where somebody would really hang them.
const HANGS := [
	["cotton", 62.9, 3.0, 1.55], ["wool", 54.4, -2.9, 1.5], ["oilskin", 33.6, -3.6, 1.55], ["cotton", 30.4, 3.3, 1.5], ["cotton", 17.4, 3.4, 1.5], ["oilskin", 11.8, -2.9, 1.5],
	["cotton", 40.6, -3.0, 1.5], ["cotton", 24.0, -2.9, 1.5], ["wool", 35.2, 3.1, 1.5], ["oilskin", 57.0, 2.7, 1.5], ["cotton", 94.0, 2.6, 1.5], ["wool", 10.0, 2.8, 1.5],
]
const FOR_EACH := 0.55                    ## coats for each person: about half have to share, beg, rob or be quick
const PUT_ON_S := 1.6
const SEEN_M := [40.0, 55.0, 70.0]        ## how far off a hanging coat is still drawn: Low, Middle, High
const HOOK := 1.08                         ## m from where a piece counts to the hook it hangs on

signal taken(by: String, kind: String)
signal gone(id: String)
signal placed(d: Dictionary)

var hang := []                           ## [{id, kind, at, node, free, for}]
var plan: KvLanePlan
var people := 12
var seed_ := 1


static func better(a: String, b: String) -> bool:
	return worth(a) > worth(b)


static func worth(kind: String) -> float:
	var k: Dictionary = KEEPS.get(kind, KEEPS[""])
	return k.rain + k.wind + k.warm


var told := false                        ## the server says what hangs where


func _ready() -> void:
	if told:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var hangs := HANGS + KvGround.of_plan(plan).coats
	var which := range(1, hangs.size())      # the first hangs near where you wake; the others change from night to night
	for i in range(which.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: int = which[i]
		which[i] = which[j]
		which[j] = x
	which.push_front(0)
	for i in mini(ceili(people * FOR_EACH), hangs.size()):
		var h: Array = hangs[which[i]]
		var like: Array = LIKE[h[0]]
		var d := put(h[0] if i == 0 else like[(seed_ + i) % like.size()], KvShelters.world(Vector2(h[1], h[2]), plan) + Vector3(0, h[3] - 0.95, 0), h[4] if h.size() > 4 else i * 1.3)
		var cord := MeshInstance3D.new()      # it hangs on a cord from the beam, which stays when the coat is gone
		var rod := CylinderMesh.new()
		rod.top_radius = 0.006
		rod.bottom_radius = 0.006
		rod.height = 1.0
		cord.mesh = rod
		cord.position = d.at + Vector3(0, HOOK + 0.44, 0)
		KvShelters.only_near(cord, 25.0)
		add_child(cord)
	if plan.wide:
		_upstairs(rng)


## On the pegs of the upper rooms, one in each street of the big island.
func _upstairs(rng: RandomNumberGenerator) -> void:
	for t: Dictionary in KvTowns.all():
		var pegs := KvTownFloors.spots("coats").filter(func(w: Transform3D) -> bool: return t.rect.has_point(Vector2(w.origin.x, w.origin.z)))
		var w: Transform3D = pegs[rng.randi() % pegs.size()]
		put(["wool", "oilskin", "padded"][rng.randi() % 3], w * Vector3(0, -0.95, 0.12), w.basis.get_euler().y)


var _spot := -2                          ## where in KvSeen's table the eye was last


## What hangs in a room nobody can look into from here isn't drawn (K-65). The hand finds it as before.
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var spot := KvSeen.from(cam.global_position, KvSeen.level)
	if spot == _spot:
		return
	_spot = spot
	for d: Dictionary in hang:
		if d.node:
			if d.space == KvSeen.ASK:
				d.space = KvSeen.space_of(d.at)
			d.node.visible = KvSeen.is_in(spot, d.space)


## A piece in the world. Also what somebody had to leave behind.
func put(kind: String, at: Vector3, turn := 0.0, lying := false) -> Dictionary:
	var n := Node3D.new()
	var look := KvPieceShapes.thing(kind, "folded" if lying else "hung")
	look.position.y = 0.0 if lying else HOOK
	n.add_child(look)
	n.position = at
	n.rotation.y = turn
	add_child(n)
	var mark := KvShelters._ball(0.018, Color(1.0, 0.86, 0.6))      # a button that catches the light
	mark.position = Vector3(0.06, 0.112, 0.05) if lying else Vector3(0, -0.12, 0.08)
	mark.scale = Vector3.ONE * (0.4 if lying else 1.0)
	n.add_child(mark)
	KvShelters.only_near(n, KvShelters.by_tier(SEEN_M))
	var d := {"id": "coat/%d" % hang.size(), "kind": kind, "at": at, "node": n, "space": KvSeen.ASK, "free": true, "for": ""}
	d.turn = turn
	d.lying = lying
	hang.append(d)
	placed.emit(d)
	return d


func take(d: Dictionary, by: String) -> String:
	if not d.free:
		return ""
	d.free = false
	d.node.queue_free()
	d.node = null
	gone.emit(d.id)
	taken.emit(by, d.kind)
	return d.kind


func options(wearing: String) -> Array:
	return hang.filter(func(d: Dictionary) -> bool: return d.free and better(d.kind, wearing)).map(func(d: Dictionary) -> Dictionary:
		return {"id": d.id, "at": d.at, "verb": "coat", "reach": 1.9, "hold": PUT_ON_S * 0.4, "first": 1, "piece": d})
