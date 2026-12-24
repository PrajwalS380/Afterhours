class_name KvPanes
extends Node3D
## Glass in the narrow windows of the lane (K-33): old panes, a little green, with rain on them. The first shot leaves a hole
## and a star of cracks, the second brings the pane down: only teeth stay in the frame. One draw for all of them.
## No body, as before: whatever goes through an open window goes through a pane too, and leaves it broken.

signal falls(where: Transform3D, size: Vector2, way: Vector3)

const WIDEST := 1.5                      ## m: wider openings are counters, they stay open
const BEHIND := 0.17                     ## m into the wall

class Pane:
	var where := Transform3D.IDENTITY    ## its middle, z out to the street
	var size := Vector2.ONE
	var house := ""
	var shots: Array[Vector2] = []       ## 0 to 1 across it
	var weight := 0.0
	var gone := false

var all: Array[Pane] = []
var drawn: MultiMeshInstance3D
var skin: ShaderMaterial


func setup(lane: KvLane) -> void:
	name = "Panes"
	drawn = MultiMeshInstance3D.new()
	skin = ShaderMaterial.new()
	var ids := lane.houses.keys()
	ids.sort()
	for id: String in ids:
		var h: KvHouse = lane.houses[id]
		for box in KvLane.panes(h.told.blocks):
			if box.size.x > WIDEST or box.size.x < 0.4:
				continue
			var p := Pane.new()
			p.house = id
			p.size = Vector2(box.size.x, box.size.y)
			var c := box.get_center()
			p.where = h.transform * Transform3D(Basis.IDENTITY, Vector3(c.x, c.y, -BEHIND))
			all.append(p)
	skin.shader = preload("res://game/kv/world/cover/kv_panes.gdshader")
	skin.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))
	KvFog.join(skin)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = all.size()
	for i in all.size():
		mm.set_instance_transform(i, Transform3D(all[i].where.basis.scaled_local(Vector3(all[i].size.x, all[i].size.y, 1.0)), all[i].where.origin))
	mm.custom_aabb = AABB(Vector3(-30, -5, -30), Vector3(180, 50, 60))
	drawn.multimesh = mm
	drawn.material_override = skin
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	for i in all.size():
		_tell(i)


func rain(wet: float) -> void:
	skin.set_shader_parameter("wet", wet)


## → [{at, normal, kind, far}] of the panes it went through.
func shot(from: Vector3, way: Vector3, far: float, weight := 1.0) -> Array:
	var out := []
	for i in all.size():
		var p := all[i]
		if p.gone or p.where.origin.distance_squared_to(from) > (far + 2.0) * (far + 2.0):
			continue
		var back := p.where.affine_inverse()
		var a := back * from
		var d := back.basis * way
		if absf(d.z) < 0.001:
			continue
		var s := -a.z / d.z
		if s < 0.0 or s > far + 0.02:
			continue
		var at := (a + d * s) / Vector3(p.size.x, p.size.y, 1.0)
		if absf(at.x) > 0.5 or absf(at.y) > 0.5:
			continue
		p.weight += weight
		if p.shots.size() < 2:
			p.shots.append(Vector2(at.x + 0.5, at.y + 0.5))
		if p.shots.size() > 1 and p.weight >= 1.9:
			p.gone = true
			falls.emit(p.where, p.size, way)
		_tell(i)
		out.append({"at": from + way * s, "normal": p.where.basis.z * -signf(d.z), "kind": "glass", "far": s, "house": p.house})
	return out


## COLOR: both holes. INSTANCE_CUSTOM: how wide, how high, its own number, 0 whole, 1 or 2 holes, 3 gone.
func _tell(i: int) -> void:
	var p := all[i]
	var a := p.shots[0] if p.shots.size() > 0 else Vector2(-1, -1)
	var b := p.shots[1] if p.shots.size() > 1 else Vector2(-1, -1)
	drawn.multimesh.set_instance_color(i, Color(a.x, a.y, b.x, b.y))
	drawn.multimesh.set_instance_custom_data(i, Color(p.size.x, p.size.y, KvCover._number(p.where.origin), 3.0 if p.gone else float(p.shots.size())))
