class_name KvStones
extends Node3D
## Stones that fall (K-44), as a look for the Lead's rules (S-20). First small ones that click, then the big ones, each with its own hops.
## All of it follows from line, seed and time.
##   var f := KvStones.new(); add_child(f); f.on(line, wide, seed, ground, many)
##       line: from where they come loose to where they come to rest; ground: func(x, z) -> height
##   f.stand(s)                   each picture; s = seconds since the first click
##   f.hits(p, s, r)              does a big one touch a ball of r m round p at this moment?
##   f.lands                      [[s, place, size], …] every time one strikes the ground, in order: for sounds and shaking
##   KvStones.sound("click"), ("knock"), ("slam")

const WARNS := 2.2                       ## s of small ones only
const FALL := 9.81

var lands := []
var rocks := MultiMeshInstance3D.new()
var dust := MultiMeshInstance3D.new()
var bits := MultiMeshInstance3D.new()    ## what breaks off where a big one strikes; the last of it stays there
var _bits := []                          ## per splinter: [s, from, how long, to, way up, size, axis]
var _hops := []                          ## per stone: [size, axis, [[s, from, how long, to, way up], …]]

static var _kept := {}


func on(line: PackedVector3Array, wide: float, seed_: int, ground: Callable, many := 9) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # they stand where the clock says
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var end := KvAvalanche.far(line)
	for i in many * 3:
		var small := i < many * 2
		var size := r.randf_range(0.05, 0.16) if small else r.randf_range(0.45, 1.35)
		var s := (r.randf_range(0.0, WARNS) if i < many else r.randf_range(WARNS, WARNS + 2.6)) if small else WARNS + (i - many * 2) * 0.38 + r.randf_range(0.0, 0.3)
		var d := 0.0
		var side := r.randf_range(-0.6, 0.6) * wide
		var fast := r.randf_range(4.0, 6.0)
		var stops := end * r.randf_range(0.80, 1.0)
		var hops := []
		var here := _on(line, d, side, ground, size)
		while d < stops and hops.size() < 40:
			var slope: float = -(KvAvalanche.at(line, d)[1] as Vector3).y
			fast = clampf(fast + slope * 5.0 - 1.6, 2.0, 17.0)
			if d > end - 14.0:
				fast *= 0.6
			var hop := fast * r.randf_range(0.28, 0.62) * (1.2 - size * 0.3)
			d += hop
			side = clampf(side + r.randf_range(-0.7, 0.7), -wide, wide)
			var to := _on(line, d, side, ground, size)
			var long := maxf(hop / fast, 0.08)
			# over whatever stands up between them
			var up := (to.y - here.y) / long + 0.5 * FALL * long
			for k: float in [0.25, 0.5, 0.75]:
				var q := here.lerp(to, k)
				var over := float(ground.call(q.x, q.z)) + size * 0.4 - (here.y + up * long * k - 0.5 * FALL * (long * k) ** 2)
				if over > 0.0:
					up += over / (long * k) * 1.05
			var t := _until(here.y, to.y, up)
			hops.append([s, here, t, to, up])
			s += t
			here = to
			if not small or r.randf() < 0.35:
				lands.append([s, to, size])
			if fast < 2.2:
				break
		_hops.append([size, Vector3(r.randf_range(-1, 1), r.randf_range(-0.3, 0.3), r.randf_range(-1, 1)).normalized(), hops, r.randf() * TAU])
	lands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for l: Array in lands:
		if l[2] < 0.4:
			continue
		for i in 7:
			var from: Vector3 = l[1] - Vector3.UP * l[2] * 0.3
			var size: float = r.randf_range(0.05, 0.12) + l[2] * 0.12 * r.randf()
			var to := from + Vector3.FORWARD.rotated(Vector3.UP, r.randf() * TAU) * r.randf_range(0.4, 1.0 + l[2] * 1.6)
			to.y = float(ground.call(to.x, to.z)) + size * 0.35
			var up := r.randf_range(1.6, 4.6)
			if to.y > from.y + 0.4:
				continue                          # a wall stands there
			_bits.append([l[0], from, _until(from.y, to.y, up), to, up, size, Vector3(r.randf_range(-1, 1), 0.2, r.randf_range(-1, 1)).normalized()])
	bits.multimesh = KvAvalanche._many([36, 60, 90][clampi(Graphics.tier, 0, 2)], KvAvalanche.lump(seed_ + 9, 0.7, 6, true), false)
	bits.material_override = KvAvalanche.stuff(1.0)
	bits.extra_cull_margin = 16000.0
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bits)
	rocks.multimesh = KvAvalanche._many(_hops.size(), KvAvalanche.lump(seed_ + 3, 0.8, 12, true), false)
	rocks.material_override = KvAvalanche.stuff(1.0)
	rocks.extra_cull_margin = 16000.0
	add_child(rocks)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	dust.multimesh = KvAvalanche._many([8, 14, 22][clampi(Graphics.tier, 0, 2)], q, true)
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/kv/world/mountain/moves/kv_powder.gdshader")
	m.set_shader_parameter("grain_tex", KvSurfaces._picture(KvSurfaces.DIR + "grain_stone.webp"))
	dust.material_override = m
	dust.extra_cull_margin = 16000.0
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	stand(-1.0)


