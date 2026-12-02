class_name Courier
extends Node3D
## Unarmed cash courier walking the inner roads (LC-004). Knocked down → drops a Cash bundle.
## Uses the same hit zones and damage rules as players and targets.

signal dropped_cash(at: Vector3)

var route: Array[Vector3] = []
var speed := 3.0
var cash := 1500
var health := 100.0
var _next := 1
var _figure: Node3D


func _ready() -> void:
	_figure = Node3D.new()
	add_child(_figure)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffcc33")
	mat.emission_enabled = true
	mat.emission = Color("ffcc33")
	mat.emission_energy_multiplier = 0.4
	for part in [["head", Vector3(0.24, 0.26, 0.24), Vector3(0, 1.66, 0)], ["torso", Vector3(0.46, 0.62, 0.3), Vector3(0, 1.22, 0)],
			["limb", Vector3(0.36, 0.86, 0.2), Vector3(0, 0.45, 0)]]:
		var hb := Hitbox.new()
		hb.zone = part[0]
		hb.target = self
		hb.position = part[2]
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		cs.shape = box
		hb.add_child(cs)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = part[1]
		mi.mesh = bm
		mi.material_override = mat
		hb.add_child(mi)
		_figure.add_child(hb)
	var label := Label3D.new()
	label.text = UiKit.t("$ COURIER")
	label.position.y = 2.1
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.006
	label.modulate = Color("ffcc33")
	add_child(label)


func _physics_process(delta: float) -> void:
	if route.size() < 2:
		return
	var goal := route[_next]
	var to := goal - global_position
	to.y = 0.0
	if to.length() < 0.5:
		_next = (_next + 1) % route.size()
		return
	global_position += to.normalized() * minf(speed * delta, to.length())
	rotation.y = atan2(-to.x, -to.z)


func take_hit(damage: float, _zone: String, _from: Node) -> bool:
	if health <= 0.0:
		return false
	health -= damage
	if health <= 0.0:
		dropped_cash.emit(global_position)
		queue_free()
		return true
	return false
