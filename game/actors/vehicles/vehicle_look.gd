class_name VehicleLook
extends Node3D
## How a vehicle looks (SYS-W12), built in code from its VehicleData (no editor, no real car's lines or badges):
##   • the lower body: its side profile pushed out to the full width, edges drawn in toward the top (a rounded
##     shoulder), in wet clear-coated paint that picks up the street lights;
##   • the glasshouse (cabin profile): tinted glass with a painted roof, or a canvas hood on an auto-rickshaw;
##   • wheels: tyre and rim in one mesh each (one draw call), front ones steer, all of them roll;
##   • head and tail lights that glow, and real headlight beams while the engine is on (Medium/High only).
## About 9 draw calls per car with the engine off (6 vehicles in view ≈ 55, AC4).

const SHOULDER := 0.12          ## the body's top edge is drawn in by this much on each side
const LIGHT_RANGE := 26.0

var data: VehicleData
var _wheels: Array[Node3D] = []        ## [front-left, front-right, rear-left, rear-right] (or bike: front, rear)
var _spin := 0.0
var _beams: Array[SpotLight3D] = []
var _head_mat: StandardMaterial3D
var _tail_mat: StandardMaterial3D
var _engine_on := false
var _body_mat: StandardMaterial3D
var _tilt := Vector3.ZERO

static var _mats := {}


static func build(d: VehicleData) -> VehicleLook:
	var l: VehicleLook = BikeLook.new() if d.kind == "bike" else (CarLook.new() if d.kind == "car" else (AutoLook.new() if d.kind == "auto" else VehicleLook.new()))
	l.name = "Look"
	l.data = d
	l._build()
	return l


## Builds each listed model's look once and throws it away, so its meshes are cached before anyone sees it
## (a part-built car takes ~0.4 s the first time on a desktop, more on a phone; a copy after that is free).
static func prewarm(ids: Array) -> void:
	var done := {}
	for id: String in ids:
		if done.has(id):
			continue
		done[id] = true
		var d := load("res://game/data/vehicles/%s.tres" % id) as VehicleData
		if d and d.kind != "boat":
			build(d).free()


func _build() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = data.paint
	_body_mat.metallic = 0.55
	_body_mat.roughness = 0.32
	_body_mat.clearcoat_enabled = true
	_body_mat.clearcoat = 0.9
	_body_mat.clearcoat_roughness = 0.15
	var hw := data.width * 0.5
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = _extrude(data.body_profile, hw, hw - SHOULDER, _body_mat)
	add_child(body)
	if not data.cabin_profile.is_empty():
		var cw := hw - data.cabin_inset
		var glass := MeshInstance3D.new()
		glass.name = "Cabin"
		glass.mesh = _extrude(data.cabin_profile, cw, cw - 0.16, _mat(data.cabin_material))
		add_child(glass)
		var roof := _roof_profile(data.cabin_profile)
		if not roof.is_empty():
			var r := MeshInstance3D.new()
			r.name = "Roof"
			r.mesh = _extrude(roof, cw - 0.14, cw - 0.2, _body_mat if data.cabin_material == "glass" else _mat("canvas"))
			r.position.y = 0.012
			add_child(r)
	_lights()
	_build_wheels()
	for c in get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visibility_range_end = 160.0
	set_engine(false)


## A material shared by every vehicle.
static func _mat(id: String) -> StandardMaterial3D:
	if _mats.has(id):
		return _mats[id]
	var m := StandardMaterial3D.new()
	match id:
		"glass":
			m.albedo_color = Color(0.03, 0.04, 0.05)
			m.metallic = 0.9
			m.roughness = 0.04             # mirror-like: the wet city's lights slide across it
		"canvas":
			m.albedo_color = Color(0.06, 0.06, 0.055)
			m.roughness = 0.9
		"wheel":
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.75
			m.metallic = 0.3
		"dark":
			m.albedo_color = Color(0.02, 0.02, 0.02)
			m.roughness = 0.8
	_mats[id] = m
	return m


