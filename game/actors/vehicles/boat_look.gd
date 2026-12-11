class_name BoatLook
extends VehicleLook
## How a boat looks (SYS-D3, D-1170), built in code from its VehicleData (fictional, no real maker's lines):
##   • a V-bottomed hull that narrows to a raked bow: white topsides with a painted stripe at the sheer and dark
##     antifouling below the waterline, in wet glossy paint; a non-slip deck floor inside;
##   • the speedboat: a console with a raked windscreen, cushioned seats and an outboard; the dinghy: wooden thwarts
##     and a small tiller outboard;
##   • navigation lights while the engine runs: red to port, green to starboard, white at the stern and the masthead;
##   • a foam wake behind the stern and spray at the bow when moving fast;
##   • it rides the waves: bobs, pitches and rolls (Waves, the same function the server has), the bow lifts when it
##     planes and it leans into turns; a sunk boat settles under the surface and disappears.

const STATIONS := 9
const WATERLINE_COL := Color(0.18, 0.06, 0.05)     ## antifouling
const TOPSIDE := Color(0.86, 0.86, 0.83)

var _wake: CPUParticles3D
var _spray: CPUParticles3D
var _sink := 0.0
var _nav: Array[MeshInstance3D] = []


static func build(d: VehicleData) -> VehicleLook:
	var l := BoatLook.new()
	l.name = "Look"
	l.data = d
	l._build()
	return l


func _build() -> void:
	_body_mat = StandardMaterial3D.new()
	_body_mat.vertex_color_use_as_albedo = true
	_body_mat.roughness = 0.25
	_body_mat.clearcoat_enabled = true
	_body_mat.clearcoat = 0.8
	_body_mat.clearcoat_roughness = 0.12
	_body_mat.cull_mode = BaseMaterial3D.CULL_DISABLED      # the inside of the hull shows from the deck
	var hull := MeshInstance3D.new()
	hull.name = "Hull"
	hull.mesh = _hull_mesh()
	hull.material_override = _body_mat
	add_child(hull)
	var deck := MeshInstance3D.new()
	deck.name = "Deck"
	var floor_mesh := BoxMesh.new()
	floor_mesh.size = Vector3(data.width * 0.62, 0.04, data.length * 0.72)
	deck.mesh = floor_mesh
	deck.material_override = _mat("deck")
	deck.position = Vector3(0, data.draft + 0.06, data.length * 0.08)
	add_child(deck)
	if data.length > 5.0:
		_speedboat_kit()
	else:
		_dinghy_kit()
	_nav_lights()
	_wake_fx()
	for c in get_children():
		if c is GeometryInstance3D:
			(c as GeometryInstance3D).visibility_range_end = 200.0
	set_engine(false)


## Half the beam at a station (0 = stern … 1 = bow tip): full aft, curving in to a point at the bow.
func _half_beam(f: float) -> float:
	var hw := data.width * 0.5
	if f < 0.55:
		return hw
	return hw * sqrt(maxf(0.0, 1.0 - pow((f - 0.55) / 0.45, 2.0)))


## The hull: stations from stern to bow, each a keel, a chine on each side and the sheer, coloured by height.
func _hull_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := data.length
	var stern_sheer := 0.0
	var bow_sheer := 0.0
	for p in data.body_profile:      # the profile's highest points at either end
		if p.x < 0.0:
			stern_sheer = maxf(stern_sheer, p.y)
		else:
			bow_sheer = maxf(bow_sheer, p.y)
	var rows := []                   # per station: [keel, chine_l, stripe_l, sheer_l, chine_r, stripe_r, sheer_r]
	for i in STATIONS + 1:
		var f := float(i) / STATIONS
		var z := lerpf(L * 0.5, -L * 0.5, f)
		var hw := maxf(_half_beam(f), 0.02)
		var keel_y := 0.04 + pow(maxf(0.0, f - 0.6) / 0.4, 1.6) * (bow_sheer * 0.55)
		var sheer_y := lerpf(stern_sheer, bow_sheer, f * f)
		var chine_y := keel_y + (sheer_y - keel_y) * 0.28
		var stripe_y := sheer_y - 0.13
		rows.append([Vector3(0, keel_y, z),
			Vector3(-hw * 0.78, chine_y, z), Vector3(-hw, stripe_y, z), Vector3(-hw * 1.02, sheer_y, z),
			Vector3(hw * 0.78, chine_y, z), Vector3(hw, stripe_y, z), Vector3(hw * 1.02, sheer_y, z)])
	var wl := data.draft + 0.06
	for i in STATIONS:
		var a: Array = rows[i]
		var b: Array = rows[i + 1]
		for side in [0, 3]:                        # left then right
			var chain := [0, 1 + side, 2 + side, 3 + side]
			for k in 3:
				var p0: Vector3 = a[chain[k]]
				var p1: Vector3 = b[chain[k]]
				var p2: Vector3 = b[chain[k + 1]]
				var p3: Vector3 = a[chain[k + 1]]
				var col := TOPSIDE
				if k == 2:
					col = data.paint                # the stripe under the sheer
				elif (p0.y + p3.y) * 0.5 < wl:
					col = WATERLINE_COL
				VehicleLook._quad(st, col, p0, p1, p2, p3, side == 3)
	# The transom (flat stern).
	var s: Array = rows[0]
	for side in [0, 3]:
		VehicleLook._quad(st, TOPSIDE, s[0], s[1 + side], s[3 + side], Vector3(0, s[3 + side].y, s[0].z), side == 0)
	st.generate_normals()
	return st.commit()


