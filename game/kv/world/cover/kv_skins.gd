class_name KvSkins
extends RefCounted
## What a bullet really meets (K-33). Bodies touch plain blocks, but a house has shutters, frames and boards in front of them.
## This asks the drawn shape itself: where, which way it looks, what it is made of, and which way its grain runs.
##   skins.load_shapes()                     # while the game loads: copies the shapes back from the graphics chip, never later
##   skins.look_from(eye)                    # each picture: the nearest houses are got ready beside the game, far ones forgotten
##   skins.finish()                          # before it goes
##   skins.along(from, way, far) → [{at, normal, kind, grain, colour}, …] from near to far, only the sides that look at you

const WOOD := "wood"
const TIN := "tin"
const BRICK := "brick"
const PLASTER := "plaster"
const GLASS := "glass"
const CLOTH := "cloth"
const STONE := "stone"
## surface → what it is
const OF := {
	"coats": PLASTER, "lime_wash": PLASTER, "blue_over_green": PLASTER, "damp_stained": PLASTER, "broken_edge": PLASTER, "patched_cement": PLASTER, "brick": BRICK, "painted_brick": BRICK,
	"boards": WOOD, "teak_door": WOOD, "beam_adze": WOOD, "burnt_timber": WOOD, "shutter_slats": WOOD,
	"tin": TIN, "rusted_tin": TIN, "painted_steel": TIN, "cast_iron": TIN, "brass": TIN, "enamel": TIN, "gun_steel": TIN,
	"tarpaulin": CLOTH, "cotton": CLOTH, "jute": CLOTH, "slab": STONE, "kerb": STONE, "grindstone": STONE, "granite_sett": STONE, "patched_concrete": STONE, "bakelite": "glazed"}
## The middle colour of each picture. (The corners of these surfaces carry dirt and wear, not a colour.)
const HUES := {"lime_wash": Color(0.75, 0.72, 0.66), "blue_over_green": Color(0.29, 0.47, 0.54), "damp_stained": Color(0.62, 0.56, 0.45), "broken_edge": Color(0.57, 0.44, 0.36), "patched_cement": Color(0.51, 0.49, 0.46), "brick": Color(0.54, 0.39, 0.32), "painted_brick": Color(0.62, 0.55, 0.41), "boards": Color(0.40, 0.31, 0.23), "teak_door": Color(0.41, 0.29, 0.20), "beam_adze": Color(0.33, 0.24, 0.17), "burnt_timber": Color(0.17, 0.15, 0.15), "shutter_slats": Color(0.42, 0.45, 0.46), "tin": Color(0.56, 0.58, 0.58), "rusted_tin": Color(0.42, 0.30, 0.23), "painted_steel": Color(0.30, 0.38, 0.33), "cast_iron": Color(0.21, 0.20, 0.18), "brass": Color(0.62, 0.49, 0.27), "enamel": Color(0.82, 0.81, 0.77), "gun_steel": Color(0.23, 0.24, 0.26), "tarpaulin": Color(0.25, 0.32, 0.30), "cotton": Color(0.74, 0.72, 0.66), "jute": Color(0.55, 0.45, 0.31), "slab": Color(0.37, 0.36, 0.34), "kerb": Color(0.31, 0.29, 0.25), "grindstone": Color(0.46, 0.42, 0.35), "granite_sett": Color(0.41, 0.39, 0.38), "patched_concrete": Color(0.47, 0.46, 0.44)}
## The kinds of KvThings, by number.
const THINGS := ["", WOOD, CLOTH, WOOD, TIN, "glazed", "", CLOTH, TIN, CLOTH, "", TIN]
const NEAR := 14.0                       ## m from your eye to a house whose shape is kept ready
const KEPT := 5

class Part:
	var mesh: ArrayMesh
	var arrays := []                     ## of each surface: only what we ask for
	var ends := PackedInt32Array()       ## the first triangle after each surface
	var names := PackedStringArray()

	func _init(m: ArrayMesh) -> void:
		mesh = m
		var sum := 0
		for i in m.get_surface_count():
			var a := m.surface_get_arrays(i)
			for k in a.size():
				if not k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_INDEX, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
					a[k] = null
			arrays.append(a)
			names.append(m.surface_get_name(i))
			sum += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			ends.append(sum)

	func tree() -> TriangleMesh:
		var faces := PackedVector3Array()
		faces.resize(ends[ends.size() - 1] * 3)
		var n := 0
		for a: Array in arrays:
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for k: int in a[Mesh.ARRAY_INDEX]:
				faces[n] = v[k]
				n += 1
		var out := TriangleMesh.new()
		out.create_from_faces(faces)
		return out

