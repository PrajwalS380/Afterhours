class_name RainCover
extends RefCounted
## Where it can't rain (realism pass, D-1237). A map builds a top-down picture of its roofs once (each pixel holds the
## height of the roof over it, 0.5 m pixels) and shares it with every shader through two global shader values
## (project.godot [shader_globals]): rain streaks below a roof are not drawn, and the wet-ground shader stays dry
## under roofs and on anything facing down (ceilings). Clear it when the map goes, so other scenes stay open sky.

const PX := 0.5                ## metres per pixel
const MAX_H := 64.0            ## heights stored as h / MAX_H in one byte

static var _img: Image


## `roofs`: [{c: Vector3 centre, w: x size, d: z size, top: roof height in metres}].
static func build(roofs: Array) -> void:
	if roofs.is_empty():
		clear()
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for r: Dictionary in roofs:
		var c: Vector3 = r.c
		lo = lo.min(Vector2(c.x - r.w * 0.5, c.z - r.d * 0.5))
		hi = hi.max(Vector2(c.x + r.w * 0.5, c.z + r.d * 0.5))
	lo = (lo - Vector2.ONE * 2.0).floor()
	hi = (hi + Vector2.ONE * 2.0).ceil()
	var size := Vector2i(int((hi.x - lo.x) / PX), int((hi.y - lo.y) / PX))
	var img := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for r: Dictionary in roofs:
		var c: Vector3 = r.c
		var x0 := int(round((c.x - r.w * 0.5 - lo.x) / PX))
		var z0 := int(round((c.z - r.d * 0.5 - lo.y) / PX))
		var x1 := int(round((c.x + r.w * 0.5 - lo.x) / PX))
		var z1 := int(round((c.z + r.d * 0.5 - lo.y) / PX))
		var v := clampf(float(r.top) / MAX_H, 0.0, 1.0)
		for z in range(maxi(z0, 0), mini(z1, size.y)):
			for x in range(maxi(x0, 0), mini(x1, size.x)):
				if img.get_pixel(x, z).r < v:
					img.set_pixel(x, z, Color(v, 0, 0))
	_img = img
	_share(ImageTexture.create_from_image(img), Vector4(lo.x, lo.y, 1.0 / (size.x * PX), 1.0 / (size.y * PX)))


## Roof height over `pos` (metres), or -1000 in the open. Same rule as the shaders.
static func top_at(pos: Vector3) -> float:
	if _img == null:
		return -1000.0
	var rect: Vector4 = _rect
	var px := Vector2i(int(floor((pos.x - rect.x) * rect.z * _img.get_width())), int(floor((pos.z - rect.y) * rect.w * _img.get_height())))
	if px.x < 0 or px.y < 0 or px.x >= _img.get_width() or px.y >= _img.get_height():
		return -1000.0
	var h := _img.get_pixel(px.x, px.y).r * MAX_H
	return h if h > 0.01 else -1000.0


## True when `pos` is under a roof (more than 0.2 m below it).
static func covered(pos: Vector3) -> bool:
	return pos.y < top_at(pos) - 0.2


static func clear() -> void:
	_img = null
	_share(null, Vector4.ZERO)


static var _rect := Vector4.ZERO


static func _share(tex: Texture2D, rect: Vector4) -> void:
	_rect = rect
	RenderingServer.global_shader_parameter_set("rain_cover", tex)
	RenderingServer.global_shader_parameter_set("rain_cover_rect", rect)
