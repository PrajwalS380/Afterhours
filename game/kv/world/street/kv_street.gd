class_name KvStreet
extends Node3D
## 40 m of street with two houses to fight in (K-55, chapter 71): a merchant's house and a workshop, their rooms, and the houses
## beside them that nobody can enter. Shapes and light come from tools/kv/house/fight/bake.py, what stops a body from the two
## .json files.
##   var s := KvStreet.new()
##   add_child(s)
##   s.hour("day")                       # "day", "rain", "night"

const DIR := "res://game/kv/world/street/"
const LAYERS := ["paint", "mossy", "brick", "stone", "setts", "tiles", "boards", "painted_boards", "roof", "wavy_iron", "painted_iron", "concrete"]
const WIDE := 7.5                          ## m between the two houses
const TURN := 21.0                         ## the workshop looks the other way: its x is so much minus ours
const SUN := Vector3(-0.52, 0.66, 0.54)
const HOUSES := 1 << 9                     ## the houses' own picture layer
const INSIDE_M := 24.0                     ## what stands in rooms is drawn up to here
## Linear light. sky: from an open sky. sun: straight and bounced. lamp: of all lamps. high, low: what smooth things mirror.
const HOURS := {
	"day": {"sky": Color(1.45, 1.62, 1.85), "sun": Color(3.3, 2.85, 2.2), "lamp": Color(0.10, 0.06, 0.03), "high": Color(0.20, 0.36, 0.72), "low": Color(0.75, 0.82, 0.90), "wet": 0.0, "glow": 1.2, "fog": 2200.0, "shown": 0.78},
	"rain": {"sky": Color(0.50, 0.57, 0.64), "sun": Color(0, 0, 0), "lamp": Color(0.85, 0.52, 0.24), "high": Color(0.36, 0.41, 0.46), "low": Color(0.55, 0.60, 0.64), "wet": 0.95, "glow": 1.6, "fog": 330.0, "shown": 1.15},
	"night": {"sky": Color(0.022, 0.032, 0.050), "sun": Color(0.05, 0.065, 0.09), "lamp": Color(1.9, 1.05, 0.42), "high": Color(0.010, 0.016, 0.028), "low": Color(0.035, 0.036, 0.042), "wet": 0.7, "glow": 2.2, "fog": 150.0, "shown": 1.35},
}

var look := ShaderMaterial.new()
var looks: Array[ShaderMaterial] = []      ## the same, drawn first, second, third: what's behind a wall isn't painted at all
var _seen := ""
var parts := {}                            ## name → MeshInstance3D
var told := {}
var lamps: Array[OmniLight3D] = []         ## for people and loose things: the houses have their light stored


func _init() -> void:
	told = JSON.parse_string(FileAccess.get_file_as_string(DIR + "looks/street.json"))
	look.shader = load(DIR + "kv_street.gdshader")
	look.set_shader_parameter("colour_stack", KvStreet.stack("_colour"))
	look.set_shader_parameter("form_stack", KvStreet.stack("_form"))
	look.set_shader_parameter("light_tex", load(DIR + "looks/light_form.webp"))
	look.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
	look.set_shader_parameter("light_top", Vector3(told.top[0], told.top[1], told.top[2]))
	var at: Array[Vector4] = []
	for l: Array in told.lamps:
		at.append(Vector4(l[0], l[1], l[2], l[3]))
	at.sort_custom(func(a: Vector4, b: Vector4) -> bool: return absf(a.z - 3.75) + absf(a.x - 9.0) * 0.4 < absf(b.z - 3.75) + absf(b.x - 9.0) * 0.4)
	at.resize(8)
	look.set_shader_parameter("glint_at", at)
	look.set_shader_parameter("glints", 8)
	for i in 3:
		looks.append(look if i == 1 else look.duplicate())
		looks[i].render_priority = i - 1
		KvFog.join(looks[i])
	for f: String in told.files:
		var m := MeshInstance3D.new()
		m.name = f.replace(":", "_").replace(" ", "_")
		m.mesh = load(DIR + "looks/" + f + ".res")
		m.material_override = look
		if not f.contains("out_") and not f.begins_with("street"):
			m.visibility_range_end = INSIDE_M
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # their walls do it, as plain blocks
		elif f.begins_with("street"):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		parts[f] = m
	add_child(_walls(parts))
	for m: Node in get_children():
		(m as MeshInstance3D).layers = HOUSES
	for l: Array in told.lamps:
		var o := OmniLight3D.new()
		o.position = Vector3(l[0], l[1], l[2])
		o.omni_range = 7.0
		o.omni_attenuation = 1.3
		o.light_energy = 0.0
		o.light_specular = 0.6
		o.light_cull_mask = 0xFFFFF & ~HOUSES
		o.distance_fade_enabled = true
		o.distance_fade_begin = 24.0
		o.distance_fade_length = 6.0
		o.set_meta("power", minf(float(l[3]), 1.4))
		lamps.append(o)
		add_child(o)


