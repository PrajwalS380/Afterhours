class_name KvPast
extends Node3D
## The watch (piece 13, chapters 43 and 44). Eight seconds of what happened at this board. The rain stops, one tick, the
## room turns old. You walk, look and listen and touch nothing. Three nights are possible, and three things a hand does.
## When this case has no clue about the hand, the figure uses both: the scene never says more than the case does.

signal ended(saw: bool)

const LONG := 8.0
const SEEN_S := 1.6                       ## the hand has to be in sight this long
const REACH := 0.53                       ## m from the board to the one who kneels
const FAR := 6.0                          ## out of the room: it's over
const SHADE := preload("res://game/kv/play/kv_past_shade.gdshader")

var walker: KvWalker
var folk: KvFolk
var sound: KvSound
var air: Environment
var moon: Light3D
var ground := func(p: Vector3) -> Dictionary: return {"y": p.y, "n": Vector3.UP}
var layer: CanvasLayer
var room: KvRoom                         ## 3-A: it looks as it did that night, and its real board is in the figure's hands
var _here := false                        ## the board is the one in 3-A
var _open := 0.0                          ## how far that board was open before
var on := false
var figure: KvBody
var other: KvBody
var _t := 0.0
var _saw := 0.0
var _scene := ""
var _does := ""
var _hand := ""
var _board := Vector3.ZERO
var _way := 0.0
var _other_way := 0.0
var _was := {}
var _things: Node3D
var _lid: MeshInstance3D
var _tool: MeshInstance3D
var _candle: OmniLight3D
var _ring: Ring
var _hum := AudioStreamPlayer3D.new()


class Ring extends Control:
	var left := 1.0
	func _draw() -> void:
		var at := Vector2(size.x * 0.5, size.y * 0.085)
		var r := size.y * 0.030
		draw_arc(at, r, 0, TAU, 48, Color(1, 0.93, 0.80, 0.16), 1.5, true)
		draw_arc(at, r, -PI / 2, -PI / 2 + TAU * left, 48, Color(1, 0.93, 0.80, 0.85), 2.5, true)


func _ready() -> void:
	_hum.stream = hum_sound()
	_hum.unit_size = 2.0
	_hum.volume_db = -8.0
	add_child(_hum)


## `scene`: promise, alone or last_week. `hand`: left, right or "" = both. `does`: wax, lever or knot.
func start(scene: String, does: String, hand: String, board: Vector3) -> void:
	if on:
		return
	on = true
	_t = 0.0
	_saw = 0.0
	_scene = scene
	_does = does
	_hand = hand
	_board = board
	_was = {"color": air.ambient_light_color, "energy": air.ambient_light_energy, "sat": air.adjustment_saturation, "adjust": air.adjustment_enabled,
		"moon": moon.light_energy, "fog": air.fog_light_color, "folk": folk.visible, "own_eyes": walker.eye.first_person}
	walker.eye.inside = 1.0
	walker.eye.first_person = true            # nobody's shoulder in the way
	folk.visible = false
	air.adjustment_enabled = true
	sound.hush = 1.0
	sound.tick()
	_here = room != null and room.holds(board + Vector3.UP * 0.05)
	if _here:
		_open = room.opened
		if scene == "last_week":              # a week ago it was the room of today, and the board lay in its place
			room.open(0.0)
		else:
			room.past(true)
	_build()


func _exit_tree() -> void:
	if on:
		_stop(false)


