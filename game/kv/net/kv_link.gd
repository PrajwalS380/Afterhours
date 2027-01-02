class_name KvLink
extends Node3D
## The phone's end of a shared night. You move at once; when the server says you stood elsewhere, everything it hasn't
## seen yet is walked again from there and the rest of the gap fades away. Others are drawn 0.2 s in the past.

const LATE := 6.0                         ## ticks
const NEAR_ENOUGH := 0.05                 ## m
const AGAIN := 3                          ## each command is sent this often: one lost packet does no harm
const ALL_AGAIN := 26                     ## and so many when the server has confirmed none for a while: as many as it lets wait (KvGuest.QUEUE)
const SLOWS := 10                         ## ticks without news: from here on the stick counts less and less …
const STOPS := 18                         ## … and from here on you stand. The server makes up 26 steps (KvGuest.QUEUE), some are on their way, more would be thrown back
const SILENT := 4                         ## ticks
const AHEAD := 2.0                        ## ticks past the last news in which others still go on
const GONE := 15                          ## ticks without news: out of sight
const ANSWER_MS := 6000
const TRIES_S := 2.5                      ## s between two tries after the line was lost. The server keeps your place for 90 s, your case for ever
const FORGET := 300                       ## ticks until their body is given back

signal signed(who: KvOther, what: String)
signal fainted                           ## too cold: dark, and the server puts you in the nearest dry place
signal joined
signal cut                               ## the line is gone; it is tried again until it's back
signal full
signal new_night
signal came(o: KvOther)

var walker: KvWalker
var ground := Callable()
var on := false
var seat := -1
var minute := 0.0
var others := {}                          ## seat → KvOther
var latest := 0
var now := 0                              ## the server's tick as this phone counts it: goes on when packets are late
var first_317 := -1                       ## the tick at which 3:17 begins, the same on every phone
var corrections := 0
var corrected := 0.0                      ## m, all together
var worst := 0.0
var snapshots := 0
var _show := 0.0
var _past: Array = []                     ## [{c, at, move}] not yet confirmed
var _send: Array = []
var _acked := -1
var _until := -1                         ## the last command of a silence: until it is confirmed, all are sent again
var _silent := 0                          ## ticks since the last news
var _waits_for := 0                       ## commands since the last that was confirmed
var _asked := 0
var _answers := {}                       ## number → what the server said
var _try_in := 0.0
var _news := {}                          ## the last snapshot, until the next tick


func _ready() -> void:
	name = "Link"
	NetService.event_received.connect(_event)
	NetService.packet_received.connect(_packet)
	walker.commanded.connect(_walked)
	walker.stick = stick
	EventBus.net_status_changed.connect(_status)


## People you can see or hear right now.
func here() -> Array:
	return others.values().filter(func(o: KvOther) -> bool: return o.visible)


## Asks to stand elsewhere: after sleeping or fainting. The server checks the place.
func wake(at: Vector3, yaw: float) -> void:
	_past.clear()
	if on:
		NetService.send_event_to_server({"type": "wake", "at": at, "yaw": yaw})


## A sign with the hands, for those who can see you.
func show_sign(what: String) -> void:
	if on:
		NetService.send_event_to_server({"type": "sign", "what": what})


## You sat down in a dry corner, or got up.
func corner(at: Vector3, sits: bool) -> void:
	if on:
		NetService.send_event_to_server({"type": "corner", "at": at, "sits": sits})


## Asks the server something about your case and waits for the answer. {"lost": true} when none came.
func request(what: String, payload := {}) -> Dictionary:
	if not on:
		return {"lost": true}
	_asked += 1
	var n := _asked
	NetService.send_event_to_server({"type": "case", "n": n, "what": what, "p": payload})
	var until := Time.get_ticks_msec() + ANSWER_MS
	while is_inside_tree() and on and not _answers.has(n) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	var r: Dictionary = _answers.get(n, {"lost": true})
	_answers.erase(n)
	return r


## Alone until the line is back. Your own night goes on: nothing stands still because of a tunnel.
func _status(s: int, _why: String) -> void:
	if on and s == NetService.Status.FAILED:
		on = false
		_try_in = TRIES_S * 0.4
		_past.clear()
		_send.clear()
		_news = {}
		for o: KvOther in others.values():
			o.queue_free()
		others.clear()
		cut.emit()


func _event(_peer: int, e: Dictionary) -> void:
	match e.get("type"):
		"night":
			seat = int(e.seat)
			_try_in = 0.0
			_silent = 0
			latest = 0                          # perhaps the server is a new one
			minute = float(e.minute)
			now = int(e.get("tick", 0))
			var left := float(e.get("stands", 0.0))
			first_317 = now - roundi((KvMoment.LONG - left) * Engine.physics_ticks_per_second) if left > 0.0 else -1
			on = true
			_past.clear()
			walker.place(e.at, e.yaw)
			joined.emit()
		"case":
			if int(e.get("n", 0)) > _asked - 8 and e.get("r") is Dictionary:
				_answers[int(e.n)] = e.r
		"sign":
			if others.has(e.get("seat")):
				others[e.seat].look.gesture(str(e.get("what", "")))
				signed.emit(others[e.seat], str(e.get("what", "")))
		"faint":
			fainted.emit()
		"woke":
			if e.get("at") is Vector3:
				_past.clear()
				walker.place(e.at, -PI / 2)
		"full":
			full.emit()


func _walked(c: InputCommand) -> void:
	if not on:
		return
	_past.append({"c": c, "at": walker.body.global_position, "move": walker.body.get_move_state(), "doing": KvWire.doing(walker.body)})
	if _past.size() > 90:                    # 3 s without an answer
		_past.pop_front()
	NetService.send_packet(1, NetProtocol.encode_commands(_to_send(c)))


