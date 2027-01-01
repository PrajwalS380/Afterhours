class_name KvStreet
extends Node3D
## 40 m of street with two houses to fight in (K-55, chapter 71): a merchant's house and a workshop, their rooms, and the houses
## beside them that nobody can enter. And 68 m with a chawl and a godown (K-56): KvStreet.new(true, 1). And a tram
## shed that stands alone (K-60): KvStreet.new(true, 2). Shapes and light come from tools/kv/house/fight/bake.py, what stops a body from the two
## .json files.
##   var s := KvStreet.new()
##   add_child(s)
##   s.transform = town.at                # it may stand anywhere and look any way
##   s.hour("day")                        # "day", "rain", "night"; or as the survival night goes: s.night(rain, power)
##   s.look_from(eye, Graphics.tier)      # each picture; without it, it asks the camera itself
##   s.lamp(i, 0.0)                       # lamp i of told.lamps was shot

const DIR := "res://game/kv/world/street/"
const LAYERS := ["paint", "mossy", "brick", "stone", "setts", "tiles", "boards", "painted_boards", "roof", "wavy_iron", "painted_iron", "concrete"]
## The same in two stacks, in the order the shader counts them: what one stands close to, and walls, roofs and tin with half the dots.
const NEAR_ONES := ["brick", "stone", "setts", "tiles", "boards", "painted_boards"]
const WIDE_ONES := ["paint", "mossy", "roof", "wavy_iron", "painted_iron", "concrete"]
const WIDE := 7.5                          ## m between the two houses
const TURN := 21.0                         ## the workshop looks the other way: its x is so much minus ours
const TURNS := {"works": TURN, "godown": 36.0}      ## those on the south side
const SUN := Vector3(-0.52, 0.66, 0.54)
const HOUSES := 1 << 9                     ## the houses' own picture layer
## Linear light. sky: from an open sky. sun: straight and bounced. lamp: of all lamps. high, low: what smooth things mirror.
const HOURS := {
	"day": {"sky": Color(1.45, 1.62, 1.85), "sun": Color(3.3, 2.85, 2.2), "lamp": Color(0.10, 0.06, 0.03), "high": Color(0.20, 0.36, 0.72), "low": Color(0.75, 0.82, 0.90), "wet": 0.0, "glow": 1.2, "fog": 2200.0, "shown": 0.78},
	"rain": {"sky": Color(0.50, 0.57, 0.64), "sun": Color(0, 0, 0), "lamp": Color(0.85, 0.52, 0.24), "high": Color(0.36, 0.41, 0.46), "low": Color(0.55, 0.60, 0.64), "wet": 0.95, "glow": 1.6, "fog": 330.0, "shown": 1.15},
	"night": {"sky": Color(0.022, 0.032, 0.050), "sun": Color(0.05, 0.065, 0.09), "lamp": Color(1.9, 1.05, 0.42), "high": Color(0.010, 0.016, 0.028), "low": Color(0.035, 0.036, 0.042), "wet": 0.7, "glow": 2.2, "fog": 150.0, "shown": 1.35},
}

