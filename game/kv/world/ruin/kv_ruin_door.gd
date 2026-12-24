class_name KvRuinDoor
extends KvRuin
## A door the storm bursts. Signs: it rattles on its latch; it jumps against it and water blows through the cracks; a board
## splits out. Then it flies open, hits the wall, hangs on one hinge, and drops. The doorway stays open and the wind comes in.

const FRAME := 0.055
const FACE := -0.082                      ## z of the leaf

var u0 := 5.6                             ## the opening, as in KvLanePlan.FRONTS
var u1 := 6.55
var high := 2.1
const BOARDS := 5

var live: KvDoor                          ## the leaf that opens for people, until the storm shakes it
var _wide := 0.0
var _boards: Array[int] = []
var _bars: Array[int] = []                ## the cross pieces, they hold the boards together
var _rest: Array[Transform3D] = []        ## every piece as it hangs in the closed leaf, measured from the hinge
var _hinge := Vector3.ZERO
var _spray: CPUParticles3D
var _rain: CPUParticles3D
var _dust: CPUParticles3D
var _wet: MeshInstance3D
var _angle := 0.0
var _was := 0.0
var _off := false


func build() -> void:
	_wide = u1 - u0 - 2.0 * FRAME
	_hinge = Vector3(u0 + FRAME, 0.012, FACE)
	var h := high - FRAME - 0.016
	var w := _wide / BOARDS
	var board := solid([[Transform3D.IDENTITY, Vector3(w - 0.004, h, 0.026)]], "teak_door")
	for k in BOARDS:
		var t := Transform3D(Basis.IDENTITY, Vector3((k + 0.5) * w, h * 0.5, 0))
		_rest.append(t)
		_boards.append(pieces.lay(board, Vector3(w, h, 0.03), t))
	var bar := solid([[Transform3D.IDENTITY, Vector3(_wide - 0.04, 0.11, 0.024)]], "teak_door")
	for y: float in [0.25, h * 0.5, h - 0.25]:
		var t := Transform3D(Basis.IDENTITY, Vector3(_wide * 0.5, y, -0.025))
		_rest.append(t)
		_bars.append(pieces.lay(bar, Vector3(_wide, 0.11, 0.03), t))
	_spray = puffs(30, 0.5, Color(0.55, 0.60, 0.62, 0.35), 0.16)
	_spray.position = Vector3((u0 + u1) * 0.5, 0.35, -0.2)
	_spray.emission_box_extents = Vector3(_wide * 0.5, 0.3, 0.02)
	_spray.direction = Vector3(0, 0.15, -1)
	_spray.spread = 16.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 4.0
	_spray.gravity = Vector3(0, -5.0, 0)
	add_child(_spray)
	_rain = KvShelters._rain(60, 0.45, 0.55)
	_rain.position = Vector3((u0 + u1) * 0.5, 1.5, 0.1)
	_rain.emission_box_extents = Vector3(_wide * 0.5, 0.6, 0.02)
	_rain.direction = Vector3(0, -0.35, -1)
	_rain.spread = 6.0
	_rain.initial_velocity_min = 5.0
	_rain.initial_velocity_max = 7.5
	_rain.gravity = Vector3(0, -6.0, 0)
	_rain.particle_flag_align_y = true
	(_rain.mesh as QuadMesh).material = null
	(_rain.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	(_rain.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(_rain)
	_dust = puffs(16, 1.6, Color(0.5, 0.52, 0.52, 0.30), 0.7)
	_dust.one_shot = true
	_dust.explosiveness = 0.9
	_dust.direction = Vector3(0, 0.1, -1)
	_dust.initial_velocity_min = 1.5
	_dust.initial_velocity_max = 4.0
	_dust.emission_box_extents = Vector3(_wide * 0.5, 0.8, 0.1)
	_dust.position = Vector3((u0 + u1) * 0.5, 1.1, -0.3)
	add_child(_dust)
	_wet = pool(Vector2(3.4, 2.9), Vector2(0, 1.4))
	_wet.position = Vector3(clampf((u0 + u1) * 0.5, 1.95, house.told.size.wide - 1.95), 0.006, -1.7)
	add_child(_wet)


func ready_hole() -> void:
	if live and live.leaf:
		live.leaf.visible = false          # these boards take its place
	_leaf(live.angle if live else 0.0)


## The whole leaf, turned so far round its hinge, rad. 0 = shut, more = into the room.
func _leaf(angle: float, drop := 0.0) -> void:
	var t := Transform3D(Basis(Vector3.FORWARD, drop) * Basis(Vector3.UP, angle), _hinge)
	for i in _rest.size():
		pieces.hold(i, t * _rest[i])


func signs(n: int) -> void:
	say("rattle", [-8.0, -2.0, 3.0][n - 1], [1.1, 1.0, 0.9][n - 1], _middle())
	if n >= 2:
		_spray.emitting = true
	if n == 3:
		tap("splinter", -4.0, 1.4, _middle())
		pieces.let_go(_boards[3], Vector3(0.2, 0.6, -3.0), Vector3(-2.0, 0.6, 0.5))


func _middle() -> Vector3:
	return Vector3((u0 + u1) * 0.5, 1.2, -0.1)


func breaks() -> void:
	say("bang", 7.0, 1.0, _middle())
	_spray.emitting = false
	_rain.emitting = true
	_dust.restart()
	knock.emit(0.8, _middle())


func move(_dt: float) -> void:
	if stage < 4:
		var gust := maxf(sin(since * 1.9) * 0.6 + sin(since * 3.7 + 1.0) * 0.5, 0.0)
		var much: float = [0.0, 0.008, 0.022, 0.055][stage]
		var now := much * gust * absf(sin(since * 29.0))
		_leaf(live.angle if live and absf(live.angle) > now else now)
		if stage > 1 and _was > much * 0.5 and now < much * 0.1:
			tap("wood", -16.0 + 5.0 * stage, rng.randf_range(0.8, 1.0), _middle())
		_was = now
		spread(_wet, [0.0, 0.0, 0.5, 0.9][stage] * (1.0 - exp(-since / 8.0)))
		if not voice.playing:
			say("rattle", -9.0 + 3.0 * stage, rng.randf_range(0.9, 1.15), _middle())
		return
	spread(_wet, 0.6 + 1.5 * (1.0 - exp(-since / 6.0)))
	if _off:
		return
	var open := 1.95
	if since < 0.17:                                       # 0.17 s from shut to the wall
		_angle = open * pow(since / 0.17, 1.6)
	else:
		if _angle == 0.0 or _was < open:
			tap("wood", 4.0, 0.7, _hinge + Vector3(0, 1.0, -0.5))
			_was = 9.0
		var s := since - 0.17
		_angle = open - 0.55 * absf(sin(s * 4.4)) * exp(-1.1 * s)
	var drop := 0.10 * smoothstep(0.17, 0.35, since) + 0.05 * smoothstep(0.9, 1.0, since)         # the upper hinge has gone
	_leaf(_angle, drop)
	if since > 1.7:                                        # and now the lower one
		_off = true
		var t := Basis(Vector3.UP, _angle)
		for i in _rest.size():
			var fast := t * Vector3(0, 0, 0.9 * _rest[i].origin.y)
			pieces.let_go(i, fast + Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.1, 0.1)), t * Vector3(0.95, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.1, 0.1)))
