class_name Throwables
extends Node3D
## Grenades in flight and what they do (CBT-009 v1: frag + smoke). Every match has one of these.
## The authority (offline game or dedicated server) simulates for real: frags damage players inside the
## radius whom no wall shields (falloff with distance), smokes make a cloud that blocks sight for bots and hides
## people. Online clients run the same arc from the server's "throw" event with `visual_only` — the same
## physics gives the same path, but only the server deals damage (T-19, T-26).

signal exploded(kind: String, pos: Vector3, by: PlayerBody)

const SPEED := 16.0                  ## m/s along the aim
const LIFT := 2.5                    ## extra upward m/s so a level throw still arcs
const GRAVITY := 9.8
const BOUNCE := 0.35                 ## share of speed kept after hitting a wall or the ground
const RADIUS := 0.08                 ## grenade size for collisions (m)
const SMOKE_GROUP := "smoke_cloud"

var visual_only := false
var grenades: Array = []             ## [{kind, pos, vel, fuse, by, node}]
var clouds: Array = []               ## [{pos, radius, left, node}]


## Where a throw starts and how fast it goes, from the thrower's eyes and aim.
static func launch(eye: Vector3, yaw: float, pitch: float) -> Dictionary:
	var dir := -(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).z
	return {"pos": eye + dir * 0.5, "vel": dir * SPEED + Vector3.UP * LIFT}


func throw(kind: String, pos: Vector3, vel: Vector3, by: PlayerBody = null) -> void:
	var spec: Dictionary = ItemTable.THROWABLES.get(kind, {})
	if spec.is_empty():
		return
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.07
	sphere.height = 0.14
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = {"frag": Color("3d5a3d"), "smoke": Color("9aa4b5"), "flash": Color("d8d8d8")}.get(kind, Color.GRAY)
	mesh.material_override = mat
	add_child(mesh)
	mesh.global_position = pos
	grenades.append({"kind": kind, "pos": pos, "vel": vel, "fuse": float(spec.fuse), "by": by, "node": mesh})


func _physics_process(dt: float) -> void:
	step(dt)


## One physics step (tests call it directly).
func step(dt: float) -> void:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	for i in range(grenades.size() - 1, -1, -1):
		var g: Dictionary = grenades[i]
		var moved := advance(space, g.pos, g.vel, dt)
		g.pos = moved[0]
		g.vel = moved[1]
		var next: Vector3 = g.pos
		if is_instance_valid(g.node):
			(g.node as Node3D).global_position = next
		g.fuse -= dt
		if g.fuse <= 0.0:
			grenades.remove_at(i)
			if is_instance_valid(g.node):
				(g.node as Node).queue_free()
			_detonate(g)
	for i in range(clouds.size() - 1, -1, -1):
		clouds[i].left -= dt
		if clouds[i].left <= 0.0:
			if is_instance_valid(clouds[i].node):
				(clouds[i].node as Node).queue_free()
			clouds.remove_at(i)


## One step of a grenade's flight: gravity, then a bounce off anything solid. Shared by real grenades and the
## aiming preview, so the arc you see is the path it takes. Returns [position, velocity].
static func advance(space: PhysicsDirectSpaceState3D, pos: Vector3, vel: Vector3, dt: float) -> Array:
	vel.y -= GRAVITY * dt
	var next := pos + vel * dt
	if space:
		var q := PhysicsRayQueryParameters3D.create(pos, next + vel.normalized() * RADIUS, ShotResolver.WORLD_MASK)
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var n: Vector3 = hit.normal
			vel = (vel - 2.0 * vel.dot(n) * n) * BOUNCE
			next = hit.position + n * RADIUS
	return [next, vel]


## The path a throw will take for `seconds` (aiming preview), one point per physics tick.
static func predict(space: PhysicsDirectSpaceState3D, pos: Vector3, vel: Vector3, seconds: float, dt := 1.0 / 30.0) -> PackedVector3Array:
	var points := PackedVector3Array([pos])
	for i in int(seconds / dt):
		var moved := advance(space, pos, vel, dt)
		pos = moved[0]
		vel = moved[1]
		points.append(pos)
	return points


