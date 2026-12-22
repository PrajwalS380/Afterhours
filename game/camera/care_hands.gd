class_name CareHands
extends Node3D
## First aid in first person (D-1610): the player's own hands at work while a med is used. A bandage is wound round the
## left forearm turn by turn from a roll; a medkit's dressing goes on first (its green pouch opened alongside), then the
## same winding; adrenaline is a pen pressed against the arm. Same space and scale as the first-person gun. Looks only.

const FIST := Vector3(0.05, -0.17, -0.47)        ## the left fist, held out across the view
const TURNS := 6
const GAUZE := Color(0.82, 0.8, 0.74)
const POUCH := Color(0.07, 0.3, 0.16)

var kind := ""
var _left: Node3D
var _right: Node3D
var _bands: Array[MeshInstance3D] = []
var _axis := Vector3.RIGHT                         ## up the forearm, from the fist to the elbow
var _item: Node3D


static func build(kind_: String, person: StandInHuman) -> CareHands:
	var h := CareHands.new()
	h.name = "CareHands"
	h.kind = kind_
	var arms := RealHands.new()
	h.add_child(arms)
	h._left = arms._arm(person, "l", "offer", FIST)
	h._right = arms._arm(person, "r", "roll", FIST + Vector3(0.2, -0.3, 0.1))
	h._axis = RealHands._forearm("offer").y
	# the turns of gauze, each a soft band round the sleeve, shown one after another
	if kind_ != "adrenaline":
		var k := PartKit.new(true)
		if not PartKit.cached("care_band"):
			k.lathe("fabric", GAUZE, Vector3(0, -0.017, 0), Vector3.UP, PackedVector2Array([Vector2(0.043, 0.0), Vector2(0.0465, 0.003),
				Vector2(0.0475, 0.017), Vector2(0.0465, 0.031), Vector2(0.043, 0.034)]), 24)
			k.fine = true
			for y: float in [-0.012, 0.0, 0.012]:
				k.torus("fabric", GAUZE.darkened(0.1), Vector3(0, y, 0), Vector3.UP, 0.0473, 0.0006, 24, 3)
			k.fine = false
		var b := RealHands._forearm("offer")
		for i in TURNS:
			var band := Node3D.new()
			band.transform = Transform3D(b * Basis(Vector3(0, 0, 1), 0.12 if i % 2 == 0 else -0.12).scaled_local(Vector3(1.25 + 0.035 * i, 1.0, 1.25 + 0.035 * i)), h._along(i))
			h.add_child(band)
			for m in k.commit(band, "Band", 0.0, "care_band"):
				h._bands.append(m)
	h._item = Node3D.new()
	h._right.add_child(h._item)
	var p := PartKit.new(true)
	if not PartKit.cached("care_item:" + kind_):
		if kind_ == "adrenaline":                     # an auto-injector: grey body, orange cap, a clear window
			p.cyl("polymer", Color(0.75, 0.76, 0.78), Vector3(0, -0.075, 0), Vector3(0, 0.06, 0), 0.0125, -1.0, 16)
			p.cyl("plastic_gloss", Color(0.85, 0.35, 0.05), Vector3(0, -0.1, 0), Vector3(0, -0.075, 0), 0.01, 0.0125, 16)
			p.cyl("plastic_gloss", Color(0.1, 0.25, 0.5), Vector3(0, 0.06, 0), Vector3(0, 0.075, 0), 0.0105, -1.0, 16)
			p.box("plastic_gloss", Color(0.3, 0.5, 0.6), Vector3(0, 0.0, 0.0122), Vector3(0.008, 0.045, 0.002))
		else:                                          # the roll, its end coming off it
			p.cyl("fabric", GAUZE, Vector3(0, -0.035, 0), Vector3(0, 0.035, 0), 0.024, -1.0, 22)
			for y: float in [-0.0352, 0.0352]:
				for r: float in [0.007, 0.013, 0.019]:
					p.torus("fabric", GAUZE.darkened(0.22), Vector3(0, y, 0), Vector3.UP, r, 0.0009, 18, 3)
	p.commit(h._item, "Item", 0.0, "care_item:" + kind_)
	if kind_ == "medkit":
		var q := PartKit.new(true)
		if not PartKit.cached("care_pouch"):
			q.box("fabric", POUCH, Vector3.ZERO, Vector3(0.2, 0.05, 0.14))
			q.box("fabric", POUCH.lightened(0.05), Vector3(0, 0.055, -0.085), Vector3(0.2, 0.012, 0.13), Basis(Vector3.RIGHT, 1.1))      # the lid, open
			q.box("polymer", Color(0.9, 0.9, 0.88), Vector3(0, 0.002, 0.0705), Vector3(0.045, 0.014, 0.001))   # a white cross on green
			q.box("polymer", Color(0.9, 0.9, 0.88), Vector3(0, 0.002, 0.0705), Vector3(0.014, 0.045, 0.001))
			q.cyl("fabric", GAUZE, Vector3(-0.06, 0.034, 0.0), Vector3(-0.06, 0.034, 0.06), 0.02, -1.0, 16)
			q.box("polymer", Color(0.75, 0.78, 0.8), Vector3(0.01, 0.032, 0.02), Vector3(0.05, 0.016, 0.07))
			q.cyl("plastic_gloss", Color(0.8, 0.8, 0.78), Vector3(0.065, 0.026, 0.02), Vector3(0.065, 0.055, 0.02), 0.014, -1.0, 14)
		var pouch := Node3D.new()
		pouch.position = Vector3(0.24, -0.27, -0.5)
		pouch.rotation = Vector3(0.5, -0.3, 0.0)
		h.add_child(pouch)
		q.commit(pouch, "Pouch", 0.0, "care_pouch")
	h.pose(0.0)
	return h


## The middle of turn `i`, from the wrist up the forearm.
func _along(i: float) -> Vector3:
	var elbow := FIST - RealHands._forearm("offer") * RealHands._bent(RealHands.PALM, "offer")
	return elbow + _axis * (-0.17 + 0.022 * i)


## How things stand `u` (0 … 1) of the way through.
func pose(u: float) -> void:
	var drop := 1.0 - smoothstep(0.0, 0.1, u) + smoothstep(0.92, 1.0, u)       # up into view, and away again
	position = Vector3(0, -0.32 * drop, 0.05 * drop)
	if kind == "adrenaline":
		var press := smoothstep(0.2, 0.34, u) - smoothstep(0.8, 0.92, u)
		var spot := _along(2.0)
		_right.position = (spot + Vector3(0.16, 0.24, 0.06)).lerp(spot + Vector3(0.02, 0.145, 0.015), press)
		_right.position.y -= 0.012 * (smoothstep(0.36, 0.4, u) - smoothstep(0.7, 0.8, u))            # the push that fires it
		return
	var w := clampf((u - 0.12) / 0.76, 0.0, 1.0) * TURNS
	for i in _bands.size():
		_bands[i].visible = w > i + 0.55
	var a := w * TAU                               # the roll goes round the arm once a turn
	var b := RealHands._forearm("offer")
	_right.position = _along(clampf(w, 0.0, TURNS - 1.0)) + b * Vector3(cos(a) * 0.105, 0, sin(a) * 0.105)
	_item.scale = Vector3.ONE * lerpf(1.0, 0.72, w / TURNS)                    # the roll gets smaller