static func _on(line: PackedVector3Array, d: float, side: float, ground: Callable, size: float) -> Vector3:
	var here := KvAvalanche.at(line, d)
	var p: Vector3 = here[0] + (here[1] as Vector3).cross(Vector3.UP).normalized() * side
	p.y = float(ground.call(p.x, p.z)) + size * 0.42
	return p


## How long it flies until it's down at the other height.
static func _until(from: float, to: float, up: float) -> float:
	return maxf((up + sqrt(maxf(up * up + 2.0 * FALL * (from - to), 0.0))) / FALL, 0.05)


## Where stone i is: [place, how far it has turned, does it fly].
func _where(i: int, s: float) -> Array:
	var hops: Array = _hops[i][2]
	for k in hops.size():
		var h: Array = hops[k]
		if s < h[0]:
			return [h[1], 0.0, k > 0]
		if s < h[0] + h[2]:
			var t: float = s - h[0]
			var p: Vector3 = (h[1] as Vector3).lerp(h[3], t / h[2])
			p.y = h[1].y + h[4] * t - 0.5 * FALL * t * t
			return [p, k * 2.1 + t / h[2] * 2.1, true]
	return [hops[-1][3], hops.size() * 2.1, false]


func hits(p: Vector3, s: float, r := 0.45) -> bool:
	for i in _hops.size():
		if _hops[i][0] > 0.3:
			var w := _where(i, s)
			if w[2] and s >= _hops[i][2][0][0] and (w[0] as Vector3).distance_to(p) < _hops[i][0] * 0.5 + r:
				return true
	return false


func stand(s: float) -> void:
	visible = s >= 0.0
	if not visible:
		return
	for i in _hops.size():
		var w := _where(i, s)
		var size: float = _hops[i][0] if s >= _hops[i][2][0][0] else 0.001
		rocks.multimesh.set_instance_transform(i, Transform3D(Basis(_hops[i][1], w[1] + _hops[i][3]).scaled(Vector3.ONE * size), w[0]))
	var j := 0
	for n in range(_bits.size() - 1, -1, -1):
		var b: Array = _bits[n]
		if s < b[0]:
			continue
		if j >= bits.multimesh.instance_count:
			break
		var t: float = minf(s - b[0], b[2])
		var p: Vector3 = (b[1] as Vector3).lerp(b[3], t / b[2])
		p.y = b[1].y + b[4] * t - 0.5 * FALL * t * t
		bits.multimesh.set_instance_transform(j, Transform3D(Basis(b[6], t * 13.0 + n).scaled(Vector3.ONE * b[5]), p))
		j += 1
	bits.multimesh.visible_instance_count = j
	var k := 0
	for n in range(lands.size() - 1, -1, -1):
		var l: Array = lands[n]
		var age: float = s - l[0]
		if age < 0.0 or l[2] < 0.3:
			continue
		if age > 2.2 or k >= dust.multimesh.instance_count:
			break
		var big: float = (0.5 + l[2]) * (0.5 + 1.1 * sqrt(age))
		dust.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * big), (l[1] as Vector3) + Vector3.UP * (big * 0.35 + age * 0.3)))
		dust.multimesh.set_instance_color(k, Color(1, 1, 1, 0.55 * exp(-age * 1.9)))
		dust.multimesh.set_instance_custom_data(k, Color(fposmod(l[0] * 3.7, 1.0), age * 0.5 + l[0], 0, 0))
		k += 1
	dust.multimesh.visible_instance_count = k


## click: a stone like a fist; knock: like a head; slam: as big as a person, one feels it in one's feet.
static func sound(n: String) -> AudioStreamWAV:
	if _kept.has(n):
		return _kept[n]
	var r := RandomNumberGenerator.new()
	r.seed = hash(n)
	var big: float = {"click": 0.0, "knock": 0.5, "slam": 1.0}[n]
	var out := PackedFloat32Array()
	out.resize(int(lerpf(0.12, 1.1, big) * KvMoveSound.RATE))
	var tones := []
	for i in 5:                                # stone rings short and not in tune
		tones.append([lerpf(2300.0, 190.0, sqrt(big)) * (1.0 + i * r.randf_range(0.35, 0.62)), r.randf() * TAU, lerpf(70.0, 26.0, big) * (1.0 + i * 0.4), 1.0 / (i + 1)])
	var a := 0.0
	var b := 0.0
	for i in out.size():
		var t := i / float(KvMoveSound.RATE)
		var w := r.randf_range(-1.0, 1.0)
		a = lerpf(a, w, 0.02)
		b = lerpf(b, w, 0.25)
		var x := (w - b) * 0.5 * exp(-t * 240.0)
		for q: Array in tones:
			x += sin(TAU * q[0] * t + q[1]) * q[3] * exp(-t * q[2]) * 0.6
		x += big * (a * 6.0 * exp(-t * 6.0) + sin(TAU * 46.0 * t) * 0.9 * exp(-t * 9.0) + (b - a) * 0.8 * exp(-t * 4.0) * smoothstep(0.0, 0.05, t))
		out[i] = tanh(x)
	_kept[n] = KvMoveSound.wav(out)
	return _kept[n]