## The profile pushed out to ±`half` at the bottom and ±`top_half` at its highest point (a rounded shoulder).
## Profile x (forward) becomes −z.
static func _extrude(profile: PackedVector2Array, half: float, top_half: float, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := INF
	var hi := -INF
	for p in profile:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var w := func(y: float) -> float:
		return lerpf(half, top_half, clampf((y - lo) / maxf(hi - lo, 0.01), 0.0, 1.0) ** 2.0)
	var tris := Geometry2D.triangulate_polygon(profile)
	for side in [-1.0, 1.0]:
		for i in range(0, tris.size(), 3):
			var idx := [tris[i], tris[i + 1], tris[i + 2]]
			if side > 0.0:
				idx.reverse()
			for k in idx:
				var p := profile[k]
				st.add_vertex(Vector3(side * w.call(p.y), p.y, -p.x))
	var n := profile.size()
	var ccw := _area(profile) > 0.0
	for i in n:
		var a := profile[i]
		var b := profile[(i + 1) % n]
		var a_l := Vector3(-w.call(a.y), a.y, -a.x)
		var a_r := Vector3(w.call(a.y), a.y, -a.x)
		var b_l := Vector3(-w.call(b.y), b.y, -b.x)
		var b_r := Vector3(w.call(b.y), b.y, -b.x)
		var quad := [a_l, b_l, b_r, a_l, b_r, a_r] if ccw else [a_l, b_r, b_l, a_l, a_r, b_r]
		for v in quad:
			st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _area(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		s += a.x * b.y - b.x * a.y
	return s * 0.5


## The top 7 cm of the cabin: the painted roof.
static func _roof_profile(cabin: PackedVector2Array) -> PackedVector2Array:
	var hi := -INF
	var x0 := INF
	var x1 := -INF
	for p in cabin:
		hi = maxf(hi, p.y)
		x0 = minf(x0, p.x)
		x1 = maxf(x1, p.x)
	var band := PackedVector2Array([Vector2(x0 - 1, hi - 0.07), Vector2(x1 + 1, hi - 0.07), Vector2(x1 + 1, hi + 1),
			Vector2(x0 - 1, hi + 1)])
	var cut := Geometry2D.intersect_polygons(cabin, band)
	return cut[0] if not cut.is_empty() else PackedVector2Array()


func _lights() -> void:
	_head_mat = StandardMaterial3D.new()
	_head_mat.albedo_color = Color(0.9, 0.9, 0.85)
	_head_mat.emission_enabled = true
	_head_mat.emission = Color(1.0, 0.95, 0.82)
	_tail_mat = StandardMaterial3D.new()
	_tail_mat.albedo_color = Color(0.35, 0.02, 0.02)
	_tail_mat.emission_enabled = true
	_tail_mat.emission = Color(1.0, 0.05, 0.03)
	var front := _end_point(true)
	var back := _end_point(false)
	var xs := [0.0] if data.kind != "car" else [-data.width * 0.36, data.width * 0.36]
	for x in xs:
		_lamp(Vector3(x, front.y, front.z), Vector3(0.24 if data.kind == "car" else 0.16, 0.09, 0.04), _head_mat)
		_lamp(Vector3(x * 1.05, back.y, back.z), Vector3(0.22 if data.kind == "car" else 0.1, 0.07, 0.04), _tail_mat)
	if Greybox.use_realism():
		var beam_xs := xs if data.kind == "car" else [0.0]
		for x in beam_xs:
			var s := SpotLight3D.new()
			s.light_color = Color(1.0, 0.94, 0.8)
			s.spot_range = LIGHT_RANGE
			s.spot_angle = 28.0
			s.spot_attenuation = 1.2
			s.light_energy = 3.0
			s.shadow_enabled = false
			s.position = Vector3(x, front.y, front.z - 0.05)
			s.rotation.x = deg_to_rad(-6.0)
			add_child(s)
			_beams.append(s)


## Where the lamps sit: on the profile's nose (front) or tail, a little above the bumper.
func _end_point(front: bool) -> Vector3:
	var best := Vector2(0, 0)
	var lo := INF
	var hi := -INF
	for p in data.body_profile:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var y := lerpf(lo, hi, 0.62)
	var reach := -INF
	for p in data.body_profile:
		var x := p.x if front else -p.x
		if absf(p.y - y) < (hi - lo) * 0.45 and x > reach:
			reach = x
			best = p
	return Vector3(0, y, -best.x + (-0.01 if front else 0.01))


func _lamp(at: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _build_wheels() -> void:
	var r := data.wheel_radius
	var half_wb := data.wheelbase * 0.5
	var spots: Array = []
	if data.kind == "bike":
		spots = [Vector3(0, r, -half_wb), Vector3(0, r, half_wb)]
	elif data.three_wheeler:
		var t3 := maxf(data.track * 0.5, data.width * 0.5 - 0.06)
		spots = [Vector3(0, r, -half_wb), Vector3(-t3, r, half_wb), Vector3(t3, r, half_wb)]
	else:
		var t := maxf(data.track * 0.5, data.width * 0.5 - 0.07)   # tyres flush with the body sides
		spots = [Vector3(-t, r, -half_wb), Vector3(t, r, -half_wb), Vector3(-t, r, half_wb), Vector3(t, r, half_wb)]
	var mesh := _wheel_mesh(r, 0.12 if data.kind == "bike" else 0.2)
	for p: Vector3 in spots:
		var pivot := Node3D.new()                 # steers (front) around y
		pivot.position = p
		add_child(pivot)
		var w := MeshInstance3D.new()             # rolls around x
		w.mesh = mesh
		w.visibility_range_end = 120.0
		pivot.add_child(w)
		_wheels.append(pivot)


## A tyre with a rim, one mesh, coloured by vertex (one draw call per wheel).
static func _wheel_mesh(r: float, width: float) -> ArrayMesh:
	var key := "wheel_%.2f_%.2f" % [r, width]
	if _mats.has(key):
		return _mats[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 16
	var tyre := Color(0.035, 0.035, 0.038)
	var rim := Color(0.42, 0.43, 0.45)
	var rim_r := r * 0.62
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var c0 := Vector2(cos(a0), sin(a0))
		var c1 := Vector2(cos(a1), sin(a1))
		# tread
		_quad(st, tyre, Vector3(-width / 2, c0.y * r, c0.x * r), Vector3(width / 2, c0.y * r, c0.x * r),
				Vector3(width / 2, c1.y * r, c1.x * r), Vector3(-width / 2, c1.y * r, c1.x * r))
		for s: float in [-1.0, 1.0]:
			var x: float = s * width / 2
			var xi: float = s * width * 0.3
			# sidewall (tyre) and the rim face, set in a little
			_quad(st, tyre, Vector3(x, c0.y * r, c0.x * r), Vector3(x, c1.y * r, c1.x * r),
					Vector3(x, c1.y * rim_r, c1.x * rim_r), Vector3(x, c0.y * rim_r, c0.x * rim_r), s < 0)
			_tri(st, rim, Vector3(xi, 0, 0), Vector3(xi, c0.y * rim_r, c0.x * rim_r), Vector3(xi, c1.y * rim_r, c1.x * rim_r), s < 0)
			_quad(st, rim, Vector3(x, c0.y * rim_r, c0.x * rim_r), Vector3(x, c1.y * rim_r, c1.x * rim_r),
					Vector3(xi, c1.y * rim_r, c1.x * rim_r), Vector3(xi, c0.y * rim_r, c0.x * rim_r), s > 0)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat("wheel"))
	_mats[key] = mesh
	return mesh


static func _quad(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, cc: Vector3, d: Vector3, flip := false) -> void:
	_tri(st, c, a, b, cc, flip)
	_tri(st, c, a, cc, d, flip)


static func _tri(st: SurfaceTool, c: Color, a: Vector3, b: Vector3, d: Vector3, flip := false) -> void:
	for v in ([a, d, b] if flip else [a, b, d]):
		st.set_color(c)
		st.add_vertex(v)


func set_engine(on: bool) -> void:
	_engine_on = on
	_head_mat.emission_energy_multiplier = 3.0 if on else 0.0
	_tail_mat.emission_energy_multiplier = 1.4 if on else 0.1
	for b in _beams:
		b.visible = on


## Damage you can see: grey smoke from the engine below a third of health, black smoke and dull paint when wrecked.
var _smoke: CPUParticles3D
var _wreck_shown := false


func _show_damage(v: Vehicle) -> void:
	var share := v.health / maxf(data.health, 1.0)
	if share < 0.34 and _smoke == null:
		_smoke = CPUParticles3D.new()
		_smoke.amount = 18
		_smoke.lifetime = 2.2
		_smoke.local_coords = false
		_smoke.direction = Vector3.UP
		_smoke.spread = 18.0
		_smoke.initial_velocity_min = 0.8
		_smoke.initial_velocity_max = 1.6
		_smoke.gravity = Vector3(0, 0.4, 0)
		_smoke.scale_amount_min = 0.5
		_smoke.scale_amount_max = 1.3
		var q := QuadMesh.new()
		q.size = Vector2(0.9, 0.9)
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.3, 0.3, 0.31, 0.45)
		m.albedo_texture = _puff()
		q.material = m
		_smoke.mesh = q
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.8))
		fade.set_color(1, Color(1, 1, 1, 0.0))
		_smoke.color_ramp = fade
		var front := _end_point(true)
		_smoke.position = Vector3(0, front.y + 0.2, front.z + 0.6)
		_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_smoke)
	if v.health <= 0.0 and not _wreck_shown:
		_wreck_shown = true
		_body_mat.albedo_color = data.paint.darkened(0.6)
		_body_mat.clearcoat = 0.1
		_body_mat.roughness = 0.8
		if _smoke:
			((_smoke.mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color(0.05, 0.05, 0.05, 0.55)
			_smoke.amount = 28


## Dents, chipped paint and starred glass (C-16): the surfaces that know `hurt` show how much health is gone. Looks only.
var _hurt := 0.0


func _show_hurt(v: Vehicle) -> void:
	var h := snappedf(clampf(1.0 - v.health / maxf(data.health, 1.0), 0.0, 1.0), 0.05)
	if h == _hurt:
		return
	_hurt = h
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.set_instance_shader_parameter("hurt", h)


## The surface of cars and boats (vehicle_finish.gdshader), one for each `key` with its own measures.
static func finish(key: String, sizes: Dictionary) -> ShaderMaterial:
	key = "finish:" + key
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/art/shaders/vehicle_finish.gdshader")
		m.set_shader_parameter("grain_tex", PartKit.grain_texture())
		m.set_shader_parameter("soft_tex", NightKit.noise(0.02, 256))
		for k: String in sizes:
			m.set_shader_parameter(k, sizes[k])
		_mats[key] = m
	return _mats[key]


## A small lamp's glowing material (its own, so it can be switched on and off).
static func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.6)
	m.emission_enabled = true
	m.emission = c
	return m


## A soft round puff (bright middle fading to nothing), shared.
static func _puff() -> Texture2D:
	if _mats.has("puff"):
		return _mats["puff"]
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 15.5
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 1.6))
	var t := ImageTexture.create_from_image(img)
	_mats["puff"] = t
	return t


