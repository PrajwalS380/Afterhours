class_name KvFog
extends Node3D
## Fog as a rule (K-17, chapter 49): `fog` metres means that a person that far away has 5% of their contrast left. The
## same on every phone and at every setting. It's thicker near the water and thinner on the roofs (D-1724).
##   var fog := KvFog.new()
##   fog.setup(rain.lamps, environment, far)      # lamps of KvRain, the scene's Environment, KvFar or null
##   add_child(fog)
##   fog.weather(state)                           # contract 3: fog, rain, quiet_minute
## Surfaces of KvSurfaces take part by themselves. Other shaders: include kv_fog.gdshaderinc, write
## FOG = fog_on(place, CAMERA_POSITION_WORLD) and call KvFog.join(material). All other things get the engine's fog, which
## is as thick as the air at the eye: right for everybody who stands about as high as you.

const MOST := 24                                  ## lamps with lit air below them
const LEFT := 2.9957                             ## −ln 0.05
const FOOT := 4.5                                ## as in the shader
const FALL := 8.5
const COLOUR := Color(0.075, 0.10, 0.125)
const LIT := Color(0.33, 0.335, 0.32)
const NIGHT_M := 166.0                           ## the usual haze of the first night
const FAR_HAZE := 0.00042                        ## of the far city in that haze

static var thick := LEFT / NIGHT_M
static var colour := COLOUR
static var more := {}                                   ## what every surface has to know besides the fog: the flood's height
static var _all: Array[WeakRef] = []

var state := {"fog": NIGHT_M, "rain": 0.0, "quiet_minute": false, "lit": 0.0}      ## lit: a night of real fog, with lamps in it that make it glow
var smoke := 0.0                                 ## 0 to 1: more in the air than weather brings
var air: Environment
var far: Node
var lamps: Array = []                            ## those with a cone. Their `light` is read in each picture
var cones := MeshInstance3D.new()
var stand := KvStandstill.new()                   ## 3:17
var _cone: ShaderMaterial


## From now on this material has the fog of the hour.
static func join(m: ShaderMaterial) -> void:
	_all.append(weakref(m))
	_give(m)


## Tells every surface something: `KvFog.tell({"flood_now": 3.2})`.
static func tell(what: Dictionary) -> void:
	more.merge(what, true)
	for w in _all:
		var m := w.get_ref() as ShaderMaterial
		if m:
			for k: String in what:
				m.set_shader_parameter(k, what[k])


static func _give(m: ShaderMaterial) -> void:
	var c := colour.srgb_to_linear()
	m.set_shader_parameter("fog_colour", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("fog_thick", thick)
	for k: String in more:
		m.set_shader_parameter(k, more[k])


## How thick the air is at a height. 1: as in the middle of the lane.
static func at_height(y: float) -> float:
	return exp(-(y - FOOT) / FALL)


## What's left of the contrast between two points, 0 to 1. For bots, who shall see no better than people.
static func left(eye: Vector3, at: Vector3) -> float:
	var up := (at.y - eye.y) / FALL
	var mean := 1.0 - up * 0.5 if absf(up) < 0.01 else (1.0 - exp(-up)) / up
	return exp(-thick * at_height(eye.y) * mean * eye.distance_to(at))


func setup(lamps_: Array, environment: Environment = null, far_: Node = null) -> void:
	air = environment
	far = far_
	lamps = lamps_.filter(func(l: Dictionary) -> bool: return l.get("cone", true)).slice(0, MOST)
	_cone = ShaderMaterial.new()
	_cone.shader = preload("res://game/kv/light/kv_cones.gdshader")
	join(_cone)
	cones.name = "cones"
	cones.mesh = _mesh()
	cones.material_override = _cone
	cones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cones)
	stand.setup(air, far)
	add_child(stand)
	if far:
		for m: ShaderMaterial in far._mats:
			join(m)
	weather({})


func weather(s: Dictionary) -> void:
	state.merge(s, true)
	stand.hold(state.quiet_minute)
	var metres := clampf(state.fog, 12.0, 2000.0)
	var dense := clampf((LEFT / metres - 0.015) / 0.2, 0.0, 1.0)
	var now := LEFT / metres
	var tint := COLOUR.lerp(Color(0.165, 0.185, 0.20), dense)         # thick fog holds more of the city's light
	tint = tint.lerp(LIT, float(state.lit))
	if absf(now - thick) > thick * 0.004 or not tint.is_equal_approx(colour):
		thick = now
		colour = tint
		_all = _all.filter(func(w: WeakRef) -> bool: return w.get_ref() != null)
		for w in _all:
			_give(w.get_ref())
	var holds := minf(thick, 0.14) * 1.0 + 0.030 * float(state.rain) + 0.12 * smoke - 0.012
	cones.visible = holds > 0.001
	_cone.set_shader_parameter("air", maxf(holds, 0.0))
	if air:
		air.fog_enabled = true
		air.fog_light_color = colour
		air.fog_light_energy = 1.0
	if far:
		far.haze = FAR_HAZE * maxf(NIGHT_M / metres, 0.25)
	_process(0.0)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if air and cam:
		air.fog_density = thick * at_height(cam.global_position.y)
	if _cone and cones.visible:                              # the air goes dark with its lamp
		var light := PackedVector4Array()
		light.resize(MOST)
		for i in lamps.size():
			var c: Color = lamps[i].light.srgb_to_linear()
			light[i] = Vector4(c.r, c.g, c.b, 0.0)
		_cone.set_shader_parameter("lamps", light)


func _mesh() -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var own := PackedFloat32Array()
	var ix := PackedInt32Array()
	for l: Dictionary in lamps:
		var n := v.size()
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(l.at)
			uv.append(q)
			own.append_array([minf(l.reach * 0.62, 5.0), l.get("down", 0.75), float(v.size() / 4), 0.0])
		for k: int in [0, 1, 2, 0, 2, 3]:
			ix.append(n + k)
	var m := ArrayMesh.new()
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = own
	a[Mesh.ARRAY_INDEX] = ix
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-20, -5, -30), Vector3(170, 40, 60))
	return m
