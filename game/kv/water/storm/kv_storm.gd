class_name KvStorm
extends Node3D
## The great storm (K-31, chapter 62): rain in sheets, washing that flaps and tears off, leaves, paper and tin that fly up the
## lane, water that runs down the stones, waves over the harbour's edge, lamps that swing, and what all of that sounds like.
##   var storm := KvStorm.new()
##   storm.setup(lane, rain, wet, far, flood)      # before add_child
##   add_child(storm)
##   storm.weather(state)                  # the same state as for KvRain: wind, quiet_minute
## Two draws. The graphics chip moves all of it, so it costs the processor nothing. It only draws and sounds: nothing here
## has a body, and nothing decides anything. At 3:17 all of it hangs where it is.

const CALM := 8.0                        ## m/s: from here on it grows
const FULL := 14.0                       ## and here it's all there
const WAVE_S := 6.4                      ## between two waves
const WAY := 134.0
## x of each washing line and its height above the stones. None crosses a balcony, a lamp or the plank between the roofs.
const LINES := [[13.4, 4.15], [18.9, 4.55], [30.0, 3.45], [43.2, 4.35], [50.6, 4.3], [66.3, 4.5], [74.0, 4.2]]
const DYES := [Color(0.62, 0.60, 0.54), Color(0.40, 0.09, 0.07), Color(0.10, 0.20, 0.36), Color(0.52, 0.34, 0.08), Color(0.08, 0.26, 0.20), Color(0.36, 0.22, 0.32), Color(0.55, 0.50, 0.40)]
const PAPER := [Color(0.62, 0.58, 0.48), Color(0.50, 0.55, 0.60), Color(0.55, 0.45, 0.25)]
const LEAF := [Color(0.10, 0.13, 0.035), Color(0.20, 0.13, 0.04), Color(0.13, 0.09, 0.035)]
const MANY := {"sheets": [7, 13, 17], "spray": [8, 16, 20], "wave": [70, 150, 220], "leaves": [60, 150, 220], "paper": [6, 12, 16], "tin": [3, 4, 5]}

var strong := 0.0                        ## 0 steady rain, 1 the great storm
var clock := 0.0
var torn := 0.0                          ## s since the storm began
var speed := 1.0
var _wind := 2.0
var _still := false
var _snow := 0.0
var _rain: KvRain
var _wet: KvWet
var _far: Node
var _flood: KvFlood
var _lamps: KvLampLook
var _mats: Array[ShaderMaterial] = []
var _hop := {}                           ## tin → the hop it's in
var _turn := 0
var _coats: Array = []
var _howl := AudioStreamPlayer.new()
var _near: Array[AudioStreamPlayer3D] = []
var _next := 0
var _flap_in := 1.0
var _holes: Array[Vector4] = []