## Where someone in `seat` sits and holds on, in the look's own space (D-1606): `hips` (the hip joints' height above the
## seat is in it), `recline` (rad, + leans back), `feet` and `hands` as [left, right] ankles and palms, `bars` the way
## each thumb points along what it holds, `grip` 0 = resting, 1 = closed round it. `floor_y` is where the soles stand. Vehicles with a wheel or bars put the driver's hands on them (their own versions).
func seating(seat: int, _v: Vehicle) -> Dictionary:
	var s := data.seats[seat]
	return _sit(s, 0.14, floor_height(), 0.42)


## Puts `human` in `seat`, moving and leaning with the vehicle (players and the city's drivers).
func seat_person(human: StandInHuman, seat: int, v: Vehicle) -> void:
	var s := seating(seat, v)
	var feet := data.seats[seat] - Vector3(0, 0.5, 0)      # where a seated person's body starts
	var own := {"recline": s.recline, "hips": (s.hips as Vector3) - feet, "feet": [], "hands": [],
		"bars": s.bars, "grip": s.grip, "look": clampf(v.steer * 0.9, -0.5, 0.5) if seat == 0 else 0.0}
	for i in 2:
		own.feet.append((s.feet[i] as Vector3) - feet)
		own.hands.append((s.hands[i] as Vector3) - feet)
	human.seating = own
	human.pose = StandInHuman.Pose.SIT
	# placed exactly on what is drawn this frame: a person smoothed on their own would shake against a fast vehicle
	human.top_level = true
	human.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	human.global_transform = get_global_transform_interpolated() * Transform3D(Basis(), feet)


