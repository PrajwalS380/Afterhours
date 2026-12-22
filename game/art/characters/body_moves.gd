class_name BodyMoves
extends RefCounted
## The bigger movements of a person, as real sequences (L-517). Looks only, like BodyTurn: positions, hitboxes and
## stances are the PlayerBody's.
##   • Sit and sleep: squat, a hand back on the ground, sit, lie back; getting up runs the same way back.
##   • Prone: down over the knees and hands, and up over them again.
##   • Jump, fall, land: knees up, legs reaching for the ground, then knees and body taking the weight.
##   • Breathing: deep and quick after a sprint, slowing down again.

const SIT_S := 1.3
const SLEEP_S := 2.4
const PRONE_S := 0.55
const TIRED_IN_S := 12.0         ## this long sprinting = fully out of breath
const TIRED_OUT_S := 14.0
const AIR_V := 2.6               ## m/s up or down that only a jump or a fall reaches

## Squatting low, weight going back onto the left hand.
const SQUAT := {"hips_y": 0.42, "hips_x": 0.0, "torso_x": -0.45, "hip_l": 1.65, "hip_r": 1.45, "knee_l": -2.1, "knee_r": -2.0,
	"shoulder_l": -0.75, "elbow_l": 0.15, "arm_out_l": -0.3, "shoulder_r": 0.9, "elbow_r": 0.6, "arm_out_r": 0.05}
## Sitting on the ground, knees up, forearms resting on them.
const SIT := {"hips_y": 0.17, "hips_x": 0.0, "torso_x": -0.12, "hip_l": 2.22, "hip_r": 2.3, "knee_l": -1.62, "knee_r": -1.72,
	"shoulder_l": 0.72, "elbow_l": 0.85, "arm_out_l": 0.02, "shoulder_r": 0.78, "elbow_r": 0.95, "arm_out_r": -0.02}
## Leaning back on both hands on the way down.
const LEAN := {"hips_y": 0.15, "hips_x": 0.55, "torso_x": 0.1, "hip_l": 1.2, "hip_r": 1.45, "knee_l": -0.75, "knee_r": -1.35,
	"shoulder_l": -0.95, "elbow_l": 0.5, "arm_out_l": -0.35, "shoulder_r": -0.95, "elbow_r": 0.5, "arm_out_r": 0.35}
## Asleep on the back, one knee up, a hand on the belly.
const LIE := {"hips_y": 0.13, "hips_x": 1.5, "torso_x": 0.05, "hip_l": 0.04, "hip_r": 0.52, "knee_l": -0.06, "knee_r": -0.95,
	"shoulder_l": 0.02, "elbow_l": 0.2, "arm_out_l": -0.42, "shoulder_r": 0.12, "elbow_r": 1.45, "arm_out_r": 0.12, "arm_yaw_r": 1.2}
## On hands and knees, between standing and prone.
const ALL_FOURS := {"hips_y": 0.5, "hips_x": -0.5, "torso_x": -0.72, "hip_l": 0.62, "hip_r": 0.42, "knee_l": -1.69, "knee_r": -1.49,
	"shoulder_l": 1.2, "elbow_l": 0.1, "arm_out_l": -0.08, "shoulder_r": 1.2, "elbow_r": 0.1, "arm_out_r": 0.08}

var air := 0.0                   ## 0 on the ground … 1 in the air
var tired := 0.0
var breath := 0.0                ## breaths taken (a phase)
var _low := 0.0                  ## 0 standing … 1 all the way down
var _low_kind := ""
var _falling := 0.0
var _dip := 0.0                  ## m the hips sink on landing
var _in_air := false
var _worst := 0.0
var _still := 0.0
var _vy := 0.0
var _pose := 0
var _prone := 0.0                ## 1 just after going down to or up from prone … 0


