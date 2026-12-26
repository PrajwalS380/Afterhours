class_name KvBakedBuild
extends KvSheetBuild
## A place whose light was worked out before (K-50): tools/kv/baked/bake.sh follows the light of all its lamps and windows
## round the room, and every corner keeps what reached it as one colour of three bytes. The shape itself is still made in code,
## so a whole hall costs the app some 60 KB. The corners come in the same order each time: that is how each finds its light.
##   var b := KvBakedBuild.new(KvBakedBuild.read("res://…/armoury_hall.light"))
##   b.on("slab"); b.sheet(…)

const MOST := 3.2                        ## a stored 255 means so much light

var light := PackedByteArray()
var points := PackedVector3Array()       ## only without light, for the tool: three for each triangle
var outs := PackedVector3Array()
var tints := PackedColorArray()
var layers := PackedInt32Array()
var ids := PackedInt32Array()
var many := 0                            ## different corners so far
var fit := true                          ## false: the light belongs to another shape
var tell := false
var _of := {}


func _init(light_ := PackedByteArray(), tell_ := false) -> void:
	super()
	light = light_
	tell = tell_
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA8_UNORM)


static func read(path: String) -> PackedByteArray:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return PackedByteArray()
	var n := f.get_32()
	return f.get_buffer(f.get_length() - 4).decompress(n, FileAccess.COMPRESSION_ZSTD)


## Everything here stands in a room with stored light.
func on(surface: Variant, dry := 1.0, shine := 0.0, _room := true) -> KvSheetBuild:
	return super.on(surface, dry, shine, true)


func corner(p: Vector3, out: Vector3, c: Color, uv := Vector2.ZERO) -> void:
	var layer := int(uv2.x)
	if layer == GLASS or layer == WINDOW:                    # they give light, they get none
		if tell:
			_note(p, out, c, layer, 0)
		super.corner(p, out, c, uv)
		return
	var k := (roundi(p.x * 100.0) + 32768) | (roundi(p.y * 100.0) + 8192) << 16 | (roundi(p.z * 100.0) + 32768) << 30 | (roundi(out.x * 7.0) + 8) << 46 | (roundi(out.y * 7.0) + 8) << 50 | (roundi(out.z * 7.0) + 8) << 54
	var i: int = _of.get(k, -1)
	if i < 0:
		i = many
		_of[k] = i
		many += 1
	if tell:
		_note(p, out, c, layer, i)
	elif i * 3 + 2 < light.size():
		st.set_custom(0, Color(light[i * 3] / 255.0, light[i * 3 + 1] / 255.0, light[i * 3 + 2] / 255.0))
	else:
		fit = false
		st.set_custom(0, Color(0.3, 0.3, 0.3))
	super.corner(p, out, c, uv)


func _note(p: Vector3, out: Vector3, c: Color, layer: int, i: int) -> void:
	points.append(p)
	outs.append(out)
	tints.append(c)
	layers.append(layer)
	ids.append(i)


## The shape in the scene, on a layer of its own: real lamps that leave this layer out don't light it a second time.
static func stand(a: Array, to: Node3D, n: String, layer: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = n
	m.mesh = mesh_of(a)
	m.material_override = KvHouseSheet.material(false, "_baked")
	m.set_instance_shader_parameter("under", Color(0.62, 0.58, 0.50, 0.25))
	m.set_instance_shader_parameter("room_light", Color(1.0, 1.0, 1.0, MOST))
	m.set_instance_shader_parameter("lamps_on", 1.0)
	m.layers = layer
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(m)
	return m


## Shadows of people where the light is stored: one lamp twice, once with shadows and once taken away again. What is left is
## only the shadow. Give both the same place and strength.
static func shade(to: Node3D, layer: int) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for k in 2:
		var o := OmniLight3D.new()
		o.light_color = Color(1.0, 0.88, 0.74)
		o.omni_range = 7.0
		o.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		o.light_specular = 0.0
		o.light_cull_mask = layer
		o.shadow_enabled = k == 0
		o.shadow_blur = 1.0
		o.light_negative = k == 1
		o.visible = false
		to.add_child(o)
		out.append(o)
	return out


# ---------------------------------------------------------------- shapes a hall needs

func tri(a: Vector3, b: Vector3, c: Vector3, out: Vector3, k: Color) -> void:
	var u := Vector3.UP.cross(out)
	u = u.normalized() if u.length() > 0.1 else Vector3.RIGHT
	var v := out.cross(u)
	var list := [a, b, c] if (b - a).cross(c - a).dot(out) < 0.0 else [a, c, b]
	for p: Vector3 in list:
		corner(p, out, k, Vector2(p.dot(u), p.dot(v)))
	count += 1


## The flat ring between a round hole and the outline `rim` round it, both seen from `out`. rim: points, one for each of `hole`.
func between(hole: Array, rim: Array, out: Vector3, k: Color, closed := false) -> void:
	for i in hole.size() - (0 if closed else 1):
		var j := (i + 1) % hole.size()
		if hole[i].distance_to(rim[i]) > 0.002:
			tri(hole[i], rim[i], rim[j], out, k)
		if hole[j].distance_to(rim[j]) > 0.002:
			tri(hole[i], rim[j], hole[j], out, k)


## The half circle over an opening: points from its left end to its right one, seen from `out`.
static func arch(mid: Vector3, way: Vector3, r: float, parts := 10, high := 1.0) -> Array:
	var l := []
	for i in parts + 1:
		var a := PI - PI * i / parts
		l.append(mid + way * cos(a) * r + Vector3(0, sin(a) * r * high, 0))
	return l


## Fills the two corners over such an arch up to the straight top of a hole, and gives the arch its depth.
func arched(mid: Vector3, way: Vector3, r: float, out: Vector3, deep: float, k: Color, high := 1.0, parts := 10) -> void:
	var l := arch(mid, way, r, parts, high)
	var top := []
	for i in l.size():
		var a := PI - PI * i / parts
		var x := clampf(cos(a) * 1.5, -1.0, 1.0)
		var y := clampf(sin(a) * 1.5, 0.0, 1.0)
		top.append(mid + way * x * r + Vector3(0, y * r * high, 0))
	between(l, top, out, k)
	for i in parts:
		var a := PI - PI * (i + 0.5) / parts
		var n := (way * -cos(a) + Vector3(0, -sin(a), 0)).normalized()
		quad([l[i], l[i + 1], l[i + 1] - out * deep, l[i] - out * deep], n, k)
