extends Node3D
## Real hands of the Lead's people on our guns (K-23, chapter 50: no finger goes through, from five body sizes).
##   xvfb-run -a godot --path . --resolution 640x480 res://tests/tools/kv_machines_hands.tscn -- --out <dir> [--only vesper_9] [--who arjun,meera]
## Every finger closes joint by joint until its skin touches the gun. The first finger lies outside the trigger, straight.

const WHO := "arjun,meera,hari,p_zoya,kale"
const SKIN := [0.0092, 0.0082, 0.0072]                    ## m, half as thick as a finger is, from the palm to the tip
const STEP := 0.04
const MOST := 1.7
const THROUGH := 0.0025                                   ## skin gives way by this much

var _a := PackedVector3Array()                            ## the gun's triangles near the hand
var _box: Array[AABB] = []


func _arg(key: String, other: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[a.find(key) + 1] if key in a else other


func _ready() -> void:
	KvSurfaces.unpack = true
	Graphics.set_process(false)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	RenderingServer.render_loop_enabled = false
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.22, 0.25)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.65, 0.75)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.3
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	var bad := 0
	for gun_name in _arg("--only", "vesper_9,old_constable").split(","):
		var gun := KvMachine.make(gun_name, "strong")
		add_child(gun)
		var grip := gun.grip(0)
		_triangles(load(KvMachine.DIR + "shapes/%s_other.res" % gun_name), grip.origin)
		for who in _arg("--who", WHO).split(","):
			var man: Node3D = (load("res://game/kv/people/models/%s.glb" % who) as PackedScene).instantiate()
			add_child(man)
			var sk: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
			var hand := _palm(sk)
			var to_gun := Transform3D()
			var out := 0.0                                 # how far the palm has to give, or the gun to come out of it
			while out < 0.012:
				gun.global_transform = hand.translated_local(Vector3(0, -out, 0)) * grip.affine_inverse()
				to_gun = gun.global_transform.affine_inverse() * sk.global_transform
				if range(3, 6).all(func(f: int) -> bool: return _gap(sk, f, 0, to_gun) >= 0.0):
					break
				out += 0.001
			var told := ["palm %.0f mm" % (out * 1000.0)]
			_lay_thumb(sk, to_gun)
			for f in range(1, 6):
				var d := _close(sk, f, to_gun)
				var fine := d > -THROUGH
				bad += 0 if fine else 1
				told.append("%s %.1f mm" % [["thumb", "first", "middle", "ring", "small"][f - 1], d * 1000.0])
			print("HAND %s %s, %.1f cm: skin to steel %s" % [gun_name, who, _length(sk) * 100.0, ", ".join(told)])
			for m: MeshInstance3D in man.find_children("*", "MeshInstance3D", true, false):
				if m.get_parent() != sk or not ("body" in m.name.to_lower() or "hand" in m.name.to_lower() or "skin" in m.name.to_lower()):
					m.visible = m.name.to_lower().contains("hand")
			if who == _arg("--who", WHO).split(",")[0] and gun_name == "vesper_9":
				print(man.find_children("*", "MeshInstance3D", true, false).map(func(m: Node) -> String: return m.name))
			for side in 2:
				var from := gun.global_basis * (Vector3(-1, 0.15, -0.35) if side == 0 else Vector3(1, 0.15, 0.25))
				cam.near = 0.3 if side == 0 else 0.02
				var mid := gun.global_transform * (grip.origin + Vector3(0, 0.02, -0.03))
				cam.look_at_from_position(mid + from.normalized() * 0.13 / sin(deg_to_rad(15)), mid, gun.global_basis.y)
				await get_tree().process_frame
				await get_tree().process_frame
				RenderingServer.force_draw()
				get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [_arg("--out", "/tmp"), gun_name, who, side])
			man.free()
		gun.free()
	print("HANDS DONE, %d fingers go through" % bad)
	get_tree().quit()


func _triangles(m: Mesh, near: Vector3) -> void:
	_a.clear()
	_box.clear()
	for i in m.get_surface_count():
		var arr := m.surface_get_arrays(i)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for k in range(0, ix.size(), 3):
			var box := AABB(v[ix[k]], Vector3.ZERO).expand(v[ix[k + 1]]).expand(v[ix[k + 2]])
			if box.grow(0.13).has_point(near):
				_a.append_array([v[ix[k]], v[ix[k + 1]], v[ix[k + 2]]])
				_box.append(box)


static func _at(sk: Skeleton3D, bone: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(bone + "_R")).origin


static func _length(sk: Skeleton3D) -> float:
	return _at(sk, "wrist").distance_to(_at(sk, "finger3-3")) + 0.02


