class_name LootItem
extends Node3D
## An item lying on the ground (CBT-014, LC-004). Players pick it up through PlayerBody rules:
## ammo, meds, better armor and Cash automatically; weapons with the PICK UP button.

const PICKUP_RANGE := 1.5
const COLORS := {"weapon": Color("e8eef7"), "ammo": Color("ffd27a"), "vest": Color("3de0ff"),
	"helmet": Color("3de0ff"), "med": Color("7dff9a"), "cash": Color("ffcc33"), "tag": Color("ff3d7f"), "throwable": Color("ff8a3d"), "attachment": Color("c7a6ff"), "clue": Color("fff1c9")}
## Clue kinds (SYS-M3) and how they are named on the ground. The text stays on the server until secured.
## Kinds match the case templates in server/src/mystery/templates/.
const CLUE_NAMES := {"document": "Torn papers", "phone": "Dropped phone", "key": "Key and tag", "footage": "Camera card",
	"witness": "Folded note"}

var item_id := ""
var amount := -1                  ## -1 = the item table's default
var respawn_after := 0.0          ## > 0: reappears this many seconds after being taken (ranges, practice)
var owner_body: Node              ## tags: whose tag this is (only their team can carry it)
var net_id := 0                   ## online: the server's id for this item (Step 1.7)
var clue_id := ""                 ## clues (SYS-M3): the case's clue id, e.g. "c3"
var clue_kind := ""               ## clues: document / phone / key / footage / witness

var no_pickup_by: Node             ## CBT-014: whoever just dropped it…
var no_pickup_until_ms := 0         ## …can't pick it straight back up until then

## Online sync: the server tells phones when items disappear (taken) and come back (respawned).
signal taken_away
signal came_back
var _spin := 0.0


## Places a new item on the ground under `parent`.
static func spawn(parent: Node, id: String, pos: Vector3, count := -1, respawn := 0.0) -> LootItem:
	var l := LootItem.new()
	l.item_id = id
	l.amount = count
	l.respawn_after = respawn
	parent.add_child(l)
	l.global_position = pos
	return l


func blocked_for(body: Node) -> bool:
	return body == no_pickup_by and Time.get_ticks_msec() < no_pickup_until_ms


func info() -> Dictionary:
	return ItemTable.item(item_id)


func count() -> int:
	return amount if amount >= 0 else int(info().get("amount", 1))


func _ready() -> void:
	add_to_group("loot")
	var kind := str(info().get("kind", ""))
	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.12, 0.22) if kind == "weapon" else (Vector3(0.22, 0.04, 0.3) if kind == "clue" else Vector3(0.3, 0.2, 0.3))
	mesh.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = COLORS.get(kind, Color.WHITE)
	m.emission_enabled = true
	m.emission = m.albedo_color
	m.emission_energy_multiplier = 0.6
	mesh.material_override = m
	mesh.position.y = 0.25
	mesh.name = "Mesh"
	add_child(mesh)
	var label := Label3D.new()
	label.text = UiKit.t(str(CLUE_NAMES.get(clue_kind, "Clue"))) if kind == "clue" else str(info().get("name", item_id))
	label.position.y = 0.7
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.pixel_size = 0.005
	label.modulate = Color(1, 1, 1, 0.85)
	add_child(label)


func _process(delta: float) -> void:
	_spin += delta
	var mesh := get_node_or_null("Mesh") as Node3D
	if mesh:
		mesh.rotation.y = _spin
		mesh.position.y = 0.25 + sin(_spin * 2.0) * 0.04


## Removes the item (or hides it until it respawns). Safe to call twice in one tick.
func take() -> void:
	if not is_in_group("loot"):
		return
	remove_from_group("loot")
	taken_away.emit()
	if respawn_after > 0.0:
		visible = false
		get_tree().create_timer(respawn_after, true, true).timeout.connect(func() -> void:
			visible = true
			add_to_group("loot")
			came_back.emit())
	else:
		queue_free()
