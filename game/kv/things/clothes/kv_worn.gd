class_name KvWorn
extends Node3D
## Everything somebody has on over their own clothes (K-32). What lies close is cut out of the person's own clothes or skin,
## with the same bones, so it moves as they do. Hats, bags and hoods sit on the head or the back. What hangs is KvCoat's cloth.

const PieceShader := preload("res://game/kv/things/clothes/kv_piece.gdshader")

static var _cuts := {}                           ## who/kind → the mesh cut for this body
static var _known := {}                          ## who is prepared
static var _backs := {}
static var _heads := {}                          ## who → KvHead

var body: KvBody
var on := {}                                     ## slot → kind
var wet := 0.0
var pack: KvPack                                 ## what is carried on the back, or null
var _parts := {}                                 ## slot → nodes
var _mats := {}                                  ## slot → materials
var _lungi: KvCoat
var _hair: Array[ShaderMaterial] = []
var _sets := {}                                  ## slot → [the drawing, its level, the drops or null]
var _look_in := 0


func setup(of: KvBody) -> void:
	name = "worn"
	body = of


## Cuts and measures everything for this person beforehand, while the game loads: later, putting something on costs nothing.
static func prepare(b: KvBody, kinds: Array = KvClothes.KEEPS.keys()) -> void:
	if not DisplayServer.get_name() == "headless" and not _known.has(b.who) or kinds.size() > KvClothes.KEEPS.size():
		_known[b.who] = true
		for k: String in kinds:
			b.wear(KvWardrobe.laden(k))
	b.wear([])


func wear(slot: String, kind: String) -> void:
	if KvWardrobe.of(kind).has("beside_a_set") and KvWardrobe.of(on.get("body", "")).has("set"):
		kind = KvWardrobe.of(kind).beside_a_set
	if KvWardrobe.of(kind).has("over_a_cape") and KvWardrobe.of(on.get("body", "")).get("shape", "") == "cape":
		kind = KvWardrobe.of(kind).over_a_cape
	if on.get(slot, "") == kind:
		return
	for n: Node in _parts.get(slot, []):
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	_parts[slot] = []
	_mats[slot] = []
	_sets.erase(slot)
	on.erase(slot)
	if slot == "back":
		pack = null
	if slot == "legs" and _lungi:
		_lungi = null
	if kind != "":
		on[slot] = kind
		_make(slot, kind)
	if slot in ["body", "head"]:
		_hood()
	if slot == "feet" and body.part("shoes"):
		body.part("shoes").visible = not KvWardrobe.of(kind).has("set")      # a sculpted boot is a whole shoe, and stiffer
	_cover()