## Walls and floors as plain blocks that only throw shadows: 2,000 triangles in place of 150,000.
static func _walls(parts: Dictionary) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var box := BoxMesh.new()
	for b: Array in KvStreet.blocks():
		if b[2] in ["wall", "floor", "landing", "roof", "step"] or (b[1] as Vector3).y > 1.7 and b[2] != "rail":
			box.size = b[1] - Vector3.ONE * 0.02
			st.append_from(box, 0, Transform3D(Basis.IDENTITY, b[0]))
	for f: String in parts:
		if f.begins_with("street_row"):                       # the neighbours: their body without balconies
			var r := (parts[f] as MeshInstance3D).mesh.get_aabb()
			var z0 := r.position.z if r.end.z < WIDE else WIDE
			var z1 := minf(r.end.z, 0.0) if r.end.z < WIDE else r.end.z
			box.size = Vector3(r.size.x - 0.3, r.size.y - 0.3, z1 - z0)
			st.append_from(box, 0, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, r.get_center().y - 0.15, (z0 + z1) * 0.5)))
	var m := MeshInstance3D.new()
	m.name = "walls"
	m.mesh = st.commit()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return m


## How far eyes open at this place: 1 in the street, more in a room. By day only.
static func eyes(p: Vector3) -> float:
	for id: String in ["merchant", "works"]:
		var x := p.x if id == "merchant" else TURN - p.x
		var d := -p.z if id == "merchant" else p.z - WIDE
		var w := Vector2(18, 16) if id == "merchant" else Vector2(24, 12)
		if x > 0.4 and x < w.x - 0.4 and d > 0.4 and d < w.y - 0.4 and p.y < (12.0 if d > 5.6 or id == "works" else 8.0):
			return 2.3
	return 1.0


## All pictures of one kind above each other, packed as they are.
static func stack(kind: String) -> Texture2DArray:
	var list: Array[Image] = []
	for n: String in LAYERS:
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


func set_hour(h: Dictionary) -> void:
	var v := func(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)
	for q: Array in [["sky_light", "sky"], ["sun_light", "sun"], ["lamp_light", "lamp"], ["sky_high", "high"], ["sky_low", "low"]]:
		for m in looks:
			m.set_shader_parameter(q[0], v.call(h[q[1]]))
	var c: Color = h.lamp
	for o in lamps:
		o.light_color = Color(c.r, c.g, c.b).linear_to_srgb() if c.r <= 1.0 else (c / c.r).linear_to_srgb()
		o.light_energy = o.get_meta("power") * (c.r if c.r > 1.0 else 1.0) * 2.2
	for m in looks:
		m.set_shader_parameter("wet", h.wet)
		m.set_shader_parameter("glow", h.glow)


## What the camera stands nearest to is drawn first: the outsides from the street, from a room that room.
func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := cam.global_position
	var now := ""
	if KvStreet.eyes(p) > 1.0:
		for f: String in parts:
			if not f.contains("out_") and not f.begins_with("street") and (parts[f].mesh.get_aabb() as AABB).has_point(p):
				now += f + " "
	if now == _seen and looks[0].has_meta("told"):
		return
	_seen = now
	looks[0].set_meta("told", true)
	for f: String in parts:
		var out := f.contains("out_") or f.begins_with("street_row")
		parts[f].material_override = looks[(0 if now.contains(f + " ") else 2 if out or f.begins_with("street") else 1) if now != "" else 0 if out else 1 if f.begins_with("street") else 2]


## What stops a body: for tests, tools and whoever walks here. [centre, size, name]
static func blocks() -> Array:
	var out := []
	for id: String in ["merchant", "works"]:
		var q: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + id + ".json"))
		for b: Dictionary in q.boxes:
			var a := KvStreet.at(id, b.x0, b.y0, b.d0)
			var z := KvStreet.at(id, b.x1, b.y1, b.d1)
			out.append([(a + z) * 0.5, (a - z).abs(), b.name])
	return out


static func at(house: String, x: float, y: float, d: float) -> Vector3:
	return Vector3(x, y, -d) if house == "merchant" else Vector3(TURN - x, y, WIDE + d)