func _process(dt: float) -> void:
	if not on:
		return
	_t += dt
	var old := smoothstep(0.0, 0.7, _t) * smoothstep(LONG, LONG - 0.6, _t)
	var week := _scene == "last_week" and _t > 3.2            # a week ago: less old, a little colder
	air.ambient_light_color = (_was.color as Color).lerp(Color(0.50, 0.54, 0.54) if week else Color(0.80, 0.56, 0.32), old)
	air.ambient_light_energy = lerpf(_was.energy, 0.30, old)
	air.adjustment_saturation = lerpf(_was.sat, 0.62 if week else 0.45, old)
	moon.light_energy = lerpf(_was.moon, 0.05, old)
	var empty := _scene == "last_week" and _t < 3.4
	_candle.light_energy = 0.0 if empty else old * (1.5 + 0.22 * sin(_t * 11.0) + 0.14 * sin(_t * 23.7))
	_things.visible = not empty
	if _here:
		room.board.visible = empty
	_play(dt, 0.0 if empty else old)
	if _t < 1.0:                              # your eyes go there by themselves, then they are yours
		var to := _board - Vector3(sin(_way), 0, cos(_way)) * 0.2 + Vector3.UP * 0.3 - walker.eye.global_position
		var k := 1.0 - exp(-6.0 * dt)
		walker.eye.yaw = lerp_angle(walker.eye.yaw, atan2(-to.x, -to.z), k)
		walker.eye.pitch = lerpf(walker.eye.pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.2, 0.3), k)
	_ring.left = 1.0 - _t / LONG
	_ring.queue_redraw()
	if _t >= LONG or walker.body.global_position.distance_to(_board) > FAR:
		_stop(_saw >= SEEN_S)


# ---------------------------------------------------------------- what they do

func _play(dt: float, here: float) -> void:
	var t := _t - (3.4 if _scene == "last_week" else 1.7 if _scene == "alone" else 0.3)
	figure.visible = here > 0.0
	figure.kneel = smoothstep(0.0, 0.9, t)
	figure.look_at_point = _board if t > 0.0 else _board + Vector3(sin(_way + 1.9), 0.9, cos(_way + 1.9)) * 4.0      # listens at the door first
	var work := maxf(t - 1.0, 0.0)
	var near := Vector3(-sin(_way), 0, -cos(_way))
	var side := Vector3(cos(_way), 0, -sin(_way))                 # to the figure's left
	var single := 0 if _hand == "left" else 1
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var busy := _hand == "" or i == single
		var goal := _board + near * 0.13 + side * s * (0.14 if _hand == "" else 0.03) + Vector3.UP * 0.115
		if not busy:                                              # the other hand lies on the raised knee
			goal = figure.global_transform * figure.bone_local("lowerleg01_L" if figure.knee_down == 1 else "lowerleg01_R") + Vector3.UP * 0.07 + near * 0.03
		else:
			match _does:
				"lever":
					goal += Vector3.UP * (0.10 + 0.05 * sin(work * 4.2)) + near * 0.05 * cos(work * 4.2)
				"knot":
					goal += Vector3(cos(work * 5.0 + i * PI) * 0.06, 0.12 + 0.05 * sin(work * 5.0 + i * PI), sin(work * 5.0) * 0.04)
				_:                                                # presses twice, then a slow thumb over the wax
					goal += Vector3.UP * (0.07 * maxf(cos(work * 3.4), 0.0) * smoothstep(2.4, 1.6, work)) + side * 0.07 * sin(work * 2.6) * smoothstep(2.0, 2.8, work)
		figure.reach[i] = goal
		figure.reach_k[i] = smoothstep(0.5, 1.1, t)
	figure.grip = 1.0 if _does == "lever" else 0.55 if _does == "knot" else 0.0
	figure.move(dt, _spot(_way, REACH), _way, Vector3.ZERO)
	_shade(figure, here)
	if _does == "wax":
		_lid.rotation.x = 0.16 * smoothstep(1.7, 0.6, work)
	elif _does == "lever":
		var w := figure.bone_at("finger3-1_L" if _hand == "left" else "finger3-1_R")
		var foot := _board + near * -0.05 + Vector3.UP * 0.02
		_tool.look_at_from_position(w.lerp(foot, 0.42), w, Vector3(0.01, 0, 1).normalized())
		_lid.rotation.x = 0.10 + 0.05 * sin(work * 4.2)
		_tool.visible = figure.reach_k[single] > 0.8
	_hum.volume_db = -8.0 if _scene == "alone" and t > 0.6 else -80.0
	if other:
		other.look_at_point = other.global_position + Vector3(sin(_other_way), 0.4, cos(_other_way)) * 0.6
		var face := other.bone_at("head") + Vector3(sin(_other_way), 0, cos(_other_way)) * 0.17 - Vector3.UP * 0.05
		other.reach[1] = face
		other.reach_k[1] = 1.0
		other.move(dt, other.steps.pos, _other_way, Vector3.ZERO)
		_shade(other, here)
	if here > 0.6 and t > 1.0 and _in_sight(_board + Vector3.UP * 0.2):
		_saw += dt


