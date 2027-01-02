class_name KvGuest
extends KvSurvivor
## A player on the server of a shared survival night. The phone sends what the thumbs do; this body does it by the same
## rule. When the line is gone for a while the night doesn't stand still: they look after themselves as the others do.

const LATE_WORD := 120                   ## ticks: a sure word is sent again after ever longer waits, so it may come twice as late as the steps
const QUEUE := 26                         ## commands that may wait: those of a silence (KvLink.STOPS) and those on their way. With 8 a bunch that came late was thrown away, and its player pulled back by two metres (D-2016)
const GAP := 5                           ## ticks without a command: that is a hole, not a tremble
const HANGS := 90                        ## ticks somebody stays in the middle of a climb while their line is silent
const FEW := 5                            ## so many may wait because a line wavers. More is a bunch: caught up at two in a tick
const WAITS := 12                         ## ticks without a command before the body stops
const AWAY_S := 6.0                       ## s: then the computer looks after them
const BUILDS_S := 25.0                     ## s a phone may take to build the lane; the body lies still until then
const FOE_S := 4.0
const ASKS_MOST := 100

var looks := {}                         ## gun → its look (KvWakings.clean). Not in the body: nobody looks at a server
var peer := 0                             ## 0: the line is gone
var ticket := ""
var ready_ := false                       ## the phone has its night built
var ack := 0
var last := InputCommand.new()
var queue: Array[InputCommand] = []
var knows := {}                           ## num → tick until which they're told
var away_s := 0.0
var foe_s := 0.0
var shown := 0                            ## the tick their picture showed when they fired
var prying := ""                          ## the crate they work at, or who they help up: "lift/p3"
var gap_from := -1000                    ## the server's tick at which their line last fell silent, and how far their phone had counted then
var gap_ack := 0
var lift_sure := false                   ## their phone held on to the end: the last ticks are the server's
var mend_from := 1 << 40                 ## the tick their hands began at a bandage
var pry_from := 0                         ## tick
var pried_at := Vector3.INF
var busy_until := 0                       ## tick: hands are busy with a coat
var aside := 0.0                         ## rad, their head beside their chest
var _heard := false
var _looked_after := false                ## the computer does it just now
var _dry := 0
var halt := KvHalt.new()                 ## while nothing is heard
var ears := 2                            ## what they want to hear (KvVoice)
var asked_silence := 0                   ## how often tonight they made somebody silent, or not
var reported := {}                       ## num → true
var spoken: Array = []                   ## this second: [tick, packets]
var _owed := 0
var _least := 0


func _init() -> void:
	real = true


func packet(data: PackedByteArray) -> void:
	var newest := ack if queue.is_empty() else queue[-1].tick
	for c in NetProtocol.decode_commands(data):
		if c.tick > newest and is_finite(c.yaw) and is_finite(c.pitch) and c.tick < newest + 100000:
			c.buttons &= InputCommand.Flag.JUMP | InputCommand.Flag.CROUCH | InputCommand.Flag.SPRINT
			c.action = InputCommand.Action.PRONE if c.action == InputCommand.Action.PRONE else 0      # lying down is all there is
			queue.append(c)
			newest = c.tick
			_heard = true
	while queue.size() > QUEUE:
		queue.pop_front()


## Its first step is here, so the night stands there. `ready_` comes before the building, and that takes seconds.
func plays() -> bool:
	return _heard


## A new line, perhaps a new phone: its counting starts again.
func again_here(peer_: int) -> void:
	peer = peer_
	body.stop_climbing()
	body.velocity = Vector3.ZERO           # the phone is told this place, so it stays this place
	ready_ = false
	ack = 0
	queue.clear()
	_heard = false
	_dry = 0
	halt.forget()
	_owed = 0
	prying = ""
	away_s = 0.0
	want = ""
	trail = []
	next = 0
	nudge = Vector2.ZERO
	aims_at = ""


## The player is there again. What the computer was just doing ends: its finger leaves the trigger. It stayed on it once, and
## the gun fired and loaded by itself for ever.
func _hands_back() -> void:
	_looked_after = false
	want = ""
	trail = []
	next = 0
	nudge = Vector2.ZERO
	aims_at = ""
	_burst_s = 0.0
	_stop_s = 0.0
	if fists.gun:
		fists.gun.held = false
		fists.gun.aiming = false
		fists.gun._asked = 0.0


func head_turn() -> float:
	return super() if gone() else aside


