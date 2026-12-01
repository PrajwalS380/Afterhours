class_name Hitbox
extends StaticBody3D
## One damage zone (head, torso, limb) of a player or target (CBT-004).
## Hitboxes live on physics layer 3: bullets see them, movement ignores them.

@export var zone := "torso"
## The thing that takes the damage; must have take_hit(damage, zone, from) -> bool (true = killed).
var target: Node

const LAYER := 3


func _ready() -> void:
	collision_layer = 1 << (LAYER - 1)
	collision_mask = 0
