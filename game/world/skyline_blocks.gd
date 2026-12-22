class_name SkylineBlocks
extends RefCounted
## The rest of Kalapur behind a map's fences (D-1567), built by us: housing slabs with balcony stacks and stair cores,
## stepped towers, a glass office or two, unfinished frames with their cranes, and roofs with tanks, lift rooms and
## dish aerials. Screens only, no collision. One mesh a side, so the whole city costs three draws (it was 66 boxes).

const SHADER := preload("res://game/art/shaders/skyline.gdshader")
const WINDOWS := 1.0
const BALCONY := 0.75
const PLAIN := 0.5
const GLASS := 0.25
const LAMP := 0.0
const FLOOR_M := 3.1
## Old limewash and distemper gone grey with the monsoon.
const PAINTS := [Color(0.62, 0.58, 0.5), Color(0.5, 0.55, 0.58), Color(0.66, 0.52, 0.4), Color(0.45, 0.52, 0.47), Color(0.6, 0.6, 0.6), Color(0.55, 0.46, 0.44)]

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _seed := 0.0
var _xf := Transform3D.IDENTITY


## Builds the north, west and east sides around a map `half` metres from its middle to its fence.
static func build(half: float, rng_seed := 3171) -> Node3D:
	var root := Node3D.new()
	root.name = "Skyline"
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	for side: String in ["n", "w", "e"]:
		var s := SkylineBlocks.new()
		for row in 2:
			var count := 22 if row == 0 else 26
			for i in count:
				var t := -half - 60.0 + (i + rng.randf_range(-0.25, 0.25)) * (half * 2.0 + 120.0) / (count - 1)
				var depth := half + (rng.randf_range(48.0, 110.0) if row == 0 else rng.randf_range(165.0, 270.0))
				var pos: Vector3 = {"n": Vector3(t, 0, -depth), "w": Vector3(-depth, 0, t), "e": Vector3(depth, 0, t)}[side]
				var yaw: float = {"n": 0.0, "w": PI * 0.5, "e": -PI * 0.5}[side]   # local +z looks at the map
				s._xf = Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.12, 0.12)), pos)
				s._seed = rng.randf() * 100.0
				s._block(rng, row)
		root.add_child(s._commit(side, mat))
	return root


func _block(rng: RandomNumberGenerator, row: int) -> void:
	var paint: Color = PAINTS[rng.randi() % PAINTS.size()]
	var pick := rng.randf()
	if pick < 0.5:
		_slab(rng, paint, rng.randi_range(5, 13) + row * 4)
	elif pick < 0.8:
		_stepped(rng, paint, rng.randi_range(12, 22) + row * 5)
	elif pick < 0.9:
		_office(rng, rng.randi_range(10, 20) + row * 5)
	else:
		_unfinished(rng, rng.randi_range(9, 17) + row * 4)


## A housing block: long and flat, balcony stacks standing proud, a taller stair core, washing-line parapet.
func _slab(rng: RandomNumberGenerator, paint: Color, floors: int) -> void:
	var w := rng.randf_range(24, 38)
	var d := rng.randf_range(11, 15)
	var h := floors * FLOOR_M
	_box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), paint, WINDOWS)
	var stacks := rng.randi_range(2, 4)
	for i in stacks:
		var x := (float(i) + 0.5) / stacks * w - w * 0.5
		if stacks % 2 == 1 and i == stacks / 2:
			continue
		_box(Vector3(x, h * 0.5, d * 0.5 + 0.6), Vector3(3.6, h - 0.6, 1.2), paint.lightened(0.12), BALCONY)
	_box(Vector3(0, h * 0.5 + 1.6, d * 0.5 + 0.35), Vector3(3.2, h + 3.2, 0.9), paint.darkened(0.15), WINDOWS if rng.randf() < 0.5 else PLAIN)
	_roof(rng, w, d, h, paint)


