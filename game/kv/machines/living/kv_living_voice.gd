class_name KvLivingVoice
extends RefCounted
## What a Living gun says over the gun's own sound (K-51, the powers Voice and Hands). All of it is noise in bands: nothing may ring (D-1869).
## The gun's own shot stays underneath, so its class and how far away it is are still heard.

const RATE := 22050
## [Hz, how wide, starts at s, rises in s, dies per s, how loud]
const SAYS := {
	"cloudburst": {
		"fire": {"long": 0.62, "seed": 3, "tears": 26.0, "bands": [[3400.0, 1.1, 0.0, 0.001, 34.0, 0.42], [900.0, 1.2, 0.004, 0.003, 15.0, 0.34], [160.0, 1.3, 0.02, 0.03, 6.5, 0.55], [90.0, 1.4, 0.05, 0.08, 5.0, 0.42]]},       # a crack, and thunder that rolls off
		"out": {"long": 0.50, "seed": 7, "drops": 60, "bands": [[1500.0, 1.2, 0.0, 0.06, 7.0, 0.16], [520.0, 1.2, 0.0, 0.05, 8.0, 0.15]]},                                                                                 # water runs out of the glass
		"in": {"long": 0.46, "seed": 9, "tears": 40.0, "bands": [[2600.0, 1.1, 0.0, 0.002, 26.0, 0.30], [240.0, 1.3, 0.01, 0.01, 11.0, 0.42]]},                                                                              # a small bolt fills the new one
	},
	"tin_tiger": {
		"fire": {"long": 0.55, "seed": 21, "tears": 34.0, "bands": [[2500.0, 1.0, 0.0, 0.001, 30.0, 0.40], [1150.0, 1.1, 0.012, 0.004, 17.0, 0.34], [420.0, 1.2, 0.02, 0.02, 10.0, 0.42], [170.0, 1.3, 0.03, 0.05, 7.0, 0.50]]},       # tin that bangs, and a short growl behind it
		"out": {"long": 0.30, "seed": 23, "ticks": [0.0, 0.055, 0.150], "bands": [[1900.0, 1.1, 0.0, 0.001, 40.0, 0.30], [600.0, 1.2, 0.0, 0.002, 30.0, 0.30]]},                                                     # the jaws snap
		"in": {"long": 0.62, "seed": 27, "ticks": [0.0, 0.09, 0.18, 0.27, 0.36, 0.45], "bands": [[2800.0, 1.2, 0.0, 0.001, 90.0, 0.26], [900.0, 1.2, 0.0, 0.002, 60.0, 0.26]]},                                            # it is wound up, six teeth
	},
	"three_seventeen": {
		"fire": {"long": 0.58, "seed": 41, "ticks": [0.0, 0.11, 0.21, 0.30], "bands": [[3800.0, 1.1, 0.0, 0.001, 46.0, 0.34], [1300.0, 1.2, 0.004, 0.002, 28.0, 0.30], [430.0, 1.3, 0.004, 0.006, 18.0, 0.34], [150.0, 1.4, 0.01, 0.02, 9.0, 0.34]]},      # a hammer in a tower clock, and its wheels fall on
		"out": {"long": 0.46, "seed": 43, "ticks": [0.0, 0.05, 0.095, 0.135, 0.17, 0.20, 0.225, 0.245], "bands": [[3300.0, 1.2, 0.0, 0.001, 95.0, 0.24], [1700.0, 1.2, 0.0, 0.001, 70.0, 0.22]]},                                                    # the spring runs down
		"in": {"long": 0.60, "seed": 47, "ticks": [0.0, 0.07, 0.14, 0.21, 0.28, 0.35, 0.44], "bands": [[2500.0, 1.2, 0.0, 0.001, 85.0, 0.25], [800.0, 1.3, 0.0, 0.002, 55.0, 0.26]]},                                                                  # wound up, tooth by tooth
	},
	"atlas_moth": {
		"fire": {"long": 0.68, "seed": 71, "ticks": [0.0, 0.085, 0.165], "bands": [[3000.0, 1.2, 0.0, 0.001, 32.0, 0.36], [1150.0, 1.2, 0.003, 0.003, 17.0, 0.30], [380.0, 1.3, 0.006, 0.010, 12.0, 0.36], [120.0, 1.4, 0.02, 0.04, 7.0, 0.50]]},      # one hard beat of large wings, and two softer after it
		"out": {"long": 0.52, "seed": 73, "tears": 90.0, "bands": [[2400.0, 1.2, 0.0, 0.030, 11.0, 0.22], [900.0, 1.2, 0.05, 0.020, 14.0, 0.18]]},                                                                                    # silk tears
		"in": {"long": 0.56, "seed": 77, "ticks": [0.0, 0.040, 0.078, 0.115, 0.150, 0.185, 0.22, 0.255, 0.29], "bands": [[1900.0, 1.2, 0.0, 0.004, 60.0, 0.18], [620.0, 1.3, 0.0, 0.006, 42.0, 0.22]]},                              # wings whirr, then lie still
	},
	"stepwell": {
		"fire": {"long": 0.70, "seed": 81, "ticks": [0.0, 0.13, 0.25], "drops": 26, "bands": [[3400.0, 1.2, 0.0, 0.001, 38.0, 0.30], [900.0, 1.2, 0.002, 0.003, 17.0, 0.32], [260.0, 1.3, 0.005, 0.010, 11.0, 0.44], [105.0, 1.4, 0.01, 0.03, 7.0, 0.52]]},      # a shot at the bottom of a well: the walls say it again
		"out": {"long": 0.66, "seed": 83, "drops": 90, "bands": [[620.0, 1.2, 0.0, 0.12, 5.0, 0.20], [1700.0, 1.2, 0.0, 0.10, 6.0, 0.10]]},                                                                                    # the water runs off
		"in": {"long": 0.60, "seed": 87, "ticks": [0.0, 0.13, 0.26, 0.39], "drops": 12, "bands": [[340.0, 1.3, 0.0, 0.004, 24.0, 0.42], [1300.0, 1.2, 0.0, 0.010, 20.0, 0.14]]},                                             # stones shift, one step after the other
	},
	"eelheart": {
		"fire": {"long": 0.66, "seed": 61, "tears": 70.0, "bands": [[4200.0, 1.2, 0.0, 0.001, 30.0, 0.30], [1900.0, 1.2, 0.002, 0.003, 13.0, 0.26], [520.0, 1.3, 0.006, 0.010, 11.0, 0.36], [130.0, 1.4, 0.02, 0.05, 6.0, 0.50]]},      # a spark in water: it cracks, and the deep answers
		"out": {"long": 0.54, "seed": 63, "drops": 44, "bands": [[760.0, 1.3, 0.0, 0.050, 9.0, 0.24], [2100.0, 1.2, 0.02, 0.030, 14.0, 0.12]]},                                                                                    # something wet lets go
		"in": {"long": 0.50, "seed": 67, "drops": 14, "bands": [[420.0, 1.3, 0.0, 0.006, 15.0, 0.42], [1700.0, 1.2, 0.03, 0.010, 20.0, 0.18], [3000.0, 1.2, 0.05, 0.002, 32.0, 0.14]]},                                             # swallowed
	},
	"last_tram": {
		"fire": {"long": 0.68, "seed": 51, "tears": 46.0, "bands": [[3300.0, 1.2, 0.0, 0.001, 24.0, 0.36], [1500.0, 1.2, 0.006, 0.004, 16.0, 0.28], [340.0, 1.3, 0.01, 0.02, 9.0, 0.40], [110.0, 1.4, 0.03, 0.06, 5.0, 0.55]]},      # the wire tears off light, and the heavy car rolls on
		"out": {"long": 0.52, "seed": 53, "ticks": [0.0, 0.16, 0.34], "bands": [[1500.0, 1.2, 0.0, 0.020, 16.0, 0.20], [420.0, 1.3, 0.0, 0.004, 22.0, 0.34]]},                                                                    # doors that fold: air, wood, wood
		"in": {"long": 0.60, "seed": 57, "ticks": [0.0, 0.10, 0.30], "bands": [[2300.0, 1.2, 0.0, 0.002, 40.0, 0.22], [260.0, 1.3, 0.0, 0.006, 14.0, 0.44]]},                                                                      # shut, and it leans into its springs
	},
	"kite_cutter": {
		"fire": {"long": 0.42, "seed": 31, "tears": 60.0, "bands": [[4200.0, 1.2, 0.0, 0.001, 30.0, 0.36], [2100.0, 1.1, 0.006, 0.004, 16.0, 0.34], [700.0, 1.2, 0.010, 0.010, 13.0, 0.36], [260.0, 1.3, 0.02, 0.02, 12.0, 0.40]]},      # paper that tears, and a kite that goes round
		"out": {"long": 0.44, "seed": 33, "ticks": [0.0, 0.05, 0.10, 0.15, 0.20, 0.25, 0.30], "bands": [[2300.0, 1.1, 0.0, 0.001, 70.0, 0.26], [980.0, 1.2, 0.0, 0.002, 60.0, 0.22]]},                                                  # the reel runs
		"in": {"long": 0.40, "seed": 35, "tears": 50.0, "bands": [[3000.0, 1.2, 0.0, 0.03, 14.0, 0.26], [1200.0, 1.1, 0.10, 0.002, 45.0, 0.34], [420.0, 1.2, 0.10, 0.003, 30.0, 0.34]]},                                                 # paper rubs, wood clicks
		"aim": {"long": 0.60, "seed": 37, "bands": [[1500.0, 0.9, 0.0, 0.16, 6.0, 0.20], [3100.0, 1.0, 0.02, 0.20, 6.5, 0.15], [5200.0, 1.2, 0.04, 0.20, 8.0, 0.10]]},                                                                  # wind on a tight string
	},
}