func _detonate(g: Dictionary) -> void:
	var spec: Dictionary = ItemTable.THROWABLES[g.kind]
	var pos: Vector3 = g.pos
	match str(g.kind):
		"frag":
			_flash(pos)
			if not visual_only:
				for b in get_tree().get_nodes_in_group("players"):
					var p := b as PlayerBody
					if p == null or p.is_out():
						continue
					var dmg := frag_damage(pos.distance_to(p.global_position + Vector3(0, 0.9, 0)), float(spec.radius), float(spec.damage))
					if dmg > 0.0 and not _shielded(pos, p):
						p.take_hit(dmg, "torso", g.by, str(ItemTable.item("frag").get("name", "Frag grenade")))
		"smoke":
			_cloud(pos, float(spec.radius), float(spec.duration))
		"flash":
			_flash(pos, 14.0, Color("e8f1ff"))
			if not visual_only:
				for b in get_tree().get_nodes_in_group("players"):
					var p := b as PlayerBody
					if p == null or p.is_out() or not _sees(pos, p):
						continue
					var to_blast := pos - p.eye_position()
					var facing := -(Basis(Vector3.UP, p.rotation.y)).z.dot(to_blast.normalized())
					var secs := flash_seconds(to_blast.length(), facing, float(spec.radius), float(spec.blind))
					if secs > 0.0:
						p.blind(secs)
	exploded.emit(str(g.kind), pos, g.by)


## Full damage within 1 m, falling to nothing at the edge of the radius. Armor doesn't help (blast).
static func frag_damage(distance: float, radius: float, max_damage: float) -> float:
	if distance >= radius:
		return 0.0
	return max_damage * clampf(1.0 - (distance - 1.0) / (radius - 1.0), 0.0, 1.0)


## White-out seconds: worst up close and looking at it; looking away still leaves a short flash.
static func flash_seconds(distance: float, facing: float, radius: float, max_seconds: float) -> float:
	if distance >= radius:
		return 0.0
	var near := 1.0 - distance / radius
	var look := lerpf(0.25, 1.0, clampf((facing + 1.0) / 2.0, 0.0, 1.0))
	return max_seconds * near * look


func _sees(pos: Vector3, p: PlayerBody) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.2, p.eye_position(), ShotResolver.WORLD_MASK)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _shielded(pos: Vector3, p: PlayerBody) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.2, p.global_position + Vector3(0, 0.9, 0), ShotResolver.WORLD_MASK)
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _flash(pos: Vector3, reach := 9.0, color := Color("ffb35c")) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 6.0
	light.omni_range = reach
	light.set_meta("flash", true)
	add_child(light)
	light.global_position = pos + Vector3.UP * 0.5
	var t := create_tween()
	t.tween_property(light, "light_energy", 0.0, 0.35)
	t.tween_callback(light.queue_free)


func _cloud(pos: Vector3, radius: float, duration: float) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 1.6
	mesh.mesh = sphere
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.74, 0.78, 0.92)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.add_to_group(SMOKE_GROUP)
	mesh.set_meta("radius", radius)
	add_child(mesh)
	mesh.global_position = pos + Vector3.UP * radius * 0.4
	clouds.append({"pos": mesh.global_position, "radius": radius, "left": duration, "node": mesh})


## True if a smoke cloud lies on the line from `a` to `b` (bots can't see through smoke).
static func blocks_sight(tree: SceneTree, a: Vector3, b: Vector3) -> bool:
	for n in tree.get_nodes_in_group(SMOKE_GROUP):
		var c := (n as Node3D).global_position
		if segment_hits_sphere(a, b, c, float(n.get_meta("radius", 0.0)) * 0.85):
			return true
	return false


static func segment_hits_sphere(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var ab := b - a
	var t := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(c) <= r
