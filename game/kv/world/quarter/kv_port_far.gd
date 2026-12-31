class_name KvPortFar
extends Node3D
## The whole port as somebody sees it from the hills of the big island (chapter 70): two meshes, two draws. The real one with
## its hundreds of pieces isn't drawn then. Baked by tests/tools/kv_port_far_bake.tscn; bake again when the port changes.
##   var f := KvPortFar.new(); f.setup([nodes that are drawn near]); add_child(f); f.see(eye)

const DIR := "res://game/kv/world/quarter/far/"
const BOX := AABB(Vector3(-2, 0, 18), Vector3(110, 20, 211))
const FROM := 60.0                       ## m from the port
const BACK := 55.0                       ## and here the real one comes again

var far := false
var _near: Array[Node] = []
var _hid := []                           ## [GeometryInstance3D, its layers]


func setup(near: Array[Node]) -> void:
	name = "PortFar"
	_near = near
	for what: String in ["things", "sheet"]:
		var m := MeshInstance3D.new()
		m.name = what
		m.mesh = load(DIR + what + ".res")
		m.material_override = KvThings.material() if what == "things" else KvHouseSheet.material()
		if what == "things":
			m.set_instance_shader_parameter("wet", 0.8)
			KvThings.outside(m, 0.6)
		else:
			m.set_instance_shader_parameter("under", Color(0.62, 0.58, 0.50, 0.25))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	visible = false
	shine(1.0)


func also(n: Node) -> void:
	_near.append(n)
	if far:                                  # begin again with it
		see(BOX.get_center())


func shine(power: float) -> void:
	for m: MeshInstance3D in get_children():
		m.set_instance_shader_parameter("room_light", Color(KvQuarterLook.BULB, KvQuarterLook.GLOW * power))


static func away(eye: Vector3) -> float:
	return eye.distance_to(eye.clamp(BOX.position, BOX.end))


func see(eye: Vector3) -> void:
	var now := away(eye) > (BACK if far else FROM)
	if now == far:
		return
	far = now
	visible = far
	if far:
		for n in _near:
			if is_instance_valid(n):
				for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
					if g.layers != 0 and BOX.grow(20.0).has_point(g.global_transform * g.get_aabb().get_center()):
						_hid.append([g, g.layers])
						g.layers = 0
	else:
		for h: Array in _hid:
			if is_instance_valid(h[0]):
				h[0].layers = h[1]
		_hid.clear()
