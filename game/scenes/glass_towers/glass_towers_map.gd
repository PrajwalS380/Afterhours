class_name GlassTowersMap
extends NavigationRegion3D
## The Glass Towers bank block for the "Job" match (DR-016, Stage A greybox, D-1050). Built from code and baked into a
## navigation mesh like the Harbour. North = -Z.
##
##          rival lane (north)                    ← rivals arrive here at the escape (AC7)
##   roof line ▲            jetty + boat ▲          ← the two escapes (Stage A: no cars)
##        ─────── back alley ──────────────
##        ┌── fire exit ───────────────┐
##        │   VAULT  (drill, bags)     │
##        │ ═══ vault wall, door ═════ │
##        │   lobby: counters, pillars │  guards start inside
##        └────── front door ──────────┘  door panel beside it
##            Bank Street (crew start, police arrive)
## The front door and the vault door are StaticBody3D blocks the rules open (`open_door`).

const HALF_X := 70.0
const HALF_Z := 110.0
const BANK_X := 24.0                  ## half width of the bank
const BANK_FRONT := 20.0              ## z of the front wall
const BANK_BACK := -30.0              ## z of the back wall
const VAULT_WALL := -12.0             ## z of the wall between lobby and vault
const WALL_H := 7.0
const DOOR_W := 5.0

var zones := {
	"start": Vector3(0, 0, 80),
	"entry": Vector3(0, 0, BANK_FRONT + 2.0),
	"door": Vector3(0, 0, BANK_FRONT + 1.0),
	"panel": Vector3(4.2, 0, BANK_FRONT + 1.2),
	"drill": Vector3(0, 0, VAULT_WALL + 1.2),
	"bags": Vector3(0, 0, -22.0),
	"fire_exit": Vector3(14, 0, BANK_BACK - 2.0),
	"escape_boat": Vector3(42, 0, -78),
	"escape_roof": Vector3(-40, 0, -74),
	"rivals": Vector3(0, 0, -102),
}
var guard_posts: Array[Vector3] = [Vector3(-12, 0, 10), Vector3(12, 0, 10), Vector3(-16, 0, -4), Vector3(16, 0, -4),
	Vector3(-8, 0, -22), Vector3(8, 0, -22), Vector3(0, 0, 4), Vector3(-20, 0, 14)]
var police_spawns: Array[Vector3] = [Vector3(-30, 0, 100), Vector3(30, 0, 100), Vector3(-60, 0, 40), Vector3(60, 0, 40)]
var doors := {}                       ## "front" | "vault" → StaticBody3D (null once open)
var palette: Greybox
var _batch: GreyboxBatch


func build(with_nav := true, with_lights := true) -> void:
	palette = Greybox.new(self)
	_batch = GreyboxBatch.new(self, palette)
	_batch.cell_size = 60.0
	_ground()
	_bank()
	_back_alley()
	_street()
	_batch.finish()
	if with_lights:
		_lights()
	doors["front"] = palette.box("FrontDoor", Vector3(0, 1.6, BANK_FRONT), Vector3(DOOR_W, 3.2, 0.5), "safe")
	doors["vault"] = palette.box("VaultDoor", Vector3(0, 1.6, VAULT_WALL), Vector3(DOOR_W, 3.2, 0.9), "safe")
	if with_nav:
		_bake()


## Opens a door: the block is removed and the navigation is rebaked so bots walk through.
func open_door(id: String) -> void:
	var d: StaticBody3D = doors.get(id)
	if d == null:
		return
	doors[id] = null
	d.get_parent().remove_child(d)
	d.queue_free()
	if navigation_mesh != null:
		bake_navigation_mesh(false)


## Under the bank's roof (the weather stops drawing rain there).
func is_indoors(p: Vector3) -> bool:
	return absf(p.x) < BANK_X and p.z < BANK_FRONT and p.z > BANK_BACK and p.y < WALL_H


func is_open(id: String) -> bool:
	return doors.get(id) == null


func _bake() -> void:
	var nm := NavigationMesh.new()
	nm.cell_size = 0.5
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5
	nm.agent_max_slope = 46.0
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh = nm
	bake_navigation_mesh(false)


## Sodium lamps on Bank Street and the alley, the bank's lit sign and glass, cool lobby light, the vault's red work
## light and the jetty lamp: the routes read at night (Stage A greybox; the realism pass replaces the boxes, D-65).
func _lights() -> void:
	for x in [-30.0, -10.0, 10.0, 30.0]:
		NightKit.street_lamp(self, Vector3(x, 0, 34), NightKit.SODIUM, 7.0, -1.0)
	for p in [Vector3(-24, 0, -48), Vector3(14, 0, -50), Vector3(42, 0, -70), Vector3(-36, 0, -66)]:
		NightKit.street_lamp(self, p, NightKit.SODIUM, 6.0, 1.0)
	var sign := Label3D.new()
	sign.text = "GLASS TOWERS BANK"
	sign.font_size = 160
	sign.pixel_size = 0.01
	sign.modulate = Color(0.75, 0.95, 1.0)
	sign.outline_size = 0
	sign.position = Vector3(0, WALL_H - 1.2, BANK_FRONT + 0.35)
	add_child(sign)
	var glow := NightKit.glow_mat(Color(0.35, 0.75, 1.0), 2.5)
	var band := BoxMesh.new()
	band.size = Vector3(BANK_X * 2.0 - 1.0, 0.25, 0.1)
	NightKit.mesh(self, band, glow, Vector3(0, WALL_H - 0.3, BANK_FRONT + 0.36))
	var windows := NightKit.glow_mat(Color(0.55, 0.75, 0.95), 0.9)
	for row in 7:
		var w := BoxMesh.new()
		w.size = Vector3(15.0, 0.9, 0.1)
		NightKit.mesh(self, w, windows, Vector3(0, 10.0 + row * 3.2, (BANK_FRONT + BANK_BACK) * 0.5 + 3.05))
	for p in [Vector3(-12, 5.5, 8), Vector3(12, 5.5, 8), Vector3(0, 5.5, -2)]:
		_light(p, NightKit.LED, 1.6, 16.0)
	_light(Vector3(0, 4.5, -20), Color(1.0, 0.25, 0.2), 2.0, 14.0)      # the vault's red work light
	_light(Vector3(0, 3.0, BANK_FRONT + 3), Color(0.5, 0.8, 1.0), 1.2, 9.0)