func _make(slot: String, kind: String) -> void:
	var p := KvWardrobe.of(kind)
	if p.has("set"):
		_sculpted(slot, kind)
		if p.get("straps", false):
			_cut(slot, kind, "cloth", 0.030, KvWardrobe.STRAPS, 9.0, func(_v: Vector3, c: Color, _a: float) -> bool: return c.r > 0.5 and c.b < 0.06)
		if p.shape != "coat":
			return
	match str(p.shape):
		"coat":
			_cut(slot, kind, "cloth", p.get("grow", 0.016), p.get("style"), p.get("sleeve", 9.0), func(_v: Vector3, c: Color, _a: float) -> bool: return c.r > 0.5 and c.b < 0.06)
		"cape":
			pass                                              # all of it is KvCape's cloth
		"gloves":
			var far := body.bone_rest("wrist_L").distance_to(body.bone_rest("lowerarm01_L")) + body.bone_rest("lowerarm01_L").distance_to(body.bone_rest("upperarm01_L")) - 0.13
			_cut(slot, kind, "body", 0.0065, KvWardrobe.PLAIN, 9.0, func(_v: Vector3, _c: Color, a: float) -> bool: return a > far, 0.012, far)
		"waders":
			_cut(slot, kind, "cloth", 0.020, KvWardrobe.BIB, 9.0, func(_v: Vector3, _c: Color, a: float) -> bool: return a < 0.0)
			_cut(slot, kind, "shoes", 0.012, KvWardrobe.PLAIN, 9.0, func(_v: Vector3, _c: Color, _a: float) -> bool: return true)
		"boots":
			var top := body.bone_rest("lowerleg01_L").y - 0.085
			_cut(slot, kind, "cloth", 0.013, KvWardrobe.PLAIN, 9.0, func(v: Vector3, c: Color, _a: float) -> bool: return c.g > 0.5 and v.y < top, 0.016, INF, top)
			_cut(slot, kind, "shoes", 0.010, KvWardrobe.PLAIN, 9.0, func(_v: Vector3, _c: Color, _a: float) -> bool: return true)
		"lungi":
			_lungi = KvCoat.new()
			_lungi.setup(body.who, body.mesh_of("cloth"), body.hip_mid(), [body.bone_rest("upperleg01_L"), body.bone_rest("lowerleg01_L")], body.bone_rest("neck01"), p.dye, kind)
			_lungi.closed()
			body.add_child(_lungi)
			_parts[slot].append(_lungi)
		"rucksack", "bundle":
			_cut(slot, kind, "cloth", 0.030, KvWardrobe.STRAPS if kind == "rucksack" else KvWardrobe.SLING, 9.0, func(_v: Vector3, c: Color, _a: float) -> bool: return c.r > 0.5 and c.b < 0.06)
			if kind == "rucksack":
				_packed(slot)
			else:
				_on_bone(slot, kind, "spine01", KvPieceShapes.hung(kind), _back() + Vector3(0, 0, -0.030))
		_:
			_on_bone(slot, kind, "neck02" if kind == "scarf" else "head", _hat(kind), Vector3.ZERO)


## A part of a set (K-54). It is there at once as it looks from afar, and finer as soon as a helper has cut it.
func _sculpted(slot: String, kind: String) -> void:
	var n := MeshInstance3D.new()
	n.skin = body.part("body").skin
	n.extra_cull_margin = 0.10                 # no more: whatever lamp touches this box is one of the eight it can have
	var waits := DisplayServer.get_name() == "headless" or KvSurfaces.unpack
	var level := 0 if waits else 2
	KvSet.ready(body, kind, level, true)
	n.mesh = KvSet.mesh(body, kind, level)
	n.material_override = KvSet.material(kind, level)
	body.part("body").get_parent().add_child(n)
	n.skeleton = body.part("body").skeleton
	_parts[slot].append(n)
	var drops: MeshInstance3D = null
	if kind == "rain_hat":
		drops = MeshInstance3D.new()
		drops.mesh = KvSet.drops(body)
		drops.material_override = KvSet.drops_material()
		drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drops.visible = false
		var hook := BoneAttachment3D.new()
		hook.bone_name = "head"
		body.skeleton.add_child(hook)
		drops.position = -body.bone_rest("head")
		hook.add_child(drops)
		_parts[slot].append(hook)
	_sets[slot] = [n, level, drops]


var _jigs := false

## Finer or coarser with the distance, and wet with the rest.
func _sets_look() -> void:
	_look_in -= 1
	if _look_in > 0:
		return
	_look_in = 8
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var far := cam.global_position.distance_to(body.global_position + Vector3.UP) if cam else 99.0
	for slot: String in _sets:
		var s: Array = _sets[slot]
		var want := KvSet.level_at(far, Graphics.tier)
		if want != s[1] and KvSet.ready(body, on[slot], want):
			s[1] = want
			s[0].mesh = KvSet.mesh(body, on[slot], want)
			s[0].material_override = KvSet.material(on[slot], want)
		s[0].set_instance_shader_parameter("wet", snappedf(wet, 0.02))
		if s[2]:
			s[2].visible = wet > 0.06 and far < 9.0
			s[2].set_instance_shader_parameter("wet", snappedf(wet, 0.02))


