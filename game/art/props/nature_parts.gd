class_name NatureParts
extends RefCounted
## Plants as real things (D-1385), built with PartKit and cached per variant.


## A coconut palm (origin at the foot of the trunk; about `h` m tall): a trunk that leans and curves back up,
## swollen at the base and ringed with old leaf scars, a crown of arching fronds whose leaflets hang off both
## sides of the midrib in a saw-tooth (each frond a feather, not a plank), a cluster of coconuts under the crown,
## two dead brown fronds hanging down the trunk.
static func coconut_palm(k: PartKit, h: float, seed_i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var bark := Color(0.2, 0.16, 0.11)
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.8, 1.6)
	var path := PackedVector3Array()
	var radii := []
	var n := 14
	for i in n + 1:
		var t := float(i) / n
		# lean out low, curve back up near the top
		var off := lean * (t * t * (1.6 - 0.9 * t))
		path.append(Vector3(off.x, h * t, off.z))
		radii.append(lerpf(0.2, 0.13, t) + 0.1 * pow(1.0 - t, 6.0))
	k.tube("raw", bark, path, radii, 12)
	for i in range(1, n):   # leaf scar rings
		var t := float(i) / n
		var a := path[i]
		var b := path[mini(i + 1, n)]
		k.torus("raw", bark.darkened(0.35), a, (b - a).normalized(), float(radii[i]) + 0.004, 0.01, 14, 4)
		var half := path[i].lerp(b, 0.5)
		k.torus("raw", bark.lightened(0.15), half, (b - a).normalized(), float(radii[i]) * 0.99, 0.008, 14, 4)
	var top := path[n]
	k.blob("raw", Color(0.24, 0.22, 0.12), top + Vector3(0, 0.1, 0), Vector3(0.22, 0.3, 0.22), Basis(), 0.6, 10, 8)   # crown shaft
	for i in rng.randi_range(3, 5):   # coconuts
		var a := TAU * i / 4.0 + rng.randf()
		k.blob("raw", Color(0.25, 0.3, 0.1) if i % 2 else Color(0.32, 0.24, 0.1), top + Vector3(cos(a) * 0.2, -0.15 - rng.randf() * 0.1, sin(a) * 0.2),
			Vector3(0.11, 0.13, 0.11), Basis(), 0.6, 10, 8)
	var green := Color(0.07, 0.14, 0.05)
	var count := 11
	for f in count:
		var az := TAU * f / count + rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(az), 0, sin(az))
		var up := rng.randf_range(0.35, 0.9)     # how high the frond rises before it arches over
		var length := rng.randf_range(3.0, 3.8)
		var rib := PackedVector3Array()
		for s in 9:
			var t := s / 8.0
			rib.append(top + dir * length * t + Vector3(0, up * sin(PI * t * 0.6) - 1.6 * t * t, 0))
		var col := green.lerp(Color(0.16, 0.18, 0.07), rng.randf() * 0.5)
		k.tube("raw", col.darkened(0.2), rib, [0.035, 0.03, 0.025, 0.02, 0.016, 0.012, 0.01, 0.008, 0.005], 5, false)
		var side := dir.cross(Vector3.UP).normalized()
		for sd: float in [-1.0, 1.0]:
			# D-1601: separate narrow leaflets, long in the middle of the frond, each drooping from its own fold (one
			# saw-toothed sheet on each side read as a paper cut-out against the moon).
			for q in 22:
				var t := lerpf(0.1, 0.985, q / 21.0)
				var seg := mini(int(t * 8.0), 7)
				var p := rib[seg].lerp(rib[seg + 1], t * 8.0 - seg)
				var along := (rib[seg + 1] - rib[seg]).normalized()
				var leaf := (0.3 + 0.62 * sin(PI * clampf(t * 0.92 + 0.08, 0.0, 1.0))) * rng.randf_range(0.88, 1.1)
				var out := (side * sd + along * (0.35 + 0.5 * t)).normalized()
				var mid := p + out * leaf * 0.5 + Vector3(0, 0.03 - leaf * 0.1, 0)
				var tip := p + out * leaf * 0.9 + Vector3(0, -leaf * rng.randf_range(0.42, 0.62), 0)
				var w := along * 0.036
				var c := col * rng.randf_range(0.8, 1.2)
				for face: Vector3 in [Vector3.UP, Vector3.DOWN]:   # seen from below too
					k.grid("raw", c, [[p - w * 0.6, p + w * 0.6], [mid - w, mid + w], [tip - w * 0.1, tip + w * 0.1]], false, false,
						func(_p: Vector3) -> Vector3: return face)
	for d in 2:   # dead fronds hanging down the trunk
		var az := rng.randf() * TAU
		var dir := Vector3(cos(az), 0, sin(az))
		var a := top + dir * 0.15
		var b := a + dir * 0.4 + Vector3(0, -1.8, 0)
		k.tube("raw", Color(0.28, 0.2, 0.1), PackedVector3Array([a, a.lerp(b, 0.5) + dir * 0.1, b]), 0.03, 5, false)
		var side := dir.cross(Vector3.UP).normalized()
		for s in 5:
			var p := a.lerp(b, 0.2 + s * 0.18)
			k.box("raw", Color(0.3, 0.22, 0.12), p + side * 0.12, Vector3(0.3, 0.004, 0.05), Basis(dir, 0.3) * Basis(Vector3.UP, atan2(side.z, -side.x)) * Basis(Vector3.BACK, 1.2))
