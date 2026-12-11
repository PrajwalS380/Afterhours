class_name Vehicle
extends CharacterBody3D
## A car, bike or auto-rickshaw (SYS-W12, D-1160). Driven only by the driver's InputCommand through
## PlayerBody.apply_command() (T-19): `move.y` = throttle / brake / reverse, `move.x` = steer, JUMP = handbrake.
## The model is a simple, deterministic "bicycle" car (same commands → same path, AC2), not Godot's VehicleBody3D:
## a rigid body can't be rewound and replayed, and the phone must replay its own commands after a server correction
## (CBT-002). It never flips or rolls; on ramps and kerbs only the look tilts.
##   • Grip: sideways grip in g, lower on Kalapur's wet roads (WET); asking for more than the tyres give makes the
##     car run wide and slide; the handbrake lets the rear step out (drifts).
##   • Hits: running into something takes the lost speed as damage; at 0 health the engine dies (no explosions).
##   • Engine on (someone in the driver's seat): headlights and tail lights on.
## Players get in and out with InputCommand.Action.VEHICLE (PlayerBody.enter_vehicle / leave_vehicle).

const GROUP := "vehicles"
const WET := 0.78                 ## Kalapur's roads are wet: tyres hold this much of their dry grip
## The road under the tyres in this match's weather (WeatherRules sets it; heavy rain = WET).
static var road_grip := WET
const HANDBRAKE_GRIP := 0.35      ## rear grip with the handbrake on
const STEER_RATE := 2.6           ## rad/s the front wheels turn
const ROLL_DRAG := 1.2            ## m/s² when coasting
const IMPACT_SAFE := 4.0          ## m/s of speed lost in a hit before it does damage
const IMPACT_DAMAGE := 22.0       ## health per m/s lost beyond that (scaled by mass / 1000)
const REACH := 3.2                ## m from a door to get in
const GRAVITY := 18.0
const DROWN_Y := -1.5             ## below this (water) the vehicle is lost and everyone gets out

signal wrecked
signal hit(impact: float)

var data: VehicleData
var speed := 0.0                  ## m/s along the vehicle's forward (−z); negative = reversing
var slip := 0.0                   ## m/s sideways (a slide)
var steer := 0.0                  ## rad, front wheels now
var health := 0.0
var occupants: Array = []         ## PlayerBody per seat (null = free)
var lost := false                 ## in the water or wrecked: nobody can drive it
var throttle := 0.0               ## the last command's throttle (sound and lights read it)
var braking := false
var look: VehicleLook             ## null on servers and headless runs


static func create(vehicle_data: VehicleData, with_look := true) -> Vehicle:
	var v := Vehicle.new()
	v.data = vehicle_data
	v.name = vehicle_data.id
	v._with_look = with_look
	return v


var _with_look := true