## Each street: its files, its two houses, [x, d, high] of each, the closed ones beside them, and its body, to which distance is measured.
const STREETS := [
	{"looks": "looks/", "houses": ["merchant", "works"], "wide": [Vector2(18, 16), Vector2(24, 12)],
		"rows": [AABB(Vector3(18.03, 0, -9), Vector3(5.97, 7.4, 9)), AABB(Vector3(24, 0, -9), Vector3(9, 11.7, 9)), AABB(Vector3(-10.5, 0, -9), Vector3(6.8, 11.4, 9)),
			AABB(Vector3(-19, 0, -9), Vector3(8.5, 8.9, 9)), AABB(Vector3(21.25, 0, 7.5), Vector3(6.75, 11.1, 9)), AABB(Vector3(28, 0, 7.5), Vector3(8, 8.7, 9)),
			AABB(Vector3(-9.5, 0, 7.5), Vector3(6.25, 7.6, 9)), AABB(Vector3(-18, 0, 7.5), Vector3(8.5, 12.0, 9))],
		"body": AABB(Vector3(-20, 0, -20), Vector3(58, 14, 42)),
		"own": [AABB(Vector3(0, -1, -16), Vector3(18, 14, 16)), AABB(Vector3(TURN - 24.0, -1, WIDE), Vector3(24, 11, 12))]},
	{"looks": "looks2/", "houses": ["chawl", "godown"], "wide": [Vector2(32, 14), Vector2(40, 22)],
		"rows": [AABB(Vector3(36.2, 0, -9), Vector3(9.8, 10.8, 9)), AABB(Vector3(-14, 0, -9), Vector3(10, 8, 9)), AABB(Vector3(38.4, 0, 7.5), Vector3(9.1, 7.8, 9)), AABB(Vector3(-15.5, 0, 7.5), Vector3(9.3, 11.1, 9))],
		"body": AABB(Vector3(-18, 0, -16), Vector3(68, 14, 47.5)),
		"own": [AABB(Vector3(0, -1, -14), Vector3(32, 15, 14)), AABB(Vector3(-4, -1, WIDE), Vector3(40, 12.5, 22))]},
	{"looks": "looks3/", "houses": ["tram_shed"], "wide": [Vector2(40, 24)], "rows": [],
		"body": AABB(Vector3(-7.5, 0, -26.5), Vector3(49.5, 11, 29.5)),
		"own": [AABB(Vector3(0, -1, -24), Vector3(40, 12.5, 24))]},
	{"looks": "looks4/", "houses": ["cinema"], "wide": [Vector2(30, 44)], "rows": [],
		"body": AABB(Vector3(-2.4, 0, -45.6), Vector3(34.8, 13.6, 52)),
		"own": [AABB(Vector3(0, -1, -44), Vector3(30, 14.7, 44))]},
	{"looks": "looks5/", "houses": ["school"], "wide": [Vector2(44, 24)], "rows": [],
		"body": AABB(Vector3(-2.5, 0, -26.5), Vector3(49, 15, 29)),
		"own": [AABB(Vector3(0, -1, -24), Vector3(14, 12.5, 24)), AABB(Vector3(0, -1, -24), Vector3(44, 12.5, 12.8))]}]
const NEAR := [[5.0, 11.0, 18.0], [2.0, 5.0, 9.0]]      ## m, Low / Middle / High, of outsides and of rooms: the finest version up to here
const MOST := [[90000, 140000, 260000], [70000, 112000, 220000]]      ## triangles that may be there at once, seen from the street and from a room: the nearest are the finest
const FAR := [45.0, 60.0, 80.0]            ## m to the street, from here on it is one single shape
const COMES := 0.35                        ## s in which one version gives way to the next, dot by dot

var look: ShaderMaterial
var looks: Array[ShaderMaterial] = []      ## the same, drawn first, second, third: what's behind a wall isn't painted at all
var fading: ShaderMaterial
var parts := {}                            ## chunk → {fine: [MeshInstance3D], coarse: [...], at: AABB, level: -1 none, 0, 1; was, since}
var far: MeshInstance3D
var is_far := false
var cut := INF                             ## m: from here on something had to be coarser for its weight, or INF
var which := 0                             ## of STREETS
var body: AABB
var own: Array                             ## those with rooms
var told := {}
var lamps: Array[OmniLight3D] = []         ## for people and loose things: the houses have their light stored
var alive: PackedFloat32Array = []         ## of each lamp: 1 burns, 0 is out
var own_eye := true                        ## it looks for the camera itself; off as soon as somebody calls look_from()
var _names: Array = []
var _sets := {}
var _here := []                            ## what one sees from here, for whom is what
var _walls_: MeshInstance3D
var _low := false                          ## with the cheaper shader
var _strong := true                        ## outsides throw the shadow of their fine shape: High only
var _hour: Dictionary = {}
var _power := 1.0
var _whole := {}                           ## while it is built: path → its mesh
static var _ways := {}
static var _shapes := {}                   ## path → WeakRef of its mesh
static var _shared := {}                   ## pictures: one set for all streets


