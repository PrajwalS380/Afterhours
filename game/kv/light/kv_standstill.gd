class_name KvStandstill
extends Node
## 3:17 (K-22, chapter 49): for exactly one minute the world stands. Drops hang in the air, flames, sea and steam stand,
## colours lose a third. Then all drops fall together.
##   var stand := KvStandstill.new()
##   stand.setup(lane, rain, wet, far, environment)
##   add_child(stand)
##   stand.begin()                       # alone
##   stand.hear(link.latest, link.minute)       # with others: each tick. Every phone finds the same first and last tick by itself
## Whoever walks, talks or makes a sound during that minute is KvMoment's.

signal began
signal ended                             ## the drops let go: here belongs the loudest sound of the night

const AT := 27.0                         ## minute of the night: 3:17
const TICKS := 1800                      ## one minute of 30 ticks a second
const PER_MINUTE := 1800.0
const COLOUR := 0.667                    ## a third is gone
const FADE_S := 0.8

var on := false
var tick := 0                            ## the shared clock
var first := -1                          ## the tick it begins, −1 = not known
var _heard := -1                         ## newest tick from the server
var _was := -1.0                         ## the minute it said then
var _came_late := false                  ## this phone joined in the middle of it
var _deep := 0.0                         ## how far the colours are gone
var _lane: KvLane
var _rain: KvRain
var _wet: KvWet
var _far: Node
var _air: Environment
var _own := {}                           ## the picture's colours before, and what we wrote last
var _steam := {}                         ## particles that stand, and how fast they were


func setup(lane: KvLane, rain: KvRain = null, wet: KvWet = null, far: Node = null, air: Environment = null) -> void:
	name = "Standstill"
	_lane = lane
	_rain = rain
	_wet = wet
	_far = far
	_air = air


## The first tick at which the night's clock, `minute` at `at_tick`, is at 3:17 or later.
static func first_tick(at_tick: int, minute: float, speed := 1.0) -> int:
	return at_tick + ceili((AT - minute) * PER_MINUTE / speed - 0.01)


## Alone: now.
func begin() -> void:
	first = tick
	_step(0.0)


## What the server said last. It costs nothing to say the same thing twice.
func hear(at_tick: int, minute: float) -> void:
	if at_tick < _heard - 300:               # another server, or a new one
		_heard = -1
		_was = -1.0
		first = -1
		tick = at_tick
	if at_tick <= _heard:
		return
	_heard = at_tick
	if at_tick > tick + 2 or at_tick < tick - 30:      # never a small step back: that would begin or end it twice
		tick = at_tick
	if minute < AT:
		first = first_tick(at_tick, minute)
		_came_late = false
	elif first < 0:                          # nobody told this phone the first tick: as long as the clock stands, the world does
		_came_late = minute == _was
	_was = minute


func _physics_process(dt: float) -> void:
	tick += 1
	_step(dt)


func _step(dt: float) -> void:
	var now := first >= 0 and tick >= first and tick < first + TICKS or _came_late
	if now != on:
		on = now
		for w: Object in [_rain, _wet]:
			if w:
				w.stands = on
		if _far:
			_far.set_process(not on)         # the sea and its lights
		if _lane:
			_hold_steam()
		if on:
			began.emit()
		else:
			ended.emit()
	var goal := 1.0 if on else 0.0
	if _air and (_deep != goal or goal == 0.0 and not _own.is_empty()):
		_deep = move_toward(_deep, goal, dt / FADE_S)
		_colours()


## KvPast has colours of its own. As long as it has them, we keep our hands off.
func _colours() -> void:
	if _own.is_empty():
		_own = {"full": _air.adjustment_saturation, "used": _air.adjustment_enabled, "wrote": _air.adjustment_saturation}
	if not is_equal_approx(_air.adjustment_saturation, _own.wrote):
		return
	_air.adjustment_enabled = _deep > 0.0 or _own.used
	_air.adjustment_saturation = _own.full * lerpf(1.0, COLOUR, smoothstep(0.0, 1.0, _deep))
	_own.wrote = _air.adjustment_saturation
	if _deep == 0.0:
		_own = {}


## Steam and sparks hang too. Not your own breath.
func _hold_steam() -> void:
	if on:
		for p: CPUParticles3D in _lane.get_parent().find_children("*", "CPUParticles3D", true, false):
			if not p.get_parent() is KvBreath:
				_steam[p] = p.speed_scale
				p.speed_scale = 0.0
		return
	for p: Variant in _steam:
		if is_instance_valid(p):
			p.speed_scale = _steam[p]
	_steam = {}


func _exit_tree() -> void:
	if on:
		first = -1
		_came_late = false
		_step(1.0)
