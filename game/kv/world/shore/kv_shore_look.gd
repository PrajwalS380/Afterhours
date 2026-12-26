class_name KvShoreLook
extends Node3D
## How the sea looks where the island ends (KvShorePlan). One mesh of water round the whole coast, one draw. It goes up and
## down with the far sea, hears of its haze and lightning, and grows with the wind.

const WIDE := 62.0                        ## m of living water before the far sea takes over
const CELL := [6.0, 4.0, 3.0]             ## m, for each picture setting

var lane: KvLane
var far: KvFar
var water := MeshInstance3D.new()
var _mat: ShaderMaterial


func setup(lane_: KvLane, far_: KvFar) -> void:
	lane = lane_
	far = far_
	name = "Shore"
	_mat = far.dress("res://game/kv/world/shore/kv_shore_sea.gdshader")
	water.name = "Sea"
	water.mesh = _sheet(CELL[clampi(Graphics.tier, 0, 2)])
	water.material_override = _mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far._sea.add_child(water)                # it sinks and rises with it


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(water) and water.get_parent() == null:
		water.free()


## `wind` m/s.
func weather(wind: float) -> void:
	_mat.set_shader_parameter("rough", clampf((wind - 3.0) / 22.0, 0.12, 1.0))


## Squares round the coast. Each corner knows how far it is to the edge of the water.
func _sheet(cell: float) -> ArrayMesh:
	var edge := KvShorePlan.land(lane.plan)
	var all: Rect2 = edge[0]
	for r: Rect2 in edge:
		all = all.merge(r)
	all = all.grow(WIDE + cell)
	var v := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	var at := {}
	var nx := ceili(all.size.x / cell)
	var nz := ceili(all.size.y / cell)
	var corner := func(i: int, j: int) -> int:
		var k := Vector2i(i, j)
		if not at.has(k):
			var p := all.position + Vector2(i, j) * cell
			at[k] = v.size()
			v.append(Vector3(p.x, KvFar.SEA + 0.03, p.y))
			uv2.append(Vector2(_off(edge, p), 0))
		return at[k]
	for i in nx:
		for j in nz:
			var m := all.position + Vector2(i + 0.5, j + 0.5) * cell
			var d := _off(edge, m)
			if d < -cell * 1.5 or d > WIDE:
				continue
			var q := [corner.call(i, j), corner.call(i + 1, j), corner.call(i + 1, j + 1), corner.call(i, j + 1)]
			idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## m outside; below 0 inside.
static func _off(lands: Array, p: Vector2) -> float:
	var best := INF
	for r: Rect2 in lands:
		var o := Vector2(maxf(r.position.x - p.x, p.x - r.end.x), maxf(r.position.y - p.y, p.y - r.end.y))
		best = minf(best, Vector2(maxf(o.x, 0.0), maxf(o.y, 0.0)).length() + minf(maxf(o.x, o.y), 0.0))
	return best
