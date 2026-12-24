class_name KvNeeds
extends RefCounted
## Warm and dry (piece 17, chapter 8). No bars: the body shows it (KvBody), one sign appears when it's about to matter.
## The server runs this twice a second for everyone; the phone runs the same rule between two answers.
## All speeds are per minute, so any step length gives the same night.

signal sign_wanted(what: String)         ## "cold" once below 30, "wet" once above 50. Again only after it was good
signal blacked_out                       ## warmth reached 0: wake up in the nearest shelter

# The first numbers; setting `body` in chapter 30 can change them.
const COMFORT := 20.0                    ## °C that costs nothing when dry and out of the wind
const LOSS := 0.17                       ## warmth lost per minute for each °C below that
const WET_DOUBLE_AT := 50.0
const SOAK := 25.0                       ## wetness per minute in the heaviest rain without a coat: 4 minutes
const DRY_ALONE := 2.0
const DRY_FIRE := 22.0
const FIRE := 30.0
const PERSON := 6.0
const EFFORT := 1.8                      ## moving warms, but only up to EFFORT_TO
const EFFORT_TO := 70.0
const SHAKE_AT := 25.0

var harsh := 1.0                         ## × what the air takes: a survival night bites faster than an ordinary one
var cosy := 1.0                          ## × what fire and dry walls give back
var warmth := 100.0
var wet := 0.0
## What the clothes you found keep out, each 0…1. A bought look changes nothing here.
var coat := {"rain": 0.0, "wind": 0.1, "warm": 0.1}
var _told_cold := false
var _told_wet := false
var _out := false


## `air`: the weather contract (temperature °C, wind m/s, rain 0…1).
## `place`: {roof, walls, fire, person}, each 0…1. `effort` 0 standing … 1 sprinting.
func step(dt: float, air: Dictionary, place := {}, effort := 0.0) -> void:
	var m := clampf(dt, 0.0, 5.0) / 60.0
	var roof := _share(place, "roof")
	var walls := _share(place, "walls")
	var fire := _share(place, "fire")
	var rain := _share(air, "rain") * (1.0 - roof)
	var wind := clampf(_number(air, "wind", 0.0), 0.0, 40.0) * (1.0 - walls) * (1.0 - _share(coat, "wind"))
	wet = clampf(wet + (SOAK * rain * (1.0 - _share(coat, "rain")) - (0.0 if rain > 0.02 else (DRY_ALONE + DRY_FIRE * fire) * cosy)) * m, 0.0, 100.0)
	var feels := _number(air, "temperature", COMFORT) - 0.7 * wind - 4.0 * rain * wet / 100.0 + 6.0 * walls
	var loss := maxf(COMFORT - feels, 0.0) * LOSS * (1.0 - 0.8 * _share(coat, "warm") * (1.0 - 0.6 * wet / 100.0))
	loss *= 1.0 + smoothstep(WET_DOUBLE_AT - 5.0, WET_DOUBLE_AT + 5.0, wet)
	loss *= harsh
	var gain := FIRE * fire + PERSON * _share(place, "person")
	if warmth < EFFORT_TO:
		gain += EFFORT * clampf(effort, 0.0, 1.0)
	if loss < 0.01 and gain < 0.01:
		gain = 1.0                             # a dry, mild place: slowly good again
	warmth = clampf(warmth + (gain * cosy - loss) * m, 0.0, 100.0)
	_tell()


## Tea +15, and so on. Too much is simply lost.
func warm_up(by: float) -> void:
	warmth = clampf(warmth + maxf(by, 0.0), 0.0, 100.0)
	_tell()


## In water: 0.3 = to the knee, 1 = under.
func into_water(deep: float) -> void:
	wet = maxf(wet, 100.0 * clampf(deep, 0.0, 1.0))
	_tell()


## 0…1, how cold the body looks: shoulders up from 60, shaking hands below 30.
func looks_cold() -> float:
	return clampf((60.0 - warmth) / 45.0, 0.0, 1.0)


func aim_shake() -> float:
	return clampf((SHAKE_AT - warmth) / SHAKE_AT, 0.0, 1.0)


## × the time of small jobs (opening, tying, searching).
func job_time() -> float:
	return 2.0 if warmth < SHAKE_AT else 1.0


func step_noise() -> float:
	return 1.0 + 0.3 * smoothstep(WET_DOUBLE_AT - 5.0, WET_DOUBLE_AT + 5.0, wet)


## The server's numbers: they count, your phone's were a guess.
func heard(warm: float, soaked: float) -> void:
	warmth = clampf(warm, 0.0, 100.0)
	wet = clampf(soaked, 0.0, 100.0)
	_out = warmth <= 0.0                       # who faints, the server says
	_tell()


func wake_up() -> void:
	warmth = 40.0
	wet = minf(wet, 30.0)
	_out = false


func save() -> Dictionary:
	return {"warmth": snappedf(warmth, 0.1), "wet": snappedf(wet, 0.1)}


func restore(d: Dictionary) -> void:
	warmth = clampf(_number(d, "warmth", 100.0), 0.0, 100.0)
	wet = clampf(_number(d, "wet", 0.0), 0.0, 100.0)
	_out = false


func _tell() -> void:
	if warmth < 30.0 and not _told_cold:
		_told_cold = true
		sign_wanted.emit("cold")
	elif warmth > 45.0:
		_told_cold = false
	if wet > WET_DOUBLE_AT and not _told_wet:
		_told_wet = true
		sign_wanted.emit("wet")
	elif wet < 30.0:
		_told_wet = false
	if warmth <= 0.0 and not _out:
		_out = true
		blacked_out.emit()


static func _share(d: Dictionary, k: String) -> float:
	return clampf(_number(d, k, 0.0), 0.0, 1.0)


## A broken number from the network must never freeze anyone.
static func _number(d: Dictionary, k: String, or_else: float) -> float:
	var v: Variant = d.get(k, or_else)
	return float(v) if (v is float or v is int) and is_finite(float(v)) else or_else