func _box(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	m.rotation = rot
	add_child(m)
	return m


func _speedboat_kit() -> void:
	var deck_y := data.draft + 0.08
	var console_z := 0.0
	_box(Vector3(1.6, 0.85, 0.75), Vector3(0, deck_y + 0.42, console_z), _mat("hullwhite"))          # the console
	_box(Vector3(1.7, 0.55, 0.04), Vector3(0, deck_y + 1.08, console_z - 0.32), _mat("glass"), Vector3(deg_to_rad(-28), 0, 0))
	_box(Vector3(0.32, 0.06, 0.32), Vector3(0.45, deck_y + 0.86, console_z + 0.2), _mat("dark"))   # the wheel
	for x in [-0.48, 0.48]:                                                                           # helm seats
		_box(Vector3(0.6, 0.18, 0.55), Vector3(x, deck_y + 0.38, 0.62), _mat("cushion"))
		_box(Vector3(0.6, 0.5, 0.12), Vector3(x, deck_y + 0.62, 0.92), _mat("cushion"))
	_box(Vector3(1.9, 0.2, 0.7), Vector3(0, deck_y + 0.32, 2.15), _mat("cushion"))                    # the rear bench
	_box(Vector3(1.9, 0.45, 0.12), Vector3(0, deck_y + 0.55, 2.55), _mat("cushion"))
	_box(Vector3(0.5, 0.7, 0.55), Vector3(0, deck_y + 0.45, data.length * 0.5 + 0.22), _mat("motor"))  # outboard cowl
	_box(Vector3(0.12, 0.8, 0.2), Vector3(0, deck_y - 0.3, data.length * 0.5 + 0.3), _mat("dark"))     # its leg
	_box(Vector3(0.05, 1.3, 0.05), Vector3(0, deck_y + 1.3, data.length * 0.5 - 0.3), _mat("dark"))    # the light mast


func _dinghy_kit() -> void:
	var deck_y := data.draft + 0.08
	for z in [-0.75, 0.35, 1.5]:                                                                   # wooden thwarts
		_box(Vector3(data.width * 0.8, 0.05, 0.28), Vector3(0, deck_y + 0.46, z), _mat("wood"))
	_box(Vector3(0.36, 0.45, 0.4), Vector3(0, deck_y + 0.45, data.length * 0.5 + 0.14), _mat("motor"))
	_box(Vector3(0.08, 0.7, 0.14), Vector3(0, deck_y - 0.15, data.length * 0.5 + 0.2), _mat("dark"))
	_box(Vector3(0.05, 0.05, 0.75), Vector3(0.12, deck_y + 0.62, data.length * 0.5 - 0.22), _mat("dark"), Vector3(0, 0.25, 0))   # tiller


static func _mat(id: String) -> StandardMaterial3D:
	if VehicleLook._mats.has("boat_" + id):
		return VehicleLook._mats["boat_" + id]
	var m := StandardMaterial3D.new()
	match id:
		"deck":
			m.albedo_color = Color(0.36, 0.37, 0.36)
			m.roughness = 0.85
		"hullwhite":
			m.albedo_color = TOPSIDE
			m.roughness = 0.3
			m.clearcoat_enabled = true
		"cushion":
			m.albedo_color = Color(0.82, 0.8, 0.74)
			m.roughness = 0.55
		"motor":
			m.albedo_color = Color(0.08, 0.08, 0.09)
			m.roughness = 0.35
			m.metallic = 0.3
		"wood":
			m.albedo_color = Color(0.42, 0.28, 0.16)
			m.roughness = 0.7
		_:
			return VehicleLook._mat(id)
	VehicleLook._mats["boat_" + id] = m
	return m


## Port red, starboard green (at the bow, each side), white at the stern / masthead.
func _nav_lights() -> void:
	_head_mat = VehicleLook._glow_mat(Color(1.0, 0.97, 0.9))
	_tail_mat = VehicleLook._glow_mat(Color(1.0, 0.97, 0.9))
	var bow_z := -data.length * 0.5 + 0.9
	var hw := _half_beam(0.85)
	var sheer := 0.0
	for p in data.body_profile:
		sheer = maxf(sheer, p.y)
	for spec in [[Color(1.0, 0.08, 0.05), -1.0], [Color(0.1, 1.0, 0.3), 1.0]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.08, 0.08, 0.14)
		m.mesh = b
		m.material_override = VehicleLook._glow_mat(spec[0])
		m.position = Vector3(float(spec[1]) * (hw + 0.02), sheer - 0.05, bow_z)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_nav.append(m)
	var mast_y := data.draft + 1.98 if data.length > 5.0 else data.draft + 0.95
	_lamp(Vector3(0, mast_y, data.length * 0.5 - 0.3), Vector3(0.1, 0.1, 0.1), _head_mat)
	_lamp(Vector3(0, sheer - 0.02, data.length * 0.5 + 0.02), Vector3(0.12, 0.08, 0.04), _tail_mat)


func set_engine(on: bool) -> void:
	_engine_on = on
	_head_mat.emission_energy_multiplier = 3.0 if on else 0.0
	_tail_mat.emission_energy_multiplier = 2.0 if on else 0.0
	for n in _nav:
		(n.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 if on else 0.0


func _wake_fx() -> void:
	_wake = _foam(36, 2.6, Vector2(1.4, 1.4))
	_wake.position = Vector3(0, data.draft + 0.02, data.length * 0.5 + 0.3)
	_wake.direction = Vector3(0, 0, 1)
	_wake.spread = 25.0
	_spray = _foam(20, 0.7, Vector2(0.5, 0.5))
	_spray.position = Vector3(0, data.draft + 0.25, -data.length * 0.5 + 0.6)
	_spray.direction = Vector3(0, 0.6, -0.4)
	_spray.spread = 60.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 4.0
	_spray.gravity = Vector3(0, -9.8, 0)


func _foam(n: int, life: float, sz: Vector2) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var q := QuadMesh.new()
	q.size = sz
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.85, 0.9, 0.95, 0.5)
	m.albedo_texture = VehicleLook._puff()
	q.material = m
	p.mesh = q
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


## Every frame: the waves under the hull, planing and leaning, the wake, the lights, sinking.
func animate(v: Vehicle, delta: float) -> void:
	_show_damage(v)
	var running := v.driver() != null and not v.lost
	if running != _engine_on:
		set_engine(running)
	var t := Waves.now()
	var g := v.global_transform
	var L := data.length * 0.45
	var W := data.width * 0.45
	var bow := g * Vector3(0, 0, -L)
	var stern := g * Vector3(0, 0, L)
	var port := g * Vector3(-W, 0, 0)
	var stbd := g * Vector3(W, 0, 0)
	var hb := Waves.height(bow.x, bow.z, t)
	var hs := Waves.height(stern.x, stern.z, t)
	var hp := Waves.height(port.x, port.z, t)
	var hr := Waves.height(stbd.x, stbd.z, t)
	var plane := clampf(absf(v.speed) / maxf(data.max_speed, 1.0), 0.0, 1.0)
	var turn := v.speed * tan(v.steer) / maxf(data.wheelbase, 0.5)
	var lean := clampf(turn * 0.05, -0.18, 0.18)
	var target := Vector3(atan2(hb - hs, L * 2.0) + plane * 0.07, 0, atan2(hp - hr, W * 2.0) * 0.8 + lean)
	_tilt = _tilt.lerp(target, clampf(delta * 4.0, 0.0, 1.0))
	if v.lost:
		_sink = minf(_sink + delta * 0.35, 2.5)
		visible = _sink < 2.5
	rotation = Vector3(_tilt.x, 0, _tilt.z)
	position.y = (hb + hs + hp + hr) * 0.25 - _sink + plane * 0.08
	var moving := absf(v.speed) > 1.0 and not v.lost
	_wake.emitting = moving
	_spray.emitting = absf(v.speed) > 6.0 and not v.lost