func _shade(b: KvBody, here: float) -> void:
	for m: ShaderMaterial in b.get_meta("shade"):
		m.set_shader_parameter("here", here)
		m.set_shader_parameter("head", b.bone_at("head"))
		m.set_shader_parameter("hand_l", b.bone_at("finger3-1_L"))
		m.set_shader_parameter("hand_r", b.bone_at("finger3-1_R"))


func _in_sight(p: Vector3) -> bool:
	if not walker.eye.is_position_in_frustum(p):
		return false
	var q := PhysicsRayQueryParameters3D.create(walker.eye.global_position, p, 1, [walker.body.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ---------------------------------------------------------------- the stage

func _spot(way: float, far: float) -> Vector3:
	return _board - Vector3(sin(way), 0, cos(way)) * far


## Kneels where there's room, as far from you as possible, so that you see the hands and not a back.
func _choose_way() -> float:
	var me := walker.body.global_position
	var best := 0.0
	var best_v := -INF
	for i in 16:
		var a := TAU * i / 16.0
		if not _free(_spot(a, REACH + 0.08)):
			continue
		var v := _spot(a, REACH).distance_to(me)
		if v > best_v:
			best_v = v
			best = a
	return best


func _free(p: Vector3) -> bool:
	var c := CapsuleShape3D.new()
	c.radius = 0.27
	c.height = 1.6
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = c
	q.collision_mask = 1
	q.exclude = [walker.body.get_rid()]
	q.transform.origin = Vector3(p.x, _board.y + 0.92, p.z)
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Somebody of no special build, the same for every case: the shape says nothing about who it was.
func _person(who: String, at: Vector3, way: float) -> KvBody:
	var b := KvBody.new()
	b.who = who
	b.steps.ground = ground
	add_child(b)
	b.put_on(Color(0, 0, 0, 0))                    # nor does a coat
	b.place(at, way)
	var mats := []
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var s := ShaderMaterial.new()
		s.shader = SHADE
		s.set_shader_parameter("skin", 1.0 if m in b._faces or "body" in String(m.name).to_lower() else 0.0)
		m.material_override = s
		mats.append(s)
	b.set_meta("shade", mats)
	return b


func _build() -> void:
	_way = _choose_way()
	figure = _person("javed", _spot(_way, REACH), _way)
	figure.knee_down = 0 if _hand == "left" else 1
	if _scene == "promise":
		var from := _board + Vector3.UP * 1.2
		var best := 0.0
		for i in 16:                                              # by the wall that is farthest from both of you
			var a := TAU * i / 16.0
			var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3(sin(a), 0, cos(a)) * 5.0, 1, [walker.body.get_rid()]))
			if r.is_empty() or absf(r.normal.y) > 0.1:
				continue
			var p: Vector3 = r.position + r.normal * 0.42
			p.y = _board.y
			var v := minf(p.distance_to(walker.body.global_position), p.distance_to(_spot(_way, REACH)))
			if v > best and p.distance_to(_board) < 3.6 and _free(p):
				best = v
				_other_way = atan2(-r.normal.x, -r.normal.z)
				if other:
					other.free()
				other = _person("farid", p, _other_way)
				other.weep = 1.0
	_things = Node3D.new()
	add_child(_things)
	_things.global_transform = Transform3D(Basis(Vector3.UP, _way), _board)
	_lid = _box(Vector3(0.80, 0.022, 0.20), Color(0.20, 0.125, 0.07))
	_lid.position.y = 0.022
	if _here:                                 # it lies along the others, wherever somebody kneels
		_lid.rotation.y = -_way
	if not _here:                             # 3-A has a true hole
		_box(Vector3(0.80, 0.006, 0.21), Color(0.012, 0.010, 0.008)).position.y = 0.006
	_tool = _box(Vector3(0.018, 0.010, 0.34), Color(0.12, 0.12, 0.13))
	_tool.top_level = true
	_tool.visible = false
	if _does == "knot":
		var cloth := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.085
		ball.height = 0.11
		cloth.mesh = ball
		cloth.material_override = _paint(Color(0.34, 0.25, 0.16))
		cloth.position.y = 0.09
		_things.add_child(cloth)
	var wax := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.014
	stick.bottom_radius = 0.018
	stick.height = 0.09
	wax.mesh = stick
	wax.material_override = _paint(Color(0.85, 0.72, 0.50))
	wax.position = Vector3(0.50, 0.045, -0.06)
	_things.add_child(wax)
	var flame := MeshInstance3D.new()
	var drop := SphereMesh.new()
	drop.radius = 0.011
	drop.height = 0.042
	flame.mesh = drop
	var glow := _paint(Color(1.0, 0.72, 0.34))
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = glow
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.position = Vector3(0.50, 0.112, -0.06)
	_things.add_child(flame)
	_candle = OmniLight3D.new()
	_candle.light_color = Color(1.0, 0.66, 0.32)
	_candle.omni_range = 4.2
	_candle.omni_attenuation = 1.3
	_candle.shadow_enabled = true
	_candle.position = Vector3(0.50, 0.24, -0.06)
	_things.add_child(_candle)
	_hum.global_position = _board + Vector3.UP * 0.8
	_hum.play()
	_ring = Ring.new()
	_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_ring)


