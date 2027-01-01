class_name KvHead
extends RefCounted
## How big somebody's head is, so hats fit (K-32): its reach in 24 directions, every 12 mm from the neck to the top.

const TURNS := 24
const STEP := 0.012
## Where a hat's rim sits, m over the eyes: at the forehead and at the back. Hair above it is under the hat.
const RIM := {"cap": [0.046, 0.000], "woolcap": [0.040, -0.040], "headcloth": [0.042, 0.004], "hardhat": [0.052, 0.012], "strawhat": [0.052, 0.014],
	"rain_hat": [0.034, 0.000], "copper_helmet": [-0.40, -0.40], "copper_helmet_alone": [-0.40, -0.40]}      # nothing of the hair looks out of a helmet

var eyes := 1.65
var top := 1.79
var low := 1.50
var mid := 0.04                           ## z of its axis
var front := 0.13
var back := -0.07
var _reach: Array[PackedFloat32Array] = []


func _init(skin: Mesh = null, eye := Vector3(0.03, 1.65, 0.128), neck := Vector3(0, 1.51, 0.013)) -> void:
	eyes = eye.y
	low = neck.y
	if skin == null:                         # a head nobody has: for hats on a hook
		for k in 26:
			var line := PackedFloat32Array()
			for i in TURNS:
				var a := TAU * i / TURNS
				line.append(Vector2(sin(a) * 0.078, cos(a) * 0.098).length() * (1.0 if k * STEP < 0.17 else sqrt(maxf(1.0 - pow((k * STEP - 0.17) / 0.12, 2.0), 0.02))))
			_reach.append(line)
		return
	var points: PackedVector3Array = skin.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	top = 0.0
	front = -1.0
	back = 1.0
	for v in points:
		if v.y > low and absf(v.x) < 0.115:
			top = maxf(top, v.y)
			if v.y > eyes + 0.03:
				front = maxf(front, v.z)
				back = minf(back, v.z)
	mid = (front + back) * 0.5
	var levels := ceili((top - low) / STEP) + 1
	for k in levels:
		var line := PackedFloat32Array()
		line.resize(TURNS)
		line.fill(0.02)
		_reach.append(line)
	for v in points:                                  # each point counts for the two levels and the few directions next to it
		if v.y < low - STEP or absf(v.x) > 0.115:
			continue
		var p := Vector2(v.x, v.z - mid)
		var far := p.length()
		var a := atan2(p.x, p.y)
		var i := roundi(a / TAU * TURNS)
		for k in range(maxi(floori((v.y - low) / STEP), 0), mini(floori((v.y - low) / STEP) + 2, levels)):
			for j in range(i - 1, i + 2):
				var q := posmod(j, TURNS)
				_reach[k][q] = maxf(_reach[k][q], far * cos(a - TAU * j / TURNS))


## m from the axis to the skin at height y, `a` = 0 at the face, growing to the person's left.
func reach(y: float, a: float) -> float:
	var k := clampf((y - low) / STEP, 0.0, _reach.size() - 1.001)
	var i := fposmod(a / TAU * TURNS, TURNS)
	var i0 := int(i) % TURNS
	var i1 := (i0 + 1) % TURNS
	return lerpf(lerpf(_reach[int(k)][i0], _reach[int(k)][i1], i - int(i)), lerpf(_reach[int(k) + 1][i0], _reach[int(k) + 1][i1], i - int(i)), k - int(k))


## Hair with y + slope·z above `under` is covered: (under, slope).
func line(hat: String) -> Vector2:
	if hat == "hood":                        # hair fits in it, only a knot or a tail at the back doesn't
		return Vector2(-back * 1000.0 + 40.0, -1000.0)
	var r: Array = RIM[hat]
	var slope: float = (r[1] - r[0]) / (front - back)
	return Vector2(eyes + r[0] + slope * front, slope)


## Height of the rim in this direction.
func rim(hat: String, a: float) -> float:
	var l := line(hat)
	return l.x - l.y * (mid + cos(a) * (front - mid))


func at(y: float, a: float, r: float) -> Vector3:
	return Vector3(sin(a) * r, y, mid + cos(a) * r)