func _light(pos: Vector3, color: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	add_child(l)


func _ground() -> void:
	_batch.box("ground", Vector3(0, -0.5, 0), Vector3(HALF_X * 2, 1, HALF_Z * 2), "road")
	for side in [-1, 1]:
		_batch.box("ground", Vector3(side * (HALF_X + 0.5), 4, 0), Vector3(1, 8, HALF_Z * 2), "wall")
	_batch.box("ground", Vector3(0, 4, -HALF_Z - 0.5), Vector3(HALF_X * 2, 8, 1), "wall")
	_batch.box("ground", Vector3(0, 4, HALF_Z + 0.5), Vector3(HALF_X * 2, 8, 1), "wall")


func _bank() -> void:
	var depth := BANK_FRONT - BANK_BACK
	var mid_z := (BANK_FRONT + BANK_BACK) * 0.5
	_batch.box("bank", Vector3(0, 0.05, mid_z), Vector3(BANK_X * 2, 0.1, depth), "floor")
	# Front wall with the door gap; the glass towers rise above the banking hall.
	var seg := BANK_X - DOOR_W * 0.5
	for side in [-1, 1]:
		_batch.box("bank", Vector3(side * (DOOR_W * 0.5 + seg * 0.5), WALL_H * 0.5, BANK_FRONT), Vector3(seg, WALL_H, 0.6), "tower")
		_batch.box("bank", Vector3(side * BANK_X, WALL_H * 0.5, mid_z), Vector3(0.6, WALL_H, depth), "tower")
	_batch.box("bank", Vector3(0, WALL_H + 0.3, mid_z), Vector3(BANK_X * 2, 0.6, depth), "tower")   # roof
	_batch.box("bank", Vector3(0, 20, mid_z - 4), Vector3(16, 26, 14), "tower")                     # tower block above
	# Back wall with the fire exit gap at x = 14.
	_batch.box("bank", Vector3(-5, WALL_H * 0.5, BANK_BACK), Vector3(38, WALL_H, 0.6), "tower")
	_batch.box("bank", Vector3(20.5, WALL_H * 0.5, BANK_BACK), Vector3(7, WALL_H, 0.6), "tower")
	# Vault wall with the vault door gap.
	for side in [-1, 1]:
		_batch.box("bank", Vector3(side * (DOOR_W * 0.5 + seg * 0.5), WALL_H * 0.5, VAULT_WALL), Vector3(seg, WALL_H, 0.9), "safe")
	# Lobby: teller counters and pillars (cover for the vault fight).
	for x in [-14.0, -5.0, 5.0, 14.0]:
		_batch.box("bank", Vector3(x, 0.55, 6.0), Vector3(6.0, 1.1, 1.0), "stall")
	for x in [-18.0, -9.0, 9.0, 18.0]:
		_batch.box("bank", Vector3(x, WALL_H * 0.5, -3.0), Vector3(1.2, WALL_H, 1.2), "wall")
	# Vault: deposit boxes along the walls, the cash cage in the middle.
	for side in [-1, 1]:
		_batch.box("bank", Vector3(side * (BANK_X - 1.0), 1.5, -21.0), Vector3(1.4, 3.0, 14.0), "safe")
	_batch.box("bank", Vector3(0, 0.5, -25.0), Vector3(5.0, 1.0, 2.0), "crate")


func _back_alley() -> void:
	# Dumpsters and crates in the alley; the jetty to the boat (east) and the roof line anchor (west).
	for p in [Vector3(-20, 0.8, -40), Vector3(4, 0.8, -44), Vector3(28, 0.8, -40)]:
		_batch.box("alley", p, Vector3(3.0, 1.6, 1.6), "container_green")
	_batch.box("alley", Vector3(42, 0.1, -86), Vector3(12, 0.2, 14), "pier")
	_batch.box("alley", Vector3(42, 0.6, -92), Vector3(3.0, 1.2, 6.0), "boat")
	_batch.box("alley", Vector3(-40, 6.0, -80), Vector3(4.0, 12.0, 4.0), "tower")      # the roof line's building
	_batch.box("alley", Vector3(-40, 0.05, -74), Vector3(5.0, 0.1, 3.0), "rail")       # the line's landing mark
	for p in [Vector3(-12, 0.6, -64), Vector3(16, 0.6, -60), Vector3(-30, 0.6, -52), Vector3(34, 0.6, -64)]:
		_batch.box("alley", p, Vector3(2.0, 1.2, 2.0), "crate")


func _street() -> void:
	for p in [Vector3(-18, 0.75, 44), Vector3(14, 0.75, 52), Vector3(-6, 0.75, 64), Vector3(24, 0.75, 34), Vector3(-28, 0.75, 30)]:
		_batch.box("street", p, Vector3(4.2, 1.5, 1.9), "car")
	for side in [-1, 1]:
		_batch.box("street", Vector3(side * 48, 6.0, 40), Vector3(26, 12, 40), "warehouse")
		_batch.box("street", Vector3(side * 50, 5.0, -40), Vector3(24, 10, 30), "warehouse")
