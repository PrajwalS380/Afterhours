class_name KvWaterMap
extends Resource
## The numbers of KvGroundWater.picture(), packed without loss. Not a picture file, because an import may change colours, and
## here every colour is a number.

@export var packed: PackedByteArray


func image() -> Image:
	var i := Image.new()
	i.load_webp_from_buffer(packed)
	i.convert(Image.FORMAT_RGBA8)
	return i
