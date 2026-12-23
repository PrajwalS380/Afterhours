class_name KvWalker
extends Node3D
## One player on foot, all parts joined (pieces 8, 10 and 14): the thumb (KvScreen) → a command → PlayerBody moves →
## KvBody puts the feet on the ground → KvEye looks. KvHand offers what is near.

const PlayerScene := preload("res://game/actors/player.tscn")
const FEET_LAYER := 5                    ## real steps and kerbs, for feet only. The body slides on a smooth ramp below them
const LOOK := 0.0042                     ## rad for each pixel at 720 high

var body: PlayerBody
var look: KvBody
var eye := KvEye.new()
var screen: KvScreen
var who := "arjun"
var facing := PI                         ## where the chest points (mesh forward); follows the way that is walked
var needs := KvNeeds.new()
var air := {"temperature": 19.0, "wind": 0.0, "rain": 0.0}      ## the weather contract, written by the server
var options := func() -> Array: return []        ## what can be done here: KvHand options
var _was := Vector3.ZERO
var _now := Vector3.ZERO
var _crouch := false
var _tick := 0
var _shown := Vector3.ZERO
var _place := {"roof": 0.0, "walls": 0.0}
var _needs_in := 0.0


func _ready() -> void:
	body = PlayerScene.instantiate()
	body.pace = KvPace.new()
	add_child(body)
	look = KvBody.new()
	look.who = who
	look.steps.ground = _ground
	add_child(look)
	look.top_level = true
	add_child(eye)
	eye.top_level = true
	eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # both are moved every picture, already smooth
	look.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	eye.current = true
	if screen == null:
		screen = KvScreen.new()
		var layer := CanvasLayer.new()
		add_child(layer)
		layer.add_child(screen)
	screen.crouch_pressed.connect(func() -> void: _crouch = true)
	needs.sign_wanted.connect(screen.tell)
	place(global_position, 0.0)


func place(at: Vector3, yaw: float) -> void:
	body.global_position = at
	body.velocity = Vector3.ZERO
	eye.yaw = yaw
	facing = yaw + PI
	_was = at
	_now = at
	_shown = at
	look.place(at, facing)


func _physics_process(dt: float) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	c.move = screen.move
	c.yaw = eye.yaw
	c.pitch = eye.pitch
	if screen.sprinting:
		c.buttons |= InputCommand.Flag.SPRINT
	if _crouch:
		c.buttons |= InputCommand.Flag.CROUCH
		_crouch = false
	c.quantize()
	_was = _now
	body.apply_command(c, dt)
	_now = body.global_position
	_needs_in -= dt
	if _needs_in <= 0.0:                     # twice a second is enough for warmth
		_needs_in = 0.5
		_place = _where()
		needs.step(0.5, air, _place, clampf(body.horizontal_speed() / KvPace.SPRINT, 0.0, 1.0))
		look.set_wet(needs.wet / 100.0)
		screen.hand.slow = needs.job_time()
		look.air_temperature = float(air.temperature) + 6.0 * float(_place.walls)
	screen.hand.update(options.call(), body.global_position + Vector3.UP, -Basis(Vector3.UP, eye.yaw).z, dt)


func _process(dt: float) -> void:
	var turn := screen.take_look() * LOOK * 720.0 / maxf(get_viewport().get_visible_rect().size.y, 1.0)
	eye.yaw = wrapf(eye.yaw - turn.x, -PI, PI)
	eye.pitch = clampf(eye.pitch - turn.y, -1.25, 1.1)
	var at := _was.lerp(_now, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))
	var v := Vector3(body.velocity.x, 0, body.velocity.z)
	var speed := v.length()
	if eye.first_person or body.current_weapon() != null:
		facing = eye.yaw + PI
	elif speed > 0.25:                       # people turn into the way they go
		facing = rotate_toward(facing, atan2(v.x, v.z), dt * lerpf(5.0, 9.0, clampf(speed / 3.0, 0.0, 1.0)))
	look.crouch = move_toward(look.crouch, 1.0 if body.stance == PlayerBody.Stance.CROUCH else 0.0, dt * 3.5)
	look.cold = move_toward(look.cold, needs.looks_cold(), dt * 0.5)
	look.out_of_breath = 1.0 - body.pace.breath
	look.move(dt, at, facing, v)
	_shown = at
	# Looking down, the neck bends and the eyes come forward over the chest.
	var down := clampf(-eye.pitch, 0.0, 1.25)
	eye.follow(at, look.bone_at("head") + Basis(Vector3.UP, facing) * Vector3(0, 0.09 - 0.02 * down, 0.12 + 0.13 * down), look.crouch, 1.0 - body.pace.breath, dt, [body.get_rid()])


## The real ground under a point: steps and kerbs first, then everything else.
func _ground(p: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.65, p + Vector3.DOWN * 0.75, 1 << (FEET_LAYER - 1), [body.get_rid()])
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(q)
	if r.is_empty():
		q.collision_mask = 1
		r = space.intersect_ray(q)
	return {} if r.is_empty() or (r.normal as Vector3).y < 0.5 else {"y": r.position.y, "n": r.normal}


## {roof, walls, …} where you stand, twice a second.
func surroundings() -> Dictionary:
	return _place


## What is around for warmth: a roof above, walls on the sides, the nearest fire (group kv_fire), a person beside you.
func _where() -> Dictionary:
	var space := get_world_3d().direct_space_state
	var from := body.global_position + Vector3.UP * 1.3
	var not_me: Array[RID] = [body.get_rid()]
	var hits := func(way: Vector3) -> float:
		return 0.0 if space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, 1, not_me)).is_empty() else 1.0
	var walls := 0.0
	for i in 8:
		walls += hits.call(Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 7.0) / 8.0
	var fire := 0.0
	for f: Node3D in get_tree().get_nodes_in_group("kv_fire"):
		if f.is_visible_in_tree():
			fire = maxf(fire, 1.0 - smoothstep(1.2, 3.5, f.global_position.distance_to(body.global_position)))
	var person := 0.0
	for p in get_tree().get_nodes_in_group("players"):
		if p != body and p is PlayerBody and p.is_alive() and p.global_position.distance_to(body.global_position) < 1.2:
			person = 1.0
	return {"roof": hits.call(Vector3.UP * 25.0), "walls": walls, "fire": fire, "person": person}