## yards: gardens and houses around it, for when it stands alone. On the island the land goes on.
func _init(yards := true, street := 0) -> void:
	which = street
	body = STREETS[which].body
	own = STREETS[which].own
	told = JSON.parse_string(FileAccess.get_file_as_string(DIR + STREETS[which].looks + "street.json"))
	_names = told.seen.names
	if _shared.is_empty():
		_shared = {"colour_near": KvStreet.stack("_colour", NEAR_ONES), "colour_wide": KvStreet.stack("_colour", WIDE_ONES),
			"form_near": KvStreet.stack("_form", NEAR_ONES), "form_wide": KvStreet.stack("_form", WIDE_ONES), "grain_tex": KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex")}
	var light := KvStreetLight.of(DIR + STREETS[which].looks + "light.res")
	for i in 4:
		var m := ShaderMaterial.new()
		m.shader = KvStreet._shader(1, i == 3)
		for k: String in _shared:
			m.set_shader_parameter(k, _shared[k])
		m.set_shader_parameter("light_tex", light)
		m.set_shader_parameter("light_top", Vector3(told.top[0], told.top[1], told.top[2]))
		m.render_priority = i - 1 if i < 3 else 0
		KvFog.join(m)
		if i < 3:
			looks.append(m)
		else:
			fading = m
	look = looks[1]
	var files := {}
	_whole = KvStreet._unpack(told.files.filter(func(f: String) -> bool: return yards or not f.begins_with("street_yards")).map(func(f: String) -> String: return DIR + STREETS[which].looks + f + ".res"))
	for f: String in told.files:
		files.get_or_add(f.get_slice("~", 0), []).append(f)
	for n: String in _names:
		if not yards and n.begins_with("street:yards"):
			continue
		var f := n.replace(":", "_").replace(" ", "_").replace("/", "-")
		var p := {"fine": [], "coarse": [], "shade": [], "level": -1, "was": -1, "since": COMES, "room": not n.contains("out_") and not n.begins_with("street")}
		for level: String in ["fine", "coarse"]:
			for q: String in files.get(f + ("@1" if level == "coarse" else ""), []):
				p[level].append(_part(q))
		if n.contains("out_") and not p.fine.is_empty() and not p.coarse.is_empty():
			for m: MeshInstance3D in p.coarse:                # its shadow while the fine one is drawn, but for strong phones
				var s := m.duplicate() as MeshInstance3D
				s.name = m.name + " shade"
				s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				add_child(s)
				p.shade.append(s)
		var w := Vector2i.ZERO                               # triangles, fine and coarse
		for m: MeshInstance3D in p.fine:
			w.x += m.mesh.surface_get_array_index_len(0) / 3
		for m: MeshInstance3D in p.coarse:
			w.y += m.mesh.surface_get_array_index_len(0) / 3
		p.weight = w
		var b: Array = told.near[n]
		p.at = AABB(Vector3(b[0], b[1], b[2]), Vector3(b[3] - b[0], b[4] - b[1], b[5] - b[2]))
		parts[n] = p
	far = _part("far")
	_whole = {}
	_walls_ = _walls(which)
	add_child(_walls_)
	for m: Node in get_children():
		(m as MeshInstance3D).layers = HOUSES
	for l: Array in told.lamps:
		var o := OmniLight3D.new()
		o.position = Vector3(l[0], l[1], l[2])
		o.omni_range = reach(l[3])
		o.omni_attenuation = 1.3
		o.light_energy = 0.0
		o.light_specular = 0.6
		o.light_cull_mask = 0xFFFFF & ~HOUSES
		o.distance_fade_enabled = true
		o.distance_fade_begin = 24.0
		o.distance_fade_length = 6.0
		o.set_meta("power", minf(float(l[3]), 4.0))
		lamps.append(o)
		alive.append(1.0)
		add_child(o)
	_glints()


func _part(file: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = file
	m.mesh = _whole[DIR + STREETS[which].looks + file + ".res"]
	m.material_override = look
	m.visible = false
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if file.contains("out_") else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # rooms and rows: _walls does it
	add_child(m)
	return m


## Walls and floors as plain blocks that only throw shadows: 2,000 triangles in place of 150,000.
static func _walls(street := 0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	for b: Array in KvStreet.blocks(street):
		if b[2] == "lid":                                     # only bodies meet it
			continue
		if b[2] in ["wall", "floor", "landing", "roof", "step"] or (b[1] as Vector3).y > 1.7 and b[2] != "rail":
			box.size = b[1] - Vector3.ONE * 0.02
			st.append_from(box, 0, Transform3D(Basis.IDENTITY, b[0]))
	for id: String in STREETS[street].houses:                 # leaning roofs, with the holes in them
		for l: Dictionary in _plan(id).get("looks", []):
			if l.kind != "slope":
				continue
			var c: Array = l.at.map(func(p: Array) -> Vector3: return KvStreet.at(id, p[0], p[1], p[2]))
			for k: int in [0, 1, 2, 0, 2, 3, 0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2.ZERO)
				st.add_vertex(c[k])
	for r: AABB in STREETS[street].rows:                                            # the neighbours: their body without balconies
		box.size = r.size - Vector3.ONE * 0.3
		st.append_from(box, 0, Transform3D(Basis.IDENTITY, r.get_center()))
	var m := MeshInstance3D.new()
	m.name = "walls"
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return m


## How far eyes open at this place: 1 in the street, more in a room. By day only.
static func eyes(p: Vector3, street := 0) -> float:
	for i: int in STREETS[street].houses.size():
		var id: String = STREETS[street].houses[i]
		var x: float = TURNS[id] - p.x if TURNS.has(id) else p.x
		var d := p.z - WIDE if TURNS.has(id) else -p.z
		var w: Vector2 = STREETS[street].wide[i]
		if id == "chawl" and x > 8.75 and x < 23.25 and d < 6.85:      # its yard is open to the sky
			continue
		if x > 0.4 and x < w.x - 0.4 and d > 0.4 and d < w.y - 0.4 and p.y < (8.0 if id == "merchant" and d <= 5.6 else 12.0):
			return 3.0
	return 1.0


## All its shapes. One shape serves every street that shows it, as long as one of them does.
static func _unpack(files: Array) -> Dictionary:
	var todo := []
	var out := {}
	for path: String in files:
		var old: ArrayMesh = (_shapes[path] as WeakRef).get_ref() if _shapes.has(path) else null
		if old:
			out[path] = old
		else:
			todo.append(path)
	out.merge(KvPressedMesh.all(todo))
	for path: String in todo:
		_shapes[path] = weakref(out[path])
	return out


static func _shader(tier: int, fades: bool) -> Shader:
	return load(DIR + "kv_street" + ("_low" if tier == 0 else "") + ("_fades" if fades else "") + ".gdshader")


## All pictures of one kind above each other, packed as they are.
static func stack(kind: String, of: Array) -> Texture2DArray:
	var list: Array[Image] = []
	for n: String in of:
		var i := (load(DIR + "pictures/" + n + kind + ".webp") as Texture2D).get_image()
		if KvSurfaces.unpack and i.is_compressed():
			i.decompress()
			i.convert(Image.FORMAT_RGBA8)
			i.generate_mipmaps()
		list.append(i)
	var t := Texture2DArray.new()
	t.create_from_images(list)
	return t


func hour(name_: String) -> void:
	set_hour(HOURS[name_])


## The survival night as it stands: rain 0 to 1, power 0 to 1 (the city's wire). Snow and fog come by KvFog, as for every house.
func night(rain: float, power := 1.0) -> void:
	var h: Dictionary = HOURS.night.duplicate()
	h.wet = rain
	set_hour(h, power)


func set_hour(h: Dictionary, power := 1.0) -> void:
	if h == _hour and is_equal_approx(power, _power):
		return
	_hour = h
	_power = power
	var v := func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
	for m in looks + [fading]:
		for q: Array in [["sky_light", "sky"], ["sun_light", "sun"], ["sky_high", "high"], ["sky_low", "low"]]:
			m.set_shader_parameter(q[0], v.call(h[q[1]]))
		m.set_shader_parameter("lamp_light", v.call(h.lamp) * power)
		m.set_shader_parameter("wet", h.wet)
		m.set_shader_parameter("glow", h.glow * power)
	_burn()


## How far a lamp lights people: the big ones of the godown hang six metres high, and 7 m left everybody below them black.
static func reach(power: float) -> float:
	return 7.0 + 1.6 * clampf(power - 1.4, 0.0, 2.2)


func _burn() -> void:
	var c: Color = _hour.lamp if not _hour.is_empty() else Color.BLACK
	for i in lamps.size():
		var o := lamps[i]
		o.light_color = Color(c.r, c.g, c.b).linear_to_srgb() if c.r <= 1.0 else (c / c.r).linear_to_srgb()
		o.light_energy = o.get_meta("power") * (c.r if c.r > 1.0 else 1.0) * 2.2 * _power * alive[i]
		o.visible = not is_far and o.light_energy > 0.001


## One lamp goes out or comes back (KvLamps): 0 to 1.
func lamp(i: int, level: float) -> void:
	if is_equal_approx(alive[i], level):
		return
	alive[i] = level
	_burn()
	_glints()
	var at: Array[Vector4] = []
	var from: Array[Vector4] = []
	var to: Array[Vector4] = []
	for k in lamps.size():
		if alive[k] < 0.999 and at.size() < 8:
			var p := lamps[k].position
			var r := AABB(p - Vector3(9, 9, 9), Vector3(18, 18, 18))
			for q: Array in told.seen.rooms:
				var b := _box(q)
				if b.has_point(p):
					r = b
			var next := 9.0                                    # half the way to the next lamp that burns, there its light took over
			for o in lamps.size():
				if o != k and alive[o] > 0.5 and r.grow(1.0).has_point(lamps[o].position):
					next = minf(next, lamps[o].position.distance_to(p) * 0.5)
			at.append(Vector4(p.x, p.y, p.z, next))
			from.append(Vector4(r.position.x - 0.1, r.position.y - 0.4, r.position.z - 0.1, 1.0 - alive[k]))
			to.append(Vector4(r.end.x + 0.1, r.end.y + 0.1, r.end.z + 0.1, 0))
	for m in looks + [fading]:
		m.set_shader_parameter("darks", at.size())
		if not at.is_empty():
			for q: Array in [["dark_at", at], ["dark_from", from], ["dark_to", to]]:
				var full: Array[Vector4] = q[1].duplicate()
				full.resize(8)
				m.set_shader_parameter(q[0], full)


## The eight lamps that wet stones mirror.
func _glints() -> void:
	var at: Array[Vector4] = []
	for k in lamps.size():
		var p := lamps[k].position
		if alive[k] > 0.01:
			at.append(Vector4(p.x, p.y, p.z, float(told.lamps[k][3]) * alive[k]))
	at.sort_custom(func(a: Vector4, b: Vector4) -> bool: return absf(a.z - 3.75) + absf(a.x - 9.0) * 0.4 < absf(b.z - 3.75) + absf(b.x - 9.0) * 0.4)
	var many := mini(at.size(), 8)
	at.resize(8)
	for m in looks + [fading]:
		m.set_shader_parameter("glint_at", at)
		m.set_shader_parameter("glints", many)


static func _box(r: Array) -> AABB:
	return AABB(Vector3(r[1], r[2], r[3]), Vector3(r[4] - r[1], r[5] - r[2], r[6] - r[3]))


## The room around this point of the street's own metres: its row in told.seen.rooms, or [].
func room(p: Vector3) -> Array:
	for r: Array in told.seen.rooms:
		if _box(r).has_point(p):
			return r
	return []


## Set n of the sights, one bit for each chunk, the lowest at the end of the word.
func _sight(n: int) -> Array:
	if not _sets.has(n):
		var s: String = told.seen.sets[n]
		var out := []
		for k in s.length():
			var v := s[s.length() - 1 - k].hex_to_int()
			for b in 4:
				if v & (1 << b):
					out.append(k * 4 + b)
		_sets[n] = out
	return _sets[n]


## What can be seen from this point: indices into the names of its chunks.
func seen(p: Vector3) -> Array:
	var r := room(p)
	if not r.is_empty():
		return _sight(r[7])
	for h: AABB in own:
		if h.has_point(p):                                 # in the thickness of a wall, in a doorway: what both sides see
			var both := {}
			for o: Array in told.seen.rooms:
				if _box(o).grow(0.7).has_point(p):
					for i: int in _sight(o[7]):
						both[i] = true
			if not both.is_empty():
				var all := both.keys()
				all.sort()
				return all
	var g: Dictionary = told.seen.grid
	var i := clampi(floori((p.x - g.x) / g.cell), 0, int(g.nx) - 1)
	var j := clampi(floori((p.z - g.z) / g.cell), 0, int(g.nz) - 1)
	var k := 0 if p.y < g.y[1] else 1 if p.y < g.y[2] else 2
	return _sight(g.at[(k * int(g.nz) + j) * int(g.nx) + i])


func _process(dt: float) -> void:
	if own_eye:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_look(cam.global_position, clampi(Graphics.tier, 0, 2))
	for n: String in parts:
		if parts[n].since < COMES:
			_fade(parts[n], dt)


## Each picture, from where the picture is taken (world). tier: 0 Low, 1 Middle, 2 High.
func look_from(eye: Vector3, tier := 1) -> void:
	own_eye = false
	_look(eye, tier)


func _look(eye: Vector3, tier: int) -> void:
	if (tier == 0) != _low:
		_low = tier == 0
		for m: ShaderMaterial in looks + [fading]:
			m.shader = KvStreet._shader(tier, m == fading)
	if (tier == 2) != _strong:
		_strong = tier == 2
		for q: Dictionary in parts.values():
			if q.shade.is_empty():
				continue
			for m: MeshInstance3D in q.fine:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _strong else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_fade(q, 0.0)
	var p := to_local(eye) if is_inside_tree() else transform.affine_inverse() * eye
	var out := _out(body, p)
	var far_now: bool = out > FAR[tier] + (-2.0 if is_far else 2.0)
	if far_now != is_far or not far.has_meta("told"):
		far.set_meta("told", true)
		is_far = far_now
		far.visible = is_far
		_walls_.visible = not is_far
		_here = []
		_burn()
	if is_far:
		for n: String in parts:
			_level(parts[n], -1)
		return
	var from := room(p)
	var now := seen(p)
	if now != _here:
		_here = now
		_order(from)
	var sees := {}
	for i: int in now:
		sees[i] = true
	var near := []
	var left: int = MOST[0 if from.is_empty() else 1][tier]
	for i in _names.size():
		var q: Dictionary = parts.get(_names[i], {})
		if q.is_empty():
			continue
		if not sees.has(i):
			_level(q, -1)
			continue
		left -= q.weight.y
		near.append([_out(q.at, p) - (0.6 if q.level == 0 else 0.0), i, q])
	near.sort()
	cut = INF
	for n: Array in near:
		var q: Dictionary = n[2]
		var fine: bool = not q.fine.is_empty() and n[0] < NEAR[1 if q.room else 0][tier]
		if fine and left < q.weight.x - q.weight.y:
			cut = minf(cut, n[0])
			fine = false
		if fine:
			left -= q.weight.x - q.weight.y
		_level(q, 0 if fine else 1)


static func _out(b: AABB, p: Vector3) -> float:
	return p.distance_to(p.clamp(b.position, b.end))


func _level(q: Dictionary, want: int) -> void:
	if q.level == want:
		return
	q.was = q.level
	q.level = want
	q.since = COMES if q.was < 0 or want < 0 else 0.0          # what comes from behind a wall is there at once
	_fade(q, 0.0)


func _fade(q: Dictionary, dt: float) -> void:
	q.since = minf(q.since + dt, COMES)
	var share: float = q.since / COMES
	for m: MeshInstance3D in q.shade:
		m.visible = not _strong and q.level == 0
	for i in 2:
		for m: MeshInstance3D in q["coarse" if i else "fine"]:
			m.visible = q.level == i or q.was == i and share < 1.0
			if m.visible:
				m.material_override = fading if share < 1.0 else looks[q.get("first", 1)]
				if share < 1.0:
					m.set_instance_shader_parameter("share", share if q.level == i else -share)


## What the camera stands nearest to is drawn first: the outsides from the street, from a room that room.
func _order(from: Array) -> void:
	for n: String in parts:
		var q: Dictionary = parts[n]
		var outside: bool = not q.room and not (n.begins_with("street:ground") or n.begins_with("street:yards"))
		if from.is_empty():
			q.first = 0 if outside else 1 if not q.room else 2
		else:
			q.first = 0 if n.get_slice("/", 0) == from[0] else 1 if q.room else 2
		for m: MeshInstance3D in q.fine + q.coarse:
			if m.material_override != fading:
				m.material_override = looks[q.first]


static func _plan(house: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DIR + house + ".json"))


## What stops a body: for tests, tools and whoever walks here. [centre, size, name, stuff]
static func blocks(street := 0) -> Array:
	var out := []
	for id: String in STREETS[street].houses:
		for b: Dictionary in _plan(id).boxes:
			var a := KvStreet.at(id, b.x0, b.y0, b.d0)
			var z := KvStreet.at(id, b.x1, b.y1, b.d1)
			out.append([(a + z) * 0.5, (a - z).abs(), "lid" if id in ["godown", "tram_shed", "cinema", "school"] and b.name == "roof" else b.name, b.stuff])
	if street == 1:                                           # what stands on the walks
		for b: Array in JSON.parse_string(FileAccess.get_file_as_string(DIR + "street2.json")).stands:
			out.append([Vector3(b[1] + b[2], b[3], b[4] + b[5]) * 0.5, Vector3(b[2] - b[1], b[3], b[5] - b[4]), b[0], "wood"])
	return out


## How one moves and hides in a house (tools/kv/house/ways.py): "merchant", "works", "chawl" or "godown", in the street's own metres.
##   points [[Vector3, kind]], links [[a, b, how, one way]], cover [[Vector3, side it protects from, high, how]],
##   crates and coats [[Vector3, which way it looks]], fires [Vector3]
static func ways(house: String) -> Dictionary:
	if not _ways.has(house):
		var q := _plan(house + "_ways")
		var way := func(x: float, d: float) -> Vector3: return Vector3(-x, 0, d) if TURNS.has(house) else Vector3(x, 0, -d)
		_ways[house] = {
			"points": q.points.map(func(p: Array) -> Array: return [KvStreet.at(house, p[0], p[1], p[2]), p[3]]),
			"links": q.links.map(func(l: Array) -> Array: return [int(l[0]), int(l[1]), l[2], l[3] == 1.0]),
			"cover": q.cover.map(func(c: Array) -> Array: return [KvStreet.at(house, c[0], c[1], c[2]), way.call(c[3], c[4]), c[5], c[6]]),
			"crates": q.places.crates.map(func(c: Array) -> Array: return [KvStreet.at(house, c[0], c[1], c[2]), way.call(c[3], c[4])]),
			"coats": q.places.coats.map(func(c: Array) -> Array: return [KvStreet.at(house, c[0], c[1], c[2]), way.call(c[3], c[4])]),
			"fires": q.places.fires.map(func(c: Array) -> Vector3: return KvStreet.at(house, c[0], c[1], c[2])),
		}
	return _ways[house]


static func at(house: String, x: float, y: float, d: float) -> Vector3:
	return Vector3(TURNS[house] - x, y, WIDE + d) if TURNS.has(house) else Vector3(x, y, -d)
