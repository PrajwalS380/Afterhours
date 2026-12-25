class_name KvTosses
extends Node3D
## Tins and jars in the air (chapter 68): the same path on the server and on every phone, a sound at each bounce, a fuse that
## glows. When it's out only the server says what that means. Fog stands for a while, and nobody sees through it.

signal over(who: String, kind: String, at: Vector3)

const R := 0.045
const KEEPS := 0.42                      ## of its speed after a bounce

var air := []                            ## [{who, kind, at, v, left, node, light, spin}]
var fog := []                            ## [{at, left, r, puffs}]


func fly(who: String, kind: String, from: Vector3, v: Vector3) -> void:
	var n := KvSupplies.make(kind)
	add_child(n)
	n.global_position = from
	var light: OmniLight3D = null
	if kind == "boom":
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.26)
		light.light_energy = 0.9
		light.omni_range = 1.6
		light.position.y = 0.15
		n.add_child(light)
	air.append({"who": who, "kind": kind, "at": from, "v": v, "left": float(KvSupplies.KINDS[kind].fuse), "node": n, "light": light})


func _physics_process(dt: float) -> void:
	for d: Dictionary in air.duplicate():
		d.left -= dt
		_moves(d, dt)
		d.node.global_position = d.at
		var pace: float = d.v.length()
		d.node.rotate(Vector3(0.8, 0.2, 0.55).normalized(), pace * 0.9 * dt)
		if d.light:
			d.light.light_energy = 0.7 + 0.5 * absf(sin(d.left * 31.0)) + clampf(1.0 - d.left, 0.0, 1.0) * 1.5
		if d.left <= 0.0:
			air.erase(d)
			d.node.queue_free()
			over.emit(d.who, d.kind, d.at)
	for f: Dictionary in fog.duplicate():
		f.left -= dt
		f.r = minf(f.r + dt * 3.0, float(KvSupplies.KINDS.fog.far)) if f.left > 3.0 else maxf(f.r - dt * 1.4, 0.0)
		if f.left <= 0.0:
			fog.erase(f)


func _moves(d: Dictionary, dt: float) -> void:
	d.v.y -= KvSupplies.DOWN * dt
	var step: Vector3 = d.v * dt
	if step.length() < 0.0005:
		return
	var ray := PhysicsRayQueryParameters3D.create(d.at, d.at + step + step.normalized() * R, 1 | KvDoors.LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		d.at += step
		return
	d.at = hit.position + hit.normal * R
	var into: float = d.v.dot(hit.normal)
	d.v = (d.v - hit.normal * into) * 0.72 - hit.normal * into * KEEPS
	if absf(into) > 1.2:
		var v := AudioStreamPlayer3D.new()
		v.stream = KvGuns.sound("click")
		v.bus = KvSound.REST
		v.pitch_scale = 0.7
		v.unit_size = 5.0
		v.max_distance = 30.0
		v.volume_db = clampf(absf(into) - 6.0, -8.0, 4.0)
		add_child(v)
		v.global_position = d.at
		v.finished.connect(v.queue_free)
		v.play()
	elif hit.normal.y > 0.7 and d.v.length() < 0.6:
		d.v = Vector3.ZERO


## What one sees and hears of it.
func burst(kind: String, at: Vector3, guns: KvGuns) -> void:
	if kind == "fog":
		fog.append({"at": at, "left": float(KvSupplies.KINDS.fog.lasts), "r": 0.6})
		var c := KvGuns._puff(26, float(KvSupplies.KINDS.fog.lasts), Color(0.70, 0.74, 0.78, 0.62), 1.6, 4.6)
		c.explosiveness = 0.75
		c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		c.emission_sphere_radius = 1.4
		c.spread = 180.0
		c.direction = Vector3.UP
		c.initial_velocity_min = 0.4
		c.initial_velocity_max = 2.6
		c.damping_min = 0.8
		c.damping_max = 1.2
		c.gravity = Vector3(0, 0.02, 0)
		add_child(c)
		c.global_position = at + Vector3.UP * 0.8
		c.emitting = true
		guns._say("chip", at, 8.0, 2.0, 0.8)
		return
	guns._flash(at + Vector3.UP * 0.2, Vector3.UP, 3.2)
	guns._say("shot", at, 40.0, 14.0, 0.46)
	guns._say("shot", at, 26.0, 8.0, 0.72)
	var dust := KvGuns._puff(34, 2.6, Color(0.36, 0.33, 0.30, 0.62), 0.6, 3.0)
	dust.direction = Vector3.UP
	dust.spread = 85.0
	dust.initial_velocity_min = 1.0
	dust.initial_velocity_max = 8.0
	dust.damping_min = 3.0
	dust.damping_max = 5.0
	dust.gravity = KvBody.wind * 0.2 + Vector3(0, 0.3, 0)
	add_child(dust)
	dust.global_position = at + Vector3.UP * 0.2
	dust.emitting = true
	for i in 7:
		guns._splinter(at + Vector3.UP * 0.05, Vector3(cos(i * 0.9), 0.9, sin(i * 0.9)).normalized(), 1.4)


## Does fog stand between these two?
func hides(from: Vector3, to: Vector3) -> bool:
	for f: Dictionary in fog:
		if f.r > 1.0 and Geometry3D.get_closest_point_to_segment(f.at + Vector3.UP * 0.8, from, to).distance_to(f.at + Vector3.UP * 0.8) < f.r * 0.8:
			return true
	return false


## The way it will take, for whoever holds the sign: until its first floor.
func path(from: Vector3, v: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var space := get_world_3d().direct_space_state
	for i in 40:
		var to := from + v * 0.05
		v.y -= KvSupplies.DOWN * 0.05
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | KvDoors.LAYER))
		if not hit.is_empty():
			out.append(hit.position)
			break
		out.append(to)
		from = to
	return out
