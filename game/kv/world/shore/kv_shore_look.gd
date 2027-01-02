class_name KvShoreLook
extends Node3D
## How the sea looks where the island ends (KvShorePlan). One mesh of water round the whole coast, one draw. It goes up and
## down with the far sea, hears of its haze and lightning, and grows with the wind.

const WIDE := 62.0                        ## m of living water before the far sea takes over
const CELL := [6.0, 4.0, 3.0]             ## m, for each picture setting

var lane: KvLane
var far: KvFar
var water := MeshInstance3D.new()
var surf := AudioStreamPlayer3D.new()     ## walks along the coast with you: always where it is nearest
var _mat: ShaderMaterial
static var brine: ShaderMaterial         ## the same one, for what mirrors itself in the Salt Pans (KvLandCoverLook)
var _lands := []


func setup(lane_: KvLane, far_: KvFar) -> void:
	lane = lane_
	far = far_
	name = "Shore"
	_mat = far.dress("res://game/kv/world/shore/kv_shore_sea.gdshader")
	brine = _mat
	if KvGroundPlan.wanted:
		var n := KvGroundPlan.N
		_mat.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF, KvGroundPlan.the().high.to_byte_array())))
	water.name = "Sea"
	water.mesh = _sheet(CELL[clampi(Graphics.tier, 0, 2)])
	water.material_override = _mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lands = KvShorePlan.land(lane.plan)
	var sea: AudioStreamWAV = load("res://game/kv/world/shore/surf.wav")
	sea.loop_mode = AudioStreamWAV.LOOP_FORWARD                              # import settings of sounds aren't in the repo
	sea.loop_end = int(sea.get_length() * sea.mix_rate)
	surf.stream = sea
	surf.bus = KvSound.WORLD
	surf.unit_size = 9.0
	surf.max_distance = 75.0
	surf.autoplay = DisplayServer.get_name() != "headless"
	add_child(surf)
	far._sea.add_child(water)                # it sinks and rises with it


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n: Variant in [water, surf]:
			if is_instance_valid(n) and (n as Node).get_parent() == null:
				(n as Node).free()


## `wind` m/s.
func weather(wind: float) -> void:
	var rough := clampf((wind - 3.0) / 22.0, 0.12, 1.0)
	_mat.set_shader_parameter("rough", rough)
	surf.volume_db = lerpf(-15.0, -5.0, rough) - (60.0 if far.run_out > 0.3 else 0.0)
	surf.pitch_scale = lerpf(0.94, 1.06, rough)


func hear(eye: Vector3) -> void:
	var best := INF
	if not _lands.is_empty() and _lands[0] is KvGroundPlan:
		var o := KvGroundPlan.the().off_shore(eye.x, eye.z)
		var to := Vector3(eye.x, KvFar.SEA, eye.z)
		for i in 3:                                    # down the field of distances to where it is 0
			var a: Array = _way_to_water(to)
			to += a[0] * a[1]
		if absf(o) < 80.0:
			surf.position = Vector3(to.x, KvFar.SEA, to.z)
		return
	for r: Rect2 in _lands:
		var p := shore_at(r, Vector2(eye.x, eye.z))
		if _off(_lands, p) > -0.01 and p.distance_to(Vector2(eye.x, eye.z)) < best:       # not where two pieces of land meet
			best = p.distance_to(Vector2(eye.x, eye.z))
			surf.position = Vector3(p.x, KvFar.SEA, p.y)


## [the way to the water's edge, m]
func _way_to_water(p: Vector3) -> Array:
	var g := KvGroundPlan.the()
	var d := g.off_shore(p.x, p.z)
	var way := Vector3(g.off_shore(p.x + 3.0, p.z) - g.off_shore(p.x - 3.0, p.z), 0, g.off_shore(p.x, p.z + 3.0) - g.off_shore(p.x, p.z - 3.0))
	return [way.normalized(), -d]


## The nearest point on the rim of a piece of land, from inside or outside.
static func shore_at(r: Rect2, p: Vector2) -> Vector2:
	var q := p.clamp(r.position, r.end)
	if q != p:
		return q
	var d := [p.x - r.position.x, r.end.x - p.x, p.y - r.position.y, r.end.y - p.y]
	match d.find(d.min()):
		0: q.x = r.position.x
		1: q.x = r.end.x
		2: q.y = r.position.y
		_: q.y = r.end.y
	return q


## Squares round the coast. Each corner knows how far it is to the edge of the water.
func _sheet(cell: float) -> ArrayMesh:
	var edge := KvShorePlan.land(lane.plan)
	var all := Rect2(KvGroundPlan.X0, KvGroundPlan.Z0, KvGroundPlan.SIZE, KvGroundPlan.SIZE) if lane.plan.wide else edge[0] as Rect2
	for r: Variant in edge:
		if r is Rect2:
			all = all.merge(r)
	if lane.plan.wide:
		cell *= 1.6                                        # a coast four times as long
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
	for r: Variant in lands:
		if r is KvGroundPlan:
			best = minf(best, r.off_shore(p.x, p.y))
			continue
		var o := Vector2(maxf(r.position.x - p.x, p.x - r.end.x), maxf(r.position.y - p.y, p.y - r.end.y))
		best = minf(best, Vector2(maxf(o.x, 0.0), maxf(o.y, 0.0)).length() + minf(maxf(o.x, o.y), 0.0))
	return best