func setup(lane: KvLane, rain: KvRain, wet: KvWet, far: Node = null, flood: KvFlood = null) -> void:
	name = "Storm"
	_rain = rain
	_wet = wet
	_far = far
	_flood = flood
	if lane.lights:
		_lamps = lane.lights.look
	var tier := clampi(Graphics.tier, 0, 2)
	for part: Array in [["air", _air(tier)], ["things", _things(tier)]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://game/kv/water/storm/kv_storm_%s.gdshader" % part[0])
		rain.give_to(m)
		KvFog.join(m)
		m.set_shader_parameter("foot", lane.plan.data.foot)
		m.set_shader_parameter("climb", lane.plan.data.slope)
		_mats.append(m)
		var i := MeshInstance3D.new()
		i.name = part[0]
		i.mesh = part[1]
		i.material_override = m
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		i.custom_aabb = AABB(Vector3(-25, -2, -20), Vector3(170, 40, 40))
		add_child(i)
	for m in _mats:
		m.set_shader_parameter("grain_tex", KvSurfaces.material("lime_wash").get_shader_parameter("grain_tex"))


func _ready() -> void:
	KvRuinSounds.make()
	_howl.bus = KvSound.WORLD
	_howl.volume_db = -60.0
	add_child(_howl)
	for i in 4:
		var p := AudioStreamPlayer3D.new()
		p.bus = KvSound.WORLD
		p.unit_size = 7.0
		p.max_distance = 60.0
		add_child(p)
		_near.append(p)
	step(0.0)


func _exit_tree() -> void:
	KvRuinSounds.finish()


func weather(s: Dictionary) -> void:
	_still = s.get("quiet_minute", _still)
	_snow = s.get("snow", 0.0)
	if not _still:                           # at 3:17 the wind is gone, but what flew hangs in the air
		_wind = s.get("wind", _wind)


## Coats on hooks (`KvClothes.hang`): the wind pulls at them too.
func pulls_at(coats: Array) -> void:
	_coats = coats


## 0 to 1: the gust at this place of the lane. As in kv_storm.gdshaderinc.
func gust(x: float) -> float:
	var a := (x - clock * 15.0) * 0.105
	var g := 0.5 + 0.5 * sin(a)
	return clampf(g * g * 0.75 + 0.25 * (0.5 + 0.5 * sin(a * 0.37 + 1.3)) + 0.12 * sin(a * 3.7), 0.0, 1.0)


func _process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	speed = move_toward(speed, 0.0 if _still else 1.0, dt / 0.12)
	dt *= speed
	clock = fmod(clock + dt, 3600.0)
	if not _still:
		strong = clampf((_wind - CALM) / (FULL - CALM), 0.0, 1.0)
		torn = torn + dt if strong > 0.5 else 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := cam.global_position if cam else Vector3(20, 4, 0)
	var g := gust(eye.x)
	var flash: float = _far.flash if _far else 0.0
	for m in _mats:
		m.set_shader_parameter("storm", strong)
		m.set_shader_parameter("storm_clock", clock)
		m.set_shader_parameter("flash", flash)
	_mats[0].set_shader_parameter("wave_turn", float(floori(clock / WAVE_S) % 512))
	_mats[0].set_shader_parameter("wave_age", fmod(clock, WAVE_S))
	if _flood:
		var age := fmod(clock + 1.7, WAVE_S)              # it comes in from the sea, breaks at the steps and runs on up the lane
		_flood.surge = Vector2(-9.0 + age * 5.2, 0.62 * strong * exp(-0.22 * maxf(age - 1.7, 0.0)))
	_mats[1].set_shader_parameter("wind", _wind)
	_mats[1].set_shader_parameter("torn", torn)
	(get_child(0) as MeshInstance3D).visible = strong > 0.01 and _snow < 0.5      # a blizzard has no sheets of water
	_rain.hard = strong
	_rain.push = strong * (g - 0.35) * 7.0
	_wet.torrent = strong * (1.0 - _snow)
	if _lamps:
		_lamps.swing(clock, _wind, g)
	for d: Dictionary in _coats:
		if d.free and not d.lying:
			(d.node.get_child(0) as GeometryInstance3D).set_instance_shader_parameter("sway", strong * (0.05 + 0.20 * gust(d.at.x)))
	_sound(dt, eye, g)


# ---------------------------------------------------------------- what one hears

func _sound(dt: float, eye: Vector3, g: float) -> void:
	if KvRuinSounds.of("howl") == null:
		return
	if _howl.stream == null:
		_howl.stream = KvRuinSounds.of("howl")
		_howl.play()
	_howl.volume_db = linear_to_db(maxf(strong * (0.25 + 0.75 * g) * 0.38 * speed, 0.0005))
	_howl.pitch_scale = 0.85 + 0.35 * g
	if strong <= 0.05 or speed < 0.5:
		return
	for i in int(MANY.tin[clampi(Graphics.tier, 0, 2)]):
		var t := tin_at(i)
		var was: int = _hop.get(i, t.hop)
		_hop[i] = t.hop
		if was != t.hop and t.flies and t.at.distance_squared_to(eye) < 900.0:
			_play("clang", t.at, -4.0, 0.62 + 0.25 * t.own)
			_play("tin_flap", t.at, -9.0, 0.8 + 0.3 * t.own)
	var turn := floori(clock / WAVE_S)
	if turn != _turn:
		_turn = turn
		_play("wave", Vector3(-1.0, 3.0, 0.0), -3.0, 0.9 + 0.2 * fposmod(turn * 0.37, 1.0))
	_flap_in -= dt * (0.4 + 1.2 * g)
	if _flap_in <= 0.0:
		var best := Vector3.INF
		for l: Array in LINES:
			var p := Vector3(l[0], eye.y + 2.0, 0.0)
			if p.distance_squared_to(eye) < best.distance_squared_to(eye):
				best = p
		_flap_in = 0.5 + 0.5 * fposmod(clock * 7.3, 1.0)
		if best.distance_to(eye) < 16.0:
			_play("cloth", best, -9.0, 0.8 + 0.5 * g)


func _play(what: String, at: Vector3, db: float, pitch: float) -> void:
	var p := _near[_next]
	_next = (_next + 1) % _near.size()
	p.stream = KvRuinSounds.of(what)
	p.position = at
	p.volume_db = db + linear_to_db(maxf(strong, 0.01))
	p.pitch_scale = pitch
	p.play()


## A bullet through the washing (K-33). The cloth moves, so the hole is made where it hangs in the middle of its swing.
func shot(from: Vector3, way: Vector3, far: float) -> int:
	if absf(way.x) < 0.02 or torn > 4.0:
		return 0
	var many := 0
	for l: Array in LINES:
		var gust_ := gust(l[0])
		var blow := _wind * (0.35 + 0.9 * gust_ * smoothstep(3.0, 12.0, _wind))
		var lift := atan(blow * blow / 26.0)
		var s: float = (l[0] - from.x) / way.x
		if s < 0.0 or s > far:
			continue
		var p := from + way * s
		var foot: float = _mats[1].get_shader_parameter("foot")
		var top: float = foot + float(_mats[1].get_shader_parameter("climb")) * l[0] + l[1] - 0.05
		var down := (top - p.y) / maxf(cos(lift), 0.3)
		if absf(p.z) > 1.5 or down < 0.02 or down > 0.95:
			continue
		_holes.append(Vector4(l[0], p.z, down, fposmod(p.z * 13.7 + down * 7.1, 1.0)))
		many += 1
	if many > 0:
		if _holes.size() > 16:
			_holes = _holes.slice(-16)
		var all := PackedVector4Array(_holes)
		all.resize(16)
		_mats[1].set_shader_parameter("holes", all)
		_mats[1].set_shader_parameter("hole_count", _holes.size())
		_play("cloth", Vector3(from.x, from.y + 1.5, 0), -4.0 - linear_to_db(maxf(strong, 0.01)), 1.7)
	return many


## Where the nth sheet of tin is: the same path as in kv_storm_things.gdshader.
func tin_at(i: int) -> Dictionary:
	var own := own_of(i)
	var u := fposmod(own * WAY * 7.0 + clock * (8.5 + own * 2.0), WAY)
	var hop := 7.0 + 5.0 * own
	var x := u - 12.0
	var data: Dictionary = {"own": own, "hop": floori(u / hop + own * 9.0 / PI), "flies": strong * 0.9 > fposmod(own * 5.77, 1.0) * 0.8 + 0.08}
	var foot: float = _mats[1].get_shader_parameter("foot")
	data.at = Vector3(x, foot + float(_mats[1].get_shader_parameter("climb")) * x + 0.10 + (0.5 + 1.5 * own) * absf(sin(PI * u / hop + own * 9.0)), 0.75 * sin(u * 0.19 + own * 17.0))
	return data


static func own_of(i: int) -> float:
	return fposmod(0.17 + i * 0.618034, 1.0)


# ---------------------------------------------------------------- shapes

class Heap:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var two := PackedVector2Array()
	var own := PackedFloat32Array()
	var ix := PackedInt32Array()

	## A grid of `a` × `b` pieces; `f` gives a point for u, w = 0…1.
	func grid(a: int, b: int, f: Callable, normal: Vector3, colour: Color, metres: Vector2, tag: Vector4) -> void:
		var from := v.size()
		for j in b + 1:
			for i in a + 1:
				var q := Vector2(float(i) / a, float(j) / b)
				v.append(f.call(q.x, q.y))
				n.append(normal)
				c.append(colour)
				uv.append(q * metres)
				two.append(Vector2(tag.x, tag.y))
				own.append_array([tag.x, tag.y, tag.z, tag.w])
		for j in b:
			for i in a:
				var k := from + j * (a + 1) + i
				ix.append_array([k, k + 1, k + a + 2, k, k + a + 2, k + a + 1])

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = two
		a[Mesh.ARRAY_CUSTOM0] = own
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


static func _air(tier: int) -> ArrayMesh:
	var h := Heap.new()
	var flat := func(u: float, w: float) -> Vector3: return Vector3(u, w, 0)
	for k in 3:
		var many: int = MANY[["sheets", "spray", "wave"][k]][tier]
		for i in many:
			var grid := [Vector2i(4, 5), Vector2i(4, 2), Vector2i(1, 1)][k] as Vector2i
			h.grid(grid.x, grid.y, flat, Vector3.UP, Color.WHITE, Vector2.ONE, Vector4(k, (i + 0.5) / many, 0, 0))
	return h.mesh()


static func _things(tier: int) -> ArrayMesh:
	var h := Heap.new()
	for i: int in MANY.leaves[tier]:
		var big := 0.025 + 0.03 * own_of(i * 3)
		h.grid(2, 1, func(u: float, w: float) -> Vector3: return Vector3((u - 0.5) * big * 2.2, 0.35 * big * absf(u - 0.5) * 2.0, (w - 0.5) * big * (1.3 - absf(u - 0.5))), Vector3.UP, LEAF[i % 3], Vector2.ONE, Vector4(0, own_of(i), 0, 0))
	for i: int in MANY.paper[tier]:
		var big := 0.16 + 0.16 * own_of(i * 5)
		h.grid(4, 3, func(u: float, w: float) -> Vector3: return Vector3((u - 0.5) * big, 0.05 * sin(u * 5.0 + w * 3.0), (w - 0.5) * big * 1.35), Vector3.UP, PAPER[i % 3], Vector2.ONE, Vector4(1, own_of(i), 0, 0))
	for i: int in MANY.tin[tier]:
		h.grid(4, 6, func(u: float, w: float) -> Vector3: return Vector3((w - 0.5) * 1.7, 0.10 * pow(absf(w - 0.5) * 2.0, 2.0) * (1.0 if i % 2 else -1.0), (u - 0.5) * 0.8), Vector3.UP, Color(0.30, 0.31, 0.31), Vector2(0.8, 1.7), Vector4(2, own_of(i), 0, 0))
	for l in LINES.size():
		var x: float = LINES[l][0]
		var high: float = LINES[l][1]
		for k in 4:                                      # a line of four sides
			var out := Vector3(0, cos(TAU * k / 4.0), sin(TAU * k / 4.0))
			var next := Vector3(0, cos(TAU * (k + 1) / 4.0), sin(TAU * (k + 1) / 4.0))
			var from := h.v.size()
			h.grid(16, 1, func(u: float, _w: float) -> Vector3: return Vector3(lerpf(-1.62, 1.62, u), 0, 0), out, Color(0.20, 0.18, 0.14), Vector2.ONE, Vector4(4, 0.5, x, high))
			for i in range(from + 17, h.v.size()):
				h.n[i] = next
		for k in 3:
			var own := own_of(l * 3 + k + 40)
			var wide := 0.55 + 0.32 * own_of(l * 5 + k)
			var tall := 0.62 + 0.55 * own_of(l * 7 + k + 9)
			var mid := -1.02 + 1.02 * k
			h.grid(5, 8, func(u: float, w: float) -> Vector3: return Vector3(mid + (u - 0.5) * wide, w * tall, 0), Vector3.RIGHT, DYES[(l * 3 + k) % DYES.size()], Vector2(wide, tall), Vector4(3, own, x, high))
	return h.mesh()