var lane: KvLane
var ready_ := {}                         ## house → {part name → TriangleMesh}
var _parts := {}                         ## house → {part name → Part}
var _of_block: KvLaneDress
var _thread: Thread                      ## its own: the shared ones are busy with shaders for the first minute of a night
var _doing := []                         ## house, part name, its tree when done


func _init(l: KvLane) -> void:
	lane = l
	_of_block = KvLaneDress.new(l)


## Walls and what is fixed to them. Furniture is asked from its plain blocks.
static func parts_of(h: KvHouse) -> Array:
	var weak := KvHouse.level == "weak"
	return h.parts.keys().filter(func(n: String) -> bool:
		var k := n.get_slice("_", 0).get_slice("~", 0)
		return k == ("plain" if weak else "house") or k == "outside")


func load_shapes() -> void:
	for id: String in lane.houses:
		_shapes(id)


func _shapes(id: String) -> Dictionary:
	if not _parts.has(id):
		var out := {}
		var h: KvHouse = lane.houses[id]
		for n: String in parts_of(h):
			out[n] = Part.new(h.parts[n].mesh)
		_parts[id] = out
	return _parts[id]


func look_from(eye: Vector3) -> void:
	if _thread:
		if _thread.is_alive():
			return
		finish()
	var by := []
	for id: String in _parts:
		var h: KvHouse = lane.houses[id]
		var out := h.away(h.transform.affine_inverse() * eye)
		if out < NEAR:
			by.append([out, id])
	by.sort()
	by = by.slice(0, KEPT)
	for id: String in ready_.keys():
		if ready_.size() > KEPT and by.all(func(b: Array) -> bool: return b[1] != id):
			ready_.erase(id)
	for b: Array in by:
		for n: String in _parts[b[1]]:
			if not (ready_.get(b[1], {}) as Dictionary).has(n):
				_doing = [b[1], n, null]
				_thread = Thread.new()
				_thread.start(_build.bind(_doing, _parts[b[1]][n]), Thread.PRIORITY_LOW)
				return


static func _build(into: Array, p: Part) -> void:
	into[2] = p.tree()


## Takes over what was got ready beside the game.
func finish() -> void:
	if _thread:
		_thread.wait_to_finish()
		_thread = null
		(ready_.get_or_add(_doing[0], {}) as Dictionary)[_doing[1]] = _doing[2]


## For tests and films: this house is ready at once.
func all_of(id: String) -> void:
	finish()
	var have: Dictionary = ready_.get_or_add(id, {})
	var shapes := _shapes(id)
	for n: String in shapes:
		if not have.has(n):
			have[n] = (shapes[n] as Part).tree()


func along(from: Vector3, way: Vector3, far: float) -> Array:
	var out := []
	for id: String in ready_:
		var h: KvHouse = lane.houses[id]
		var back := h.transform.affine_inverse()
		var s: Dictionary = h.told.size
		var a := back * from
		var d := back.basis * way
		if AABB(Vector3(-1.5, -2, -s.deep - 1.5), Vector3(s.wide + 3.0, s.storeys * s.storey + 5.0, s.deep + 3.0)).intersects_segment(a, a + d * far) == null:
			continue
		for n: String in ready_[id]:
			var p: Part = _parts[id][n]
			var tree: TriangleMesh = ready_[id][n]
			var start := 0.0
			for i in 6:                                              # through one thin thing after the other
				var hit := tree.intersect_ray(a + d * start, d)
				if hit.is_empty():
					break
				var at := (hit.position as Vector3 - a).dot(d)
				if at > far:
					break
				start = at + 0.012
				var m := _made_of(p, hit.face_index, h)
				if m.kind == "":
					continue
				if (m.normal as Vector3).dot(d) > 0.0:                # the back of something: a bullet comes out there
					continue
				out.append({"at": h.transform * (hit.position as Vector3), "normal": h.basis * m.normal, "kind": m.kind, "grain": h.basis * m.grain, "colour": m.colour, "far": at, "house": id})
	out.sort_custom(func(q: Dictionary, r: Dictionary) -> bool: return q.far < r.far)
	return out