## Back on their own feet.
static func unseat(human: StandInHuman) -> void:
	human.seating = {}
	human.top_level = false
	human.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	human.transform = Transform3D.IDENTITY
	human.reset_physics_interpolation()


func floor_height() -> float:
	return 0.375


## A passenger: feet flat `ahead` metres in front, hands resting on the thighs.
func _sit(s: Vector3, recline: float, floor_y: float, ahead: float) -> Dictionary:
	var hips := s + Vector3(0, 0.05, 0.04)
	var out := {"hips": hips, "recline": recline, "feet": [], "hands": [], "grip": 0.0,
		"bars": [Vector3(0.8, 0, -0.6), Vector3(-0.8, 0, -0.6)]}
	for side: float in [-1.0, 1.0]:
		out.feet.append(Vector3(s.x + side * 0.12, floor_y + 0.09, hips.z - ahead))
		out.hands.append(hips + Vector3(side * 0.12, 0.12, -0.3))
	return out


## Every frame: wheels roll with the speed and steer, brake lights flare, the body leans in turns.
func animate(v: Vehicle, delta: float) -> void:
	_show_damage(v)
	var running := v.driver() != null or v.ambient
	if running != _engine_on:
		set_engine(running)
		if v.ambient:
			for b in _beams:
				b.visible = false              # traffic: glowing lamps only, no real lights
	if _engine_on:
		_tail_mat.emission_energy_multiplier = 4.0 if v.braking else 1.4
	_spin = fmod(_spin + v.speed / data.wheel_radius * delta, TAU)
	for i in _wheels.size():
		var front := _wheels[i].position.z < 0.0
		_wheels[i].rotation.y = v.steer if front else 0.0
		(_wheels[i].get_child(0) as Node3D).rotation.x = -_spin
	# Lean: bikes into the turn, cars a little out of it; nose dips when braking.
	var lat := v.speed * v.speed * tan(v.steer) / maxf(data.wheelbase, 0.5)
	var lean := clampf(lat * (0.035 if data.kind == "bike" else -0.006), -0.6, 0.6)
	var dip := 0.025 if v.braking and absf(v.speed) > 1.0 else 0.0
	_tilt = _tilt.lerp(Vector3(dip, 0, lean), clampf(delta * 6.0, 0.0, 1.0))
	rotation = Vector3(_tilt.x, 0, _tilt.z)