## This command, and those before it that the server may have missed.
func _to_send(c: InputCommand) -> Array:
	_send.append(c)
	if _send.size() > ALL_AGAIN:
		_send.pop_front()
	_waits_for += 1
	if _waits_for > SILENT or _silent > SILENT:
		_until = c.tick
	return _send.slice(-ALL_AGAIN if _acked < _until else -AGAIN)


func _packet(_peer: int, data: PackedByteArray) -> void:
	if not on:
		return
	var s := KvWire.decode(data)
	if s.is_empty() or s.tick <= latest:
		return
	latest = s.tick
	_silent = 0
	snapshots += 1
	if s.minute < minute - 5.0:
		new_night.emit()
	minute = s.minute
	_tell_317(s.tick)
	_news = s
	walker.needs.heard(s.warmth, s.wet)
	for k: int in s.others:
		if not others.has(k):
			var o := KvOther.new()
			o.seat = k
			o.ways = walker.ways
			o.ground = ground
			o.hear(s.tick, s.others[k])
			others[k] = o
			add_child(o)
			came.emit(o)
		else:
			others[k].hear(s.tick, s.others[k])


## Each snapshot before 3:17 says when it will be, so lost packets change nothing.
func _tell_317(tick: int) -> void:
	now = maxi(now, tick)
	if now - tick > 60:                       # counted too far while nothing came
		now = tick
	if minute < KvNight.THREE_17:
		first_317 = tick + ceili((KvNight.THREE_17 - minute) * 60.0 * Engine.physics_ticks_per_second - 0.01)
	elif first_317 > tick:                    # a night that runs faster
		first_317 = tick


## Seconds since 3:17 began, below 0 before it. −1000 when this phone can't know.
func since_317() -> float:
	return (now - first_317) / float(Engine.physics_ticks_per_second) if on and first_317 >= 0 else -1000.0


## The tick others are shown at, one tick later. Without news it waits just behind the last one and they stand still; it ran on
## once, was set back when it was 10 ticks ahead, and everybody jumped back and forth until the line was there again.
static func show_next(show_: float, latest_: int) -> float:
	var to := latest_ - LATE
	if to - show_ > 10.0 or show_ > latest_ + 10.0:      # much came at once, or another server counts from 0
		return to
	return minf(show_ + 1.0 + clampf((to - show_) * 0.1, -0.3, 0.3), maxf(show_, latest_ + AHEAD))


## Never further ahead than the server can make up: on a silent line you slow down and stand, instead of walking on and being
## thrown back by metres. Counted by the silence, not by the steps without an answer: a slow line that works is no reason to stand.
func stick() -> float:
	if not on or latest == 0:                # the server speaks only after the first step
		return 1.0
	return clampf(float(STOPS - _silent) / (STOPS - SLOWS), 0.0, 1.0)


## The moment others are drawn at, between two ticks.
func shown() -> float:
	return minf(_show + Engine.get_physics_interpolation_fraction(), maxf(_show, latest + AHEAD))


## The server has walked up to this command.
func _confirmed(ack: int) -> void:
	if ack != _acked:
		_acked = ack
		_waits_for = 0


## Only inside a physics tick: elsewhere move_and_slide takes the picture's time step, and the way comes out wrong.
func _right(s: Dictionary) -> void:
	_confirmed(s.ack)
	var then := {}
	while not _past.is_empty() and _past[0].c.tick <= s.ack:
		then = _past.pop_front()
	if then.is_empty() or then.c.tick != s.ack:
		return
	var gap: float = (then.at as Vector3).distance_to(s.at)
	if gap < NEAR_ENOUGH and then.move[0] == s.stance and then.doing == s.doing:
		return
	corrections += 1
	corrected += gap
	worst = maxf(worst, gap)
	if gap > 1.0:                            # far too much for a blow or a step: say what was going on (the answer is normally 5 to 10 ticks old)
		print("CORRECTION %.2f m at %s, answer %d ticks old, doing %d and %d, stance %d and %d, speed %.1f and %.1f" % [gap, (s.at as Vector3).snapped(Vector3.ONE * 0.1), _past.size(), then.doing, s.doing, then.move[0], s.stance, walker.body.velocity.length(), (s.v as Vector3).length()])
	var b := walker.body
	var was := b.global_position
	b.set_move_state(then.move)
	b.set_net_state(s.stance, Vitals.Life.ALIVE, false)
	KvWire.take_way(b, s.way)
	b.global_position = s.at
	b.velocity = s.v
	b.pace.breath = s.breath
	b.pace._spent = s.spent
	b.replaying = true
	for h: Dictionary in _past:
		b.apply_command(h.c, 1.0 / Engine.physics_ticks_per_second)
		h.at = b.global_position
		h.move = b.get_move_state()
		h.doing = KvWire.doing(b)
	b.replaying = false
	walker.moved_by(b.global_position - was)


func _physics_process(_dt: float) -> void:
	if not on:
		return
	now += 1
	_silent += 1
	if not _news.is_empty():
		_right(_news)
		_news = {}
	_show = show_next(_show, latest)
	for k: int in others.keys():
		var quiet: int = latest - int(others[k].spots[-1].tick)
		others[k].visible = quiet < GONE
		if quiet > FORGET:
			others[k].queue_free()
			others.erase(k)


func _process(dt: float) -> void:
	if _try_in > 0.0 and NetService.status != NetService.Status.CONNECTING:
		_try_in -= dt
		if _try_in <= 0.0:
			NetService.connect_again()
			_try_in = NetService.again_in(TRIES_S)
	for o: KvOther in here():
		o.update(shown(), dt)
