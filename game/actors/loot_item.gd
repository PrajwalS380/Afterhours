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
var no_pickup_until_tick := 0       ## …can't pick it straight back up until this physics tick (L-242)

## Online sync: the server tells phones when items disappear (taken) and come back (respawned).
signal taken_away
signal came_back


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
	return body == no_pickup_by and Engine.get_physics_frames() < no_pickup_until_tick


func info() -> Dictionary:
	return ItemTable.item(item_id)


func count() -> int:
	return amount if amount >= 0 else int(info().get("amount", 1))


const NAME_RANGE := 6.0
const NAME_RANGE_CLUE := 12.0


func _ready() -> void:
	add_to_group("loot")
	var kind := str(info().get("kind", ""))
	# the real object resting on the ground (D-1215); a dedicated server has no screen, so it keeps an empty node
	var mesh: Node3D = LootLook.build(item_id, kind, clue_kind) if DisplayServer.get_name() != "headless" else Node3D.new()
	mesh.name = "Mesh"
	mesh.rotation.y = float(get_instance_id() % 628) / 100.0     # dropped at any angle
	add_child(mesh)
	var label := Label3D.new()
	label.text = UiKit.t(str(CLUE_NAMES.get(clue_kind, "Clue"))) if kind == "clue" else str(info().get("name", item_id))
	label.name = "Name"
	label.position.y = 0.36
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	label.pixel_size = 0.004
	label.outline_size = 8
	label.modulate = Color(1, 1, 1, 0.9)
	# D-1332: the name shows only when you're close and fades out, so a room of loot isn't a cloud of text.
	label.visibility_range_end = NAME_RANGE_CLUE if kind == "clue" else NAME_RANGE
	label.visibility_range_end_margin = 2.0
	label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(label)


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
