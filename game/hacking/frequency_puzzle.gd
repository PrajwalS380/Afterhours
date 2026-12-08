class_name FrequencyPuzzle
extends HackPuzzle
## Frequency hunt (DR-057): slide the tuner (0–1) until the signal is strong, then hold it inside the window for
## HOLD_S. The signal meter rises as the tuner nears the hidden frequency; from security 2 the frequency drifts slowly,
## so you have to follow it. The slider is the control; tilting the phone may drive the same slider (AC4: gyro optional).
## The hidden frequency stays with the authority; the phone sees the strength only.

const HOLD_S := 2.0

var tuner := 0.5
var held := 0.0
var _freq := 0.5
var _drift := 0.0
var _t := 0.0


func _generate(rng: RandomNumberGenerator) -> void:
	_freq = rng.randf_range(0.1, 0.9)
	while absf(_freq - tuner) < 0.15:
		_freq = rng.randf_range(0.1, 0.9)
	_drift = (0.02 if level >= 2 else 0.0) * (1.0 if rng.randf() < 0.5 else -1.0)


## How close the tuner must be.
func window() -> float:
	return 0.05 - 0.01 * level


func move(m: Dictionary) -> bool:
	var p = m.get("pos")
	if not (p is int or p is float) or is_nan(float(p)):
		return false
	tuner = clampf(float(p), 0.0, 1.0)
	moves += 1
	return true


func tick(dt: float) -> void:
	_t += dt
	if _drift != 0.0:   # a slow walk that bounces off the ends of the band
		_freq += _drift * dt
		if _freq < 0.1 or _freq > 0.9:
			_drift = -_drift
			_freq = clampf(_freq, 0.1, 0.9)
	if absf(tuner - _freq) <= window():
		held += dt
	else:
		held = 0.0


## 0–1, highest on the frequency (what the meter shows).
func strength() -> float:
	return clampf(1.0 - absf(tuner - _freq) / 0.4, 0.0, 1.0)


func solved() -> bool:
	return held >= HOLD_S


func public_view() -> Dictionary:
	return {"kind": kind, "tuner": tuner, "strength": snappedf(strength(), 0.01), "held": snappedf(held, 0.05), "hold_s": HOLD_S}


## Which way to slide.
func hint() -> Dictionary:
	return {"dir": 1 if _freq > tuner else -1}


func frequency_for_tests() -> float:
	return _freq
