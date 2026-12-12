class_name TargetDummy
extends Node3D
## Practice target for the Training Range (SP-002): a person-sized figure with head, torso and
## limb hit zones (CBT-004). Shows damage numbers, "falls" at 0 HP and stands up again.
## Optional side-to-side movement for moving-target practice.

signal hit_taken(damage: float, zone: String, killed: bool)

const MAX_HEALTH := 100.0
const RESET_AFTER := 2.5

@export var move_distance := 0.0     ## m left/right; 0 = static
@export var move_speed := 2.0        ## m/s

var health := MAX_HEALTH
var _down_timer := 0.0
var _base: Vector3
var _phase := 0.0
var _figure: Node3D
var _label: Label3D
var _label_timer := 0.0
var _mat_body: StandardMaterial3D
var _mat_head: StandardMaterial3D


func _ready() -> void:
	_base = position
	_mat_body = _mat(Color("c9b48a"))
	_mat_head = _mat(Color("e07a5f"))
	_figure = Node3D.new()
	add_child(_figure)
	# zone, size, position (feet at origin)
	_part("head", Vector3(0.24, 0.26, 0.24), Vector3(0, 1.66, 0), _mat_head)
	_part("torso", Vector3(0.46, 0.62, 0.26), Vector3(0, 1.22, 0), _mat_body)
	_part("limb", Vector3(0.16, 0.85, 0.18), Vector3(-0.12, 0.45, 0), _mat_body)
	_part("limb", Vector3(0.16, 0.85, 0.18), Vector3(0.12, 0.45, 0), _mat_body)
	_part("limb", Vector3(0.13, 0.6, 0.15), Vector3(-0.32, 1.2, 0), _mat_body)
	_part("limb", Vector3(0.13, 0.6, 0.15), Vector3(0.32, 1.2, 0), _mat_body)
	if Greybox.use_realism():   # a range mannequin part by part over the same hit boxes (D-1268)
		for hb in _figure.get_children():
			for ch in hb.get_children():
				if ch is MeshInstance3D:
					(ch as MeshInstance3D).visible = false
		var k := PartKit.new()
		if not PartKit.cached("range_dummy"):
			RangeDummy.build(k)
		k.commit(_figure, "Mannequin", 160.0, "range_dummy")
	_label = Label3D.new()
	_label.position = Vector3(0, 2.1, 0)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 72
	_label.pixel_size = 0.008
	_label.no_depth_test = true
	add_child(_label)


func take_hit(damage: float, zone: String, _from: Node) -> bool:
	if _down_timer > 0.0:
		return false
	health -= damage
	var killed := health <= 0.0
	_label.text = "%d%s" % [roundi(damage), " ✦" if zone == "head" else ""]
	_label.modulate = Color("ff3d7f") if zone == "head" else Color.WHITE
	_label_timer = 0.8
	if killed:
		health = 0.0
		_down_timer = RESET_AFTER
		_figure.rotation_degrees.x = -80.0   # knocked over
	hit_taken.emit(damage, zone, killed)
	return killed


func _physics_process(delta: float) -> void:
	if move_distance > 0.0 and _down_timer <= 0.0:
		_phase += delta * move_speed / move_distance
		position = _base + Vector3(sin(_phase) * move_distance, 0, 0)
	if _down_timer > 0.0:
		_down_timer -= delta
		if _down_timer <= 0.0:
			health = MAX_HEALTH
			_figure.rotation_degrees.x = 0.0


func _process(delta: float) -> void:
	if _label_timer > 0.0:
		_label_timer -= delta
		if _label_timer <= 0.0:
			_label.text = ""


func _part(zone: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	var hb := Hitbox.new()
	hb.zone = zone
	hb.target = self
	hb.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	hb.add_child(cs)
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mesh.mesh = bm
	mesh.material_override = mat
	hb.add_child(mesh)
	_figure.add_child(hb)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m