## A tower in steps: a wide foot, a tall shaft with corner balconies, a narrower crown.
func _stepped(rng: RandomNumberGenerator, paint: Color, floors: int) -> void:
	var w := rng.randf_range(16, 22)
	var d := rng.randf_range(15, 20)
	var h := floors * FLOOR_M
	var foot := FLOOR_M * rng.randi_range(2, 3)
	_box(Vector3(0, foot * 0.5, 0), Vector3(w + 8, foot, d + 6), paint.darkened(0.2), WINDOWS)
	_box(Vector3(0, h * 0.5, 0), Vector3(w, h, d), paint, WINDOWS)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * (w * 0.5 - 1.6), h * 0.5, d * 0.5 + 0.7), Vector3(3.4, h - FLOOR_M, 1.4), paint.lightened(0.15), BALCONY)
	_box(Vector3(0, h * 0.5, d * 0.5 + 0.25), Vector3(1.2, h + 1.0, 0.5), paint.darkened(0.3), PLAIN)
	var top := FLOOR_M * 2.0
	_box(Vector3(0, h + top * 0.5, 0), Vector3(w * 0.6, top, d * 0.6), paint.darkened(0.1), WINDOWS)
	_roof(rng, w * 0.6, d * 0.6, h + top, paint)
	if h > 45.0:
		_beacon(Vector3(0, h + top, 0))


func _office(rng: RandomNumberGenerator, floors: int) -> void:
	var w := rng.randf_range(20, 28)
	var h := floors * FLOOR_M
	var grey := Color(0.4, 0.45, 0.5)
	_box(Vector3(0, h * 0.5, 0), Vector3(w, h, 18), grey, GLASS)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(s * w * 0.5, h * 0.5 + 1.0, 0), Vector3(1.0, h + 2.0, 18.8), grey.lightened(0.2), PLAIN)
	_box(Vector3(0, h + 1.0, 0), Vector3(w * 0.5, 2.0, 9), grey.darkened(0.3), PLAIN)
	_box(Vector3(0, h - 0.5, 9.1), Vector3(w - 2.0, 0.35, 0.2), Color(0.12, 0.22, 0.3), LAMP)   # a cool light line under the roof
	if h > 45.0:
		_beacon(Vector3(0, h + 2.0, 0))


## A concrete frame nobody has walled yet: slabs on columns, a few site bulbs, and its tower crane.
func _unfinished(rng: RandomNumberGenerator, floors: int) -> void:
	var w := rng.randf_range(18, 26)
	var d := 14.0
	var raw := Color(0.5, 0.49, 0.46)
	var h := floors * FLOOR_M
	var walled := int(floors * rng.randf_range(0.25, 0.5))
	_box(Vector3(0, walled * FLOOR_M * 0.5, 0), Vector3(w - 0.8, walled * FLOOR_M, d - 0.8), raw.darkened(0.15), PLAIN)
	_box(Vector3(0, h * 0.5, 0), Vector3(5, h + 2.0, 5), raw.darkened(0.35), PLAIN)                    # lift shaft
	for f in range(walled, floors + 1):
		_box(Vector3(0, f * FLOOR_M, 0), Vector3(w, 0.35, d), raw, PLAIN)
		if f < floors and rng.randf() < 0.35:
			_box(Vector3(rng.randf_range(-0.4, 0.4) * w, f * FLOOR_M + 2.5, d * 0.3), Vector3(0.35, 0.3, 0.35), Color(1.0, 0.72, 0.4), LAMP)
	for i in 5:
		for z: float in [-1.0, 1.0]:
			_box(Vector3((i / 4.0 - 0.5) * (w - 0.7), h * 0.5, z * (d * 0.5 - 0.35)), Vector3(0.6, h + 1.0, 0.6), raw.darkened(0.1), PLAIN)
	var cx := w * 0.5 + 3.0
	var ch := h + 14.0
	var yellow := Color(0.7, 0.5, 0.15)
	_box(Vector3(cx, ch * 0.5, 0), Vector3(1.3, ch, 1.3), yellow, PLAIN)
	_box(Vector3(cx - 11.0, ch, 0), Vector3(36.0, 0.9, 0.9), yellow, PLAIN)
	_box(Vector3(cx + 6.0, ch - 1.2, 0), Vector3(3.0, 2.0, 1.4), raw, PLAIN)
	_box(Vector3(cx, ch + 3.0, 0), Vector3(0.7, 6.0, 0.7), yellow, PLAIN)
	_beacon(Vector3(cx, ch + 6.0, 0))