## A folded piece over the left forearm, or "" for nothing.
func carry(kind: String) -> void:
	wear("arm", "")
	if kind == "":
		return
	on["arm"] = kind
	var hook := BoneAttachment3D.new()
	hook.bone_name = "lowerarm02_L"
	body.skeleton.add_child(hook)
	var n := KvPieceShapes.thing(kind, "folded")
	var way := (body.bone_rest("wrist_L") - body.bone_rest("lowerarm01_L")).normalized()
	var up := (Vector3(0.6, 0.8, 0) - way * way.dot(Vector3(0.6, 0.8, 0))).normalized()
	n.transform = Transform3D(Basis(up.cross(way), up, way).orthonormalized(), way * 0.06 + up * 0.035)
	hook.add_child(n)
	_parts["arm"] = [hook]
	_mats["arm"] = [n.material_override]


func _back() -> Vector3:
	if not _backs.has(body.who):
		_backs[body.who] = body.back_at(0.27)
	return _backs[body.who]


func _hat(kind: String) -> ArrayMesh:
	var key := "%s/%s" % [body.who, kind]
	if not _cuts.has(key):
		_cuts[key] = KvPieceShapes.hat(kind, head())
	return _cuts[key]


func head() -> KvHead:
	return head_of(body)


## Also of somebody who wears nothing at all: what lies in a chest is cut for them too.
static func head_of(b: KvBody) -> KvHead:
	if not _heads.has(b.who):
		_heads[b.who] = KvHead.new(b.mesh_of("body"), b.bone_rest("eye_L"), b.bone_rest("neck01"))
	return _heads[b.who]