static var _made := {}


static func sound(kind: String, what: String) -> AudioStreamWAV:
	var key := kind + "/" + what
	if not _made.has(key):
		_made[key] = _make(SAYS[kind][what])
	return _made[key]


## Before the night, not at the first shot.
static func warm(kind: String) -> void:
	for what: String in SAYS[kind]:
		sound(kind, what)


static func _make(d: Dictionary) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(d.seed)
	var n := int(float(d.long) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var bands := []
	for b: Array in d.bands:
		bands.append(KvStepSound.band(b[0], b[1], RATE) + [0.0, 0.0])
	var tear := 1.0
	for i in n:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		if d.has("tears") and rng.randf() < float(d.tears) * 4.0 / RATE:      # lightning tears the air more than once
			tear = 1.0
		tear *= 0.9985
		var v := 0.0
		for k in bands.size():
			var m: Array = bands[k]
			var b: Array = d.bands[k]
			m[3] += m[0] * m[4]
			m[4] += m[0] * (noise - m[3] - m[1] * m[4])
			var s: float = t - b[2]
			for at: float in d.get("ticks", []):                               # the same again at each tooth of the wheel
				if t >= at:
					s = t - at - b[2]
			if s > 0.0:
				v += m[4] * m[2] * minf(s / b[3], 1.0) * exp(-s * b[4]) * b[5] * (0.45 + 0.75 * tear if d.has("tears") else 1.0)
		out[i] = v
	for q in int(d.get("drops", 0)):                                       # single drops on stone
		var from := int(rng.randf() * rng.randf() * n * 0.85)
		var last := 0.0
		var much := rng.randf_range(0.05, 0.16)
		var soft := rng.randf_range(0.2, 0.7)
		for i in range(from, mini(n, from + 260)):
			last += (rng.randf_range(-1.0, 1.0) - last) * soft
			out[i] += last * much * exp(-float(i - from) / 55.0)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(out[i] * minf((n - i) / 900.0, 1.0), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = data
	return w
