extends Node3D
## The legs in numbers: hip, knee and ankle through one whole step, for each speed of the game, beside what people do.
##   godot --headless --path . res://tests/tools/kv_gait_numbers.tscn -- [--who gopi] [--speeds "1.3,1.7,2.4,3.4,5.8"]
## Knee 0 = straight. The share of the step runs from the moment the heel comes down.

## Knee of people (degrees) at 0, 10 … 90 % of the step. Walking and running as gait laboratories measure them, rounded.
const PEOPLE := {
	"walk": [5, 17, 15, 8, 4, 12, 38, 61, 55, 22],
	"jog": [16, 36, 42, 30, 18, 38, 72, 88, 72, 32],
	"sprint": [22, 36, 32, 28, 62, 100, 112, 92, 52, 26],
}


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var b := KvBody.new()
	b.who = str(a.get("who", "gopi"))
	add_child(b)
	# --stairs up|down: endless treads of 0.17 × 0.28 m. Going up, people's knees: 65° when the foot comes down, 10–15° when it leaves, 95° in the air
	var rise := {"up": 0.17, "down": -0.17}.get(str(a.get("stairs", "")), 0.0) as float
	if rise != 0.0:
		b.steps.ground = func(p: Vector3) -> Dictionary: return {"y": floorf(p.z / 0.28) * rise, "n": Vector3.UP}
	for t: String in str(a.get("speeds", "0.8,1.3,1.7,2.4,3.4,4.6,5.8")).split(","):
		var v := float(t)
		var at := Vector3.ZERO
		b.place(at, 0.0)
		var rows := []
		var y := []
		var last := -1.0
		var cycles := 0
		for i in 60 * 12:
			at.z += v / 60.0
			at.y = at.z / 0.28 * rise + maxf(-rise, 0.0)      # the smooth ramp over the edges that bodies stand on (KvRamps)
			b.move(1.0 / 60.0, at, 0.0, Vector3(0, 0, v))
			var p := b.steps.phase
			if p < last:
				cycles += 1
			last = p
			if cycles >= 4 and cycles < 10:
				rows.append([p] + leg(b, "_L"))
				y.append(b._at[b._id["pelvis_L"]].y + 0.0)
		print("SPEED %.1f  %s  stride %.2f m, %.2f steps a second, down %.2f, hips move %.1f cm up and down" % [v, b.who, b.steps.stride, 2.0 * v / b.steps.stride, b.steps.down, (y.max() - y.min()) * 100.0])
		for k in 4:
			var l: String = "  " + ["hip  ", "knee ", "ankle", "toe m"][k]
			for q in 10:
				var near: Array = rows.filter(func(r: Array) -> bool: return absf(wrapf(r[0] - q / 10.0, -0.5, 0.5)) < 0.03)
				var s := 0.0
				for r: Array in near:
					s += r[k + 1]
				l += (" %6.2f" if k == 3 else " %6.0f") % (s / maxf(near.size(), 1))
			print(l)
		var like := "walk" if v < 2.1 else "jog" if v < 4.6 else "sprint"
		print("  people %s: %s" % [like, "  ".join(PEOPLE[like].map(func(x: int) -> String: return "%5d" % x))])
	get_tree().quit()


## [hip, knee, ankle] in degrees, + is bent forward, and how high the ankle is.
func leg(b: KvBody, e: String) -> Array:
	var hip: Vector3 = b._at[b._id["upperleg01" + e]]
	var knee: Vector3 = b._at[b._id["lowerleg01" + e]]
	var foot: Vector3 = b._at[b._id["foot" + e]]
	var u := knee - hip
	var l := foot - knee
	var h := rad_to_deg(atan2(u.z, -u.y))
	var s := rad_to_deg(atan2(l.z, -l.y))
	var f: Vector3 = (b._turn[b._id["foot" + e]] as Basis) * (b._rest[b._id["toes" + e]] - b._rest[b._id["foot" + e]])
	return [h, h - s, rad_to_deg(atan2(f.y, f.z)) - s + 30.0, foot.y]
