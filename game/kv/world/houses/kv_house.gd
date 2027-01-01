class_name KvHouse
extends Node3D
## A house from the house maker (tools/kv/house, K-06): reads the glTF and the marks, and puts our surfaces on it.
##   var house := KvHouse.read("user://houses/N4")      # N4.glb and N4.json
##   house.stand([street block])                         # what bodies and feet touch: true treads, and KvRamps over them
## Seen from the street x runs to the right, -Z into the house, and y = 0 is the ground floor.

## Surfaces that chapter 48 has but K-05 didn't make yet: a similar one stands in, with a tint. K-08 takes these out.
const STAND_IN := {"drum_blue": ["enamel", Color(0.1, 0.27, 0.6)]}

var marks: KvMarks
var told := {}                           ## the JSON beside the shape: size, walk, blocks, marks
var triangles := 0
var walls: ShaderMaterial               ## painted walls: every house has its own colours
var parts := {}                          ## house, wear, outside, far, and for each floor plain_0, middle_0, furniture_0, small_0 … A phone draws only some
var hides: OccluderInstance3D            ## what lies behind this block isn't drawn
var _holed := {}                         ## its own copies of materials, once it has a hole: material → copy
static var _made := {}


static func read(path: String) -> KvHouse:
	var packed := FileAccess.file_exists(path + "/house.json")
	var scene := _packed(path) if packed else _gltf(path + ".glb")
	if scene == null:
		return null
	var h := KvHouse.new()
	h.name = path.get_file()
	h.add_child(scene)
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		h.parts[String(m.name)] = m
		for i in m.mesh.get_surface_count():
			var n: String = (m.mesh as ArrayMesh).surface_get_name(i) if packed else m.mesh.surface_get_material(i).resource_name
			if n == "coats":
				if h.walls == null:                    # one paint for all its pieces
					h.walls = _coats()
				m.set_surface_override_material(i, h.walls)
			elif n == "things":
				m.set_surface_override_material(i, KvThings.material())
				m.set_instance_shader_parameter("dust", 0.35)
			elif n == "wear":
				m.set_surface_override_material(i, _wear())
			elif n == "sheet":
				m.set_surface_override_material(i, KvHouseSheet.material())
			else:
				m.set_surface_override_material(i, surface(n))
			if not _simpler(String(m.name)):
				h.triangles += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	h.told = JSON.parse_string(FileAccess.get_file_as_string(path + ("/house.json" if packed else ".json")))
	h._paint()
	h._hide_behind()
	h.look_from(Vector3(0, 1.6, 0))
	h.marks = KvMarks.from_json(h.told.marks)
	return h


static func _gltf(path: String) -> Node:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	return doc.generate_scene(state) if doc.append_from_file(path, state) == OK else null


## Pieces as tests/tools/kv_house_pack.gd wrote them.
static func _packed(path: String) -> Node:
	var out := Node3D.new()
	var got := KvPressedMesh.all(Array(ResourceLoader.list_directory(path)).filter(func(f: String) -> bool: return f.ends_with(".res")).map(func(f: String) -> String: return path + "/" + f))
	for f: String in got:
		var m := MeshInstance3D.new()
		m.name = f.get_file().get_basename()
		m.mesh = got[f]
		out.add_child(m)
		if m.mesh is KvPressedMesh:
			for side: String in (m.mesh as KvPressedMesh).sides:
				var s := MeshInstance3D.new()
				s.name = "%s_%s" % [m.name, side]
				s.mesh = (m.mesh as KvPressedMesh).sides[side]
				out.add_child(s)
	return out


static func _simpler(n: String) -> bool:
	return n == "far" or n.begins_with("plain_") or n.begins_with("middle") or n.begins_with("near")       # near: the port quarter's (K-37)


## Which versions a phone draws, from near to far: chapter 46's three, and for weak phones a plainer one beside you.
const VERSIONS := {"weak": ["plain", "middle", "far"], "middle": ["house", "middle", "far"], "strong": ["house", "plain", "far"]}
const ENDS := [8.0, 45.0]               ## metres to the house at which the next version is there alone
const DEEP := 1.5                       ## m behind the front: what stands deeper one hardly ever sees from the street (kv_house_deep.tscn)
const FADE := 1.5                       ## it comes dot by dot over so many metres of walking, never by itself

const THINGS := {"weak": [2.0, 4.0, false, 0.1], "middle": [8.0, 16.0, true, 0.5], "strong": [20.0, 45.0, true, 1.0]}      ## metres for small things, for furniture; first floor from the street; how soon they get thinner

