class_name KvStreetLight
extends Resource
## The light of a street's big faces (K-62): red the sky's, green the sun's after its bounces, blue the lamps'. Three pictures in one,
## so it is kept exactly, packed without loss, and not for the graphics chip: that keeps few colours for each 4 x 4 points and
## drew stripes and blotches on the walls. The shader reads it at full size only, so there are no smaller copies.
##   KvStreetLight.of("res://…/light.res") -> Texture2D

@export var packed := PackedByteArray()


## webp: the bytes of a .webp that keeps every point (lossless), as bake.py writes it
static func make(webp: PackedByteArray) -> KvStreetLight:
	var l := KvStreetLight.new()
	l.packed = webp
	return l


static func of(path: String) -> ImageTexture:
	return (load(path) as KvStreetLight).texture()


func texture() -> ImageTexture:
	var i := Image.new()
	i.load_webp_from_buffer(packed)
	return ImageTexture.create_from_image(i)