func _ready() -> void:
	add_to_group(GROUP)
	health = data.health
	occupants.resize(data.seats.size())
	collision_layer = 1                     # the world: players walk into it, bullets stop on it (cover)
	collision_mask = 1 | 2                  # the world and players (it stops at people; never runs them over)
	floor_snap_length = 0.4
	floor_max_angle = deg_to_rad(40.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var top := belt()                       # the painted body only: glass doesn't stop bullets (people inside can be hit)
	var bottom := 0.02                      # rests on its wheels: the box reaches the ground (the look keeps the clearance)
	box.size = Vector3(data.width, top - bottom, data.length)
	shape.shape = box
	shape.position = Vector3(0, (top + bottom) * 0.5, 0)
	add_child(shape)
	if ambient:
		collision_layer = 0
		collision_mask = 0
		remove_from_group(GROUP)              # not a vehicle anyone can use
	if _with_look and DisplayServer.get_name() != "headless":
		look = VehicleLook.build(data)
		add_child(look)


## The top of the painted body (the window line).
func belt() -> float:
	var top := 0.0
	for p in data.body_profile:
		top = maxf(top, p.y)
	return top


## SYS-W12 part 3: can someone in `seat` shoot toward `yaw` (world)? The driver never (both hands on the wheel);
## a car passenger out of their own window; a pillion rider anywhere but forward through the rider; the middle seat
## of a van not at all.
func can_shoot_from(seat: int, yaw: float) -> bool:
	if seat <= 0 or seat >= data.seats.size():
		return false
	var aim := Vector3(-sin(yaw), 0, -cos(yaw))
	var fwd := -global_transform.basis.z
	if data.kind != "car":
		return aim.dot(fwd) < cos(deg_to_rad(35.0))
	var sx := data.seats[seat].x
	if absf(sx) < 0.05:
		return false
	var side := global_transform.basis.x * signf(sx)
	return aim.dot(side) > 0.35


func _top() -> float:
	var top := 0.0
	for p in data.body_profile:
		top = maxf(top, p.y)
	for p in data.cabin_profile:
		top = maxf(top, p.y)
	return top


func driver() -> PlayerBody:
	return occupants[0] if not occupants.is_empty() else null


func is_empty() -> bool:
	for o in occupants:
		if o != null:
			return false
	return true


func free_seat() -> int:
	if lost or ambient:
		return -1
	for i in occupants.size():
		if occupants[i] == null:
			return i
	return -1


## Where someone in `seat` has their feet (their body's origin): the seat is hip height.
func seat_transform(seat: int) -> Transform3D:
	var t := global_transform
	t.origin = to_global(data.seats[seat] - Vector3(0, 0.5, 0))
	return t


## Doors to get out by, nearest first for `seat`: its own side, the other side, behind, on the roof.
func exit_points(seat: int) -> Array:
	var side := signf(data.seats[seat].x) if absf(data.seats[seat].x) > 0.05 else 1.0
	var half := data.width * 0.5 + 0.6
	var z := data.seats[seat].z
	return [to_global(Vector3(side * half, 0.1, z)), to_global(Vector3(-side * half, 0.1, z)),
			to_global(Vector3(0, 0.1, data.length * 0.5 + 0.8)), to_global(Vector3(0, _top() + 0.1, 0))]


func in_reach(p: Vector3) -> bool:
	var local := to_local(p)
	var dx := maxf(absf(local.x) - data.width * 0.5, 0.0)
	var dz := maxf(absf(local.z) - data.length * 0.5, 0.0)
	return Vector2(dx, dz).length() <= REACH - 1.6 and absf(local.y) < 2.5


## One tick of driving from the driver's command (called from the driver's PlayerBody.apply_command).
func drive(cmd: InputCommand, dt: float) -> void:
	var dead := lost or health <= 0.0
	throttle = 0.0 if dead else clampf(cmd.move.y, -1.0, 1.0)
	var handbrake := cmd.is_held(InputCommand.Flag.JUMP)
	_step(throttle, 0.0 if dead else clampf(cmd.move.x, -1.0, 1.0), handbrake or dead, dt)


## Nobody driving: the vehicle rolls to a stop (a driver who leaves or drops out leaves it braking, SYS-W12 edge).
func coast(dt: float) -> void:
	throttle = 0.0
	_step(0.0, 0.0, true, dt)


func _process(delta: float) -> void:
	if look:
		look.animate(self, delta)


func _physics_process(delta: float) -> void:
	if net_puppet or ambient:
		return
	if driver() == null:
		coast(delta)
	if not lost and global_position.y < DROWN_Y:
		_lose()


func _step(t: float, steer_in: float, handbrake: bool, dt: float) -> void:
	var top := data.max_speed
	# Throttle, brake and reverse: pushing against the way you're rolling brakes first.
	braking = false
	if t > 0.05:
		if speed < -0.3:
			speed = minf(speed + data.brake * road_grip * t * dt, 0.0)
			braking = true
		else:
			speed += data.accel * t * clampf(1.0 - speed / top, 0.0, 1.0) * dt
	elif t < -0.05:
		if speed > 0.3:
			speed = maxf(speed - data.brake * road_grip * -t * dt, 0.0)
			braking = true
		else:
			speed = maxf(speed - data.accel * 0.6 * -t * dt, -data.reverse_speed)
	else:
		speed = move_toward(speed, 0.0, ROLL_DRAG * dt)
	if handbrake:
		speed = move_toward(speed, 0.0, data.brake * 0.45 * dt)
		braking = true
	# Steering: less lock at speed, and the wheels take time to turn.
	var lock := data.steer_max * lerpf(1.0, 0.3, clampf(absf(speed) / top, 0.0, 1.0))
	steer = move_toward(steer, -steer_in * lock, STEER_RATE * dt)
	var yaw_rate := speed * tan(steer) / data.wheelbase
	# Grip: the turn asks for sideways acceleration; past what the wet tyres give, the car runs wide and slides.
	var grip_g := data.grip * road_grip * (HANDBRAKE_GRIP if handbrake else 1.0)
	var max_lat := grip_g * 9.81
	var lat := speed * yaw_rate
	if absf(lat) > max_lat:
		var over := absf(lat) - max_lat
		if handbrake:
			yaw_rate *= 1.25                       # the rear steps out: the nose swings in (a drift)
		else:
			yaw_rate *= max_lat / absf(lat)        # understeer: the car turns less than asked
		slip += signf(lat) * over * 0.35 * dt      # and slides toward the outside of the turn
	slip = move_toward(slip, 0.0, max_lat * 0.6 * dt)
	rotation.y += yaw_rate * dt
	var fwd := -global_transform.basis.z
	var right := global_transform.basis.x
	var vy := velocity.y - GRAVITY * dt if not is_on_floor() else -0.5
	velocity = fwd * speed + right * slip + Vector3(0, vy, 0)
	var before := speed
	move_and_slide()
	# What the world let us keep: a wall takes the speed into it.
	var kept := velocity.dot(fwd)
	if get_slide_collision_count() > 0:
		if absf(kept) < absf(speed):
			speed = kept
		slip = velocity.dot(right)
		var impact := absf(before - speed)
		if impact > IMPACT_SAFE:
			_damage((impact - IMPACT_SAFE) * IMPACT_DAMAGE * data.mass / 1000.0)
			hit.emit(impact)
	_seat_occupants()


const BULLET_FACTOR := 0.5           ## a bullet does this share of its body-shot damage to a vehicle


func take_bullet(damage: float) -> void:
	_damage(damage * BULLET_FACTOR)


func _damage(amount: float) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		wrecked.emit()


## People inside follow their seats (their own apply_command does the same; this covers the ticks between).
func _seat_occupants() -> void:
	for i in occupants.size():
		var o: PlayerBody = occupants[i]
		if o and is_instance_valid(o):
			var t := seat_transform(i)
			o.global_position = t.origin
			o.velocity = Vector3.ZERO


## Into the water: everyone gets out and the vehicle is gone for this match (SYS-W12 edge case).
func _lose() -> void:
	lost = true
	speed = 0.0
	for o in occupants.duplicate():
		if o and is_instance_valid(o):
			(o as PlayerBody).leave_vehicle(true)


# ---------------------------------------------------------------- online (SYS-W12 part 2)

## On a phone, vehicles are the server's: they don't coast on their own; the driver predicts the one they drive.
var net_puppet := false
## City traffic (SYS-W11): moved by Traffic, engine on, nothing collides with it, nobody gets in.
var ambient := false


## Everything the drive model needs to carry on from a moment: [pos, yaw, speed, slip, steer, vy, health].
func get_state() -> Array:
	return [global_position, rotation.y, speed, slip, steer, velocity.y, health]


func set_state(st: Array) -> void:
	global_position = st[0]
	rotation.y = st[1]
	speed = st[2]
	slip = st[3]
	steer = st[4]
	velocity = Vector3(0, st[5], 0)
	health = st[6]


## The speedometer: km/h.
func kmh() -> int:
	return roundi(absf(speed) * 3.6)