func _roof(rng: RandomNumberGenerator, w: float, d: float, h: float, paint: Color) -> void:
	for s: float in [-1.0, 1.0]:                                       # parapet
		_box(Vector3(0, h + 0.5, s * (d * 0.5 - 0.1)), Vector3(w, 1.0, 0.25), paint.lightened(0.1), PLAIN)
		_box(Vector3(s * (w * 0.5 - 0.1), h + 0.5, 0), Vector3(0.25, 1.0, d), paint.lightened(0.1), PLAIN)
	_box(Vector3(rng.randf_range(-0.2, 0.2) * w, h + 1.6, 0), Vector3(4.2, 3.2, 4.0), paint.darkened(0.2), PLAIN)   # lift room
	for i in rng.randi_range(1, 3):                                    # water tanks on legs
		var at := Vector3(rng.randf_range(-0.38, 0.38) * w, h + 1.9, rng.randf_range(-0.25, 0.25) * d)
		_box(at, Vector3(2.0, 1.7, 2.0), Color(0.12, 0.12, 0.13) if rng.randf() < 0.6 else paint.darkened(0.3), PLAIN)
		_box(at + Vector3(0, -1.3, 0), Vector3(1.4, 1.0, 1.4), paint.darkened(0.5), PLAIN)
	_box(Vector3(w * 0.3, h + 3.0, -d * 0.2), Vector3(0.18, 6.0, 0.18), Color(0.3, 0.3, 0.32), PLAIN)               # aerial


func _beacon(at: Vector3) -> void:
	_box(at + Vector3(0, 0.6, 0), Vector3(0.8, 0.8, 0.8), Color(1.0, 0.1, 0.07), LAMP)


## Four walls and a top (nobody sees the underside).
func _box(at: Vector3, size: Vector3, paint: Color, kind: float) -> void:
	var h := size * 0.5
	var base := at.y - h.y
	for f: Array in [[Vector3(0, 0, 1), Vector3(1, 0, 0), h.z, h.x], [Vector3(0, 0, -1), Vector3(-1, 0, 0), h.z, h.x],
			[Vector3(1, 0, 0), Vector3(0, 0, -1), h.x, h.z], [Vector3(-1, 0, 0), Vector3(0, 0, 1), h.x, h.z]]:
		var n: Vector3 = f[0]
		var r: Vector3 = (f[1] as Vector3) * float(f[3])
		var c := at + n * float(f[2])
		_quad(c - r - Vector3(0, h.y, 0), c + r - Vector3(0, h.y, 0), c + r + Vector3(0, h.y, 0), c - r + Vector3(0, h.y, 0), n, Vector2(float(f[3]) * 2.0, base), size.y, paint, kind)
	var t := at + Vector3(0, h.y, 0)
	_quad(t + Vector3(-h.x, 0, h.z), t + Vector3(h.x, 0, h.z), t + Vector3(h.x, 0, -h.z), t + Vector3(-h.x, 0, -h.z), Vector3.UP, Vector2(size.x, base + size.y), 0.0, paint, LAMP if kind == LAMP else PLAIN)


## bl, br, tr, tl seen from outside. `m` = (width, height of the foot).
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, m: Vector2, tall: float, paint: Color, kind: float) -> void:
	var p := [a, d, c, a, c, b]
	var uv := [Vector2(0, m.y), Vector2(0, m.y + tall), Vector2(m.x, m.y + tall), Vector2(0, m.y), Vector2(m.x, m.y + tall), Vector2(m.x, m.y)]
	for i in 6:
		_v.append(_xf * (p[i] as Vector3))
		_n.append(_xf.basis * n)
		_c.append(Color(paint.r, paint.g, paint.b, kind))
		_uv.append(uv[i])
		_uv2.append(Vector2(m.x, _seed))


func _commit(side: String, mat: Material) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "City_" + side
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
