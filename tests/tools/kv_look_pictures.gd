extends Node
## Pictures of the guns in the looks that the wrecks bring (chapter 69), on nothing: the great ones 640 wide, the others 288.
##   xvfb-run -a godot --path . res://tests/tools/kv_look_pictures.tscn -- [--only cloudburst,/kite] [--sheet FILE]
## Writes game/ui/home/wreck/<gun>_<look>.webp.
##   … -- --pieces 1    the sculpted clothes of the Gold Chest for the trunk: game/ui/home/things/<piece>.webp

const OUT := "res://game/ui/home/wreck/"
const UPRIGHT := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))        ## a gun lies with its barrel to +y and its up to +z: what hangs on it must hang down

var _v := SubViewport.new()
var _c := Camera3D.new()


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	Graphics.force_tier(2)
	Graphics.set_process(false)
	KvSurfaces.unpack = true
	_v.size = Vector2i(1280, 640)
	_v.transparent_bg = true
	_v.own_world_3d = true
	_v.msaa_3d = Viewport.MSAA_8X
	_v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_v)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.70, 0.85)
	e.ambient_light_energy = 1.1
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.sky = Sky.new()
	var p := PanoramaSkyMaterial.new()
	p.panorama = load("res://game/ui/home/cove/storm_env.webp")
	e.sky.sky_material = p
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = e
	_v.add_child(we)
	for q: Array in [[Vector3(-0.5, 0.8, 0.7), Color(1.0, 0.88, 0.74), 4.4], [Vector3(0.8, 0.3, 0.5), Color(0.62, 0.76, 1.0), 2.2], [Vector3(0.2, 0.6, -1.0), Color(1.0, 0.7, 0.45), 2.6]]:
		var l := DirectionalLight3D.new()
		l.light_color = q[1]
		l.light_energy = q[2]
		_v.add_child(l)
		l.look_at_from_position(UPRIGHT * q[0], Vector3.ZERO)
	_c.projection = Camera3D.PROJECTION_ORTHOGONAL
	_c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_v.add_child(_c)
	_c.current = true
	var sheet := Image.create(1280, 1600, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.10, 0.12, 0.15))
	var n := 0
	if a.has("pieces"):
		for k: String in KvSet.singles():
			if a.has("only") and k != a.only:
				continue
			var i := await _piece(k)
			i.save_webp("res://game/ui/home/things/" + k + ".webp", true, 0.92)
			sheet.blend_rect(i, Rect2i(Vector2i.ZERO, i.get_size()), Vector2i(n * 256, 0))
			n += 1
	for w: Dictionary in KvWreck.told().wrecks:
		for it: String in [w.top] + w.with:
			if a.has("pieces") or a.has("only") and not Array(str(a.only).split(",")).any(func(o: String) -> bool: return it.contains(o)):
				continue
			var i := await _shoot(it, it == w.top)
			i.save_webp(OUT + it.replace("/", "_") + ".webp", true, 0.90)
			if i.get_width() > 320:
				i.resize(320, 320 * i.get_height() / i.get_width(), Image.INTERPOLATE_LANCZOS)
			sheet.blend_rect(i, Rect2i(Vector2i.ZERO, i.get_size()), Vector2i(n % 4 * 320, n / 4 * 160))
			n += 1
	if a.has("sheet"):
		sheet.save_png(a.sheet)
	print("PICTURES %d" % n)
	OS.kill(OS.get_process_id())


## A set on nobody but the first of the players, from the front, as tall as the picture.
func _worn(it: String) -> Image:
	var b := KvBody.new()
	b.who = "p_tara"
	_v.add_child(b)
	b.set_when = "always"
	b.looks = {"set": it.get_slice("/", 1)}
	b.wear([])
	b.place(Vector3.ZERO, 0.42)
	_v.size = Vector2i(720, 1280)
	for i in 90:
		b.move(1.0 / 30.0, Vector3.ZERO, 0.42, Vector3.ZERO)
		await get_tree().process_frame
	_c.size = 2.15
	_c.look_at_from_position(Vector3(0, 1.05, 4.0), Vector3(0, 0.97, 0))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i := _v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	b.queue_free()
	_v.size = Vector2i(1280, 640)
	i = i.get_region(i.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, i.get_size())))
	i.resize(300, 300 * i.get_height() / i.get_width(), Image.INTERPOLATE_LANCZOS)
	return i


