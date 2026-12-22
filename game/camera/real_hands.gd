class_name RealHands
extends Node3D
## First-person arms from the player's own body (D-1607): the same photo-skinned hands and the same jacket, tee, hoodie or
## kurta everyone else sees on them, with the fingers closed round the gun. Cut once from the MatchPerson meshes (hands
## and arms only), with the grip and the wrist's bend worked into the vertices, so they cost two plain draws a hand and
## no skeleton. Used wherever the realistic people are; ViewHands' gloves stay for the Low tier.

## How each hand holds (gun frame): `fingers` the way the hand points, `thumb` the way the thumb side faces, `elbow` the way
## back up the forearm, `grip` 0 open … 1 closed. The wrist bends by whatever lies between the hand and the forearm.
const HOLD := {
	"trigger": {"side": "r", "shape": "trigger_r", "grip": 0.85, "fingers": Vector3(0.03, -0.1, -1), "thumb": Vector3(0, 1, -0.2), "elbow": Vector3(0.2, -0.24, 0.42)},
	"under": {"grip": 0.55, "fingers": Vector3(0.62, 0.6, -0.4), "thumb": Vector3(-0.1, 0.12, -1), "elbow": Vector3(-0.3, -0.34, 0.3)},
	"mag": {"grip": 0.35, "fingers": Vector3(0.45, 0.2, -1), "thumb": Vector3(-0.15, 1, 0.1), "elbow": Vector3(-0.32, -0.36, 0.3)},
	"offer": {"grip": 0.9, "fingers": Vector3(0.9, 0.2, -0.4), "thumb": Vector3(-0.1, 0.8, 0.5), "elbow": Vector3(-0.86, -0.36, 0.3)},
	"roll": {"side": "r", "grip": 0.55, "fingers": Vector3(-0.6, 0.05, -0.8), "thumb": Vector3(-0.25, 1, 0.1), "elbow": Vector3(0.75, -0.5, 0.2)},
	"ledge_l": {"grip": 0.12, "fingers": Vector3(0.25, 0.05, -1), "thumb": Vector3(1, 0, 0.1), "elbow": Vector3(-0.3, -0.5, 0.5)},
	"ledge_r": {"side": "r", "grip": 0.12, "fingers": Vector3(-0.25, 0.05, -1), "thumb": Vector3(-1, 0, 0.1), "elbow": Vector3(0.3, -0.5, 0.5)},
	"rung_l": {"grip": 0.9, "fingers": Vector3(0, 0.75, -0.65), "thumb": Vector3(1, 0, 0), "elbow": Vector3(-0.25, -0.7, 0.5)},
	"rung_r": {"side": "r", "grip": 0.9, "fingers": Vector3(0, 0.75, -0.65), "thumb": Vector3(-1, 0, 0), "elbow": Vector3(0.25, -0.7, 0.5)},
	"throw": {"grip": 0.35, "fingers": Vector3(0.15, 0.5, -1), "thumb": Vector3(1, 0.3, 0), "elbow": Vector3(-0.25, -0.55, 0.55)},
	"wrap": {"grip": 0.1, "fingers": Vector3(0.3, -0.12, -1), "thumb": Vector3(0, 1, -0.25), "elbow": Vector3(-0.3, -0.26, 0.36)},
}
## The support hand's other hold: round a magazine while reloading (D-1609).
const HOLD_MAG := "mag"
const LOWER := {"breaker": 0.022}          ## guns whose fore-end hangs lower than its hold point
const WRIST_Y := 0.965                    ## the wrist's height in the rest pose; the elbow is at 1.18
const PALM := Vector3(0.039, -0.315, 0.0)  ## from the elbow to the middle of the closed fist (x toward the palm)

var support: Node3D                       ## the left arm on the fore-end (or round the pistol's grip)
var support_at := Vector3.ZERO
var thrower: Node3D                       ## and throwing a grenade (D-1612)
var loader: Node3D                        ## the same arm holding a magazine; shown instead while it does

static var _cut := {}


## The hands for `gun_id`, in the gun's own frame, dressed like `person`.
static func build(gun_id: String, person: StandInHuman) -> RealHands:
	var h := RealHands.new()
	h.name = "Hands"
	var spec: Dictionary = GunLook.HOLDS.get(gun_id, GunLook.HOLDS.kestrel_ar)
	var grip := GunLook.P(spec.grip[0], spec.grip[1])
	var fore := GunLook.P(spec.fore[0], spec.fore[1])
	# the trigger hand: the grip's axis (leaning back at the bottom) runs up through the fist, the elbow low and right
	h._arm(person, "r", "trigger", grip + GunLook.P(0.004, -0.002))
	if ViewHands.PISTOLS.has(gun_id):
		h.support = h._arm(person, "l", "wrap", grip + GunLook.P(0.016, -0.02, -0.006))
	else:
		h.support = h._arm(person, "l", "under", fore + GunLook.P(0.0, 0.024 - float(LOWER.get(gun_id, 0.0))))
	h.support_at = h.support.position
	h.loader = h._arm(person, "l", HOLD_MAG, Vector3.ZERO)
	h.loader.visible = false
	h.thrower = h._arm(person, "l", "throw", Vector3.ZERO)
	h.thrower.visible = false
	return h


## Cuts every hold for `person` ahead of time (while a match loads), so the first aim or gun swap doesn't stutter.
static func warm(person: StandInHuman) -> void:
	var who := person.body if person.body in ["male", "female"] else "male"
	var top := person.top_cut if person.top_cut in BodyLoft.CUTS else "jacket"
	for how: String in HOLD:
		for part: String in ["skin_", "cloth_"]:
			_piece(who, part + top, HOLD[how].get("side", "l"), how)