## Where the palm is: -y looks out of it, -z to the thumb.
func _palm(sk: Skeleton3D) -> Transform3D:
	var wrist := _at(sk, "wrist")
	var along := (_at(sk, "finger3-1") - wrist).normalized()
	var across := _at(sk, "finger2-1") - _at(sk, "finger5-1")
	across = (across - along * across.dot(along)).normalized()
	var palm := across.cross(along)
	return sk.global_transform * Transform3D(Basis((-palm).cross(-across), -palm, -across), wrist.lerp(_at(sk, "finger3-1"), 0.78) + palm * 0.026)


func _bones(sk: Skeleton3D, f: int) -> PackedVector3Array:
	var p := PackedVector3Array()
	for j in range(1, 4):
		p.append(_at(sk, "finger%d-%d" % [f, j]))
	p.append(p[2] + (p[2] - p[1]) * 0.62)
	return p


## The thumb goes round to the other side and lies there.
func _lay_thumb(sk: Skeleton3D, to_gun: Transform3D) -> void:
	var i := sk.find_bone("finger1-1_R")
	var rest := sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
	var wrist := sk.get_bone_global_rest(sk.find_bone("wrist_R")).origin
	var along := (sk.get_bone_global_rest(sk.find_bone("finger3-1_R")).origin - wrist).normalized()
	var across := sk.get_bone_global_rest(sk.find_bone("finger2-1_R")).origin - sk.get_bone_global_rest(sk.find_bone("finger5-1_R")).origin
	across = (across - along * across.dot(along)).normalized()
	var home := sk.get_bone_rest(i).basis.get_rotation_quaternion()
	var best := home
	var least := INF
	for a in range(-8, 9):
		for b in range(-8, 9):
			var q := home * Quaternion((rest * along).normalized(), a * 0.1) * Quaternion((rest * across).normalized(), b * 0.1)
			sk.set_bone_pose_rotation(i, q)
			sk.force_update_all_bone_transforms()
			var gap := _gap(sk, 1, 0, to_gun)
			var tip := to_gun * _bones(sk, 1)[3]
			var cost := maxf(gap, 0.0) + (absf(a) + absf(b)) * 0.0006
			if gap >= 0.0 and tip.x < -0.008 and cost < least:
				least = cost
				best = q
	sk.set_bone_pose_rotation(i, best)
	sk.force_update_all_bone_transforms()


## Bends finger f until every part of it touches. Gives the way from its skin to the steel at the end; below zero: it went in.
func _close(sk: Skeleton3D, f: int, to_gun: Transform3D) -> float:
	var wrist := sk.get_bone_global_rest(sk.find_bone("wrist_R")).origin
	var along := (sk.get_bone_global_rest(sk.find_bone("finger3-1_R")).origin - wrist).normalized()
	var across := sk.get_bone_global_rest(sk.find_bone("finger2-1_R")).origin - sk.get_bone_global_rest(sk.find_bone("finger5-1_R")).origin
	across = (across - along * across.dot(along)).normalized()
	var least := INF
	for j in range(1, 4):
		var i := sk.find_bone("finger%d-%d_R" % [f, j])
		var own := (sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * (across if f > 1 else along)).normalized()
		var home := sk.get_bone_rest(i).basis.get_rotation_quaternion()
		var turn := 0.0
		var most := MOST if f > 2 else 0.12 if f == 2 else 0.6
		if f == 1 and j == 1:
			continue
		while turn < most:
			sk.set_bone_pose_rotation(i, home * Quaternion(own, (turn + STEP) * (1.0 if f > 1 else -1.0)))
			sk.force_update_all_bone_transforms()
			if _gap(sk, f, j - 1, to_gun) < 0.0:
				sk.set_bone_pose_rotation(i, home * Quaternion(own, turn * (1.0 if f > 1 else -1.0)))
				sk.force_update_all_bone_transforms()
				break
			turn += STEP
	for j in 3:
		least = minf(least, _gap(sk, f, j, to_gun, true))
	return least


## The smallest way from the skin of a finger, from its joint `from` on, to the gun.
func _gap(sk: Skeleton3D, f: int, from: int, to_gun: Transform3D, only := false) -> float:
	var p := _bones(sk, f)
	var least := INF
	for j in range(from, from + 1 if only else 3):
		for k in 4:
			var q := to_gun * p[j].lerp(p[j + 1], (k + 0.6) / 4.0)
			for t in _box.size():
				if not _box[t].grow(0.02).has_point(q):
					continue
				var c := _near(q, _a[t * 3], _a[t * 3 + 1], _a[t * 3 + 2])
				least = minf(least, q.distance_to(c) - SKIN[j])
	return least


static func _near(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-18:
		var q := p - n * ((p - a).dot(n) / n.length_squared())
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return q
	var best := Geometry3D.get_closest_point_to_segment(p, a, b)
	for e: Vector3 in [Geometry3D.get_closest_point_to_segment(p, b, c), Geometry3D.get_closest_point_to_segment(p, c, a)]:
		if p.distance_squared_to(e) < p.distance_squared_to(best):
			best = e
	return best
