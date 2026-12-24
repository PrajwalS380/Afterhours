extends Node3D
## Makes the light figures of the lane's strangers (K-26) from the real bodies:
##   godot --headless --path . --fixed-fps 60 res://tests/tools/kv_passers_make.tscn
## Every person walks, stands, looks up and sits as KvBody does it, in their clothes and with their load. The turns of 20
## bones for each of 20 poses go into one picture, the thinned skin and cloth into two others: game/kv/people/passers/.

var out_dir := "res://game/kv/people/passers/"
const STEPS := 16                        ## pictures of one walk over two steps
const ROWS := 20                         ## for each person: 0…16 walking (16 = 0), 17 standing, 18 looking up, 19 sitting
const BONES := ["root", "spine03", "spine01", "neck02", "head", "clavicle_L", "upperarm01_L", "lowerarm01_L", "lowerarm02_L", "wrist_L", "clavicle_R", "upperarm01_R", "lowerarm01_R", "lowerarm02_R", "wrist_R",
	"upperleg01_L", "lowerleg01_L", "foot_L", "upperleg01_R", "lowerleg01_R", "foot_R"]
const HELD := 3                          ## places for a load after the bones
const WIDE := 1024                       ## corners in one line of the pictures
const CORNERS := 6200                    ## at most, for one figure
const FACE := Rect2(0.76, 0.355, 0.236, 0.325)    ## where the face picture lies on the skin (kv_skin.gdshader)

