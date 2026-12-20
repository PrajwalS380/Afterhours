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
var realistic := false                ## realistic screens: the Dabba van in armour over the hit boxes (D-1443)
var _next := 1
var _lap := 0
var _beacon: OmniLight3D
var _t := 0.0
var _plain: Array[Node3D] = []        ## the box look, hidden under the realistic van
const LOOK_SCALE := Vector3(1.22, 1.27, 1.24)   ## the Dabba van (1.72 × 1.9 × 4.37 m) stretched to the 2.1 × 2.4 × 5.4 box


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
	_plain.append(mi)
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
			_plain.append(w)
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
		if realistic:
			name_plate.position = Vector3(side * (0.74 * LOOK_SCALE.x + 0.04), 1.45 * LOOK_SCALE.y, 1.0)
			name_plate.pixel_size = 0.0045
			name_plate.double_sided = false   # not seen mirrored through the cab glass
	var beacon_y := 2.9
	if realistic and DisplayServer.get_name() != "headless":
		for n in _plain:
			n.visible = false
		var d := (load("res://game/data/vehicles/dabba.tres") as VehicleData).duplicate() as VehicleData
		d.paint = Color(0.1, 0.12, 0.16)
		var look := VehicleLook.build(d)
		look.scale = LOOK_SCALE
		add_child(look)
		for beam in look._beams:
			beam.visible = false
		var k := PartKit.new()
		k.custom_mats["amber"] = NightKit.glow_mat(Color(1.0, 0.55, 0.1), 3.0)
		if not PartKit.cached("courier_armour"):
			armour(k)
		k.commit(self, "Armour", 80.0, "courier_armour")
		beacon_y = 1.9 * LOOK_SCALE.y + 0.45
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
	_beacon.position = Vector3(0, beacon_y, -0.6)
	add_child(_beacon)


## The cash van's armour over the stretched van (D-1443; van space, nose to −z, a fictional company): riveted
## skirt plates and a gold reflective band down both sides, the cargo windows plated over with two gun-port flaps a
## side, a heavy bull bar, rear doors with a centre seam, three strap hinges a side and a lock box, an amber
## beacon on a roof plinth with two aerials, and amber side markers.
static func armour(k: PartKit) -> void:
	var sx := LOOK_SCALE.x
	var sy := LOOK_SCALE.y
	var sz := LOOK_SCALE.z
	var half := 0.86 * sx + 0.006
	var steel := Color(0.12, 0.13, 0.14)
	var gold := Color(0.62, 0.48, 0.16)
	for side: float in [-1.0, 1.0]:
		var x := side * half
		k.box("metal_dark", steel, Vector3(x, 0.42 * sy, 0.1), Vector3(0.012, 0.26 * sy, 3.5 * sz))       # skirt plate
		for i in 24:
			k.cyl("metal_bright", Color(0.5, 0.5, 0.48), Vector3(x, 0.52 * sy, -1.6 * sz + i * 0.15 * sz),
				Vector3(x + side * 0.008, 0.52 * sy, -1.6 * sz + i * 0.15 * sz), 0.007, -1.0, 6)
		k.box("paint", gold, Vector3(x + side * 0.002, 0.82 * sy, 0.1), Vector3(0.006, 0.05, 3.6 * sz))
		# the cargo windows plated over (the cab keeps its glass): a plate on the cabin side, riveted round its
		# edge, with two gun-port flaps and the amber markers along its top
		var px := side * (0.74 * sx + 0.01)
		var pz0 := -0.25 * sz
		var pz1 := 2.06 * sz
		var py := 1.5 * sy
		k.box("metal_dark", steel.lightened(0.04), Vector3(px, py, (pz0 + pz1) * 0.5), Vector3(0.014, 0.7 * sy, pz1 - pz0))
		for i in 18:
			var z := pz0 + 0.06 + i * (pz1 - pz0 - 0.12) / 17.0
			for y: float in [py - 0.32 * sy, py + 0.32 * sy]:
				k.cyl("metal_bright", Color(0.5, 0.5, 0.48), Vector3(px, y, z), Vector3(px + side * 0.01, y, z), 0.007, -1.0, 6)
		for z: float in [0.1, 1.9]:   # gun-port flaps
			var c := Vector3(px + side * 0.01, py - 0.12, z * sz)
			k.box("metal_dark", steel.darkened(0.3), c, Vector3(0.014, 0.14, 0.22))
			k.cyl("metal", steel, c + Vector3(0, 0.08, -0.11), c + Vector3(0, 0.08, 0.11), 0.012, -1.0, 8)
		for z: float in [-0.1, 0.9, 1.9]:   # amber side markers
			k.box("amber", Color.WHITE, Vector3(px + side * 0.01, py + 0.24 * sy, z * sz), Vector3(0.012, 0.05, 0.12))
	var nose := -2.18 * sz
	# bull bar
	for x: float in [-0.55, 0.55]:
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(x * sx, 0.25, nose - 0.1), Vector3(x * sx, 0.95, nose - 0.1), 0.045, -1.0, 10)
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(x * sx, 0.45, nose - 0.1), Vector3(x * sx, 0.45, nose + 0.12), 0.035, -1.0, 8)
	for y: float in [0.3, 0.62, 0.95]:
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(-0.68 * sx, y, nose - 0.1), Vector3(0.68 * sx, y, nose - 0.1), 0.04, -1.0, 10)
	# rear doors
	var rear := 2.165 * sz + 0.006
	k.box("metal_dark", Color(0.02, 0.02, 0.02), Vector3(0, 1.0 * sy, rear), Vector3(0.012, 1.5 * sy, 0.006))
	for side: float in [-1.0, 1.0]:
		for y: float in [0.5, 1.0, 1.5]:
			k.box("metal", steel.lightened(0.1), Vector3(side * 0.62 * sx, y * sy, rear + 0.006), Vector3(0.3, 0.06, 0.014))
			k.cyl("metal", steel, Vector3(side * 0.8 * sx, y * sy - 0.05, rear + 0.012), Vector3(side * 0.8 * sx, y * sy + 0.05, rear + 0.012), 0.016, -1.0, 8)
	k.box("metal_dark", steel.darkened(0.3), Vector3(0.12, 1.0 * sy, rear + 0.03), Vector3(0.12, 0.2, 0.06))   # lock box
	k.cyl("metal_bright", Color(0.6, 0.6, 0.58), Vector3(0.12, 1.0 * sy, rear + 0.06), Vector3(0.12, 1.0 * sy, rear + 0.07), 0.018, -1.0, 10)
	# roof: plinth, beacon, aerials
	var roof := 1.9 * sy
	k.box("metal_dark", steel, Vector3(0, roof + 0.05, -0.6), Vector3(0.5, 0.1, 0.5))
	k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(0, roof + 0.1, -0.6), Vector3(0, roof + 0.16, -0.6), 0.16, -1.0, 16)
	k.blob("amber", Color.WHITE, Vector3(0, roof + 0.26, -0.6), Vector3(0.13, 0.12, 0.13), Basis.IDENTITY, 1.0)
	for x: float in [-0.55, 0.55]:
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(x * sx, roof, 0.9), Vector3(x * sx, roof + 0.03, 0.9), 0.03, -1.0, 8)
		k.cyl("metal_dark", Color(0.05, 0.05, 0.05), Vector3(x * sx, roof + 0.03, 0.9), Vector3(x * sx, roof + 0.7, 0.95), 0.004, -1.0, 4)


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
