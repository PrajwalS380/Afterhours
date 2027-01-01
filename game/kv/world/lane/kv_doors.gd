class_name KvDoors
extends Node3D
## The doors out of the houses one can enter: real leaves on hinges (D-1827). Nobody walks through a shut door: it opens for
## whoever comes, away from them, faster and louder when they run, and falls shut behind the last one. A shut one hides you.
## Nobody is held up by a door, so phone and server never disagree about where somebody stands.

const LAYER := 1 << 20                   ## only looks are stopped here (KvSurviveNight.sees): thin wood stops no bullet
const FRAME := 0.055
const FACE := 0.082                      ## m the leaf hangs behind the outer face
const WIDE_OPEN := 1.62                  ## rad
const REACH := 1.15                      ## m before it
const HAND := 0.56                       ## m before the chest: there the flat hand meets the wood
const ARM := 0.74                        ## m from the middle of the chest that a hand gets to
const OPENS_S := 0.30
const SHUTS_S := 0.75
const WAITS_S := 1.4                     ## open so long after the last one
const SEEN := 46.0

var all: Array[KvDoor] = []
var lane: KvLane
var _voices: Array[AudioStreamPlayer3D] = []
var _tick := 0


func setup(lane_: KvLane) -> void:
	lane = lane_
	name = "Doors"
	for id: String in lane.plan.told:
		for q: Dictionary in lane.plan.told[id].get("doors", []):
			_hang(id, q)


func _hang(id: String, q: Dictionary) -> void:
	var h := lane.plan.plot(id)
	var house := Transform3D(Basis(Vector3.UP, 0.0 if h.side == "N" else PI), KvLanePlan.in_lane(h, 0, 0, 0))
	var out := Vector3(q.out[0], 0, q.out[2])
	var along := Vector3.RIGHT if absf(out.z) > 0.5 else Vector3.FORWARD
	var d := KvDoor.new()
	d.house = id
	d.to = q.to
	d.wide = float(q.wide) - 2.0 * FRAME
	d.high = float(q.high) - FRAME - 0.016
	var z := along.cross(Vector3.UP)
	d.inside = -signf(z.dot(out))
	d.frame = house * Transform3D(Basis(along, Vector3.UP, z), Vector3(q.at[0], q.at[1] + 0.012, q.at[2]) - along * d.wide * 0.5 - out * FACE)
	all.append(d)
	var body := StaticBody3D.new()
	body.collision_layer = LAYER | KvEye.LAYER                 # a shut one is a wall for the picture too
	body.collision_mask = 0
	d.wall = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(d.wide, d.high, 0.05)
	d.wall.shape = box
	body.transform = d.frame * Transform3D(Basis.IDENTITY, Vector3(d.wide, d.high, 0) * 0.5)
	body.add_child(d.wall)
	add_child(body)
	if lane.dressed:
		d.leaf = KvRuin.seen(KvRuin.solid(boards(d.wide, d.high, d.inside), "teak_door"), self)
		(d.leaf as MeshInstance3D).visibility_range_end = SEEN
		d.leaf.transform = d.frame


## Upright boards, and three cross pieces on the side of the room.
static func boards(wide: float, high: float, inside: float) -> Array:
	var out := []
	var n := maxi(2, roundi(wide / 0.18))
	for k in n:
		out.append([Transform3D(Basis.IDENTITY, Vector3((k + 0.5) * wide / n, high * 0.5, 0)), Vector3(wide / n - 0.004, high, 0.026)])
	for y: float in [0.25, high * 0.5, high - 0.25]:
		out.append([Transform3D(Basis.IDENTITY, Vector3(wide * 0.5, y, 0.025 * inside)), Vector3(wide - 0.04, 0.11, 0.024)])
	return out


func _ready() -> void:
	if not lane.dressed:
		return
	KvRuinSounds.make()
	for i in 3:
		var v := AudioStreamPlayer3D.new()
		v.bus = KvSound.REST
		v.unit_size = 4.0
		v.max_distance = 34.0
		add_child(v)
		_voices.append(v)


func front(id: String) -> KvDoor:
	for d in all:
		if d.house == id and d.to == "street":
			return d
	return null


## The storm has burst it: from now on there is only an opening. A phone lets KvRuinDoor show how.
func burst(id: String) -> void:
	var d := front(id)
	if d:
		d.gone = true
		d.wall.disabled = true
		if d.leaf:
			d.leaf.visible = false


func _physics_process(dt: float) -> void:
	if KvBody.still:                         # no clock runs, no hinge turns
		return
	_tick += 1
	if _tick % 2 == 0:
		_who_comes()
	_for_the_eye()
	for d in all:
		if not d.gone:
			_swing(d, dt)