var _verts := []                         ## all figures: [{at, normal, colour, b0, b1, w}]
var _index := PackedInt32Array()
var _stride := 1.0
var _under := 0.0                       ## height of the belt
var _eyes := []                          ## where the eyeballs are, and the skin of the one being made
var _tone := Color.WHITE
var _table := []                         ## for each figure: first index, number of them, first corner


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var people: Array = KvPasserLook.ALL
	var line := (BONES.size() + HELD) * 3
	var poses := Image.create(line, people.size() * ROWS, false, Image.FORMAT_RGBAH)
	var strides := []
	for k in people.size():
		var p: Dictionary = people[k]
		var b := KvBody.new()
		b.who = p.body
		b.steps.ground = func(_q: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
		add_child(b)
		KvPasserLook.dress(b, p)
		b._blink_in = 1000.0
		var rows := _poses(b, p)
		strides.append(snappedf(_stride, 0.0001))
		for j in ROWS:
			for i in rows[j].size():
				var m: Transform3D = rows[j][i]
				for r in 3:
					poses.set_pixel(i * 3 + r, k * ROWS + j, Color(m.basis.x[r], m.basis.y[r], m.basis.z[r], m.origin[r]))
		_figure(b, p)
		print("FIGURE %s %d triangles, two steps %.2f m" % [p.id, _table[-1][1] / 3, strides[-1]])
		b.free()
	var first := _index.size()                                       # the cart is a figure of its own
	var start := _verts.size()
	_thing("cart", 0)
	_table.append([first, _index.size() - first, start])
	print("CART %d triangles" % (_table[-1][1] / 3))
	_save(poses, strides)
	get_tree().quit()


## Turns of all bones, and the places of what is carried, for every pose.
func _poses(b: KvBody, p: Dictionary) -> Array:
	var out := []
	var dt := 1.0 / 240.0
	var at := Vector3.ZERO
	b.place(at, 0.0)
	var was := 0.0
	var want := -1
	b.look_at_point = Vector3(0, b.bone_at("head").y, 40)
	for i in 240 * 12:                                               # four seconds to find the rhythm, then one round
		b.look_at_point = at + Vector3(0, 1.45, 12)
		at.z += float(p.pace) * dt
		KvPasserLook.hold(b, p)
		b.move(dt, at, 0.0, Vector3(0, 0, p.pace))
		if i > 960:
			if want < 0 and b.steps.phase < was:
				want = 0
			if want >= 0 and (b.steps.phase >= float(want) / STEPS or b.steps.phase < was and want > 0):
				out.append(_now(b, p))
				want += 1
				if want == STEPS:
					break
		was = b.steps.phase
	assert(out.size() == STEPS)
	_stride = b.steps.stride
	out.append(out[0])
	b.place(at, 0.0)
	for look in [Vector3(0, 1.45, 12), Vector3(3, 14, 12)]:
		for i in 240 * 2:
			b._t = 0.0                                               # the same weight on both feet
			b.look_at_point = at + look
			KvPasserLook.hold(b, p)
			b.move(dt, at, 0.0, Vector3.ZERO)
		out.append(_now(b, p))
	b.sit = 1.0 if p.job == "sit" else 0.0
	for i in 240 * 2:
		b._t = 0.0
		b.look_at_point = at + Vector3(0, 0.75, 12)
		KvPasserLook.hold(b, p)
		b.move(dt, at, 0.0, Vector3.ZERO)
	out.append(_now(b, p))
	b.sit = 0.0
	return out


func _now(b: KvBody, p: Dictionary) -> Array:
	var out := []
	for n: String in BONES:
		var i: int = b._id[n]
		out.append(Transform3D(b._turn[i], b._at[i] - b._turn[i] * b._rest[i]))
	var held := KvPasserLook.carried(p)
	for i in HELD:
		out.append(KvPasserLook.place(b, p, held[i]) if i < held.size() else Transform3D.IDENTITY)
	return out


# ---------------------------------------------------------------- the shapes

## Which of our few bones leads this bone of the model.
func _leader(b: KvBody) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in b._rest.size():
		var k := i
		while k >= 0 and b.skeleton.get_bone_name(k) not in BONES:
			k = b._parent[k]
		out.append(BONES.find(b.skeleton.get_bone_name(maxi(k, 0))))
	return out


func _figure(b: KvBody, p: Dictionary) -> void:
	var first := _index.size()
	var start := _verts.size()
	_tone = (p.tone as Color).srgb_to_linear()
	var lead := _leader(b)
	var parts := {}
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		parts[String(m.name)] = m
	_eyes = []
	_under = b.coat._belt - 0.02 if p.has("coat") else 0.0
	var balls: PackedVector3Array = (parts.eyes as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for side in [-1.0, 1.0]:
		var one := Array(balls).filter(func(q: Vector3) -> bool: return q.x * side > 0.0)
		_eyes.append(one.reduce(func(s: Vector3, q: Vector3) -> Vector3: return s + q, Vector3.ZERO) / one.size())
	var bare: float = b._rest[b._id["neck01"]].y - 0.02
	var coat: bool = p.has("coat")
	# skin: only what no cloth hides
	var skin := _picture(KvBody.DIR + p.body + "_skin.jpg")
	var face := _picture(KvBody.DIR + p.body + "_face.jpg")
	var flesh := func(_at_: Vector3, _n: Vector3, uv: Vector2, _c: Color, _uv2: Vector2) -> Color:
		var f := (uv - FACE.position) / FACE.size
		return (_at(face, f) if Rect2(0.03, 0.03, 0.94, 0.94).has_point(f) else _at(skin, uv)) * (p.tone as Color).srgb_to_linear()
	_part(parts.body, lead, 330, flesh, func(at: Vector3, bone: int) -> bool: return at.y > bare and not BONES[bone].contains("arm"))
	_part(parts.body, lead, 190, flesh, func(_at_: Vector3, bone: int) -> bool: return BONES[bone].begins_with("wrist") or BONES[bone].begins_with("lowerarm02"))
	var folds := _picture(KvBody.DIR + str(KvBody.WEAR[p.body].get("cloth", "male_casualsuit03")) + ".jpg")
	var top := (p.shirt as Color).srgb_to_linear()
	var under := (p.trousers as Color).srgb_to_linear()
	var dye := (p.get("coat", Color.BLACK) as Color).srgb_to_linear()
	_part(parts.cloth, lead, 560, func(_at_: Vector3, _n: Vector3, uv: Vector2, c: Color, _uv2: Vector2) -> Color:
		var f := _at(folds, uv).r * 1.05 + 0.06
		var d := dye if coat and c.r > 0.5 else top * c.r + under * c.g
		var grey := d.r * 0.3 + d.g * 0.6 + d.b * 0.1
		return (d * (1.25 if c.g > 0.5 else 1.0)).lerp(Color(grey * 0.75 + 0.075, grey * 0.75 + 0.07, grey * 0.75 + 0.0625), 0.09) * f, Callable(), 0.012 if coat else 0.0)
	_part(parts.shoes, lead, 160, func(_at_: Vector3, _n: Vector3, _uv: Vector2, _c: Color, _uv2: Vector2) -> Color: return Color(0.045, 0.034, 0.026))
	_hair(b, parts.body, parts.hair, p)
	if coat:
		_skirt(b, dye)
	var held := KvPasserLook.carried(p)
	for i in held.size():
		if held[i] != "cart":
			_thing(held[i], BONES.size() + i)
	_table.append([first, _index.size() - first, start])
	assert(_index.size() - first <= CORNERS)


## A part of the body, thinned. `colour` (place, normal, uv, colour, uv2) → linear colour. `keep` (place, bone) → is it to be seen?
func _part(m: MeshInstance3D, lead: PackedInt32Array, triangles: int, colour: Callable, keep := Callable(), out := 0.0) -> void:
	var a := m.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var cols: PackedColorArray = a[Mesh.ARRAY_COLOR] if a[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var binds := PackedInt32Array()                                  # the skin's own order of bones
	for i in m.skin.get_bind_count():
		var n := m.skin.get_bind_name(i)
		var id := m.skin.get_bind_bone(i)
		var sk: Skeleton3D = m.get_node(m.skeleton)
		binds.append(lead[sk.find_bone(n) if n != &"" else id])
	var each := bones.size() / verts.size()
	var made := []
	var same := {}                                                   # place → number: seams are closed first
	var to := PackedInt32Array()
	for v in verts.size():
		var key := Vector3i((verts[v] * 20000.0).round())
		if same.has(key):
			to.append(same[key])
			made[same[key]].normal += norms[v]
			continue
		var by := {}
		for k in each:
			var w := weights[v * each + k]
			if w > 0.0:
				var bone := binds[bones[v * each + k]]
				by[bone] = float(by.get(bone, 0.0)) + w
		var two := by.keys()
		two.sort_custom(func(x: int, y: int) -> bool: return by[x] > by[y])
		var b1: int = two[1] if two.size() > 1 else two[0]
		same[key] = made.size()
		to.append(made.size())
		made.append({"at": verts[v], "normal": norms[v], "colour": colour.call(verts[v], norms[v], uvs[v], cols[v] if v < cols.size() else Color.WHITE, Vector2.ZERO),
			"b0": two[0], "b1": b1, "w": by[two[0]] / (by[two[0]] + (by[b1] if b1 != two[0] else 0.0))})
	var idx := PackedInt32Array()
	var source: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, source.size(), 3):
		var q := [to[source[t]], to[source[t + 1]], to[source[t + 2]]]
		if q[0] == q[1] or q[1] == q[2] or q[0] == q[2]:
			continue
		if keep.is_valid() and not q.any(func(v: int) -> bool: return keep.call(made[v].at, made[v].b0)):
			continue
		idx.append_array(PackedInt32Array(q))
	var eyes := _eyes if String(m.name) == "body" else []
	var legs := _under if out > 0.0 else INF                         # below a coat the trousers are thin, or the knees come through
	for v: Dictionary in made:
		v.normal = (v.normal as Vector3).normalized()
		if v.at.y < legs and v.at.y > legs - 0.42:
			v.at -= v.normal * 0.045
		for e: Vector3 in eyes:                                       # no eyeball at 8 m: the lid is shut over the hole, in shade
			if (v.at as Vector3).distance_to(e) < 0.021:
				v.at.z = maxf(v.at.z, e.z + 0.010)
				v.colour = (_tone * Color(0.30, 0.19, 0.13)) * 0.55
				v.normal = Vector3(0, 0, 1)
		v.at += v.normal * out
	_add(made, idx, triangles)


## Thins it and puts it to the others. A colour is the mean of the corners that went into it.
func _add(made: Array, idx: PackedInt32Array, triangles: int) -> void:
	var all := idx.duplicate()
	if idx.size() / 3 > triangles:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Dictionary in made:
			st.set_normal(v.normal)
			st.add_vertex(v.at)
		for i in idx:
			st.add_index(i)
		idx = st.generate_lod(10.0, triangles * 3)
	var used := {}
	for i in idx:
		if not used.has(i):
			used[i] = _verts.size() - 0
			_verts.append(made[i].duplicate())
	var worn := {}
	for i in all:
		worn[i] = true
	var sums := {}
	for i: int in worn:                                            # each corner that went away gives its colour to the nearest that stayed
		if used.size() == worn.size():
			break
		var best := -1
		var least := INF
		for u: int in used:
			var d: float = made[u].at.distance_squared_to(made[i].at) + (0.0 if made[u].normal.dot(made[i].normal) > 0.0 else 0.01)
			if d < least:
				least = d
				best = u
		if not sums.has(best):
			sums[best] = [Color(0, 0, 0, 0), 0]
		sums[best][0] += made[i].colour
		sums[best][1] += 1
	for u: int in sums:
		_verts[used[u]].colour = sums[u][0] / sums[u][1]
	for i in idx:
		_index.append(used[i])


## Hair cards are strands on glass. From 8 m it is a shape: the scalp, pushed out as far as the strands reach.
func _hair(b: KvBody, body: MeshInstance3D, hair: MeshInstance3D, p: Dictionary) -> void:
	var mid: Vector3 = b._rest[b._id["head"]] + Vector3(0, 0.075, 0.0)
	var strands: PackedVector3Array = hair.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var dye := (p.hair as Color).srgb_to_linear()
	var made := []
	var idx := PackedInt32Array()
	var rings := 9
	var turns := 14
	var bone := BONES.find("head")
	for j in rings + 1:
		for i in turns:
			var up := PI * (float(j) / rings) * 0.80
			var a := TAU * i / turns
			var way := Vector3(sin(up) * sin(a), cos(up), sin(up) * cos(a))
			var far := 0.0
			for s in strands:
				var d := s - mid
				var c := d.normalized().dot(way)
				if c > 0.955:
					far = maxf(far, d.length() * c)
			made.append({"at": mid + way * maxf(far, 0.03), "normal": way, "colour": dye * lerpf(1.0, 0.55, float(j) / rings), "b0": bone, "b1": bone, "w": 1.0, "is": far > 0.0})
	for j in rings:
		for i in turns:
			var q := [j * turns + i, j * turns + (i + 1) % turns, (j + 1) * turns + (i + 1) % turns, (j + 1) * turns + i]
			if q.filter(func(v: int) -> bool: return made[v].is).size() < 3:
				continue
			idx.append_array(PackedInt32Array([q[0], q[1], q[2], q[0], q[2], q[3]]))
	# what hangs below the skull: a tail or a long plait
	var low := INF
	for s in strands:
		low = minf(low, s.y)
	if low < mid.y - 0.16:
		var n := made.size()
		var knots := 5
		for j in knots:
			var y := lerpf(mid.y - 0.07, low, float(j) / (knots - 1))
			var sum := Vector3.ZERO
			var count := 0
			for s in strands:
				if absf(s.y - y) < 0.03 and s.z < mid.z:
					sum += s
					count += 1
			var c := sum / maxi(count, 1)
			c.y = y
			for i in 6:
				var a := TAU * i / 6
				var r := lerpf(0.030, 0.008, float(j) / (knots - 1))
				var way := Vector3(sin(a), 0, cos(a))
				made.append({"at": c + way * r, "normal": way, "colour": dye * 0.8, "b0": bone if y > b._rest[b._id["neck02"]].y else BONES.find("spine01"), "b1": BONES.find("spine01"), "w": 0.7, "is": true})
		for j in knots - 1:
			for i in 6:
				var q := [n + j * 6 + i, n + j * 6 + (i + 1) % 6, n + (j + 1) * 6 + (i + 1) % 6, n + (j + 1) * 6 + i]
				idx.append_array(PackedInt32Array([q[0], q[1], q[2], q[0], q[2], q[3]]))
	_add(made, idx, 230)


## The coat below the belt: it hangs from the hips, and each half goes a part of the way with the leg below it.
func _skirt(b: KvBody, dye: Color) -> void:
	var made := []
	var idx := PackedInt32Array()
	var n := KvCoat.STRANDS
	var hip: Vector3 = (b._rest[b._id["upperleg01_L"]] + b._rest[b._id["upperleg01_R"]]) * 0.5
	var rows := 4
	for j in rows:
		var k := j * (KvCoat.POINTS - 1) / float(rows - 1)
		for i in n:
			var way: Vector3 = b.coat._way[i]
			var at: Vector3 = hip + way * (b.coat._ring[i] + 0.012 + KvCoat.FLARE * 0.75 * k / (KvCoat.POINTS - 1)) + Vector3(0, b.coat._belt - b.coat._drop * k, 0)
			var leg := BONES.find("upperleg01_L" if at.x * b._rest[b._id["upperleg01_L"]].x > 0.0 else "upperleg01_R")
			var with := 0.72 * float(j) / (rows - 1) * smoothstep(0.0, 0.035, absf(at.x))
			var mud := lerpf(1.0, 1.35, smoothstep(0.7, 1.0, float(j) / (rows - 1)))
			made.append({"at": at, "normal": (way + Vector3(0, 0.15, 0)).normalized(), "colour": dye * (0.72 + 0.22 * float(i % 2)) * mud, "b0": 0, "b1": leg, "w": 1.0 - with, "is": true})
	for j in rows - 1:
		for i in n:
			var o := (i + 1) % n
			var q := [j * n + i, j * n + o, (j + 1) * n + o, (j + 1) * n + i]
			idx.append_array(PackedInt32Array([q[0], q[1], q[2], q[0], q[2], q[3], q[0], q[2], q[1], q[0], q[3], q[2]]))
	_add(made, idx, 400)


## A thing somebody carries, as light as it gets.
func _thing(what: String, bone: int) -> void:
	var t: Dictionary = KvPasserLook.THINGS[what]
	var mesh: Mesh
	var most := 300
	if t.has("cut"):
		mesh = KvPasserThing.shape(what, false)
		most = 9999
	elif t.has("machine"):
		mesh = load(KvMachine.DIR + "shapes/%s_middle.res" % t.machine)
		most = 1100
	elif what in ["umbrella_shut", "lunch_tin", "crate_head"]:                       # too fine to be thinned: cut anew
		mesh = KvPasserThing.plain(what)
		most = 9999
	else:
		mesh = KvThings.shape(t.thing)
	for s in mesh.get_surface_count():
		if t.has("machine"):                                         # the cover hides the load; the wheels need the most
			for cloth in [true, false]:
				_cut(bone, mesh.surface_get_arrays(s), func(a: Array, v: int) -> bool: return (roundi(a[Mesh.ARRAY_TEX_UV2][v].x) == 7) == cloth, 400 if cloth else 1200)
			continue
		if mesh.surface_get_name(s) == "glass":
			continue
		_cut(bone, mesh.surface_get_arrays(s), Callable(), most)


func _cut(bone: int, a: Array, only: Callable, most: int) -> void:
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
	if only.is_valid():
		var some := PackedInt32Array()
		for i in range(0, idx.size(), 3):
			if only.call(a, idx[i]):
				some.append_array(idx.slice(i, i + 3))
		idx = some
	var made := []
	var same := {}
	var to := PackedInt32Array()
	for v in a[Mesh.ARRAY_VERTEX].size():
		var at: Vector3 = a[Mesh.ARRAY_VERTEX][v]
		var c: Color = a[Mesh.ARRAY_COLOR][v] if a[Mesh.ARRAY_COLOR] != null else Color.WHITE
		var n: Vector3 = a[Mesh.ARRAY_NORMAL][v]
		var key := [Vector3i((at * 5000.0).round()), Vector3i((n * 2.0).round()), Vector3i(Vector3(c.r, c.g, c.b) * 12.0)]
		if not same.has(key):
			same[key] = made.size()
			made.append({"at": at, "normal": n, "colour": c.srgb_to_linear(), "b0": bone, "b1": bone, "w": 1.0, "is": true})
		to.append(same[key])
	var out := PackedInt32Array()
	for i in idx:
		out.append(to[i])
	_add(made, out, most)


# ---------------------------------------------------------------- the pictures

func _picture(path: String) -> Image:
	var i := (load(path) as Texture2D).get_image()
	if i.is_compressed():
		i.decompress()
	i.convert(Image.FORMAT_RGB8)
	i.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return i


func _at(i: Image, uv: Vector2) -> Color:
	return i.get_pixel(int(fposmod(uv.x, 1.0) * 255.0), int(fposmod(uv.y, 1.0) * 255.0)).srgb_to_linear()


func _save(poses: Image, strides: Array, rows_ := ROWS, name_ := "passers") -> void:
	var tall := ceili(_verts.size() / float(WIDE))
	var at := Image.create(WIDE, tall, false, Image.FORMAT_RGBAH)
	var look := Image.create(WIDE, tall * 2, false, Image.FORMAT_RGBA8)       # above: colour and weight, below: normal
	for i in _verts.size():
		var v: Dictionary = _verts[i]
		var p := Vector2i(i % WIDE, i / WIDE)
		at.set_pixelv(p, Color(v.at.x, v.at.y, v.at.z, v.b0 + 32 * v.b1))
		var c: Color = v.colour
		look.set_pixelv(p, Color(sqrt(clampf(c.r, 0, 1)), sqrt(clampf(c.g, 0, 1)), sqrt(clampf(c.b, 0, 1)), v.w))
		var n: Vector3 = v.normal * 0.5 + Vector3.ONE * 0.5
		look.set_pixelv(p + Vector2i(0, tall), Color(n.x, n.y, n.z, 1))
	var rows := ceili(_index.size() / float(WIDE))
	var order := Image.create(WIDE, rows, false, Image.FORMAT_RG8)
	for k in _table.size():
		for i in range(_table[k][0], _table[k][0] + _table[k][1]):
			var n: int = _index[i] - _table[k][2]
			order.set_pixel(i % WIDE, i / WIDE, Color8(n % 256, n / 256, 0))
	for q: Array in [["poses", poses], ["corners", at], ["looks", look], ["order", order]]:
		var path: String = out_dir + q[0] + ".res"
		ResourceSaver.save(ImageTexture.create_from_image(q[1]), path, ResourceSaver.FLAG_COMPRESS)
		print("SAVED %s %s %d KB" % [q[0], str(q[1].get_size()), FileAccess.get_file_as_bytes(path).size() / 1024])
	var told := {"strides": strides, "table": _table, "bones": BONES.size(), "rows": rows_, "steps": STEPS}
	FileAccess.open(out_dir + name_ + ".json", FileAccess.WRITE).store_string(JSON.stringify(told))