static var level := "middle"
var finest := false                     ## near this house its best version, also on a weak phone (KvRoom, in the past)

var _is := 0                            ## the version that stands there now, and how much of the next one
var _next := 0.0


## Draws only what somebody at `eye` (in the house's own metres) can see: one version of the house, or two while one goes; the
## things of their floor, and small ones only within `small` metres (-1: as far as this phone can). From the street you see into the ground floor and the first floor.
## `aim`: where a weapon points, or nothing. A house in the aim never changes: it waits until you look elsewhere.
func look_from(eye: Vector3, small := -1.0, aim := Vector3.ZERO) -> void:
	var s: Dictionary = told.size
	var out := away(eye)
	var on := clampi(floori((eye.y + 0.2) / s.storey), 0, int(s.storeys) - 1)
	if aim == Vector3.ZERO or not _in_aim(eye, aim):
		_is = 0
		_next = 0.0
		for k in ENDS.size():
			_next = clampf((out - ENDS[k] + FADE) / FADE, 0.0, 1.0)
			if _next < 1.0:
				break
			_is = k + 1
			_next = 0.0
	var names: Array = VERSIONS["middle" if finest else level]
	var rule: Array = THINGS[level]
	if small < 0.0:
		small = rule[0]
	var behind := _seen_from(eye).y > 0
	for n: String in parts:
		var part: MeshInstance3D = parts[n]
		var fl := n.get_slice("_", 1).to_int() if "_" in n else -1
		var kind := KvHouse.kind_of(n)
		if kind in ["house", "plain", "middle", "far"]:
			var k := names.find(kind)
			var there := k == _is
			var comes := k == _is + 1 and _next > 0.0
			if names[_is] == "plain" and _is == 0 and out > 0.0:       # two floors away from your eyes the middle version is enough
				var near := absi(fl - on) <= 1
				there = near if kind == "plain" else kind == "middle" and not near
				comes = comes and near
			part.visible = (there or comes) and (behind or not n.ends_with("_back"))
			if kind != "house":
				_fade(part, _next if comes and not there else 1.0)
		elif fl >= 0:
			var seen: bool = fl == on if out == 0.0 else (fl == on or fl <= 1 and rule[2]) and out < rule[1]
			var until: float = rule[1] if kind == "furniture" else small
			part.visible = seen and out < until
			_fade(part, clampf((until - out) / minf(FADE, until * 0.4), 0.0, 1.0))
			part.lod_bias = rule[3]
			if _shaded:                                    # no lamp of this house throws shadows before one is inside
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if out == 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if parts.has("wear"):
		(parts.wear as Node3D).visible = out < (14.0 if level == "weak" else 25.0)
	if parts.has("outside"):
		(parts.outside as Node3D).visible = out < ENDS[1]
		_fade(parts.outside, clampf((ENDS[1] - out) / FADE, 0.0, 1.0))
		(parts.outside as MeshInstance3D).lod_bias = maxf(rule[3], 0.5)
	hides.visible = out > 0.3


## The name of a piece without its number and its side: "near~1_back" → "near".
static func kind_of(n: String) -> String:
	return n.get_slice("_", 0).get_slice("~", 0)


## The name in KvSeen's table of the things in this piece: those of one storey, near the front or deep in the house (kv_house_deep.tscn).
static func things_of(id: String, n: String) -> String:
	return "%s %s %d" % ["deep" if n.ends_with("_deep") else "in", id, n.get_slice("_", 1).to_int()]


## x: can somebody at `eye` see what only the front shows, y: what only the back shows (kv_house_sides.tscn cut the pieces)?
func _seen_from(eye: Vector3) -> Vector2i:
	var s: Dictionary = told.size
	if s.has("open") or away(eye) == 0.0 or eye.y > s.storeys * s.storey - 0.5:
		return Vector2i.ONE
	var beside: float = s.next[0 if eye.x < 0.0 else 1] if eye.x < 0.0 or eye.x > s.wide else 1.0
	if beside == 0.0:                                     # past an open side one sees what stands out on the other
		return Vector2i.ONE
	return Vector2i(int(eye.z > -s.deep), int(eye.z < 0.05))


## Leaves out the things in those storeys that somebody outside can't see through any door or window: `spot` of KvSeen, `id` of this house.
func leave_rooms(spot: int, id: String) -> void:
	if spot < 0:
		return
	if _things.is_empty():
		for n: String in parts:
			if kind_of(n) in ["furniture", "small"]:
				_things.append([parts[n], KvSeen.number(KvHouse.things_of(id, n))])
	for t: Array in _things:
		if t[0].visible and not KvSeen.is_in(spot, t[1]):
			t[0].visible = false


