class_name KvStoredLight
extends RefCounted
## Our own stored light on the phone (K-02). tools/kv/light/calc.py works it out, this reads it.
##   var light := KvStoredLight.read("res://…/room")
##   light.give_to(material)                       # made with KvSurfaces.material(name, true, false, true)
##   light.set_level("house/N4", 0.0)              # the fuse is out: dark after 80 ms
##   light.step(delta)                             # once for each picture
##   light.at(point)                               # light from six sides, for people and things that move
## A lamp of 1 candela gives 1 lux in 1 m. SCALE turns lux into the scene's brightness, for stored and real lamps alike.

const SCALE := 0.05
const OFF_S := 0.08
const WHITE := 3600.0                       ## the light that looks white. At night eyes and cameras settle on lamps, not on the sun
const GROUPS := 32
const SIDES := [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]

var data := {}
var picture: Texture2D
var edges: Texture2D
var colours := PackedColorArray()            ## of each group, all equally bright
var levels := PackedFloat32Array()           ## 0 off, 1 as stored, more is allowed
var _goal := PackedFloat32Array()
var _pace := PackedFloat32Array()
var _ids := {}
var _points := PackedByteArray()
var _uses: Array[ShaderMaterial] = []
var _told := false


static func read(path: String) -> KvStoredLight:
	var l := KvStoredLight.new()
	l.data = JSON.parse_string(FileAccess.get_file_as_string(path + ".light.json"))
	l.picture = _picture(path + ".light.webp")
	l.edges = _picture(path + ".edges.png")
	var q: Dictionary = l.data.points
	l._points = Marshalls.base64_to_raw(q.data).decompress(int(q.bytes), FileAccess.COMPRESSION_DEFLATE)
	for i in mini(l.data.groups.size(), GROUPS):
		var g: Dictionary = l.data.groups[i]
		l._ids[g.name] = i
		l.colours.append(colour_of(g.kelvin))
		l.levels.append(1.0)
		l._goal.append(1.0)
		l._pace.append(1.0 / OFF_S)
	return l


static func _picture(file: String) -> Texture2D:
	if ResourceLoader.exists(file):
		return load(file)
	return ImageTexture.create_from_image(Image.load_from_file(file))


## Colour of a lamp of so many kelvin as it looks at night: linear, all equally bright.
static func colour_of(kelvin: float) -> Color:
	var c := _glow(kelvin)
	var w := _glow(WHITE)
	c = Color(c.r / w.r, c.g / w.g, maxf(c.b / w.b, 0.02))
	var y := c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
	return Color(c.r / y, c.g / y, c.b / y)


static func _glow(kelvin: float) -> Color:
	var t := kelvin / 100.0
	var r := 1.0 if t <= 66.0 else clampf(1.2929 * pow(t - 60.0, -0.1332), 0.0, 1.0)
	var g := clampf(0.39008 * log(t) - 0.63184, 0.0, 1.0) if t <= 66.0 else clampf(1.12989 * pow(t - 60.0, -0.0755), 0.0, 1.0)
	var b := 1.0 if t >= 66.0 else (0.0 if t <= 19.0 else clampf(0.54321 * log(t - 10.0) - 1.19625, 0.0, 1.0))
	return Color(r, g, b).srgb_to_linear()


## Energy for one of the engine's lamps, so it's exactly as bright as its stored light. Set its attenuation to 2.
static func energy(lumen: float, hood := false) -> float:
	return lumen / (TAU if hood else TAU * 2.0) * SCALE


## Makes one of the engine's lamps match: brightness, colour, and how it fades.
static func dress(o: Light3D, lumen: float, kelvin: float, hood := false) -> void:
	var c := colour_of(kelvin)
	var top := maxf(c.r, maxf(c.g, c.b))
	o.light_color = Color(c.r / top, c.g / top, c.b / top).linear_to_srgb()
	o.light_energy = energy(lumen, hood) * top
	if o is OmniLight3D:
		o.omni_attenuation = 2.0


func groups() -> Array:
	return _ids.keys()


## Lamps go off in 80 ms. With `seconds` slower, as a sodium lamp that needs 4 minutes.
func set_level(group: String, level: float, seconds := OFF_S) -> void:
	var i: int = _ids[group]
	_goal[i] = level
	_pace[i] = absf(level - levels[i]) / maxf(seconds, 0.001)
	_told = false