func has_near(at: Vector3) -> bool:
	return ready_.keys().any(func(id: String) -> bool: return (lane.houses[id] as KvHouse).away((lane.houses[id] as KvHouse).transform.affine_inverse() * at) < 1.6)


## Is there a drawn surface at this place, or something in front of it that hides it anyway?
func there(at: Vector3, normal: Vector3) -> bool:
	for id: String in ready_:
		var h: KvHouse = lane.houses[id]
		var back := h.transform.affine_inverse()
		if h.away(back * at) > 1.6:
			continue
		for n: String in ready_[id]:
			var hit: Dictionary = (ready_[id][n] as TriangleMesh).intersect_ray(back * (at + normal * 0.25), back.basis * -normal)
			if not hit.is_empty() and (h.transform * (hit.position as Vector3) - at).dot(normal) > -0.022:
				return true
	return false


func _made_of(p: Part, face: int, h: KvHouse) -> Dictionary:
	var s := 0
	while s < p.ends.size() - 1 and face >= p.ends[s]:
		s += 1
	var a: Array = p.arrays[s]
	var first := (face - (p.ends[s - 1] if s > 0 else 0)) * 3
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var i := Vector3i(ix[first], ix[first + 1], ix[first + 2])
	var e := v[i.y] - v[i.x]
	var f := v[i.z] - v[i.x]
	var normal := f.cross(e).normalized()
	var name_ := p.names[s]
	var colour := Color(0.5, 0.47, 0.42)
	if HUES.has(name_):
		colour = HUES[name_]
	elif a[Mesh.ARRAY_COLOR] != null:
		colour = (a[Mesh.ARRAY_COLOR] as PackedColorArray)[i.x]
	if name_ == "coats" and h.walls:                                 # the corner names a list of coats: the newest one is what you see
		var coat: Variant = h.walls.get_shader_parameter("coats")
		var from := clampi(int((colour.a * 255.0 + 1.5) / 32.0), 0, 7) * 5
		if coat and from < coat.size():
			colour = Color(coat[from].x, coat[from].y, coat[from].z)
	var kind := ""
	if name_ == "things":
		var k := int((a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[i.x].x + 0.5)
		kind = THINGS[k] if k < THINGS.size() else ""
	elif name_ == "sheet":
		var k := int((a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[i.x].x + 0.5)
		name_ = KvHouseSheet.LAYERS[k] if k < KvHouseSheet.LAYERS.size() else "slab" if k == 16 else ""
		kind = OF.get(name_, "")
		if kind != PLASTER and HUES.has(name_):                      # its tint lies over the picture
			colour = HUES[name_] * colour
	elif name_ != "wear":
		kind = OF.get(name_, STONE)
	# the way U grows on this triangle
	var u := uv[i.y] - uv[i.x]
	var w := uv[i.z] - uv[i.x]
	var det := u.x * w.y - u.y * w.x
	var grain := Vector3.UP.cross(normal)
	if absf(det) > 1e-9:
		grain = (e * w.y - f * u.y) / det
		if KvSurfaces.LIST.get(name_, {}).get("turned", false):
			grain = (f * u.x - e * w.x) / det
	return {"kind": kind, "normal": normal, "grain": grain, "colour": colour}


## What the plain block is made of that a bullet hit: for what no house draws, and for houses far away.
func of_body(body: Object, shape: int) -> Dictionary:
	if body == null:
		return {"kind": STONE, "colour": Color(0.5, 0.48, 0.45)}
	if body.has_meta("blocks"):
		var list: Array = body.get_meta("blocks")
		if shape < list.size():
			var s := _of_block.of(list[shape])
			var c: Color = s[1]
			return {"kind": OF.get(s[0], STONE), "colour": (HUES.get(s[0], Color(0.55, 0.50, 0.44)) as Color) * c}
	if body.has_meta("skins"):                                   # KvLandCover: 0 stone (salt is as white inside), 1 cloth, 2 wood
		return [{"kind": STONE, "colour": Color(0.74, 0.74, 0.72)}, {"kind": CLOTH, "colour": Color(0.50, 0.42, 0.28)}, {"kind": WOOD, "colour": Color(0.40, 0.31, 0.22)}][body.get_meta("skins")[shape]]
	if body is AnimatableBody3D or body.get_parent() is KvCrates:
		return {"kind": WOOD, "colour": Color(0.42, 0.30, 0.20), "crate": body.get_parent() is KvCrates}
	return {"kind": STONE, "colour": Color(0.5, 0.48, 0.45)}