func update(delta: float, vy: float, pose: int, sprinting: bool, emote: String, speed: float) -> void:
	tired = clampf(tired + (delta / TIRED_IN_S if sprinting else -delta / TIRED_OUT_S), 0.0, 1.0)
	breath = fposmod(breath + delta / lerpf(4.2, 1.35, tired), 1000.0)
	# sit / sleep
	if emote in ["sit", "sleep"]:
		_low_kind = emote if _low < 0.5 or emote == "sleep" or _low_kind == "sit" else _low_kind
		_low = minf(1.0, _low + delta / _length())
	elif _low > 0.0:
		var hurry := 1.0 + 1.8 * clampf(speed, 0.0, 1.0) if pose == StandInHuman.Pose.STAND else 5.0
		_low = maxf(0.0, _low - delta / _length() * 1.25 * hurry)
	# prone
	if pose != _pose:
		if pose == StandInHuman.Pose.PRONE or (_pose == StandInHuman.Pose.PRONE and pose in [StandInHuman.Pose.STAND, StandInHuman.Pose.CROUCH]):
			_prone = 1.0
		_pose = pose
	_prone = maxf(0.0, _prone - delta / PRONE_S)
	# jump / fall / land. A teleport or a vehicle is not a jump.
	var upright := pose in [StandInHuman.Pose.STAND, StandInHuman.Pose.CROUCH]
	if not upright or absf(vy) > 45.0:
		_in_air = false
		_worst = 0.0
	elif not _in_air:
		if absf(vy) > AIR_V:
			_in_air = true
			_worst = 0.0
			_still = 0.0
	else:
		_worst = minf(_worst, vy)
		_still = _still + delta if absf(vy) < 0.4 else 0.0
		if (_worst < -1.5 and vy > _worst * 0.35) or _still > 0.15:
			_in_air = false
			_dip = clampf(-_worst * 0.035, 0.03, 0.3)
	_vy = vy
	air = move_toward(air, 1.0 if _in_air else 0.0, delta * (9.0 if _in_air else 12.0))
	_falling = lerpf(_falling, clampf(-vy / 4.0, 0.0, 1.0), 1.0 - exp(-9.0 * delta))
	if not _in_air:
		_dip *= exp(-6.5 * delta)


func _length() -> float:
	return SLEEP_S if _low_kind == "sleep" else SIT_S


## 0 … 1 how far the person is lying down asleep.
func lying() -> float:
	return smoothstep(0.75, 1.0, _low) if _low_kind == "sleep" else 0.0


## Blends this moment into the joint targets.
func apply(t: Dictionary, aiming: bool) -> void:
	if _low > 0.0:
		var keys: Array = [[0.0, {}], [0.45, SQUAT], [1.0, SIT]] if _low_kind == "sit" else [[0.0, {}], [0.28, SQUAT], [0.52, SIT], [0.74, LEAN], [1.0, LIE]]
		for i in keys.size() - 1:
			if _low <= float(keys[i + 1][0]):
				var u := smoothstep(0.0, 1.0, inverse_lerp(keys[i][0], keys[i + 1][0], _low))
				for j: String in keys[i + 1][1]:
					t[j] = lerpf(float((keys[i][1] as Dictionary).get(j, t.get(j, 0.0))), float(keys[i + 1][1][j]), u)
				break
		var out := smoothstep(0.0, 0.3, _low)
		for j in ["hips_roll", "torso_roll", "hips_yaw", "torso_yaw"]:
			t[j] = float(t.get(j, 0.0)) * (1.0 - out)
		t["torso_x"] += 0.02 * sin(breath * TAU) * out       # still breathing
		# Whatever the joints are doing on the way, the soles stay on the ground: the hips give way, not the floor.
		var lowest := 9.0
		for s: String in ["l", "r"]:
			var thigh: float = t["hips_x"] + t["hip_" + s]
			lowest = minf(lowest, t["hips_y"] - 0.05 * cos(t["hips_x"]) - 0.43 * cos(thigh) - 0.39 * cos(thigh + float(t["knee_" + s])))
		t["hips_y"] += maxf(0.0, 0.08 - lowest)
	if _prone > 0.0:
		var u := sin(PI * _prone)
		for j: String in ALL_FOURS:
			if not (aiming and (j.begins_with("shoulder") or j.begins_with("elbow") or j.begins_with("arm"))):
				t[j] = lerpf(t.get(j, 0.0), ALL_FOURS[j], u * 0.85)
	if air > 0.0:
		var up := 1.0 - _falling                              # rising: knees up; falling: legs reach for the ground
		for j: Array in [["hip_l", 0.32 + 0.6 * up], ["knee_l", -0.5 - 0.75 * up], ["hip_r", 0.08 + 0.25 * up], ["knee_r", -0.35 - 0.45 * up],
				["torso_x", -0.12 - 0.08 * up]]:
			t[j[0]] = lerpf(t[j[0]], j[1], air)
		if not aiming:
			for j: Array in [["shoulder_l", 0.35 + 0.5 * up], ["shoulder_r", -0.15 + 0.4 * up], ["elbow_l", 0.75], ["elbow_r", 0.85],
					["arm_out_l", -0.55], ["arm_out_r", 0.55]]:
				t[j[0]] = lerpf(t[j[0]], j[1], air)
	elif _dip > 0.004:
		var bend := acos(clampf(1.0 - _dip / 0.82, -1.0, 1.0))   # thigh and shin fold equally, so the soles stay down
		t["hips_y"] -= _dip
		t["hip_l"] += bend
		t["hip_r"] += bend
		t["knee_l"] -= bend * 2.0
		t["knee_r"] -= bend * 2.0
		t["torso_x"] -= _dip * 1.1