## One arm: the middle of the fist at `at`.
func _arm(person: StandInHuman, side: String, how: String, at: Vector3) -> Node3D:
	var b := _forearm(how)
	var arm := Node3D.new()
	arm.name = "Arm_%s_%s" % [side, how]
	arm.position = at
	add_child(arm)
	var who := person.body if person.body in ["male", "female"] else "male"
	var top := person.top_cut if person.top_cut in BodyLoft.CUTS else "jacket"
	var fist := _bent(Vector3(-PALM.x if side == "r" else PALM.x, PALM.y, 0.0), how)
	for part: String in ["skin_", "cloth_"]:
		var mesh := _piece(who, part + top, side, how)
		if mesh == null:
			continue
		var m := MeshInstance3D.new()
		m.name = "%s%s" % [part, side]
		m.mesh = mesh
		m.material_override = MatchPerson.material(part, person)
		m.transform = Transform3D(b, -(b * fist))
		arm.add_child(m)
	return arm


## The hand's own frame in the gun's: at rest the fingers point down (−y) and the thumb side faces −z.
static func _hand(how: String) -> Basis:
	var y := -(HOLD[how].fingers as Vector3).normalized()
	var thumb: Vector3 = HOLD[how].thumb
	var z := -(thumb - y * thumb.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


## The forearm's frame: the hand's, swung the shortest way so that it runs back to the elbow.
static func _forearm(how: String) -> Basis:
	var b := _hand(how)
	return Basis(Quaternion(b.y, (HOLD[how].elbow as Vector3).normalized())) * b


## How far the hand is turned against the forearm at height `y` (elbow space): all the way past the wrist, the skin just
## above it part of the way.
static func _wrist(how: String, y: float) -> Basis:
	var k := 1.0 - smoothstep(-0.035, 0.04, y - (WRIST_Y - 1.18))
	if k <= 0.0:
		return Basis()
	var full := (_forearm(how).inverse() * _hand(how)).get_rotation_quaternion()
	return Basis(Quaternion.IDENTITY.slerp(full, k))


static func _bent(p: Vector3, how: String) -> Vector3:
	var wrist := Vector3(0, WRIST_Y - 1.18, 0)
	if p.y > 0.0:                                # the upper arm drawn out, so its cut end never comes into view
		p.y *= 2.2
	return wrist + _wrist(how, p.y) * (p - wrist)


## How much of vertex `i` moves with the binds in `which`.
static func _on(a: Array, i: int, which: PackedInt32Array) -> float:
	var per: int = (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var sum := 0.0
	for j in per:
		if a[Mesh.ARRAY_BONES][i * per + j] in which:
			sum += a[Mesh.ARRAY_WEIGHTS][i * per + j]
	return sum


## The hand and arm cut out of a body part, in the elbow's space, posed. null when the part has nothing there.
static func _piece(who: String, part: String, side: String, how: String) -> ArrayMesh:
	var key := "%s:%s:%s:%s" % [who, part, side, how]
	if _cut.has(key):
		return _cut[key]
	_cut[key] = null
	var src := MatchPerson.part(who, part)
	if src == null:
		return null
	var a := src.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var col := a[Mesh.ARRAY_COLOR] as PackedColorArray if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var gi := (src as ArrayMesh).get_blend_shape_count()
	var fist := -1
	for i in gi:
		if src.get_blend_shape_name(i) == HOLD[how].get("shape", "grip_" + side):
			fist = i
	var bv := PackedVector3Array()
	var bn := PackedVector3Array()
	if fist >= RenderingServer.mesh_get_blend_shape_count(src.get_rid()):
		fist = -1                                  # without a renderer there are no shapes (asking is an error): an open hand
	if fist >= 0:
		var shapes: Array = (src as ArrayMesh).surface_get_blend_shape_arrays(0)
		bv = shapes[fist][Mesh.ARRAY_VERTEX]
		bn = shapes[fist][Mesh.ARRAY_NORMAL]
	var rel := (src as ArrayMesh).blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
	var o: Dictionary = HOLD[how]
	var g: float = o.grip
	var s := 1.0 if side == "r" else -1.0
	var elbow := Vector3(0.2 * s, 1.18, 0)
	var arm := MatchPerson.binds(who, ["elbow_" + side, "shoulder_" + side])
	var keep := {}
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "c": PackedColorArray()}
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		var inside := true
		for c in 3:
			# the arm: from the fingertips to above the elbow, and nothing of the body beside it
			if v[idx[t + c]].y > 1.4 or _on(a, idx[t + c], arm) < 0.6:
				inside = false
				break
		if not inside:
			continue
		for c in 3:
			var i := idx[t + c]
			if not keep.has(i):
				keep[i] = st.v.size()
				var p := v[i]
				var m := n[i]
				if fist >= 0:
					p = p.lerp(bv[i], g) if not rel else p + bv[i] * g
					m = (m.lerp(bn[i], g) if not rel else m + bn[i] * g).normalized()
				p -= elbow
				st.v.append(_bent(p, how))
				st.n.append(_wrist(how, p.y) * m)
				st.uv.append(uv[i])
				if not col.is_empty():
					st.c.append(col[i])
			out.append(keep[i])
	if out.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = st.v
	arr[Mesh.ARRAY_NORMAL] = st.n
	arr[Mesh.ARRAY_TEX_UV] = st.uv
	if not col.is_empty():
		arr[Mesh.ARRAY_COLOR] = st.c
	arr[Mesh.ARRAY_INDEX] = out
	var sf := SurfaceTool.new()
	sf.create_from_arrays(arr)
	sf.generate_tangents()
	_cut[key] = sf.commit()
	return _cut[key]