func _box(size: Vector3, color: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = _paint(color)
	_things.add_child(m)
	return m


func _paint(color: Color) -> StandardMaterial3D:
	var p := StandardMaterial3D.new()
	p.albedo_color = color
	p.roughness = 0.85
	return p


func _stop(saw: bool) -> void:
	on = false
	for n: Node in [figure, other, _things, _ring]:
		if is_instance_valid(n):
			n.queue_free()
	figure = null
	other = null
	_hum.stop()
	if _here and is_instance_valid(room):
		room.past(false)
		room.open(_open)
	_here = false
	air.ambient_light_color = _was.color
	air.ambient_light_energy = _was.energy
	air.adjustment_saturation = _was.sat
	air.adjustment_enabled = _was.adjust
	if is_instance_valid(walker) and is_instance_valid(walker.eye):
		walker.eye.first_person = _was.own_eyes
		walker.eye.inside = 1.0 if _was.own_eyes else 0.0      # out of a dark picture, not a glide
	if is_instance_valid(moon):
		moon.light_energy = _was.moon
	if is_instance_valid(folk):
		folk.visible = _was.folk
	if is_instance_valid(sound):
		sound.tick()
		sound.hush = 0.0
	ended.emit(saw)


## A few low notes through closed lips, neither a man's nor a woman's voice. Our own tune, 6 s.
static func hum_sound() -> AudioStreamWAV:
	var rate := 11025
	var notes := [[196.0, 0.0, 0.9], [220.0, 0.9, 0.5], [233.1, 1.4, 1.1], [220.0, 2.5, 0.5], [174.6, 3.0, 1.2], [196.0, 4.2, 1.6]]
	var data := PackedByteArray()
	data.resize(rate * 6 * 2)
	var phase := 0.0
	var hz := 196.0
	for i in data.size() >> 1:
		var t := float(i) / rate
		var loud := 0.0
		for n: Array in notes:
			var s: float = t - n[1]
			if s >= 0.0 and s < n[2]:
				hz = lerpf(hz, n[0], 0.002)
				loud = smoothstep(0.0, 0.12, s) * smoothstep(n[2], n[2] - 0.18, s)
		phase += hz * (1.0 + 0.006 * sin(TAU * 5.1 * t)) / rate
		var v := sin(TAU * phase) + 0.35 * sin(TAU * 2.0 * phase) + 0.10 * sin(TAU * 3.0 * phase)
		data.encode_s16(i * 2, int(v * loud * 0.35 * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