## A piece of clothing that hangs on nobody.
func _piece(k: String) -> Image:
	var b := KvBody.new()
	b.who = "p_dev"
	_v.add_child(b)
	b.set_when = "always"
	b.looks = {"set": k}
	b.wear([])
	var slot: String = KvSet.of(k).slot
	b.place(Vector3.ZERO, {"back": PI + 0.5}.get(slot, 0.42))
	_v.size = Vector2i(1024, 1024)
	for i in 60:
		b.move(1.0 / 30.0, Vector3.ZERO, b.rotation.y, Vector3.ZERO)
		await get_tree().process_frame
	for p: String in b._parts:
		if p != "cloth" or slot != "body":
			b._parts[p].layers = 0
	if slot == "body":                       # no trousers under it
		var m := b.mesh_of("cloth").surface_get_arrays(0)
		var left := PackedInt32Array()
		for q in range(0, m[Mesh.ARRAY_INDEX].size(), 3):
			if m[Mesh.ARRAY_VERTEX][m[Mesh.ARRAY_INDEX][q]].y > b.bone_rest("upperleg01_L").y:
				left.append_array(m[Mesh.ARRAY_INDEX].slice(q, q + 3))
		m[Mesh.ARRAY_INDEX] = left
		var cut := ArrayMesh.new()
		var as_was: int = b.mesh_of("cloth").surface_get_format(0) & ~(Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		cut.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m, [], {}, as_was)
		b.part("cloth").mesh = cut
	_c.size = 2.1
	_c.look_at_from_position(Vector3(0, 1.15, 4.0), Vector3(0, 0.95, 0))
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i := _v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	var used := i.get_used_rect()
	var mid := used.get_center()
	_c.size *= (maxi(used.size.x, used.size.y) + 24) / 1024.0           # once more, as large as it goes
	var right := (mid.x - 512) * 2.1 / 1024.0
	var up := (512 - mid.y) * 2.1 / 1024.0
	_c.position += _c.basis.x * right + _c.basis.y * up
	for q in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	i = _v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	b.queue_free()
	i.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return i


func _shoot(it: String, big: bool) -> Image:
	if KvSet.is_set(it):
		return await _worn(it)
	var gun := KvGunShape.held(it.get_slice("/", 0))
	var look := it.get_slice("/", 1)
	KvGunLook.dress(gun, "%s|%s|0" % [look, ",".join(KvLiving.POWERS)] if KvWakings.is_living(it) else look)
	_v.add_child(gun)
	gun.basis = UPRIGHT
	if KvGunLook.grade(look) == 4:
		KvGunLook.deed(gun, 1.0)               # as it looks after a great night
	gun.by_itself = false
	gun.set_level("near")
	var m: KvMachine = gun.shape
	for i in 40:              # what lives in it needs a moment
		await get_tree().process_frame
	var b: AABB = gun.global_transform * (m.transform * (m.skeleton.transform * m.look.mesh.get_aabb()))
	var mid := b.get_center()
	_c.size = maxf(b.size.z * 0.62, b.size.y * 1.3) * (1.9 if big else 1.0)
	_c.look_at_from_position(mid + UPRIGHT * Vector3(3.0, 0.45, 0.30), mid, UPRIGHT * Vector3(0, 0.25, 1.0).normalized())      # the barrel is +y, up is +z
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var i := _v.get_texture().get_image()
	i.convert(Image.FORMAT_RGBA8)
	gun.queue_free()
	await get_tree().process_frame
	var used := i.get_used_rect().grow(6).intersection(Rect2i(Vector2i.ZERO, i.get_size()))
	i = i.get_region(used)
	var wide := 640 if big else 288
	i.resize(wide, wide * i.get_height() / i.get_width(), Image.INTERPOLATE_LANCZOS)
	return i