## A leaf never falls shut between you and your own picture, and while it swings past right before the lens it isn't drawn (D-2005).
func _for_the_eye() -> void:
	var eye := get_viewport().get_camera_3d() as KvEye
	if eye == null:
		return
	var from := eye.global_position
	var to := eye.chest()
	for d in all:
		if d.gone or from.distance_squared_to(d.frame.origin) > 49.0:
			continue
		if d.open > 0.15:
			var back := d.frame.affine_inverse()
			var a := back * from
			var b := back * to
			if a.z * b.z < 0.0:
				var on := a.lerp(b, a.z / (a.z - b.z))
				if on.x > -0.25 and on.x < d.wide + 0.25 and on.y > 0.0 and on.y < d.high + 0.5:
					d.hold = maxf(d.hold, 0.15)
		if d.leaf:
			var p := (d.leaf as Node3D).global_transform.affine_inverse() * from
			d.leaf.visible = absf(p.z) > 0.26 or p.x < -0.22 or p.x > d.wide + 0.22 or p.y < -0.2 or p.y > d.high + 0.2


func _who_comes() -> void:
	for n in get_tree().get_nodes_in_group("players"):
		var b := n as PlayerBody
		if b == null or not b.is_inside_tree():
			continue
		var at := b.global_position
		var v := b.velocity
		for d in all:
			if d.gone or absf(at.y - d.frame.origin.y) > 1.3 or at.distance_squared_to(d.frame.origin) > 16.0:
				continue
			var p := d.frame.affine_inverse() * at
			var by := d.frame.basis.inverse() * v
			var reach := REACH + 0.22 * maxf(-by.z * signf(p.z), 0.0)        # whoever runs at it finds it open too
			if p.x > -0.30 and p.x < d.wide + 0.30 and absf(p.z) < reach:
				var fast := absf(by.z) > 3.0
				var push := pushed(d, absf(p.z)) if signf(p.z) != d.way and not fast else 1.0
				if d.open <= 0.0:
					push = pushed(d, absf(p.z)) if not fast else 1.0
					if push <= 0.0:
						continue                 # the hand isn't there yet
					d.way = -signf(p.z) if p.z != 0.0 else d.inside
					d.fast = fast
					d.to_open = 0.0
					_say(d, true)
				d.to_open = maxf(d.to_open, push)
				d.hold = WAITS_S


## Whoever comes to a door puts a flat hand on it and pushes, until it is past them.
func hand(look: KvBody, at: Vector3, dt: float) -> void:
	var want := 0.0
	for d in all:
		if d.gone or d.hold <= 0.0 or absf(at.y - d.frame.origin.y) > 1.3 or at.distance_squared_to(d.frame.origin) > 9.0:
			continue
		var p := d.frame.affine_inverse() * at
		var comes := -signf(p.z) == d.way        # it opens away from them
		if not comes or absf(p.z) > 0.95 or p.x < 0.05 or p.x > d.wide + 0.1 or d.open > 0.93:
			continue
		var leaf := d.frame * Transform3D(Basis(Vector3.UP, d.angle), Vector3.ZERO)
		var on := leaf * Vector3(d.wide * 0.50, 1.18, 0.0)
		on += (at + Vector3.UP * 1.18 - on).normalized() * 0.10      # the wrist is behind the palm
		look.push_at = on if look.push_k <= 0.0 else look.push_at.lerp(on, 1.0 - exp(-20.0 * dt))
		want = 1.0 if on.distance_to(at + Vector3.UP * 1.38) < ARM else 0.0
		break
	look.push_k = move_toward(look.push_k, want, dt / (0.10 if want > 0.0 else 0.25))


## How far a hand has pushed the leaf when the chest is `far` before it: always an arm's length ahead.
static func pushed(d: KvDoor, far: float) -> float:
	var a := asin(clampf((HAND - far) / (d.wide * 0.5), 0.0, 1.0))
	return 1.0 if far < HAND - d.wide * 0.5 else 1.0 - sqrt(1.0 - a / WIDE_OPEN)


func _swing(d: KvDoor, dt: float) -> void:
	d.hold -= dt
	var was := d.open
	d.open = move_toward(d.open, maxf(d.to_open, d.open) if d.hold > 0.0 else 0.0, dt / ((OPENS_S * (0.60 if d.fast else 1.0)) if d.hold > 0.0 else SHUTS_S))
	if d.open == was:
		return
	if d.open <= 0.0:
		_say(d, false)
	d.wall.disabled = not d.shut()
	# positive turns the leaf's end towards −z
	d.angle = -d.way * WIDE_OPEN * (1.0 - pow(1.0 - d.open, 2.0) if d.hold > 0.0 else d.open * d.open * (3.0 - 2.0 * d.open))
	if d.leaf:
		d.leaf.transform = d.frame * Transform3D(Basis(Vector3.UP, d.angle), Vector3.ZERO)


func _say(d: KvDoor, opens: bool) -> void:
	if _voices.is_empty():
		return
	var s := KvRuinSounds.of("wood")
	if s == null:
		return
	var v: AudioStreamPlayer3D = _voices.pop_front()
	_voices.append(v)
	v.stream = s
	v.global_position = d.frame * Vector3(d.wide * 0.5, 1.1, 0)
	v.volume_db = (-1.0 if d.fast else -14.0) if opens else -9.0
	v.pitch_scale = 1.25 if opens else 0.9
	v.play()


func _exit_tree() -> void:
	if not _voices.is_empty():
		KvRuinSounds.finish()                # a task nobody collects makes the game crash when it closes