func step(dt: float) -> void:
	if _told:
		return
	_told = true
	for i in levels.size():
		levels[i] = move_toward(levels[i], _goal[i], _pace[i] * dt)
		_told = _told and levels[i] == _goal[i]
	_tell()


func _tell() -> void:
	var v := PackedVector4Array()
	v.resize(GROUPS)
	for i in levels.size():
		var c := colours[i] * levels[i]
		v[i] = Vector4(c.r, c.g, c.b, levels[i])
	for m in _uses:
		m.set_shader_parameter("group_light", v)


func give_to(m: ShaderMaterial) -> void:
	m.set_shader_parameter("light_tex", picture)
	m.set_shader_parameter("edge_tex", edges)
	m.set_shader_parameter("light_most", float(data.most) * SCALE)
	_uses.append(m)
	_tell()


## Light that comes to a point from +x, −x, +y, −y, +z, −z, softly joined between the light points. Points inside walls don't
## count. For a person: weigh the six colours with the square of the normal's parts.
func at(p: Vector3) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(6)
	out.fill(Color(0, 0, 0, 1))
	var q: Dictionary = data.points
	var n := Vector3i(q.n[0], q.n[1], q.n[2])
	var where := (p - Vector3(q.at[0], q.at[1], q.at[2])) / float(q.gap)
	var low := Vector3i(where.floor())
	var sum := 0.0
	for k in 8:
		var o := Vector3i(k & 1, (k >> 1) & 1, (k >> 2) & 1)
		var c := (low + o).clamp(Vector3i.ZERO, n - Vector3i.ONE)
		var part := (Vector3.ONE - (Vector3(low + o) - where).abs()).clamp(Vector3.ZERO, Vector3.ONE)
		var w := part.x * part.y * part.z
		var i := ((c.x * n.y + c.y) * n.z + c.z) * 28
		if w < 0.001 or _points[i] == 255:
			continue
		sum += w
		for g in 4:
			var id := _points[i + g]
			if id == 255:
				continue
			var light := colours[id] * (levels[id] * w * float(data.most) * SCALE)
			for s in 6:
				var e := _points[i + 4 + g * 6 + s] / 255.0
				out[s] += light * (e * e)
	if sum > 0.0:
		for s in 6:
			out[s] = Color(out[s].r / sum, out[s].g / sum, out[s].b / sum)
	return out


## The place itself as one mesh for each surface: `names` says which surface each block wears. For trying light out; real
## houses bring their own mesh and get the same four attributes.
func mesh_of(blocks: Array, names: Dictionary) -> Dictionary:
	var tools := {}
	var img := Vector2(picture.get_size())
	for f: Array in data.faces:
		var what: String = names.get(blocks[f[0]][0], names.get("", ""))
		if what == "":
			continue
		if not tools.has(what):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for c in 3:
				st.set_custom_format(c, SurfaceTool.CUSTOM_RGBA_FLOAT)
			tools[what] = st
		var t: SurfaceTool = tools[what]
		var axis := int(f[1])
		var u := 1 if axis == 0 else 0
		var v := 1 if axis == 2 else 2
		var normal := Vector3.ZERO
		normal[axis] = 1.0 if f[2] else -1.0
		var size := Vector2(f[5] - f[4], f[7] - f[6])
		var turn: bool = (axis == 1) == bool(f[2])
		for k: int in [0, 1, 2, 0, 2, 3] if turn else [0, 2, 1, 0, 3, 2]:
			var c := Vector2([0, 1, 1, 0][k], [0, 0, 1, 1][k])
			var p := Vector3.ZERO
			p[axis] = f[3]
			p[u] = lerpf(f[4], f[5], c.x)
			p[v] = lerpf(f[6], f[7], c.y)
			t.set_normal(normal)
			t.set_uv2((Vector2(f[8], f[9]) + c * Vector2(f[10], f[11])) / img)
			t.set_custom(0, Color(f[16], f[17], f[18], f[19]))
			t.set_custom(1, Color(c.x * size.x, c.y * size.y, size.x, size.y))
			t.set_custom(2, Color(f[12], f[13], f[14], f[15]))
			t.add_vertex(p)
	var out := {}
	for what: String in tools:
		out[what] = tools[what].commit()
	return out
