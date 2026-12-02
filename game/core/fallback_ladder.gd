class_name FallbackLadder
extends RefCounted
## Automatic quality fallback (GFX-001, D-65 Confirmed): pure logic, no rendering, so it can be unit-tested.
## Feed it frame times; it answers +1 (cut one more thing), -1 (bring one thing back) or 0.
##   • Step down: the 90th-percentile frame time of the last 5 s stays over budget for 10 s.
##   • Step up: it stays under 80 % of budget for 60 s, and nobody fought in the last 10 s (no flicker mid-fight).
##   • A thermal warning steps down once at once (GFX-004).
## `step` is one number for the whole ladder; Graphics turns it into effects (see Graphics.effective()).

const WINDOW_S := 5.0
const SUSTAIN_S := 10.0
const RECOVER_S := 60.0
const RECOVER_RATIO := 0.8
const COMBAT_LOCK_S := 10.0

var budget_ms := 33.3
var max_step := 5
var step := 0

var _samples: Array = []          ## [time_s, frame_ms]
var _over_since := -1.0
var _under_since := -1.0
var _last_combat := -1.0e9


## One frame. `now` in seconds (any steady clock), `frame_ms` = that frame's duration.
func feed(now: float, frame_ms: float) -> int:
	_samples.append([now, frame_ms])
	while _samples.size() > 0 and float(_samples[0][0]) < now - WINDOW_S:
		_samples.pop_front()
	if _samples.is_empty() or now - float(_samples[0][0]) < WINDOW_S * 0.5:
		return 0                      # not enough data yet (just started, or just changed a step)
	var p90 := percentile90()
	if p90 > budget_ms:
		_under_since = -1.0
		if _over_since < 0.0:
			_over_since = now
		elif now - _over_since >= SUSTAIN_S and step < max_step:
			step += 1
			_restart(now)
			return 1
	elif p90 < budget_ms * RECOVER_RATIO:
		_over_since = -1.0
		if _under_since < 0.0:
			_under_since = now
		elif now - _under_since >= RECOVER_S and step > 0 and now - _last_combat >= COMBAT_LOCK_S:
			step -= 1
			_restart(now)
			return -1
	else:
		_over_since = -1.0
		_under_since = -1.0
	return 0


## Shots fired or heard nearby: no stepping up for COMBAT_LOCK_S.
func note_combat(now: float) -> void:
	_last_combat = now


## The phone says it's hot: one step down now (GFX-004).
func thermal_warning(now: float) -> int:
	if step >= max_step:
		return 0
	step += 1
	_restart(now)
	return 1


func percentile90() -> float:
	var v: Array = []
	for s in _samples:
		v.append(float(s[1]))
	if v.is_empty():
		return 0.0
	v.sort()
	return float(v[mini(v.size() - 1, int(ceil(v.size() * 0.9)) - 1)])


func _restart(now: float) -> void:
	_samples.clear()                  # judge the new step on its own frames
	_over_since = -1.0
	_under_since = now if step > 0 else -1.0
