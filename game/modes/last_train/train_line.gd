class_name TrainLine
extends RefCounted
## LAST TRAIN's timetable (FUT-006): what the line does at match time t, the same on the server and every phone.
## state_at(t) → {kind: run|bridge|tunnel|station|end, index, left (s in this stretch), speed (m/s), dist (m run so
## far), station, side, next: {kind, in_s, station?}}. Speed ramps down RAMP_S before each station and back up after.

var _starts: Array[float] = []
var _dist_at: Array[float] = []        ## distance at the start of each segment
const STEP := 0.05


func _init() -> void:
	var t := 0.0
	var d := 0.0
	for i in LastTrainConfig.SCHEDULE.size():
		_starts.append(t)
		_dist_at.append(d)
		var len_s := float(LastTrainConfig.SCHEDULE[i][1])
		var s := 0.0
		while s < len_s - 1e-6:
			var h := minf(STEP, len_s - s)
			d += speed_at(t + s + h * 0.5) * h
			s += h
		t += len_s
	_starts.append(t)
	_dist_at.append(d)


func segment_at(t: float) -> int:
	if t < 0.0:
		return 0
	for i in LastTrainConfig.SCHEDULE.size():
		if t < _starts[i + 1]:
			return i
	return -1


## m/s at time t: 0 at a station, ramps either side, top speed elsewhere.
func speed_at(t: float) -> float:
	var top := LastTrainConfig.TOP_SPEED
	var ramp := LastTrainConfig.RAMP_S
	var sched := LastTrainConfig.SCHEDULE
	var acc := 0.0
	for i in sched.size():
		var len_s := float(sched[i][1])
		if str(sched[i][0]) == "station":
			if t >= acc and t < acc + len_s:
				return 0.0
			if t < acc and t >= acc - ramp:
				return top * (acc - t) / ramp
			if t >= acc + len_s and t < acc + len_s + ramp:
				return top * (t - acc - len_s) / ramp
		acc += len_s
	return top if t < acc else 0.0


## Metres run since the start at time t (for the moving scenery).
func dist_at(t: float) -> float:
	var i := segment_at(t)
	if i < 0:
		return _dist_at[_dist_at.size() - 1]
	var d := _dist_at[i]
	var s := _starts[i]
	while s < t - 1e-6:
		var h := minf(STEP, t - s)
		d += speed_at(s + h * 0.5) * h
		s += h
	return d


func state_at(t: float) -> Dictionary:
	var i := segment_at(t)
	if i < 0:
		return {"kind": "end", "index": LastTrainConfig.SCHEDULE.size(), "left": 0.0, "speed": 0.0, "dist": dist_at(t),
			"station": "", "side": 0, "next": {}}
	var seg: Array = LastTrainConfig.SCHEDULE[i]
	var out := {"kind": str(seg[0]), "index": i, "left": _starts[i + 1] - t, "speed": speed_at(t), "dist": dist_at(t),
		"station": str(seg[2]) if seg.size() > 2 else "", "side": int(seg[3]) if seg.size() > 3 else 0, "next": {}}
	for j in range(i + 1, LastTrainConfig.SCHEDULE.size()):
		var n: Array = LastTrainConfig.SCHEDULE[j]
		if str(n[0]) != "run":
			out.next = {"kind": str(n[0]), "in_s": _starts[j] - t, "station": str(n[2]) if n.size() > 2 else ""}
			break
	return out


## Seconds since this stretch began (for sweeping a bridge or tunnel mouth along the train).
func into(t: float) -> float:
	var i := segment_at(t)
	return t - _starts[i] if i >= 0 else 0.0


func start_of(i: int) -> float:
	return _starts[clampi(i, 0, _starts.size() - 1)]
