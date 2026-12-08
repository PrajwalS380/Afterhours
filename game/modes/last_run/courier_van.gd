class_name CourierVan
extends AnimatableBody3D
## The Syndicate courier van (DR-051 AC7, D-1086): a boxy armoured van that loops the block on a fixed route, then
## breaks for the city exit. Shooting it hard enough stops it (engine at the front takes more); then its escorts jump
## out and the cash is there for the taking. It slows for corners and never leaves its lanes. Night look: headlights,
## red tail lights, an amber roof beacon.

signal stopped(at: Vector3)
signal escaped

var route: Array = []                 ## loop points
var laps := LastRunConfig.VAN_LAPS
var exit_point := LastRunConfig.VAN_EXIT
var health := LastRunConfig.VAN_HEALTH
var moving := false
var state := "waiting"                ## waiting | driving | leaving | stopped | escaped
var speed := 0.0
var with_lights := true
var _next := 1
var _lap := 0
var _beacon: OmniLight3D
var _t := 0.0


func _ready() -> void:
	sync_to_physics = false
	collision_layer = 1
	var body := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 2.4, 5.4)
	body.shape = box
	body.position.y = 1.2
	add_child(body)
	_parts()


func _mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.45
	m.metallic = 0.35
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, zone := "") -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if zone != "":
		var hb := Hitbox.new()
		hb.zone = zone
		hb.target = self
		hb.position = pos
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		hb.add_child(cs)
		add_child(hb)


func _parts() -> void:
	var paint := _mat(Color(0.2, 0.22, 0.26))
	paint.clearcoat_enabled = true          # wet-night sheen: street lights slide over the panels
	paint.clearcoat = 0.8
	_box(Vector3(2.1, 2.0, 3.6), Vector3(0, 1.45, 0.7), paint, "torso")            # cargo box (rear = +Z)
	_box(Vector3(2.0, 1.5, 1.6), Vector3(0, 1.2, -1.85), paint, "head")             # cab with the engine: hits hurt more
	_box(Vector3(1.8, 0.6, 0.08), Vector3(0, 1.65, -2.66), _mat(Color(0.12, 0.2, 0.28), 0.2))   # windscreen
	for x in [-1.0, 1.0]:
		for z in [-1.7, 1.6]:
			var w := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.42
			cyl.bottom_radius = 0.42
			cyl.height = 0.3
			w.mesh = cyl
			w.material_override = _mat(Color(0.03, 0.03, 0.03))
			w.rotation.z = PI / 2
			w.position = Vector3(x * 1.05, 0.42, z)
			add_child(w)
	for x in [-0.75, 0.75]:
		_box(Vector3(0.35, 0.18, 0.05), Vector3(x, 0.95, -2.66), _mat(Color(1.0, 0.95, 0.8), 4.0))   # headlights
		_box(Vector3(0.25, 0.3, 0.05), Vector3(x * 1.2, 1.0, 2.52), _mat(Color(1.0, 0.1, 0.05), 3.0))   # tail lights
	_box(Vector3(0.4, 0.2, 0.4), Vector3(0, 2.55, -0.6), _mat(Color(1.0, 0.6, 0.1), 3.0))            # beacon
	for x in [-1.06, 1.06]:
		_box(Vector3(0.04, 0.12, 3.4), Vector3(x, 1.05, 0.7), _mat(Color(0.85, 0.7, 0.35), 0.6))         # reflective stripe
		for z in [-1.0, 0.7, 2.3]:
			_box(Vector3(0.05, 0.1, 0.16), Vector3(x, 2.35, z), _mat(Color(1.0, 0.55, 0.1), 4.0))       # side markers
	_box(Vector3(2.15, 0.25, 0.1), Vector3(0, 0.35, -2.7), _mat(Color(0.05, 0.05, 0.05)))               # bull bar
	for side in [-1.0, 1.0]:   # the name on both sides, each readable from its own side
		var name_plate := Label3D.new()
		name_plate.text = UiKit.t("SYNDICATE COURIER")
		name_plate.font_size = 64
		name_plate.pixel_size = 0.008
		name_plate.position = Vector3(side * 1.08, 1.6, 0.7)
		name_plate.rotation.y = side * PI / 2
		name_plate.modulate = Color(1.0, 0.75, 0.3)
		add_child(name_plate)
	if not with_lights:
		return
	for x in [-0.75, 0.75]:
		var head := SpotLight3D.new()
		head.light_color = Color(1.0, 0.93, 0.8)
		head.light_energy = 6.0
		head.spot_range = 28.0
		head.spot_angle = 28.0
		head.position = Vector3(x, 0.95, -2.75)
		add_child(head)
	_beacon = OmniLight3D.new()
	_beacon.light_color = Color(1.0, 0.6, 0.1)
	_beacon.omni_range = 9.0
	_beacon.light_energy = 1.5
	_beacon.position = Vector3(0, 2.9, -0.6)
	add_child(_beacon)


func depart() -> void:
	if state == "waiting":
		state = "driving"


## Where it drives to now.
func goal() -> Vector3:
	return exit_point if state == "leaving" else route[_next]


func _physics_process(delta: float) -> void:
	_t += delta
	if _beacon:
		_beacon.light_energy = 0.4 + 1.6 * absf(sin(_t * 5.0)) if state in ["driving", "leaving"] else 0.0
	if state != "driving" and state != "leaving":
		return
	drive(delta)


## One step along the route (also called by tests).
func drive(delta: float) -> void:
	var to := goal() - global_position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.6:
		if state == "leaving":
			state = "escaped"
			escaped.emit()
			return
		_next = (_next + 1) % route.size()
		if _next == 1:
			_lap += 1
			if _lap >= laps:
				state = "leaving"
		return
	var want := LastRunConfig.VAN_CORNER_SPEED if dist < 8.0 and state != "leaving" else LastRunConfig.VAN_SPEED
	speed = move_toward(speed, want, 6.0 * delta)
	var dir := to / dist
	global_position += dir * minf(speed * delta, dist)
	var yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, 6.0 * delta))


func take_hit(damage: float, zone: String, _from: Node) -> bool:
	if state == "stopped" or state == "escaped":
		return false
	health -= damage * (1.5 if zone == "head" else 1.0)
	if health <= 0.0:
		state = "stopped"
		speed = 0.0
		stopped.emit(global_position)
		return true
	return false