## Then the computer looks after them. Not in the Armoury: nobody can harm them there, so the body waits where it is. The
## computer hid them behind a table while a slow phone was still building, and they woke crouched (phone build 461).
func gone() -> bool:
	if night and night.room and night.room.m.visits():
		return false
	return away_s > (AWAY_S if peer == 0 else BUILDS_S)


func _physics_process(dt: float) -> void:
	var p := person()
	if p == null:
		return
	away_s = 0.0 if peer != 0 and _heard else away_s + dt
	if gone():
		_looked_after = true
		halt.forget()
		_think_in = minf(_think_in, 0.35)      # no long look round: the night goes on
		super(dt)
		return
	if _looked_after:
		_hands_back()
	_tick += 1
	_was = _now
	if p.state == "up":
		_commands(dt)
	else:                                    # lies there, or sits in the hall
		halt.forget()
		queue.clear() if queue.is_empty() else _skip()
		var c := InputCommand.new()
		c.yaw = last.yaw
		body.apply_command(c, dt)
	_now = body.global_position
	pitch = last.pitch
	hands = 0.0
	if not night.still():
		_body_feels(dt, p)
		if fists.gun:
			fists.gun.step(dt, needs.job_time())
	foe_s -= dt
	if foe_s <= 0.0 or foe_near != "" and (not _alive(foe_near) or night.where(foe_near).distance_to(at()) > 4.2 or body.horizontal_speed() > KvPace.RUNS):
		foe_near = ""


## When did they begin what the phone says it began at its own tick `t`? Now, or earlier if the line was silent just before; never
## earlier than that time allows, and never more than `most` ticks ago.
func began(t: int, now_: int, most := 60) -> int:
	if t <= gap_ack or now_ - gap_from > most + LATE_WORD:
		return now_
	return clampi(gap_from + t - gap_ack, now_ - most, now_)


func own_pace() -> Vector3:
	return super() if gone() or last.move.length() > 0.1 and _dry <= WAITS else Vector3.ZERO


## Nothing heard for that long: nobody knows whether the finger is still down.
func silent(seconds: float) -> bool:
	return gone() or _dry > seconds * Engine.physics_ticks_per_second


func _skip() -> void:
	ack = queue[-1].tick
	last = queue[-1]
	queue.clear()


## One command for each tick (as KvIsland does it): a late one is waited for, what was waited is caught up later.
func _commands(dt: float) -> void:
	if queue.is_empty():
		_dry += 1
		if _dry == GAP:
			gap_from = (night as KvSurviveHost).tick - GAP if night is KvSurviveHost else -1000
			gap_ack = ack
		_owed = mini(_owed + 1, QUEUE)
		_least = 0
		if _dry > WAITS and _dry < HANGS and body.is_mantling():
			return                               # half over the sill: waits for their steps, or the phone is set down somewhere else
		if _dry > WAITS or not _heard:
			halt.stand(body, last.yaw, dt)
		return
	_dry = 0
	halt.over(body)
	_do(queue.pop_front(), dt)
	_least = mini(_least, queue.size())
	if queue.size() > FEW and _owed > 0:
		_owed -= 1
		_do(queue.pop_front(), dt)
	if (_tick + num) % 30 == 0:
		if _least >= 2 and _owed > 0 and not queue.is_empty():
			_owed -= 1
			_do(queue.pop_front(), dt)
		_least = QUEUE


func _do(c: InputCommand, dt: float) -> void:
	last = c
	ack = c.tick
	body.apply_command(c, dt)


## The chest goes where they look, as on their own phone.
func _turn(dt: float, here: Vector3) -> Vector3:
	if not gone() and not rival.is_finite() and limbs.facing(body) == INF and look.lie <= 0.0:
		facing = last.yaw + PI
		return Vector3(body.velocity.x, 0, body.velocity.z)
	return super(dt, here)


func _pries() -> bool:
	return super() if gone() else prying != ""


# What others make a computer do, a player decides alone.

func hears(where_: Vector3, may := true) -> bool:
	return super(where_, may) if gone() else false


func hears_shot(where_: Vector3) -> void:
	if gone():
		super(where_)


func at_gunpoint(who_: String, seconds: float) -> void:
	if gone():
		super(who_, seconds)


func hit_by(who_: String) -> void:
	if gone():
		super(who_)
	elif foe_near == "":
		foe_near = who_
		foe_s = FOE_S
