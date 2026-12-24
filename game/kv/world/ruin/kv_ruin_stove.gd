class_name KvRuinStove
extends KvRuin
## An iron stove that goes out. Signs: water hisses down its pipe and the fire sinks; the pipe rattles, smoke pushes back into the
## room; only embers are left. Then a gust blows the ash out of its mouth, the pipe comes down, and it's cold and dark.

const IRON := Color(0.075, 0.078, 0.08, 0.55)
const RUST := Color(0.24, 0.115, 0.06, 0.9)
const SEG := 0.50

var spot := Vector3(4.6, 0, -2.6)
var _pipe: Array[int] = []
var _pipe_at: Array[Transform3D] = []
var _flames := ShaderMaterial.new()
var _fire: MeshInstance3D
var _embers := StandardMaterial3D.new()
var _glow := OmniLight3D.new()
var _door := Node3D.new()
var _smoke: CPUParticles3D
var _ash: CPUParticles3D
var _drops: CPUParticles3D
var _sparks: CPUParticles3D
var _fan: MeshInstance3D
var _run: MeshInstance3D
var _hot := 1.0


func build() -> void:
	lands = "clang"
	var b := KvBuild.new()
	b.uv2 = Vector2(KvBuild.METAL, 0)
	var o := KvBuild.at(spot)
	b.turned(o, [[0.0, 0.79], [0.10, 0.785], [0.225, 0.76], [0.235, 0.74], [0.215, 0.72], [0.215, 0.58]], IRON, 16)
	b.turned(o, [[0.215, 0.24], [0.235, 0.22], [0.235, 0.18], [0.18, 0.16], [0.0, 0.16]], IRON, 16)
	for k in 16:                                           # the drum, left open where its mouth is
		var a := TAU * (k + 0.5) / 16.0
		if absf(wrapf(a - PI * 0.5, -PI, PI)) > 0.45:
			var out := Vector3(cos(a), 0, sin(a))
			b.box(o * Transform3D(Basis(Vector3(-out.z, 0, out.x), Vector3.UP, out), out * 0.205 + Vector3(0, 0.41, 0)), Vector3(0.088, 0.34, 0.012), IRON.lightened(0.03 * (k % 3)))
	for s: float in [-1.0, 1.0]:                           # the frame of the mouth
		b.box(o * KvBuild.at(Vector3(0.105 * s, 0.41, 0.20)), Vector3(0.03, 0.36, 0.03), IRON)
	b.box(o * KvBuild.at(Vector3(0, 0.255, 0.21)), Vector3(0.24, 0.03, 0.05), IRON)
	b.box(o * KvBuild.at(Vector3(0, 0.565, 0.20)), Vector3(0.24, 0.03, 0.03), IRON)
	for a: float in [0.6, 2.54, 3.9, 5.5]:
		b.rod([spot + Vector3(cos(a) * 0.17, 0.18, sin(a) * 0.17), spot + Vector3(cos(a) * 0.22, 0.0, sin(a) * 0.22)], 0.014, IRON, 5)
	b.turned(o, [[0.062, 0.86], [0.062, 0.78]], IRON, 10)
	b.uv2 = Vector2(KvBuild.MATT, 0)
	b.box(o * KvBuild.at(Vector3(0, -0.0 + 0.012, 0.10)), Vector3(0.80, 0.024, 0.86), Color(0.16, 0.14, 0.125, 0.95))        # a stone below it
	b.uv2 = Vector2(KvBuild.WOOD, 0)
	for k in 5:                                            # firewood beside it
		b.box(o * Transform3D(Basis(Vector3.UP, 0.15 * k - 0.3), Vector3(0.52 + 0.03 * (k % 2), 0.06 + 0.055 * (k / 2), -0.06 + 0.10 * (k % 2))), Vector3(0.06, 0.055, 0.36), Color(0.27, 0.19, 0.12, 0.9))
	b.uv2 = Vector2(KvBuild.RUST, 0)
	b.turned(o * KvBuild.at(Vector3(0, 2.70, 0)), [[0.09, 0.17], [0.13, 0.165], [0.13, 0.15], [0.075, 0.145]], RUST, 12)        # the collar in the ceiling
	seen(b.mesh(KvThings.material()), self)
	var d := KvBuild.new()
	d.uv2 = Vector2(KvBuild.METAL, 0)
	d.box(KvBuild.at(Vector3(0.095, 0, 0)), Vector3(0.19, 0.27, 0.012), IRON)
	d.rod([Vector3(0.165, -0.03, 0.012), Vector3(0.165, 0.03, 0.03), Vector3(0.165, 0.07, 0.012)], 0.006, RUST, 5)
	seen(d.mesh(KvThings.material()), _door)
	_door.position = spot + Vector3(-0.095, 0.41, 0.222)
	_door.rotation.y = -1.9
	add_child(_door)
	var p := KvBuild.new()
	p.uv2 = Vector2(KvBuild.RUST, 0)
	p.turned(Transform3D.IDENTITY, [[0.055, 0.25], [0.061, 0.25], [0.061, 0.21], [0.057, 0.205], [0.057, -0.25], [0.052, -0.25], [0.052, 0.25]], RUST, 10)
	var pipe := p.mesh(KvThings.material())
	for k in 4:
		var t := Transform3D(Basis.IDENTITY, spot + Vector3(0, 0.86 + SEG * (k + 0.5) * 0.99, 0))
		_pipe_at.append(t)
		_pipe.append(pieces.lay(pipe, Vector3(0.11, SEG, 0.11), t, true))
	_flames.shader = preload("res://game/kv/world/court/kv_court_fire.gdshader")
	_fire = seen(KvBoatHall._fire_mesh(0.40), self, false)
	_fire.material_override = _flames
	_fire.position = spot + Vector3(0, 0.27, 0.02)
	_embers.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var e := KvBuild.new()
	for k in 9:
		e.box(Transform3D(Basis.from_euler(Vector3(k, k * 2.1, k * 0.7)), spot + Vector3(0.09 * cos(k * 2.4), 0.27 + 0.02 * (k % 3), 0.05 + 0.07 * sin(k * 2.4))), Vector3(0.06, 0.035, 0.045), Color.WHITE)
	seen(e.mesh(_embers), self, false)
	_glow.light_color = Color(1.0, 0.50, 0.18)
	_glow.omni_range = 3.4
	_glow.position = spot + Vector3(0, 0.50, 0.42)
	_glow.visible = false
	add_child(_glow)
	_smoke = puffs(30, 3.2, Color(0.20, 0.19, 0.18, 0.30), 0.65)
	_smoke.position = spot + Vector3(0, 1.30, 0)
	_smoke.emission_box_extents = Vector3(0.05, 0.1, 0.05)
	_smoke.initial_velocity_min = 0.2
	_smoke.initial_velocity_max = 0.55
	_smoke.gravity = Vector3(0, 0.12, 0.10)
	add_child(_smoke)
	_ash = puffs(44, 3.0, Color(0.30, 0.29, 0.275, 0.42), 0.75)
	_ash.one_shot = true
	_ash.explosiveness = 0.92
	_ash.position = spot + Vector3(0, 0.42, 0.30)
	_ash.emission_box_extents = Vector3(0.09, 0.1, 0.05)
	_ash.direction = Vector3(0, 0.22, 1)
	_ash.spread = 24.0
	_ash.initial_velocity_min = 0.8
	_ash.initial_velocity_max = 4.2
	_ash.gravity = Vector3(0, -0.15, 0)
	add_child(_ash)
	_sparks = puffs(28, 1.1, Color(1.0, 0.42, 0.10, 1.0), 0.022)
	((_sparks.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("glows", 1.5)
	_sparks.one_shot = true
	_sparks.explosiveness = 0.95
	_sparks.position = _ash.position
	_sparks.emission_box_extents = Vector3(0.08, 0.05, 0.03)
	_sparks.direction = Vector3(0, 0.35, 1)
	_sparks.spread = 34.0
	_sparks.initial_velocity_min = 1.0
	_sparks.initial_velocity_max = 4.5
	_sparks.gravity = Vector3(0, -5.0, 0)
	add_child(_sparks)
	_drops = KvShelters._rain(14, 0.03, 0.7)
	_drops.position = spot + Vector3(0, 2.8, 0)
	_drops.emission_box_extents = Vector3(0.05, 0.01, 0.05)
	add_child(_drops)
	_run = water([spot + Vector3(0.05, 2.85, 0), spot + Vector3(0.05, 1.8, 0.02), spot + Vector3(0.06, 0.80, 0.03)], Vector2(0.05, 0.12))
	add_child(_run)
	var f := KvBuild.new()                                 # the ash as it lies afterwards
	f.uv2 = Vector2(KvBuild.MATT, 0)
	for k in 60:
		var far := pow(rng.randf(), 0.8) * 1.3
		var a := rng.randfn(0.0, 0.38)
		f.box(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)), spot + Vector3(sin(a) * far, 0.004, 0.36 + cos(a) * far)), Vector3(1, 0.02, 0.7) * rng.randf_range(0.03, 0.13) * (1.3 - far * 0.6) * Vector3(1, 0.4, 1), Color(0.21, 0.205, 0.195, 1.0).darkened(rng.randf_range(0.0, 0.5)))
	_fan = seen(f.mesh(KvThings.material()), self, false)
	_fan.visible = false


