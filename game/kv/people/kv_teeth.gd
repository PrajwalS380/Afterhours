class_name KvTeeth
extends MeshInstance3D
## The upper teeth behind the lip (D-1829): an open mouth was only a pink hollow. Drawn from near by, and only while it is open.

const SEEN := 6.0                        ## m
const LIP_UV := Vector2(0.905, 0.517)    ## the inner edge of the upper lip: the same corner in every MakeHuman face

static var _made := {}
static var _look: StandardMaterial3D


## `body`: the mesh of the skin, `head`: where that bone rests. Hang it on the head bone.
func setup(who: String, body: Mesh, head: Vector3) -> void:
	if not _made.has(who):
		_made[who] = _make(_lip(body) - head)
	mesh = _made[who]
	material_override = _look
	visibility_range_end = SEEN
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


static func _lip(body: Mesh) -> Vector3:
	var a := body.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var best := 0
	for i in uv.size():
		if uv[i].distance_squared_to(LIP_UV) < uv[best].distance_squared_to(LIP_UV):
			best = i
	return (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[best] * Vector3(0, 1, 1)


static func _make(lip: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x := 0.0
	for k in 5:                              # from the middle outwards: two wide ones, two smaller, a pointed one, two that go back
		var wide: float = [0.0082, 0.0064, 0.0068, 0.0062, 0.0062][k]
		var long: float = [0.0080, 0.0070, 0.0078, 0.0066, 0.0060][k]
		for side: float in [-1.0, 1.0]:
			_tooth(st, lip + Vector3(0, 0.0055, -0.0045), x + 0.0002, x + wide - 0.0002, long, side)
		x += wide
	st.generate_normals()
	var m := st.commit()
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.56, 0.50, 0.40)
	look.roughness = 0.28
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	_look = look
	return m


static func _tooth(st: SurfaceTool, at: Vector3, a: float, b: float, long: float, side: float) -> void:
	var p := func(u: float, v: float) -> Vector3:      # u along the arch, v 0 gum … 1 edge
		var x := lerpf(a, b, u)
		var round_ := 0.0009 * (1.0 - pow(2.0 * u - 1.0, 2.0))
		return at + Vector3(side * (x - 6.0 * x * x), -long * (v - 0.10 * v * pow(absf(2.0 * u - 1.0), 3.0)), round_ - 20.0 * x * x - 0.0010 * v * v)
	for i in 4:
		for j in 2:
			var c: Array[Vector3] = [p.call(i / 4.0, j / 2.0), p.call((i + 1) / 4.0, j / 2.0), p.call((i + 1) / 4.0, (j + 1) / 2.0), p.call(i / 4.0, (j + 1) / 2.0)]
			for k: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
				st.set_smooth_group(0)
				st.add_vertex(c[k])
