class_name KvClothes
extends Node3D
## Clothes as things (chapter 58, S-02): they hang on hooks and lines, you put them on, others wear them, you can take
## them off somebody who gave up. `KEEPS` is what a piece keeps out, as KvNeeds.coat reads it.

const KEEPS := {
	"": {"rain": 0.0, "wind": 0.05, "warm": 0.05},
	"cotton": {"rain": 0.25, "wind": 0.30, "warm": 0.25},
	"oilskin": {"rain": 0.92, "wind": 0.75, "warm": 0.35},
	"wool": {"rain": 0.55, "wind": 0.65, "warm": 0.80},
}
const DYE := {"cotton": Color(0.26, 0.17, 0.065), "oilskin": Color(0.30, 0.24, 0.04), "wool": Color(0.075, 0.095, 0.16)}
## [kind, metres uphill, from the middle, metres above the floor]. Most hang where somebody would really hang them.
const HANGS := [
	["cotton", 62.9, 3.0, 1.55], ["wool", 54.4, -2.9, 1.5], ["oilskin", 33.6, -3.6, 1.55], ["cotton", 30.4, 3.3, 1.5], ["cotton", 17.4, 3.4, 1.5], ["oilskin", 11.8, -2.9, 1.5],
	["cotton", 40.6, -3.0, 1.5], ["cotton", 24.0, -2.9, 1.5], ["wool", 35.2, 3.1, 1.5], ["oilskin", 57.0, 2.7, 1.5], ["cotton", 94.0, 2.6, 1.5], ["wool", 10.0, 2.8, 1.5],
]
const FOR_EACH := 0.55                    ## coats for each person: about half have to share, beg, rob or be quick
const PUT_ON_S := 1.6

static var _folds := {}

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
	var which := range(1, HANGS.size())      # the first hangs near where you wake; the others change from night to night
	for i in range(which.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: int = which[i]
		which[i] = which[j]
		which[j] = x
	which.push_front(0)
	for i in mini(ceili(people * FOR_EACH), HANGS.size()):
		var h: Array = HANGS[which[i]]
		var d := put(h[0], KvShelters.world(Vector2(h[1], h[2]), plan) + Vector3(0, h[3] - 0.95, 0), i * 1.3)
		var cord := MeshInstance3D.new()      # it hangs on a cord from the beam, which stays when the coat is gone
		var rod := CylinderMesh.new()
		rod.top_radius = 0.006
		rod.bottom_radius = 0.006
		rod.height = 1.0
		cord.mesh = rod
		cord.position = d.at + Vector3(0, float(KvThings.hands("old_coat").size.y) + 0.48, 0)
		add_child(cord)


## A piece in the world. Also what somebody had to leave behind.
func put(kind: String, at: Vector3, turn := 0.0, lying := false) -> Dictionary:
	var n := MeshInstance3D.new() if lying else KvThings.make("old_coat")
	if lying:
		n.mesh = folded(kind)
	n.position = at
	n.rotation.y = turn
	add_child(n)
	var mark := KvShelters._ball(0.018, Color(1.0, 0.86, 0.6))      # a button that catches the light
	mark.position = Vector3(0.06, 0.112, 0.05) if lying else Vector3(0, -0.12, 0.08)
	mark.scale = Vector3.ONE * (0.4 if lying else 1.0)
	n.add_child(mark)
	var d := {"id": "coat/%d" % hang.size(), "kind": kind, "at": at, "node": n, "free": true, "for": ""}
	d.turn = turn
	d.lying = lying
	hang.append(d)
	placed.emit(d)
	return d


## A folded coat, as it lies in a crate or beside somebody: three soft layers in its own colour, a sleeve across.
static func folded(kind: String) -> ArrayMesh:
	if _folds.has(kind):
		return _folds[kind]
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.CLOTH, 0)
	var dye: Color = DYE[kind] * 0.9
	var rough := 0.45 if kind == "oilskin" else 0.95
	_pillow(b, Vector3.ZERO, Vector3(0.20, 0.108, 0.145), 3.0, dye, rough)
	_pillow(b, Vector3(-0.045, 0.092, 0.012), Vector3(0.050, 0.030, 0.128), 1.0, dye * 0.92, rough)
	_folds[kind] = b.mesh(KvThings.material())
	return _folds[kind]


static func _pillow(b: KvBuild, at: Vector3, half: Vector3, layers: float, dye: Color, rough: float) -> void:
	var rows := 14
	var sides := 40
	var p := func(i: int, k: int) -> Vector3:
		var t := i / float(rows)                 # 0…0.7 up the side, then in over the top
		var up := minf(t / 0.7, 1.0)
		var a := TAU * k / float(sides)
		var s := Vector2.from_angle(a)
		s = Vector2(signf(s.x) * pow(absf(s.x), 0.36), signf(s.y) * pow(absf(s.y), 0.36))
		var belly := 0.93 + 0.07 * absf(sin(PI * layers * up)) + 0.012 * sin(a * 3.0 + up * 5.0)
		var shut := 1.0 - pow(maxf(t - 0.7, 0.0) / 0.3, 1.6)
		var y := half.y * (up * 0.94 + 0.06 * (1.0 - shut * shut)) * (1.0 + 0.06 * sin(s.x * 2.6 + 1.0) * sin(s.y * 2.0))
		return at + Vector3(s.x * half.x * belly * shut, y, s.y * half.z * belly * shut)
	for i in rows:
		for k in sides:
			var c: Array[Vector3] = [p.call(i, k), p.call(i, k + 1), p.call(i + 1, k + 1), p.call(i + 1, k)]
			var n: Vector3 = (c[2] - c[0]).cross(c[3] - c[1])
			if n.length() < 1e-9:
				continue
			var up := minf((i + 0.5) / rows / 0.7, 1.0)
			var deep := 1.0 if up >= 1.0 else 0.45 + 0.55 * absf(sin(PI * layers * up))      # dark where the layers meet
			for j: int in [0, 1, 2, 0, 2, 3]:
				b.corner(c[j], n.normalized(), Color(dye * deep, rough), Vector2(c[j].x, c[j].z + c[j].y))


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