func _material(kind: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PieceShader
	KvWardrobe.dress(m, kind)
	return m


## The pack made in Blender, on springs (chapter 74).
func _packed(slot: String) -> void:
	pack = KvPack.new()
	pack.setup(body)
	pack.home = _back() + Vector3(0, -KvPack.LOW, -0.030 - KvPack.OFF - (0.016 if on.has("body") else 0.0))
	pack.position = pack.home
	body.skeleton.add_child(pack)
	_parts[slot].append(pack)


## A drawing on a bone; its mesh counts in the resting body's metres.
func _on_bone(slot: String, kind: String, bone: String, mesh: ArrayMesh, at: Vector3) -> void:
	var hook := BoneAttachment3D.new()
	hook.bone_name = bone
	body.skeleton.add_child(hook)
	var n := MeshInstance3D.new()
	n.mesh = mesh
	var m := _material(kind)
	m.set_shader_parameter("style", KvWardrobe.PLAIN)
	m.set_shader_parameter("jigs_all", 1.0 if slot in ["hood", "face"] else 0.0)
	n.material_override = m
	n.position = at - body.bone_rest(bone)
	hook.add_child(n)
	_parts[slot].append(hook)
	_mats[slot].append(m)


## A copy of a part of the person's clothes or skin, `grow` outside of it. `keep`: rest place, colour, m along the arm.
func _cut(slot: String, kind: String, from: String, grow: float, style: int, sleeve: float, keep: Callable, flare := 0.0, arm_from := INF, leg_top := INF) -> void:
	var key := "%s/%s/%s" % [body.who, "top" if KvWardrobe.of(kind).shape in ["coat", "rucksack", "bundle", "pack"] else kind, from]      # all coats share one cut
	if not _cuts.has(key):
		_cuts[key] = _cut_mesh(body.mesh_of(from), keep, flare, arm_from, leg_top)
	var n := MeshInstance3D.new()
	n.mesh = _cuts[key]
	n.skin = body.part(from).skin
	n.extra_cull_margin = 0.10                 # no more: whatever lamp touches this box is one of the eight it can have
	var m := _material(kind)
	m.set_shader_parameter("grow", grow + (0.016 if slot == "back" and on.has("body") else 0.0))
	m.set_shader_parameter("style", style)
	m.set_shader_parameter("sleeve", sleeve)
	if KvWardrobe.of(kind).has("cuff"):
		m.set_shader_parameter("cuff", KvWardrobe.of(kind).cuff * KvSet.arm(body))
	if slot == "body" and KvWardrobe.of(kind).has("long"):
		var hip := body.hip_mid().y
		m.set_shader_parameter("waist", body.bone_rest("neck01").y - hip * (1.0 + 0.115 / 0.93))
	if slot == "body" and float(KvWardrobe.of(kind).get("belt", true)) > 1.5:
		m.set_shader_parameter("ends", body.bone_rest("neck01").y - body.hip_mid().y * (1.0 + 0.115 / 0.93) + 0.012)
	if slot == "body" and body.coat and not body.coat is KvCape:
		body.coat.meets(m, body.hip_mid(), body.bone_rest("neck01"))
	n.material_override = m
	body.part(from).get_parent().add_child(n)
	n.skeleton = body.part(from).skeleton
	_parts[slot].append(n)
	_mats[slot].append(m)


func _cut_mesh(from: Mesh, keep: Callable, flare: float, arm_from: float, leg_top: float) -> ArrayMesh:
	var a := from.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / v.size()
	var neck := body.bone_rest("neck01")
	var shoulder := body.bone_rest("upperarm01_L")
	var elbow := body.bone_rest("lowerarm01_L")
	var wrist := body.bone_rest("wrist_L")
	var hand := (wrist - elbow).normalized()
	var good := PackedByteArray()
	var place := PackedInt32Array()
	var out := {Mesh.ARRAY_VERTEX: PackedVector3Array(), Mesh.ARRAY_NORMAL: PackedVector3Array(), Mesh.ARRAY_COLOR: PackedColorArray(), Mesh.ARRAY_TEX_UV2: PackedVector2Array(),
		Mesh.ARRAY_CUSTOM0: PackedFloat32Array(), Mesh.ARRAY_BONES: PackedInt32Array(), Mesh.ARRAY_WEIGHTS: PackedFloat32Array(), Mesh.ARRAY_INDEX: PackedInt32Array()}
	good.resize(v.size())
	place.resize(v.size())
	place.fill(-1)
	var along := PackedFloat32Array()
	along.resize(v.size())
	var arms := PackedByteArray()                         # which bones are an arm's
	var skin := body.part("body").skin
	for k in skin.get_bind_count():
		var b := String(skin.get_bind_name(k))
		if b == "":
			b = body.skeleton.get_bone_name(skin.get_bind_bone(k))
		arms.append(int(b.begins_with("upperarm") or b.begins_with("lowerarm") or b.begins_with("wrist") or b.begins_with("finger")))
	for i in v.size():                                    # the arms hang slanting at rest, so they are easy to tell from the chest
		var p := Vector3(absf(v[i].x), v[i].y, v[i].z)
		var t := (p - shoulder).dot((elbow - shoulder).normalized())
		var u := (p - elbow).dot(hand)
		var arm := shoulder.distance_to(elbow) + u if u > 0.0 else maxf(t, 0.001)
		along[i] = arm if t > -0.02 and _on_arm(arms, bones, weights, each, i) else -1.0
		good[i] = int(keep.call(v[i], col[i] if not col.is_empty() else Color.WHITE, along[i]))
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for f in index.size() / 3:
		if good[index[f * 3]] + good[index[f * 3 + 1]] + good[index[f * 3 + 2]] < 3:
			continue
		for k in 3:
			var i := index[f * 3 + k]
			if place[i] < 0:
				place[i] = out[Mesh.ARRAY_VERTEX].size()
				var wide := 0.0
				if flare > 0.0:                                 # a cuff or a boot stands off at its open end
					wide = flare * (smoothstep(0.10, 0.0, along[i] - arm_from) if arm_from < INF else smoothstep(leg_top - 0.26, leg_top, v[i].y))
				out[Mesh.ARRAY_VERTEX].append(v[i] + nor[i] * wide)
				out[Mesh.ARRAY_NORMAL].append(nor[i])
				out[Mesh.ARRAY_COLOR].append(Color(1, 1, 1, 0))
				var r := v[i] - neck
				var limb := v[i].y < body.bone_rest("upperleg01_L").y - 0.03
				var mid := body.bone_rest("lowerleg01_L") if limb else shoulder
				out[Mesh.ARRAY_TEX_UV2].append(Vector2(atan2(r.x, r.z) * 0.15, -r.y) if along[i] < 0.0 and not limb \
					else Vector2(atan2(absf(v[i].x) - mid.x, v[i].z - mid.z) * 0.075, along[i] if not limb else -r.y))
				out[Mesh.ARRAY_CUSTOM0].append_array([r.x, r.y, r.z, along[i]])
				out[Mesh.ARRAY_BONES].append_array(bones.slice(i * each, (i + 1) * each))
				out[Mesh.ARRAY_WEIGHTS].append_array(weights.slice(i * each, (i + 1) * each))
			out[Mesh.ARRAY_INDEX].append(place[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	for k: int in out:
		arrays[k] = out[k]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if each == 8 else 0))
	return m


func _on_arm(arms: PackedByteArray, bones: PackedInt32Array, weights: PackedFloat32Array, each: int, i: int) -> bool:
	var most := i * each
	for k in range(i * each + 1, (i + 1) * each):
		if weights[k] > weights[most]:
			most = k
	return arms[bones[most]] == 1


## A hood is up unless there is a hat.
func _hood() -> void:
	for n: Node in _parts.get("hood", []):
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	_parts["hood"] = []
	_mats["hood"] = []
	var kind: String = on.get("body", "")
	if kind != "" and KvWardrobe.of(kind).get("hood", false) and not on.has("head"):
		_on_bone("hood", kind, "head", _hat("hood"), Vector3.ZERO)


## Hair under a hat isn't drawn.
func _cover() -> void:
	var what: String = on.get("head", "hood" if not _parts.get("hood", []).is_empty() else "")
	_hair = body.hair()
	for m in _hair:
		m.set_shader_parameter("covered", what != "")
		if what != "":
			var line := head().line(what)
			m.set_shader_parameter("under", line.x)
			m.set_shader_parameter("slope", line.y)
			m.set_shader_parameter("behind", head().back + 0.045 if what == "hood" else -9.0)
			var h := head()
			m.set_shader_parameter("hood", Vector4(h.eyes, h.top - h.eyes + 0.020, h.front + 0.012, h.front - h.back + 0.067) if what == "hood" else Vector4.ZERO)


func step(dt: float, soaks: float, wind: Vector3, legs: PackedVector3Array, hips: Transform3D, chest: Transform3D) -> void:
	if on.is_empty():
		return
	wet = move_toward(wet, soaks, dt * (0.05 if soaks > wet else 0.004))
	for slot: String in _mats:
		for m: ShaderMaterial in _mats[slot]:
			m.set_shader_parameter("wet", wet)
	if body.loose_k > 0.0 or _jigs:
		_jigs = body.loose_k > 0.0
		var jig := body.global_basis.inverse() * body.cloth.o * body.loose_k
		for slot: String in ["body", "hood", "face"]:
			for m: ShaderMaterial in _mats.get(slot, []):
				m.set_shader_parameter("jig", jig)
	if not _sets.is_empty():
		_sets_look()
	if _lungi:
		_lungi.wind = wind
		_lungi.wet = wet
		_lungi.step(dt, body.global_transform, hips, chest, legs)
	if on.has("head") or not _parts.get("hood", []).is_empty():
		var back := body.head_back()
		for m in _hair:
			m.set_shader_parameter("head_back", back)