## Leaves out the pieces of the side one can't see. Call it after the others were chosen.
func leave_out(eye: Vector3) -> void:
	var seen := _seen_from(eye)
	for n: String in parts:
		if seen.x == 0 and n.ends_with("_front") or seen.y == 0 and n.ends_with("_back"):
			(parts[n] as MeshInstance3D).visible = false


## The spaces of its storeys: [name in KvSeen's table, where], near the front and deep in the house.
func spaces(id: String) -> Array:
	var s: Dictionary = told.size
	var out := []
	for k in int(s.storeys):
		for q: Array in [["near", -DEEP, 0.0], ["deep", -s.deep, -DEEP]]:
			out.append(["%s %s %d" % [q[0] + " space", id, k], transform * AABB(Vector3(0, k * s.storey, q[1]), Vector3(s.wide, s.storey, q[2] - q[1]))])
	return out


## Where it stands: (x, z).
func ground() -> Rect2:
	var a := transform * Vector3.ZERO
	var b := transform * Vector3(told.size.wide, 0, -told.size.deep)
	return Rect2(Vector2(a.x, a.z), Vector2(b.x - a.x, b.z - a.z)).abs()


## Metres from `eye` to the house's walls, 0 inside.
func away(eye: Vector3) -> float:
	var s: Dictionary = told.size
	return Vector2(maxf(maxf(-eye.x, eye.x - s.wide), 0.0), maxf(maxf(eye.z, -s.deep - eye.z), 0.0)).length()


func _in_aim(eye: Vector3, aim: Vector3) -> bool:
	var s: Dictionary = told.size
	var box := AABB(Vector3(-1, -1, -s.deep - 1), Vector3(s.wide + 2, s.storeys * s.storey + 4, s.deep + 2))
	return box.intersects_ray(eye, aim) != null


var _shaded := false
var _things := []                       ## [what stands in a storey, its number in KvSeen's table]


