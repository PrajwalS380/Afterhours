class_name WayLight
extends Node3D
## Shows where to go without a word (UX-009, D-1615): soft arrows of light running along the ground from your feet towards
## the goal, and a pale shaft standing where it is. Two draw calls, no shadows, no text. Fades in when you slow down or
## turn away from the goal, rests while you are clearly on your way.

const ARROWS := 7
const STEP := 1.15                       ## m between arrows
const FIRST := 1.4                       ## the first one starts this far ahead of you
const SHOWN_AFTER := 1.2                 ## s of not getting closer before it appears
const NEAR := 2.0                        ## closer than this the arrows stop: you are there

var goal := Vector3.INF:
	set(v):
		if v != goal:
			_idle = SHOWN_AFTER              # a new goal always shows itself at once
			_best = INF
		goal = v
var walker: Node3D
var still := false
var power := 0.0                         ## 0 resting … 1 shown
var _idle := 0.0
var _best := INF
var _t := 0.0
var _mm: MultiMesh
var _arrow_mat: StandardMaterial3D
var _shaft: MeshInstance3D
var _shaft_mat: StandardMaterial3D


func _ready() -> void:
	top_level = true
	still = Settings.reduced_motion()
	_arrow_mat = _glow()
	_arrow_mat.vertex_color_use_as_albedo = true
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _arrow_mesh()
	_mm.instance_count = ARROWS
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Arrows"
	mmi.multimesh = _mm
	mmi.material_override = _arrow_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-400, -20, -400), Vector3(800, 60, 800))
	add_child(mmi)
	_shaft = MeshInstance3D.new()
	_shaft.name = "Shaft"
	_shaft.mesh = _shaft_mesh()
	_shaft_mat = _glow()
	_shaft_mat.vertex_color_use_as_albedo = true
	_shaft.material_override = _shaft_mat
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shaft)
	visible = false


static func _glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	return m


## Pure: is the walker getting there? Returns [idle seconds, closest distance so far].
static func progress(idle: float, best: float, dist: float, dt: float) -> Array:
	if dist < best - 0.25:
		return [maxf(idle - dt * 3.0, 0.0), dist]
	return [minf(idle + dt, SHOWN_AFTER + 0.3), best]


func _process(dt: float) -> void:
	if walker == null or goal == Vector3.INF:
		power = move_toward(power, 0.0, dt * 3.0)
	else:
		var flat := goal - walker.global_position
		flat.y = 0.0
		var p := progress(_idle, _best, flat.length(), dt)
		_idle = p[0]
		_best = p[1]
		if flat.length() > _best + 3.0:
			_best = flat.length()              # went back: getting closer again counts from here
		var want := 1.0 if _idle >= SHOWN_AFTER else 0.22
		power = move_toward(power, want, dt * 1.6)
	visible = power > 0.01
	if not visible or walker == null or goal == Vector3.INF:
		return
	_t += dt
	_place()


func _place() -> void:
	var from := walker.global_position
	var to := goal - from
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var basis := Basis.looking_at(dir, Vector3.UP) if dist > 0.05 else Basis()
	for i in ARROWS:
		var d := FIRST + i * STEP
		var at := from + dir * d
		at.y = lerpf(from.y, goal.y, clampf(d / maxf(dist, 0.01), 0.0, 1.0)) + 0.035
		_mm.set_instance_transform(i, Transform3D(basis, at))
		var wave := 0.6 if still else 0.25 + 0.75 * pow(0.5 + 0.5 * sin(_t * 5.0 - i * 0.95), 2.0)
		var gone := clampf((dist - NEAR - d) / 0.8, 0.0, 1.0) * (1.0 - 0.5 * float(i) / ARROWS)
		_mm.set_instance_color(i, Color(1.0, 0.76, 0.36, 0.75 * wave * gone * power))
	_shaft.global_position = goal
	_shaft_mat.albedo_color = Color(1, 1, 1, power * (0.8 if still else 0.7 + 0.2 * sin(_t * 2.2)) * clampf(dist / 1.5, 0.15, 1.0))


## A flat chevron lying on the ground, pointing along -Z.
static func _arrow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var q := [Vector3(0, 0, -0.26), Vector3(0.3 * s, 0, 0.06), Vector3(0.3 * s, 0, 0.2), Vector3(0, 0, -0.1)]
		for v: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(Color.WHITE)
			st.add_vertex(q[v])
	return st.commit()


## An open tube, warm at the foot and gone by the top.
static func _shaft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := Color(1.0, 0.74, 0.34, 0.34)
	var top := Color(1.0, 0.8, 0.45, 0.0)
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		var p := [Vector3(cos(a), 0, sin(a)) * 0.55, Vector3(cos(b), 0, sin(b)) * 0.55]
		var h := Vector3(0, 2.6, 0)
		var rows := [[p[0], foot], [p[1], foot], [p[1] + h, top], [p[0], foot], [p[1] + h, top], [p[0] + h, top]]
		for r: Array in rows:
			st.set_color(r[1])
			st.add_vertex(r[0])
	return st.commit()