func look_from(eye: Vector3) -> void:                      # its light is only there when somebody is near
	_glow.visible = _hot > 0.03 and (house.transform * spot).distance_to(eye) < 12.0
	_fire.visible = _hot > 0.12
	if _glow.visible:
		_flames.set_shader_parameter("t", fposmod(Time.get_ticks_msec() * 0.001, 600.0))


func signs(n: int) -> void:
	say("hiss", [-6.0, -2.0, 1.0][n - 1], [1.2, 1.0, 0.85][n - 1], spot + Vector3(0, 0.9, 0))
	_drops.emitting = true
	_smoke.emitting = n >= 2
	if n == 3:
		tap("clang", -8.0, 1.2, spot + Vector3(0, 1.8, 0))


func breaks() -> void:
	say("gust", 6.0, 1.0, spot + Vector3(0, 0.6, 0.3))
	_ash.restart()
	_sparks.restart()
	_smoke.emitting = false
	_drops.emitting = false
	_fan.visible = true
	for k in _pipe.size():
		pieces.let_go(_pipe[k], Vector3(rng.randf_range(0.1, 0.9), rng.randf_range(-0.6, 0.4), 0.5 + 0.35 * k), Vector3(1.6 + 0.6 * k, rng.randf_range(-1, 1), rng.randf_range(-1.5, 0.5)))