## Something plainer throws the shadows of its walls and roof from now on (KvPortShade).
func throw_no_shadow() -> void:
	_shaded = true
	for n: String in parts:
		if KvHouse.kind_of(n) in ["house", "outside", "wear"] or _simpler(n):
			(parts[n] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fade(m: MeshInstance3D, share: float) -> void:
	var fades := share < 1.0
	if m.get_meta("fades", false) != fades:
		m.set_meta("fades", fades)
		if _simpler(String(m.name)) and not _shaded:    # while it comes, only the finer version throws shadows
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if fades else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		m.set_surface_override_material(0, _own(KvHouseSheet.material(fades) if _simpler(String(m.name)) else KvThings.material(false, fades)))
	if fades:
		m.set_instance_shader_parameter("share", share)


## Prepares a hole (K-29) while the game loads: this house gets its own copies of its materials, so other houses pay nothing
## for it. `use_hole()` draws with them, a while before `open_hole()`, which then costs nothing. `box`: in metres of the house. `up`: the axis rows follow each
## other on, `along`: the axis a row runs on. `rows`: [from, to] on `along` for each row of `row` metres, in metres of the house.
## `lean`: for a sloping roof, what is added to the height for each metre.
func cut(box: AABB, up: Vector3, along: Vector3, row: float, rows: Array, lean := Vector3.ZERO) -> void:
	var a := transform * box.position
	var b := transform * box.end
	var lo := a.min(b)
	var hi := a.max(b)
	var out := PackedVector2Array()
	out.resize(40)
	for i in 40:
		var r: Array = rows[mini(i, rows.size() - 1)]
		var p := (transform * (along * float(r[0]))).dot(along)
		var q := (transform * (along * float(r[1]))).dot(along)
		out[i] = Vector2(minf(p, q), maxf(p, q))
	if (basis * up).dot(up) < 0.0:                       # a south house stands turned round
		var turned := PackedVector2Array()
		turned.resize(40)
		for i in rows.size():
			turned[i] = out[rows.size() - 1 - i]
		out = turned
	_hole = {"hole_lo": lo, "hole_hi": hi, "hole_up": up, "hole_along": along, "hole_row": row, "hole_rows": out, "hole_open": 0.0}
	var l := basis * lean
	_hole.hole_lean = Vector4(l.x, l.y, l.z, -l.dot(position))
	for m: MeshInstance3D in parts.values():
		for i in m.get_surface_override_material_count():
			_copy(m.get_surface_override_material(i))
	for fades: bool in [false, true]:
		_copy(KvHouseSheet.material(fades))
		_copy(KvThings.material(false, fades))


## From now on it is drawn with its copies.
func use_hole() -> void:
	_uses_hole = true
	for m: MeshInstance3D in parts.values():
		for i in m.get_surface_override_material_count():
			m.set_surface_override_material(i, _own(m.get_surface_override_material(i)))


func open_hole(open := true) -> void:
	if not _uses_hole:
		use_hole()
	_hole.hole_open = 1.0 if open else 0.0
	for m: ShaderMaterial in _holed.values():
		m.set_shader_parameter("hole_open", _hole.hole_open)


var _hole := {}
var _uses_hole := false


func _own(m: ShaderMaterial) -> ShaderMaterial:
	return m if not _uses_hole or m == null or _holed.values().has(m) else _copy(m)


func _copy(m: ShaderMaterial) -> ShaderMaterial:
	if not _holed.has(m):
		var c: ShaderMaterial = m.duplicate()
		c.shader = KvShaders.with(m.shader, KvShaders.HOLE)
		for k: String in _hole:
			c.set_shader_parameter(k, _hole[k])
		KvFog.join(c)
		_all_walls.append(weakref(c))                  # so it gets wet with the others
		_holed[m] = c
	return _holed[m]


## The hiding block (chapter 46): the middle of the house, well inside its walls, so what you see through a window stays there.
func _hide_behind() -> void:
	var s: Dictionary = told.size
	var top: float = s.storeys * s.storey - 0.25
	var at: Array = s.get("hide", [0.15, s.wide - 0.15, s.deep * 0.5 - maxf(s.deep * 0.15, 0.25), s.deep * 0.5 + maxf(s.deep * 0.15, 0.25)])       # a wing has its middle elsewhere
	if not s.has("hide") and not s.has("open"):           # into the walls of its neighbours: along a street one looked through between two boxes (K-64)
		at = [at[0] - (0.0 if s.next[0] == 0.0 else 0.36), at[1] + (0.0 if s.next[1] == 0.0 else 0.36), at[2], at[3]]
	var box := BoxOccluder3D.new()
	box.size = Vector3(at[1] - at[0], top, at[3] - at[2])
	hides = OccluderInstance3D.new()
	hides.occluder = box
	hides.position = Vector3((at[0] + at[1]) * 0.5, top * 0.5, -(at[2] + at[3]) * 0.5)
	add_child(hides)


## Triangles of one version, and of the most that a phone of this level draws of it at once.
func count(kind: String) -> int:
	var sum := 0
	for n: String in parts:
		if n.get_slice("_", 0).get_slice("~", 0) == kind:
			sum += _triangles_of(n)
	return sum


func _triangles_of(n: String) -> int:
	var c := 0
	var m: ArrayMesh = (parts[n] as MeshInstance3D).mesh
	for i in m.get_surface_count():
		c += m.surface_get_array_index_len(i) / 3
	return c


## The most triangles that are drawn at once: the house, and the fullest floor.
func most_triangles() -> int:
	var by := {}
	for n: String in parts:
		if _simpler(n):
			continue
		var c := _triangles_of(n)
		var fl := n.get_slice("_", 1) if "_" in n and KvHouse.kind_of(n) != "house" else ""
		by[fl] = by.get(fl, 0) + c
	var all: int = by.get("", 0)
	by.erase("")
	return all + (by.values().max() if by else 0)


## The house as plain blocks. `more`: the street and whatever lies around, so the first step has something in front of it.
func blocks(more: Array[KvLanePlan.Block] = []) -> KvLanePlan:
	var p := KvLanePlan.new()
	p.blocks.append_array(more)
	for b: Array in told.blocks:
		p.block(b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[8] if b.size() > 8 else 0.0, b[7], b[7] == 0.0 and b.size() < 9)
	return p


## Adds what bodies (layer 1) and feet (layer 5) touch.
func stand(more: Array[KvLanePlan.Block] = []) -> void:
	var p := blocks(more)
	var solid := StaticBody3D.new()
	solid.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	for b in p.blocks:
		var s := CollisionShape3D.new()
		if b.leans():
			var hull := ConvexPolygonShape3D.new()
			hull.points = b.corners()
			s.shape = hull
		else:
			var box := BoxShape3D.new()
			box.size = b.hi - b.lo
			s.shape = box
			s.position = (b.lo + b.hi) * 0.5
		solid.add_child(s)
	add_child(solid)
	var ramps := StaticBody3D.new()
	for points in KvRamps.of(p):
		var s := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		s.shape = hull
		ramps.add_child(s)
	add_child(ramps)


static func surface(n: String) -> ShaderMaterial:
	if not _made.has(n):
		var s: Array = STAND_IN.get(n, [n, Color.WHITE])
		var m := KvSurfaces.material(s[0], false, true)
		m.set_shader_parameter("tint", s[1])
		m.set_shader_parameter("painted", true)
		_made[n] = m
	return _made[n]


static func rain(wet: float) -> void:
	KvHouseSheet.rain(wet)
	for m: ShaderMaterial in _made.values():
		m.set_shader_parameter("wet", wet)
	for w: WeakRef in _all_walls:
		if w.get_ref():
			w.get_ref().set_shader_parameter("wet", wet)


static var _all_walls: Array[WeakRef] = []


static func _coats() -> ShaderMaterial:
	var m := KvSurfaces.material("lime_wash", false, true)
	m.shader = load("res://game/kv/world/houses/kv_coats.gdshader")
	m.set_shader_parameter("painted", true)
	m.set_shader_parameter("brick_colour", load(KvSurfaces.DIR + "brick_colour.webp"))
	m.set_shader_parameter("brick_form", load(KvSurfaces.DIR + "brick_form.webp"))
	_all_walls = _all_walls.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
	_all_walls.append(weakref(m))
	return m


## Damp, rust, soot and hands: laid over the walls, so it darkens whatever light falls there.
static func _wear() -> ShaderMaterial:
	if not _made.has("wear"):
		var m := ShaderMaterial.new()
		m.shader = load("res://game/kv/world/houses/kv_wear.gdshader")
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
		KvFog.join(m)
		_made["wear"] = m
	return _made["wear"]


func _paint() -> void:
	if walls == null:
		return
	var coats := PackedVector4Array()
	var lists := PackedVector4Array()
	coats.resize(40)
	lists.resize(8)
	for k in told.coats.size():
		var l: Dictionary = told.coats[k]
		lists[k] = Vector4(l.coats.size(), l.reach, 1.0 if l.tiles else 0.0, l.plaster)
		for j in l.coats.size():
			var c: Array = l.coats[j]
			coats[k * 5 + j] = Vector4(c[0], c[1], c[2], c[3])
	walls.set_shader_parameter("coats", coats)
	walls.set_shader_parameter("coat_lists", lists)
	var front: Array = told.coats[told.front].coats
	var second: Array = front[mini(1, front.size() - 1)]
	var third: Array = front[mini(2, front.size() - 1)]
	for n: String in parts:
		if _simpler(n):
			parts[n].set_instance_shader_parameter("under", Color(second[0], second[1], second[2], front.size() / 8.0))
			parts[n].set_instance_shader_parameter("third", Color(third[0], third[1], third[2]))


## The house's lamps as the engine's own, for looking at one house. In the lane KvLamps does it (K-16).
func lights(shadows := 1) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for l: Dictionary in told.lamps:
		var o := OmniLight3D.new()
		KvStoredLight.dress(o, l.lumen, l.kelvin)
		o.position = Vector3(l.glow[0], l.glow[1], l.glow[2])
		o.omni_range = l.reach
		if not l.shadow:                                  # a lamp on a wall: an eye gets used to the bright place beside it, a picture doesn't
			o.omni_attenuation = 1.0                      # as bright as before at 1.6 m, five times less at a hand's width
			o.light_energy /= 1.6
		if l.lumen > KvLamps.GOOD_BULB:                   # in a small white hall a tube left only white (D-3034)
			o.light_energy *= KvLamps.strength(l.lumen) / KvLamps.strength(KvLamps.GOOD_BULB) * KvLamps.GOOD_BULB / l.lumen
		o.shadow_enabled = l.shadow and out.size() < shadows
		o.set_meta("lamp", l)
		add_child(o)
		out.append(o)
	shine(1.0)
	return out


## Bulbs, and the light of rooms and windows as the simpler versions show it.
func shine(bulb: float, room := 0.0, colour := Color(1.0, 0.72, 0.42)) -> void:
	for n: String in parts:
		if n.begins_with("house") or _simpler(n):
			parts[n].set_instance_shader_parameter("lamps_on", bulb)
			parts[n].set_instance_shader_parameter("room_light", Color(colour, room))
		elif n.begins_with("things"):
			parts[n].set_instance_shader_parameter("room_light", Color(colour, room))
