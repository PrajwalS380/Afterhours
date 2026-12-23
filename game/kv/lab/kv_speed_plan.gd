class_name KvSpeedPlan
extends RefCounted
## The timetable and the sums of the speed test (K-01; chapters 25, 45, 46, 52). No drawing here, so tests can check it.

const TOTAL_S := 600.0
## What each phone class has to carry: the built world's own share of one picture (contract 7, column Agent C), the real
## lamps near the player (contract 4), the houses by distance (chapter 46: triangles in thousands and draws for each house),
## and the time the built world may take in one frame.
const CLASSES := {
	"weak": {"tris_k": 143, "draws": 108, "lamps": 4, "near": [12, 7], "middle": [3, 2], "rain": 2, "scale": 0.7, "may_ms": 16.0, "fps": 30, "all_tris_k": 250, "all_draws": 180},
	"middle": {"tris_k": 400, "draws": 210, "lamps": 8, "near": [35, 12], "middle": [8, 5], "rain": 3, "scale": 0.85, "may_ms": 8.0, "fps": 45, "all_tris_k": 700, "all_draws": 350},
	"strong": {"tris_k": 1030, "draws": 420, "lamps": 12, "near": [90, 20], "middle": [20, 8], "rain": 3, "scale": 1.0, "may_ms": 8.5, "fps": 60, "all_tris_k": 1800, "all_draws": 700},
}
## [id, seconds, class, what is switched on, words for the screen]
const STAGES := [
	["warm", 10.0, "middle", "all", "Getting ready"],
	["weak", 40.0, "weak", "all", "Weak phone load"],
	["middle", 40.0, "middle", "all", "Middle phone load"],
	["strong", 40.0, "strong", "all", "Strong phone load"],
	["bare", 12.0, "middle", "", "Middle: only houses"],
	["lamps", 12.0, "middle", "lamps", "Middle: houses and lamps"],
	["shadow", 12.0, "middle", "lamps,shadow", "Middle: and shadows"],
	["rain", 12.0, "middle", "lamps,shadow,rain", "Middle: and rain"],
	["probe", 12.0, "weak", "all", "What can this phone draw?"],
	["load", 50.0, "middle", "all", "Loading the city while running"],
	["heat", 360.0, "", "all", "Heat: the whole game's load"],
]
const SETTLE_S := 3.0                  ## not measured at the start of each stage


static func total_s() -> float:
	return STAGES.reduce(func(sum: float, s: Array) -> float: return sum + float(s[1]), 0.0)


## {i, id, into, left} for a time since the start; i = -1 when the test is over.
static func at(t: float) -> Dictionary:
	var from := 0.0
	for i in STAGES.size():
		var l := float(STAGES[i][1])
		if t < from + l:
			return {"i": i, "id": STAGES[i][0], "into": t - from, "left": from + l - t}
		from += l
	return {"i": -1, "id": "done", "into": 0.0, "left": 0.0}


## The value below which the share `p` (0–1) of the numbers lies.
static func share(numbers: PackedFloat32Array, p: float) -> float:
	if numbers.is_empty():
		return 0.0
	var s := numbers.duplicate()
	s.sort()
	return s[clampi(ceili(p * s.size()) - 1, 0, s.size() - 1)]


static func sums(frame_ms: PackedFloat32Array, gpu_ms: PackedFloat32Array, cpu_ms: PackedFloat32Array) -> Dictionary:
	return {"frames": frame_ms.size(), "frame": share(frame_ms, 0.5), "slow": share(frame_ms, 0.95), "worst": share(frame_ms, 1.0),
		"gpu": share(gpu_ms, 0.5), "cpu": share(cpu_ms, 0.5)}


## The time that decides. The graphics chip's own clock when the phone gives one: a frame can't be shorter than the
## screen's own rhythm, so on a fast phone the frame time says nothing. Second value: where it comes from.
static func deciding_ms(s: Dictionary) -> Array:
	if float(s.get("gpu", 0.0)) > 0.05:
		return [maxf(s.gpu, s.cpu), "chip"]
	return [float(s.get("frame", 0.0)), "frame"]


static func verdict(ms: float, may: float) -> String:
	return "fits" if ms <= may else "tight" if ms <= may * 1.25 else "too heavy"


## From the heat log [{t, status, headroom, battery, frame}]: seconds until the phone's first warning (status 2 or more, or
## the battery at 41 °C), or -1 when none came.
static func warm_after_s(log: Array) -> float:
	for e: Dictionary in log:
		if int(e.get("status", -1)) >= 2 or float(e.get("battery", -1.0)) >= 41.0:
			return float(e.t)
	return -1.0


## The class a phone is measured in for the heat: by its memory, as chapter 25 sorts them (3–4 GB, 6 GB, 8 GB and more).
## Phones report a little less than is printed on the box.
static func class_for(ram_gb: float) -> String:
	return "weak" if ram_gb > 0.0 and ram_gb < 4.6 else "strong" if ram_gb >= 7.0 else "middle"
