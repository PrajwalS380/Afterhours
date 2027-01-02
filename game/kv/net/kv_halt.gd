class_name KvHalt
extends RefCounted
## A phone that says nothing for a moment: its line trembles, or the phone itself hangs. Its player made no step meanwhile,
## so its body on the server stands where the last one ended, and goes on from there with the same pace.
## It used to run out as if the thumb had gone up, 1 to 2 m at a sprint, and the phone, which knew nothing of it, was pulled there.

const NEAR := 0.5                        ## m: shoved farther than that meanwhile, it goes on as it is
const HANGS := 36                        ## ticks a leap may stop in the air. Then they fall: nobody hangs there for a lost line
const CLIMBS := 78                       ## ticks somebody stays in the middle of a climb or half over a sill

var _kept := {}
var _n := 0


## Each tick without a step.
func stand(b: PlayerBody, yaw: float, dt: float) -> void:
	_n += 1
	if b.is_mantling() and _n < CLIMBS or _kept.is_empty() and not b.is_on_floor() and _n < HANGS:
		return
	if _kept.is_empty():
		_kept = {"at": b.global_position, "v": b.velocity, "move": b.get_move_state(), "breath": [b.pace.breath, b.pace._spent] if b.pace else []}
		b.velocity = Vector3(0, b.velocity.y, 0)
		b._slide_left = 0.0
	var c := InputCommand.new()
	c.yaw = yaw
	b.apply_command(c, dt)


## Before the next step.
func over(b: PlayerBody) -> void:
	_n = 0
	if _kept.is_empty():
		return
	var k := _kept
	_kept = {}
	if b.global_position.distance_to(k.at) > NEAR:
		return
	b.set_move_state(k.move)
	b.velocity = k.v
	if b.pace and k.breath:
		b.pace.breath = k.breath[0]
		b.pace._spent = k.breath[1]


## The body was set down somewhere else.
func forget() -> void:
	_n = 0
	_kept = {}