func _ready() -> void:
	super()
	_burn(1.0)


func _burn(hot: float) -> void:
	_hot = hot
	_glow.light_energy = 1.3 * hot
	_flames.set_shader_parameter("burns", clampf(hot, 0.0, 1.0))
	_embers.albedo_color = Color(0.03, 0.028, 0.026).lerp(Color(1.9, 0.52, 0.10), clampf(hot * 1.6, 0.0, 1.0))


func move(_dt: float) -> void:
	var flick := 0.88 + 0.12 * sin(since * 13.0) * sin(since * 7.3)
	if stage < 4:
		var a: float = [1.0, 1.0, 0.66, 0.36][stage]
		var z: float = [1.0, 0.66, 0.36, 0.16][stage]
		_burn(lerpf(a, z, smoothstep(0.0, 4.0, since)) * flick * (1.0 - (0.5 if stage == 3 and fposmod(since, 1.7) < 0.15 else 0.0)))
		pour(_run, 0.6 * smoothstep(0.0, 3.0, since) if stage == 3 else 0.0)
		var shake: float = [0.0, 0.0, 0.006, 0.016][stage] * maxf(sin(since * 2.3), 0.0)
		for k in _pipe.size():
			var t := _pipe_at[k]
			t.origin += Vector3(sin(since * 31.0 + k), 0, cos(since * 27.0 + k)) * shake * (k + 1) * 0.5
			pieces.hold(_pipe[k], t)
		if stage > 1 and fposmod(since, 2.7) < _dt:
			tap("clang", -20.0 + 4.0 * stage, rng.randf_range(1.2, 1.5), spot + Vector3(0, 1.8, 0))
		if not voice.playing:
			say("hiss", -9.0 + 2.0 * stage, rng.randf_range(0.9, 1.2), spot + Vector3(0, 0.9, 0))
		return
	_burn(0.16 * exp(-3.0 * since) if since > 0.12 else 0.9)            # it flares once, then it's out
	_door.rotation.y = -1.9 - 0.75 * (1.0 - exp(-4.0 * since) * cos(9.0 * since))
	pour(_run, 0.7 * smoothstep(0.2, 1.0, since))
